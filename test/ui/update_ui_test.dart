import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/update/update_controller.dart';

import '../fakes.dart';
import 'helpers.dart';

Future<void> openSettingsAndTap(WidgetTester tester, String text) async {
  await tester.tap(find.text('Settings').last);
  await tester.pumpAndSettle();
  final f = find.text(text);
  await tester.scrollUntilVisible(f, 100, scrollable: find.byType(Scrollable).first);
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);

  testWidgets('automatic check at startup offers a newer version', (tester) async {
    final h = await Harness.create();
    h.releases.result = fakeRelease();
    await pumpApp(tester, h);
    expect(find.text('Sippyphus 1.2.0 is available'), findsOneWidget);
    expect(find.text('Better streaks.'), findsOneWidget);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Sippyphus 1.2.0 is available'), findsNothing);
  });

  testWidgets('automatic check failure shows nothing', (tester) async {
    final h = await Harness.create();
    h.releases.fail = true;
    await pumpApp(tester, h);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('Update downloads and installs', (tester) async {
    final h = await Harness.create();
    h.releases.result = fakeRelease();
    await pumpApp(tester, h);
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();
    expect(h.installer.installed!.version.toString(), '1.2.0');
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('install error is shown in the dialog', (tester) async {
    final h = await Harness.create();
    h.releases.result = fakeRelease();
    h.installer.error = UpdateInstallException('The download was corrupted. Try again later.');
    await pumpApp(tester, h);
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();
    expect(find.text('The download was corrupted. Try again later.'), findsOneWidget);
  });

  testWidgets('manual check: up to date', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSettingsAndTap(tester, 'Check for updates');
    expect(find.text("You're up to date (1.0.0)"), findsOneWidget);
  });

  testWidgets('manual check: failure', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    h.releases.fail = true;
    await openSettingsAndTap(tester, 'Check for updates');
    expect(find.text("Couldn't check for updates. Try again later."), findsOneWidget);
  });

  testWidgets('manual check: newer version offered even after Later', (tester) async {
    final h = await Harness.create();
    h.releases.result = fakeRelease();
    await pumpApp(tester, h);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    await openSettingsAndTap(tester, 'Check for updates');
    expect(find.text('Sippyphus 1.2.0 is available'), findsOneWidget);
  });

  testWidgets('auto-check switch and version shown', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSettingsAndTap(tester, 'Check for updates automatically');
    expect(h.state.settings.autoUpdateCheck, isFalse);
    final v = find.text('Version 1.0.0');
    await tester.scrollUntilVisible(v, 100, scrollable: find.byType(Scrollable).first);
    expect(v, findsOneWidget);
  });
}
