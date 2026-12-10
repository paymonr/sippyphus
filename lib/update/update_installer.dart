import 'dart:async';

import 'package:ota_update/ota_update.dart';

import 'release_info.dart';

class UpdateInstallException implements Exception {
  UpdateInstallException(this.userMessage);
  final String userMessage;
  @override
  String toString() => 'UpdateInstallException: $userMessage';
}

abstract class UpdateInstaller {
  /// Downloads the release APK and hands it to Android's installer.
  /// Completes once the installer has been launched.
  Future<void> downloadAndInstall(ReleaseInfo r,
      {void Function(double)? onProgress});
}

/// Uses ota_update: downloads into app-private storage, verifies the
/// SHA-256 (when the release lists one), then opens the system installer.
class OtaUpdateInstaller implements UpdateInstaller {
  @override
  Future<void> downloadAndInstall(ReleaseInfo r,
      {void Function(double)? onProgress}) {
    final done = Completer<void>();
    late final StreamSubscription<OtaEvent> sub;
    void fail(String msg) {
      if (!done.isCompleted) done.completeError(UpdateInstallException(msg));
      sub.cancel();
    }

    sub = OtaUpdate()
        .execute(r.apkUrl.toString(),
            destinationFilename: 'sippyphus-update.apk',
            sha256checksum: r.sha256)
        .listen((e) {
      switch (e.status) {
        case OtaStatus.DOWNLOADING:
          final pct = double.tryParse(e.value ?? '');
          if (pct != null) onProgress?.call(pct / 100);
        case OtaStatus.INSTALLING:
        case OtaStatus.INSTALLATION_DONE:
          if (!done.isCompleted) done.complete();
          sub.cancel();
        case OtaStatus.CHECKSUM_ERROR:
          fail('The download was corrupted. Try again later.');
        case OtaStatus.PERMISSION_NOT_GRANTED_ERROR:
          fail('Allow Sippyphus to install apps, then try again.');
        case OtaStatus.DOWNLOAD_ERROR:
          fail("Couldn't download the update. Try again later.");
        default:
          fail("Couldn't install the update. Try again later.");
      }
    }, onError: (Object _) => fail("Couldn't install the update. Try again later."));
    return done.future;
  }
}
