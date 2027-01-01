#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>

#include <memory>

#include "win32_window.h"

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // The phone in the window and the room around it, as lib/window.dart sends
  // them. In units of 1/96 inch, like everything in Flutter.
  struct Phone {
    double width, height, beside, above, narrowest, zoom;
  };

  // The window's edges, its title bar and the screen it is on, in pixels.
  struct Around {
    double unit;  // pixels per unit
    LONG width, height;
    RECT screen;
  };
  Around GetAround();

  // The largest scale at which a phone of this size fits on the screen.
  double Largest(const Around& around, double width, double height);

  // The size of a window that shows the phone at this scale.
  SIZE SizeAt(const Around& around, double scale);

  // The scale the phone has now.
  double Scale();

  // Gives the window the phone's shape, where it is now. The phone gets this
  // scale, or the largest that fits on the screen.
  void Fit(double scale);

  // Keeps that shape while an edge of the window is dragged.
  void KeepShape(WPARAM edge, RECT* rect);

  // The project to run.
  flutter::DartProject project_;

  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  Phone phone_ = {};
  bool moving_ = false;
  bool resized_ = false;
  bool other_screen_ = false;
  bool fit_later_ = false;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
