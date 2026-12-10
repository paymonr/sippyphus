import 'package:flutter/foundation.dart';

import '../state/app_state.dart';
import 'release_info.dart';
import 'update_checker.dart';
import 'update_installer.dart';
import 'version.dart';

export 'update_installer.dart' show UpdateInstaller, UpdateInstallException;

enum ManualCheckResult { upToDate, available, failed }

/// Decides when to look for updates and remembers what was offered.
class UpdateController extends ChangeNotifier {
  UpdateController({
    required this.source,
    required this.installer,
    required this.state,
    required this.current,
  });

  static const lastCheckKey = 'lastUpdateCheckUtc';

  final ReleaseSource source;
  final UpdateInstaller installer;
  final AppState state;
  final AppVersion current;

  ReleaseInfo? _available;
  AppVersion? _dismissed;
  bool _checking = false;

  /// A newer release the user hasn't dismissed.
  ReleaseInfo? get pending =>
      (_available != null && _available!.version != _dismissed) ? _available : null;

  Future<void> autoCheck() async {
    if (_checking) return;
    final raw = await state.repository.getMeta(lastCheckKey);
    final last = raw == null ? null : DateTime.tryParse(raw);
    final now = state.now().toUtc();
    if (!shouldAutoCheck(
        enabled: state.settings.autoUpdateCheck, lastCheckUtc: last, nowUtc: now)) {
      return;
    }
    _checking = true;
    try {
      _available = await source.check();
      await state.repository.setMeta(lastCheckKey, now.toIso8601String());
      notifyListeners();
    } on UpdateCheckException {
      // Silent: try again next time.
    } finally {
      _checking = false;
    }
  }

  Future<ManualCheckResult> checkNow() async {
    try {
      _available = await source.check();
      await state.repository
          .setMeta(lastCheckKey, state.now().toUtc().toIso8601String());
    } on UpdateCheckException {
      return ManualCheckResult.failed;
    }
    if (_available == null) return ManualCheckResult.upToDate;
    _dismissed = null;
    notifyListeners();
    return ManualCheckResult.available;
  }

  void dismiss() {
    _dismissed = _available?.version;
    notifyListeners();
  }

  Future<void> install(ReleaseInfo r, {void Function(double)? onProgress}) =>
      installer.downloadAndInstall(r, onProgress: onProgress);
}
