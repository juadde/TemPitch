/// Name shown to the user, the same in every language. Also in
/// tool/app.env, for the scripts (test/app_info_test.dart compares them).
const appName = 'TemPitch';

/// Version of the app, the same as in pubspec.yaml
/// (test/app_info_test.dart compares them).
const appVersion = '0.1.0';

/// Number of the pipeline run that built the app, empty in local builds. It
/// is compiled in, not read from the platform: on the web that would give the
/// version on the server, not the one that runs.
const buildNumber = String.fromEnvironment('BUILD_NUMBER');

/// What tells a build from another: "0.1.0 (28)", or "0.1.0" without a
/// build number.
String versionLabel({String version = appVersion, String build = buildNumber}) =>
    build.isEmpty ? version : '$version ($build)';

const sourceUrl = 'https://github.com/juadde/TemPitch';
