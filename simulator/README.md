# iPhone simulator for Windows

Runs MoneyQuest's iPhone code in Chrome or Edge, in an iPhone or iPad window, with Liquid Glass that bends and blurs what is behind it.

It is not Apple's simulator, which only runs on a Mac. The app's Dart code is the same code an iPhone runs, down to the calls `cupertino_native_better` makes to iOS. The iOS side of those calls is redrawn in `web/simulator.js`, so the glass is a close copy, matched to photos from Apple's simulator, and not Apple's own.

## Use it

- `Run simulator.bat` starts the app from your code. Save a change in `lib`, then press `r` in the black window to see it. Needs Flutter and Chrome.
- `Make one file.bat` builds `build/iPhone Simulator.html`, which opens with a double-click and needs nothing installed.

Swipe up from the bottom bar, or press Ctrl+Shift+H, for the home screen. The toolbar has screenshots, rotation, dark mode and the choice of device. The Settings app on the home screen switches the glass between Clear, Tinted and Reduce Transparency.

## What is different from a real iPhone

- Text uses Inter, spaced to match San Francisco, because Apple's font can't be used off its devices. A line can still wrap a little differently.
- Icons on native controls come from CupertinoIcons, so a few differ from SF Symbols.
- There is no on-screen keyboard. Type on the PC's.
- These native controls are drawn: button, tab bar, segmented control, slider, switch, glass container, scroll edge effect and alert. Any other one from the package shows a dashed box with its name.

## How it fits together

- `tool/prepare.dart` copies the installed `cupertino_native_better` into `.native/` and points its iOS views at `native/bridge.dart`. Run it again after updating the package. The two `.bat` files do.
- `lib/main.dart` starts the app with the iPhone's safe areas.
- The app itself only has one line for this: `_native` in `lib/widgets/glass.dart` accepts `IPHONE_SIM`.
