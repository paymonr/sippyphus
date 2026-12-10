@TestOn('linux || mac-os')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Runs tool/release.sh in a throwaway git repo with a local "origin", a
/// stub `flutter` that writes a fake APK, and a stub `gh` that keeps
/// releases as folders under $GH_STATE. GH_FAIL makes the next
/// `gh release create` fail: "before" fails without creating anything,
/// "upload" creates the release and then fails, like a dropped upload.
class Sandbox {
  Sandbox._(this.root, this.repo, this.state, this.env);

  final Directory root, repo, state;
  final Map<String, String> env;

  static Future<Sandbox> create() async {
    final root = await Directory.systemTemp.createTemp('release-test');
    final repo = Directory('${root.path}/repo')..createSync();
    final state = Directory('${root.path}/gh')..createSync();
    final bin = Directory('${root.path}/bin')..createSync();
    final env = {
      'PATH': '${bin.path}:${Platform.environment['PATH']}',
      'HOME': root.path,
      'GIT_CONFIG_GLOBAL': '/dev/null',
      'GIT_CONFIG_NOSYSTEM': '1',
      'GIT_AUTHOR_NAME': 'Test',
      'GIT_AUTHOR_EMAIL': 'test@example.com',
      'GIT_COMMITTER_NAME': 'Test',
      'GIT_COMMITTER_EMAIL': 'test@example.com',
      'GH_STATE': state.path,
    };
    File('${bin.path}/flutter').writeAsStringSync(r'''#!/usr/bin/env bash
if [ "$1" = build ]; then
  mkdir -p build/app/outputs/flutter-apk
  echo "apk $RANDOM" > build/app/outputs/flutter-apk/app-release.apk
fi
''');
    File('${bin.path}/gh').writeAsStringSync(r'''#!/usr/bin/env bash
set -e
[ "$1" = release ] || exit 2
cmd=$2; tag=$3; shift 3
d="$GH_STATE/$tag"
case $cmd in
  view)
    [ -d "$d" ] || exit 1
    if [ "${1:-}" = --json ]; then [ -f "$d/draft" ] && echo true || echo false; fi ;;
  create)
    if [ -f "$GH_STATE/fail-before" ]; then rm "$GH_STATE/fail-before"; exit 1; fi
    mkdir "$d"
    while [ $# -gt 0 ]; do
      case $1 in
        --draft) touch "$d/draft" ;;
        --notes) printf '%s' "$2" > "$d/notes"; shift ;;
        --title|--target|--verify-tag) [ "$1" = --verify-tag ] || shift ;;
        -*) ;;
        *) [ -f "$GH_STATE/fail-upload" ] || cp "$1" "$d/" ;;
      esac
      shift
    done
    if [ -f "$GH_STATE/fail-upload" ]; then rm "$GH_STATE/fail-upload"; exit 1; fi ;;
  edit)
    [ "$1" = --draft=false ] && rm -f "$d/draft" ;;
  delete)
    rm -rf "$d" ;;
  *) exit 2 ;;
esac
''');

    await Process.run('chmod', ['+x', '${bin.path}/flutter', '${bin.path}/gh']);
    Directory('${repo.path}/tool').createSync();
    File('tool/release.sh').copySync('${repo.path}/tool/release.sh');
    File('${repo.path}/pubspec.yaml').writeAsStringSync('version: 1.2.3+4\n');
    File('${repo.path}/.gitignore')
        .writeAsStringSync('build/\nandroid/key.properties\n');
    Directory('${repo.path}/android').createSync();
    File('${repo.path}/android/key.properties').writeAsStringSync('x\n');
    final s = Sandbox._(root, repo, state, env);
    await s.git(['init', '-q', '-b', 'main']);
    await s.git(['add', '.']);
    await s.git(['commit', '-qm', 'init']);
    await Process.run('git', [
      'init',
      '-q',
      '--bare',
      '${root.path}/origin.git',
    ], environment: env);
    await s.git(['remote', 'add', 'origin', '${root.path}/origin.git']);
    return s;
  }

  Future<ProcessResult> git(List<String> args) =>
      Process.run('git', args, workingDirectory: repo.path, environment: env);

  Future<ProcessResult> release() => Process.run(
    'bash',
    ['tool/release.sh', 'Notes here'],
    workingDirectory: repo.path,
    environment: env,
  );

  void failNextCreate(String how) =>
      File('${state.path}/fail-$how').createSync();

  Directory get published => Directory('${state.path}/v1.2.3');
  bool get isDraft => File('${published.path}/draft').existsSync();

  Future<String> remoteTag() async =>
      ((await Process.run(
                'git',
                ['ls-remote', '--tags', 'origin', 'v1.2.3^{}'],
                workingDirectory: repo.path,
                environment: env,
              )).stdout
              as String)
          .split('\t')
          .first;

  Future<String> head() async =>
      ((await git(['rev-parse', 'HEAD'])).stdout as String).trim();
}

void main() {
  late Sandbox s;
  setUp(() async => s = await Sandbox.create());
  tearDown(() => s.root.deleteSync(recursive: true));

  void expectPublishedWithApk() {
    expect(s.isDraft, isFalse);
    final apk = File('${s.published.path}/sippyphus-v1.2.3.apk');
    expect(apk.existsSync(), isTrue, reason: 'APK attached');
    final notes = File('${s.published.path}/notes').readAsStringSync();
    expect(notes, contains('Notes here'));
    expect(RegExp(r'sha256: [0-9a-f]{64}').hasMatch(notes), isTrue);
  }

  test('publishes a release with the APK and checksum, tag on HEAD', () async {
    final r = await s.release();
    expect(r.exitCode, 0, reason: '${r.stdout}\n${r.stderr}');
    expectPublishedWithApk();
    expect(await s.remoteTag(), await s.head());
  });

  test(
    'can be re-run after release creation fails once the tag is pushed',
    () async {
      s.failNextCreate('before');
      expect((await s.release()).exitCode, isNot(0));
      final r = await s.release();
      expect(r.exitCode, 0, reason: '${r.stdout}\n${r.stderr}');
      expectPublishedWithApk();
    },
  );

  test(
    'a failed upload never leaves a published release without the APK',
    () async {
      s.failNextCreate('upload');
      expect((await s.release()).exitCode, isNot(0));
      if (s.published.existsSync()) expect(s.isDraft, isTrue);
      final r = await s.release();
      expect(r.exitCode, 0, reason: '${r.stdout}\n${r.stderr}');
      expectPublishedWithApk();
    },
  );

  test('refuses to re-release a published version', () async {
    expect((await s.release()).exitCode, 0);
    final r = await s.release();
    expect(r.exitCode, isNot(0));
    expect(r.stderr, contains('already released'));
  });

  test('refuses when the version tag points at another commit', () async {
    await s.git(['tag', '-a', 'v1.2.3', '-m', 'old']);
    File('${s.repo.path}/x').writeAsStringSync('x');
    await s.git(['add', 'x']);
    await s.git(['commit', '-qm', 'more']);
    final r = await s.release();
    expect(r.exitCode, isNot(0));
    expect(s.published.existsSync(), isFalse);
  });
}
