/// Stands in for dart:io's Platform: an iPhone on iOS 26
library;

abstract final class Platform {
  static const isIOS = true;
  static const isMacOS = false;
  static const isAndroid = false;
  static const operatingSystemVersion = 'Version 26.1 (Build 23B80)';
  static const version = '3.14.0';
}
