#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  // As tall as the screen allows, up to the phone's full size, in the middle
  RECT area;
  ::SystemParametersInfo(SPI_GETWORKAREA, 0, &area, 0);
  const double scale = ::GetDpiForSystem() / 96.0;
  const double room_w = (area.right - area.left) / scale;
  const double room_h = (area.bottom - area.top) / scale;
  const double height = std::min(room_h - 16, 1030.0);
  const double width = std::min(room_w, std::max(400.0, height * 0.52));
  Win32Window::Point origin(
      static_cast<unsigned int>(area.left / scale + (room_w - width) / 2),
      static_cast<unsigned int>(area.top / scale + (room_h - height) / 2));
  Win32Window::Size size(static_cast<unsigned int>(width),
                         static_cast<unsigned int>(height));
  if (!window.Create(L"iPhone Simulator", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
