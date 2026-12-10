import 'dart:convert';

import 'package:http/http.dart' as http;

import 'release_info.dart';
import 'version.dart';

const latestReleaseUrl =
    'https://api.github.com/repos/paymonr/sippyphus/releases/latest';

class UpdateCheckException implements Exception {
  UpdateCheckException(this.reason);
  final String reason;
  @override
  String toString() => 'UpdateCheckException: $reason';
}

/// Something that can tell us about a newer release.
abstract class ReleaseSource {
  /// The newest release if it is newer than the running app, else null.
  /// Throws [UpdateCheckException] if the check could not be made.
  Future<ReleaseInfo?> check();
}

class UpdateChecker implements ReleaseSource {
  UpdateChecker({required this.client, required this.current});

  final http.Client client;
  final AppVersion current;

  @override
  Future<ReleaseInfo?> check() async {
    final http.Response res;
    try {
      res = await client.get(Uri.parse(latestReleaseUrl), headers: {
        'User-Agent': 'Sippyphus/$current',
        'Accept': 'application/vnd.github+json',
      }).timeout(const Duration(seconds: 20));
    } catch (e) {
      throw UpdateCheckException('network: $e');
    }
    if (res.statusCode != 200) throw UpdateCheckException('HTTP ${res.statusCode}');
    final Object? json;
    try {
      json = jsonDecode(res.body);
    } catch (_) {
      throw UpdateCheckException('bad response');
    }
    if (json is! Map<String, dynamic>) throw UpdateCheckException('bad response');
    final ReleaseInfo? r;
    try {
      r = parseLatestRelease(json);
    } catch (e) {
      throw UpdateCheckException('bad release: $e');
    }
    return (r != null && r.version > current) ? r : null;
  }
}

bool shouldAutoCheck(
        {required bool enabled, required DateTime? lastCheckUtc, required DateTime nowUtc}) =>
    enabled &&
    (lastCheckUtc == null || nowUtc.difference(lastCheckUtc) >= const Duration(hours: 24));
