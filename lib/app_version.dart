import 'package:package_info_plus/package_info_plus.dart';

/// The version of the app that is running, for the About section.
class AppVersion {
  final String version;
  final String buildNumber;

  const AppVersion(this.version, this.buildNumber);

  /// For example "1.1.0 (build 2)".
  String get label {
    return buildNumber.isEmpty ? version : '$version (build $buildNumber)';
  }
}

typedef AppVersionReader = Future<AppVersion> Function();

/// Reads the version from the installed app, which gets it from the
/// `version:` line in pubspec.yaml.
Future<AppVersion> readAppVersion() async {
  final info = await PackageInfo.fromPlatform();

  return AppVersion(info.version, info.buildNumber);
}
