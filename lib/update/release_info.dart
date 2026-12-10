import 'version.dart';

class ReleaseInfo {
  ReleaseInfo(this.version, this.notes, this.apkUrl, this.sha256);

  final AppVersion version;
  final String notes;
  final Uri apkUrl;
  /// Lower-case hex SHA-256 of the APK; always present.
  final String sha256;
}

final _shaLine = RegExp(r'^sha256:\s*([0-9a-f]{64})\s*$', caseSensitive: false, multiLine: true);

/// Parses GitHub's `releases/latest` JSON. Null when it's a draft or
/// pre-release, the tag isn't `vX.Y.Z`, the matching APK asset is missing,
/// or the notes carry no `sha256:` line (an unverifiable release).
ReleaseInfo? parseLatestRelease(Map<String, dynamic> json) {
  if (json['draft'] == true || json['prerelease'] == true) return null;
  final tag = json['tag_name'];
  final version = tag is String ? AppVersion.tryParse(tag) : null;
  if (version == null) return null;
  final wanted = 'sippyphus-v$version.apk';
  Uri? url;
  for (final a in (json['assets'] as List?) ?? const []) {
    if (a is Map && a['name'] == wanted && a['browser_download_url'] is String) {
      url = Uri.tryParse(a['browser_download_url'] as String);
    }
  }
  if (url == null || url.scheme != 'https' || url.host != 'github.com') return null;
  final body = (json['body'] as String?)?.replaceAll('\r\n', '\n') ?? '';
  final sha = _shaLine.firstMatch(body)?.group(1)?.toLowerCase();
  if (sha == null) return null;
  final notes = body.replaceAll(_shaLine, '').trim();
  return ReleaseInfo(version, notes, url, sha);
}
