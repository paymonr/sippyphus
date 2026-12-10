import 'package:material_ui/material_ui.dart';

String formatTime(BuildContext context, DateTime t) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(t),
      alwaysUse24HourFormat: MediaQuery.of(context).alwaysUse24HourFormat,
    );
