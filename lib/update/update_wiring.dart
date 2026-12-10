import 'package:http/http.dart' as http;

import 'update_checker.dart';
import 'version.dart';

export 'update_installer.dart' show OtaUpdateInstaller;

/// The real release source: GitHub's API over HTTPS.
ReleaseSource githubReleaseSource(AppVersion current) =>
    UpdateChecker(client: http.Client(), current: current);
