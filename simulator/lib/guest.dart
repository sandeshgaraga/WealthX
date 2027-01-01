/// The app on the phone.
///
/// This is all the simulator knows about it. To put another one on the phone,
/// or one that an editor changes while it runs, give main.dart another [Guest].
library;

class Guest {
  const Guest({
    required this.name,
    required this.icon,
    required this.package,
    required this.start,
  });

  final String name;

  /// Its picture on the home screen, from the simulator's own assets
  final String icon;

  /// The Dart package its own assets come with
  final String package;

  /// Runs its `main`, which puts it on the screen. Also starts it over.
  final Future<void> Function() start;
}

late final Guest guest;
