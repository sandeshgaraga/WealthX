# MoneyQuest

A money skills app by CapitalIQ: short lessons, quizzes, games and savings goals. Built with Flutter. Everything is saved on the device, with no account and no server.

## What is in it

- **Learn**: 8 topics with key terms, flash cards and quizzes, plus a daily challenge that pays double coins
- **Play**: Need or Want (a 45-second sorting game), a mixed quiz, the Money Grower compound growth tool and the Budget Builder
- **Goals**: savings goals with progress and a finish date
- **Shop**: themes, avatars and power-ups bought with coins
- **Me**: level, weekly activity, badges, light and dark mode

On iOS 26 and later the tab bar, buttons, sliders and controls are Apple's own Liquid Glass, through [cupertino_native_better](https://pub.dev/packages/cupertino_native_better). Everywhere else the app draws a frosted version.

## Run it on a PC

```
flutter pub get
flutter run -d chrome
```

Built and tested with Flutter 3.50.4. Dart 3.9 or later is required.

## Put it on an iPhone or iPad

You need a Mac with Xcode 26 or later and Flutter. The device needs iOS or iPadOS 26 to show Liquid Glass, and iOS 15 to run at all.

1. `git clone -b moneyquest-liquid-glass https://github.com/sandeshgaraga/WealthX.git && cd WealthX`
2. `flutter pub get`
3. `open ios/Runner.xcworkspace`. In Xcode choose Runner, then Signing & Capabilities, and pick your team. If Xcode says the bundle identifier is taken, change `com.example.moneyQuest` to something of your own.
4. Plug in the device, tap Trust, and turn on Developer Mode in Settings > Privacy & Security.
5. `flutter run --release`
6. The first time, the device may ask you to trust the developer in Settings > General > VPN & Device Management.

With a free Apple ID the app stops opening after 7 days, so install it within a week of a demo.

## Demo tips

- Press and hold the MoneyQuest logo at the bottom of the Me tab to load sample progress.
- Me > Start over clears everything and shows the welcome screen again.

## iPhone screenshots without a Mac

The "iPhone build" workflow in the Actions tab builds the app on a GitHub Mac and photographs it in the simulator. The photos are saved to the `ios-screenshots-iphone` and `ios-screenshots-ipad` branches. It runs when started by hand, or when a commit message contains `[ios]`.

## Logo

`design/make.py` writes `icon.svg` (app icon) and `mark.svg` (the coin alone).
