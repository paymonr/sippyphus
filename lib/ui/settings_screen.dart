import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../backup/backup_codec.dart';
import '../backup/backup_files.dart';
import '../domain/models.dart';
import '../domain/units.dart';
import '../state/app_state.dart';
import '../update/update_controller.dart';
import 'format.dart';
import 'widgets/amount_dialog.dart';
import 'widgets/sound_picker.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen(
      {super.key, required this.state, required this.files, required this.updates});

  final AppState state;
  final BackupFiles files;
  final UpdateController updates;

  Future<void> _checkUpdates(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await updates.checkNow();
    switch (result) {
      case ManualCheckResult.upToDate:
        messenger.showSnackBar(
            SnackBar(content: Text("You're up to date (${updates.current})")));
      case ManualCheckResult.failed:
        messenger.showSnackBar(const SnackBar(
            content: Text("Couldn't check for updates. Try again later.")));
      case ManualCheckResult.available:
        break; // The app shows the update dialog.
    }
  }

  AppSettings get _s => state.settings;

  Future<void> _editGoal(BuildContext context) async {
    final unit = _s.unit;
    final r = await showAmountDialog(context,
        unit: unit,
        title: 'Daily goal',
        initialMl: state.currentGoalMl,
        minMl: AppState.minGoalMl,
        maxMl: AppState.maxGoalMl,
        rangeMessage:
            'Enter a goal between ${formatVolume(AppState.minGoalMl, unit)} and ${formatVolume(AppState.maxGoalMl, unit)}');
    if (r != null) await state.setGoal(r.ml);
  }

  Future<void> _editQuick(BuildContext context, int? index) async {
    final r = await showAmountDialog(context,
        unit: _s.unit,
        title: index == null ? 'Add button' : 'Edit button',
        initialMl: index == null ? null : _s.quickAddMl[index]);
    if (r == null) return;
    final list = [..._s.quickAddMl];
    if (index == null) {
      list.add(r.ml);
    } else {
      list[index] = r.ml;
    }
    await state.updateSettings(_s.copyWith(quickAddMl: list));
  }

  Future<void> _removeQuick(int index) async {
    final list = [..._s.quickAddMl]..removeAt(index);
    await state.updateSettings(_s.copyWith(quickAddMl: list));
  }

  Future<void> _pickDrinkSound(BuildContext context) async {
    final choice = await showSoundPicker(context,
        title: 'Drink sound',
        noneLabel: 'Off',
        current: _s.drinkSound,
        onPlay: state.previewSound);
    if (choice == null) return;
    final sound = choice.sound;
    await state.updateSettings(sound == null
        ? _s.copyWith(clearDrinkSound: true)
        : _s.copyWith(drinkSound: sound));
    if (sound != null) await state.previewSound(sound);
  }

  Future<void> _pickReminderSound(BuildContext context) async {
    final choice = await showSoundPicker(context,
        title: 'Reminder sound',
        noneLabel: 'Phone default',
        current: _s.reminderSound,
        onPlay: state.previewSound);
    if (choice == null) return;
    final sound = choice.sound;
    await state.updateSettings(sound == null
        ? _s.copyWith(clearReminderSound: true)
        : _s.copyWith(reminderSound: sound));
    if (sound != null) await state.previewSound(sound);
  }

  Future<void> _toggleReminders(BuildContext context, bool on) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await state.setRemindersEnabled(on);
    if (!ok) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Notifications are blocked — allow them in Android settings')));
    }
  }

  Future<void> _pickTime(BuildContext context, bool start) async {
    final r = _s.reminders;
    final m = start ? r.startMinutes : r.endMinutes;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
    if (t == null) return;
    final v = t.hour * 60 + t.minute;
    await state.updateSettings(_s.copyWith(
        reminders: start ? r.copyWith(startMinutes: v) : r.copyWith(endMinutes: v)));
  }

  Future<void> _export(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await files.save(
        encodeBackup(state.exportData()), backupFileName(state.now()));
    if (saved) messenger.showSnackBar(const SnackBar(content: Text('Backup saved')));
  }

  Future<void> _import(BuildContext context) async {
    final BackupData data;
    try {
      final bytes = await files.pick();
      if (bytes == null || !context.mounted) return;
      data = decodeBackup(bytes);
    } on BackupFormatException catch (e) {
      if (context.mounted) await _message(context, "Can't restore", e.userMessage);
      return;
    } catch (_) {
      if (context.mounted) {
        await _message(context, "Can't restore",
            "Couldn't open that file. Try again, or pick another file.");
      }
      return;
    }
    if (!context.mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Restore backup'),
        content: const Text(
            'Replace all data with this backup? Your current data will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Replace')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final result = await state.restore(data);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(result.remindersTurnedOff
                ? 'Backup restored. Reminders are off until you allow notifications.'
                : 'Backup restored')));
      }
    } on RestoreException catch (e) {
      if (context.mounted) {
        await _message(
            context,
            "Can't restore",
            e.dataReplaced
                ? "The backup was restored, but Sippyphus couldn't load it. Close and reopen the app."
                : "Something went wrong restoring the backup. Your data hasn't changed.");
      }
    }
  }

  Future<void> _message(BuildContext context, String title, String body) =>
      showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final r = s.reminders;
    final unit = s.unit;
    String time(int m) =>
        formatTime(context, DateTime(2000, 1, 1, m ~/ 60, m % 60));
    Widget header(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
          child: Text(t,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(color: Theme.of(context).colorScheme.primary)),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          header('Goal'),
          ListTile(
            leading: const Icon(Icons.flag_outlined),
            title: const Text('Daily goal'),
            subtitle: Text(formatVolume(state.currentGoalMl, unit)),
            onTap: () => _editGoal(context),
          ),
          ListTile(
            leading: const Icon(Icons.straighten),
            title: const Text('Units'),
            trailing: SegmentedButton<VolumeUnit>(
              segments: const [
                ButtonSegment(value: VolumeUnit.ml, label: Text('ml')),
                ButtonSegment(value: VolumeUnit.flOz, label: Text('fl oz')),
              ],
              selected: {unit},
              onSelectionChanged: (v) =>
                  state.updateSettings(s.copyWith(unit: v.first)),
            ),
          ),
          header('Quick-add buttons'),
          for (var i = 0; i < s.quickAddMl.length; i++)
            ListTile(
              key: ValueKey('quick-$i'),
              leading: const Icon(Icons.local_drink_outlined),
              title: Text(formatVolume(s.quickAddMl[i], unit)),
              onTap: () => _editQuick(context, i),
              trailing: s.quickAddMl.length > AppSettings.minQuickAdd
                  ? IconButton(
                      tooltip: 'Remove button',
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () => _removeQuick(i))
                  : null,
            ),
          if (s.quickAddMl.length < AppSettings.maxQuickAdd)
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('Add button'),
              onTap: () => _editQuick(context, null),
            ),
          header('Reminders'),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Remind me to drink'),
            value: r.enabled,
            onChanged: (v) => _toggleReminders(context, v),
          ),
          if (r.enabled) ...[
            ListTile(
              leading: const Icon(Icons.repeat),
              title: const Text('Every'),
              trailing: DropdownButton<int>(
                value: r.intervalHours,
                items: [
                  for (var h = AppSettings.minIntervalHours;
                      h <= AppSettings.maxIntervalHours;
                      h++)
                    DropdownMenuItem(value: h, child: Text(h == 1 ? '1 hour' : '$h hours')),
                ],
                onChanged: (h) => state.updateSettings(
                    s.copyWith(reminders: r.copyWith(intervalHours: h))),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.wb_sunny_outlined),
              title: const Text('From'),
              trailing: Text(time(r.startMinutes)),
              onTap: () => _pickTime(context, true),
            ),
            ListTile(
              leading: const Icon(Icons.bedtime_outlined),
              title: const Text('Until'),
              trailing: Text(time(r.endMinutes)),
              onTap: () => _pickTime(context, false),
            ),
          ],
          header('Sounds'),
          ListTile(
            leading: const Icon(Icons.local_drink_outlined),
            title: const Text('Drink sound'),
            subtitle: Text(s.drinkSound?.displayName ?? 'Off'),
            onTap: () => _pickDrinkSound(context),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('Reminder sound'),
            subtitle: Text(s.reminderSound?.displayName ?? 'Phone default'),
            onTap: () => _pickReminderSound(context),
          ),
          header('Backup'),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('Export backup'),
            subtitle: const Text('Save a file anywhere, e.g. Google Drive'),
            onTap: () => _export(context),
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('Import backup'),
            subtitle: const Text('Replaces all current data'),
            onTap: () => _import(context),
          ),
          header('Updates'),
          SwitchListTile(
            secondary: const Icon(Icons.system_update_outlined),
            title: const Text('Check for updates automatically'),
            subtitle: const Text('Once a day, from GitHub'),
            value: s.autoUpdateCheck,
            onChanged: (v) => state.updateSettings(s.copyWith(autoUpdateCheck: v)),
          ),
          ListTile(
            leading: const Icon(Icons.refresh),
            title: const Text('Check for updates'),
            onTap: () => _checkUpdates(context),
          ),
          header('About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text('Version ${updates.current}'),
            subtitle: const SelectableText(
                'Free software under the GNU GPL v3.0 or later.\n$sourceUrl'),
          ),
        ],
      ),
    );
  }
}
