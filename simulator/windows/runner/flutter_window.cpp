#include "flutter_window.h"

#include <flutter/standard_method_codec.h>
#include <flutter_windows.h>

#include <algorithm>
#include <cmath>
#include <optional>

#include "flutter/generated_plugin_registrant.h"

namespace {

// Sent to itself once the window is no longer maximized, and once it is on a
// screen with another display scale.
constexpr UINT kFitMessage = WM_APP + 1;
constexpr UINT kOtherScreenMessage = WM_APP + 2;

constexpr double kSmallest = 0.35;

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(), "simulator/window",
      &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    const auto* args = std::get_if<flutter::EncodableList>(call.arguments());
    if (call.method_name() != "fit" || !args || args->size() != 6) {
      return result->NotImplemented();
    }
    const auto at = [&](size_t i) { return std::get<double>((*args)[i]); };
    phone_ = {at(0), at(1), at(2), at(3), at(4), at(5)};
    Fit(phone_.zoom);
    result->Success();
  });

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

FlutterWindow::Around FlutterWindow::GetAround() {
  HWND window = GetHandle();
  RECT outer, inner;
  ::GetWindowRect(window, &outer);
  ::GetClientRect(window, &inner);
  Around around;
  around.unit = FlutterDesktopGetDpiForHWND(window) / 96.0;
  around.width = outer.right - outer.left - inner.right;
  around.height = outer.bottom - outer.top - inner.bottom;
  MONITORINFO monitor = {sizeof(monitor)};
  ::GetMonitorInfo(::MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST),
                   &monitor);
  // Windows counts a border it doesn't show as part of a window. It can be off
  // the screen.
  const LONG hidden = std::max(0L, around.width / 2 - 1);
  around.screen = monitor.rcWork;
  around.screen.left -= hidden;
  around.screen.right += hidden;
  around.screen.bottom += hidden;
  return around;
}

double FlutterWindow::Largest(const Around& around, double width,
                              double height) {
  const RECT& screen = around.screen;
  const double room_x =
      (screen.right - screen.left - around.width) / around.unit - phone_.beside;
  const double room_y =
      (screen.bottom - screen.top - around.height) / around.unit - phone_.above;
  return std::max(kSmallest, std::min(room_x / width, room_y / height));
}

SIZE FlutterWindow::SizeAt(const Around& around, double scale) {
  const double width =
      std::max(phone_.narrowest, phone_.width * scale + phone_.beside);
  const double height = phone_.height * scale + phone_.above;
  return {std::lround(width * around.unit) + around.width,
          std::lround(height * around.unit) + around.height};
}

double FlutterWindow::Scale() {
  RECT inner;
  ::GetClientRect(GetHandle(), &inner);
  return (inner.bottom / GetAround().unit - phone_.above) / phone_.height;
}

void FlutterWindow::Fit(double scale) {
  HWND window = GetHandle();
  if (!window || phone_.width <= 0) {
    return;
  }
  if (::IsZoomed(window) || ::IsIconic(window)) {
    // The phone fits itself into a maximized window
    fit_later_ = true;
    return;
  }
  fit_later_ = false;
  const Around around = GetAround();
  const RECT& screen = around.screen;
  // A phone that is turned keeps its size, so it has to fit both ways
  const double longer = std::max(phone_.width, phone_.height);
  const SIZE size =
      SizeAt(around, std::min(scale, Largest(around, longer, longer)));

  // The toolbar stays where it is, if the window then fits on the screen
  LONG left = (screen.left + screen.right - size.cx) / 2;
  LONG top = (screen.top + screen.bottom - size.cy) / 2;
  if (::IsWindowVisible(window)) {
    RECT now;
    ::GetWindowRect(window, &now);
    left = (now.left + now.right - size.cx) / 2;
    top = now.top;
  }
  left = std::max(screen.left, std::min(left, screen.right - size.cx));
  top = std::max(screen.top, std::min(top, screen.bottom - size.cy));
  ::SetWindowPos(window, nullptr, left, top, size.cx, size.cy,
                 SWP_NOZORDER | SWP_NOACTIVATE);
}

void FlutterWindow::KeepShape(WPARAM edge, RECT* rect) {
  const Around around = GetAround();
  const double across =
      ((rect->right - rect->left - around.width) / around.unit -
       phone_.beside) /
      phone_.width;
  const double down = ((rect->bottom - rect->top - around.height) / around.unit -
                       phone_.above) /
                      phone_.height;
  double scale = std::max(across, down);
  if (edge == WMSZ_LEFT || edge == WMSZ_RIGHT) {
    scale = across;
  } else if (edge == WMSZ_TOP || edge == WMSZ_BOTTOM) {
    scale = down;
  }
  const double largest = Largest(around, phone_.width, phone_.height);
  const SIZE size =
      SizeAt(around, std::max(kSmallest, std::min(scale, largest)));
  // What is dragged moves. The opposite side stays.
  if (edge == WMSZ_LEFT || edge == WMSZ_TOPLEFT || edge == WMSZ_BOTTOMLEFT) {
    rect->left = rect->right - size.cx;
  } else {
    rect->right = rect->left + size.cx;
  }
  if (edge == WMSZ_TOP || edge == WMSZ_TOPLEFT || edge == WMSZ_TOPRIGHT) {
    rect->top = rect->bottom - size.cy;
  } else {
    rect->bottom = rect->top + size.cy;
  }
}

void FlutterWindow::OnDestroy() {
  channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;

    case WM_SIZING:
      if (phone_.width > 0) {
        KeepShape(wparam, reinterpret_cast<RECT*>(lparam));
        resized_ = true;
        return TRUE;
      }
      break;

    case WM_ENTERSIZEMOVE:
      moving_ = true;
      break;

    case WM_EXITSIZEMOVE:
      moving_ = false;
      if (resized_) {
        // The next phone gets the same scale
        resized_ = false;
        phone_.zoom = Scale();
        channel_->InvokeMethod(
            "zoomed",
            std::make_unique<flutter::EncodableValue>(phone_.zoom));
      }
      if (other_screen_) {
        ::PostMessage(hwnd, kOtherScreenMessage, 0, 0);
      }
      break;

    case WM_DPICHANGED:
      // Windows makes the window as large as it was in inches, which can be
      // more than the screen has
      other_screen_ = true;
      if (!moving_) {
        ::PostMessage(hwnd, kOtherScreenMessage, 0, 0);
      }
      break;

    case kOtherScreenMessage:
      other_screen_ = false;
      if (phone_.width > 0) {
        Fit(Scale());
      }
      return 0;

    case WM_SIZE:
      if (wparam == SIZE_RESTORED && fit_later_) {
        ::PostMessage(hwnd, kFitMessage, 0, 0);
      }
      break;

    case kFitMessage:
      Fit(phone_.zoom);
      return 0;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
