# iPhone simulator for Windows

Runs MoneyQuest's iPhone code in a Windows app that looks like an iPhone or iPad, with Liquid Glass that bends and blurs what is behind it.

It is not Apple's simulator, which only runs on a Mac. The app's Dart code is the same code an iPhone runs, down to the calls `cupertino_native_better` makes to iOS. The iOS side of those calls is redrawn in `lib/controls.dart`, so the glass is a close copy and not Apple's own. Sizes and colors come from photos of Apple's simulator (the `ios-screenshots-*` branches) and, where those show nothing, from a community iOS kit on Figma.

## Use it

- **Installed app:** run `iPhone Simulator Setup.exe` from the `simulator-windows` branch. It holds MoneyQuest as it was when the setup was built.
- **Live from your code:** `Run simulator.bat`. Save a change in `lib`, then press `r` in the black window to see it. Needs Flutter and Visual Studio with "Desktop development with C++".

Put `[simulator]` in a commit message on `moneyquest-liquid-glass` or `iphone-simulator`, or start "Simulator for Windows" in the Actions tab, and GitHub builds a new setup. It also opens the app on Windows, uses it, and leaves pictures next to the setup.

| | |
|---|---|
| Home screen | swipe up from the bottom bar, or Ctrl+Shift+H |
| Screenshot, full iPhone size, into Downloads | Ctrl+S |
| Picture of the whole window, into Downloads | Ctrl+Shift+S |
| Rotate | Ctrl+Left or Ctrl+Right |
| Light or dark | Ctrl+Shift+A |
| Lock or wake | click the button on the phone's right side |
| iPhone or iPad | click the device's name |

The window takes the size of the device, either way up. Drag its edge to make the phone larger or smaller: it keeps the phone's shape, and the next device gets the same scale if it fits on the screen.

The Settings app on the home screen switches the glass between Clear, Tinted and Reduce Transparency, and can erase the app's data.

## What is different from a real iPhone

- Text uses Inter, spaced to match San Francisco, because Apple's font can't be used off its devices. A line can still wrap a little differently.
- Icons on native controls come from CupertinoIcons, so a few differ from SF Symbols.
- There is no on-screen keyboard. Type on the PC's.
- These native controls are drawn: button, tab bar, segmented control, slider, switch, glass container, scroll edge effect and alert. Any other one from the package shows a dashed box with its name.

## How it fits together

- `tool/prepare.dart` copies the installed `cupertino_native_better` into `.native/` and points its iOS views at `native/bridge.dart`. Run it again after updating the package.
- `lib/host.dart` answers the package's calls to iOS, `lib/controls.dart` draws the controls, `lib/glass.dart` and `shaders/` the glass, `lib/shell.dart` the phone around the app.
- `lib/window.dart` and `windows/runner/flutter_window.cpp` give the window the shape of the phone. A new device is one line in `lib/device.dart`.
- `lib/guest.dart` is all the phone knows about the app on it. `lib/main.dart` puts MoneyQuest there. Any other Flutter app can take its place, and with `flutter run` or an editor attached it changes on the phone as it is being written.
- `tool/try.py` uses the installed app on Windows. It checks that the window fits every device and that nothing shows past the phone's edge, at every display scale Windows offers.
- `tool/as_iphone.dart` makes a release build believe it is on an iPhone by changing the copy of Flutter it is built with. GitHub does this on a throwaway copy. Don't run it on your own.
- The Linux folder is there to try the app without Windows.
