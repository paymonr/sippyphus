import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import '../theme/sip_theme.dart';

/// The bottom bar: Today, History, Stats, Settings, drawn in the look's style.
class SipNavBar extends StatelessWidget {
  const SipNavBar({super.key, required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  static const _items = [
    (Icons.water_drop_outlined, Icons.water_drop, 'Today'),
    (Icons.bar_chart_rounded, Icons.bar_chart_rounded, 'History'),
    (Icons.trending_up_rounded, Icons.trending_up_rounded, 'Stats'),
    (Icons.tune_rounded, Icons.tune_rounded, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final pool = t.look == Look.pool;
    return Container(
      decoration: BoxDecoration(
        color: t.navBg,
        border: pool ? null : Border(top: BorderSide(color: t.cardBorder)),
        borderRadius: pool ? const BorderRadius.vertical(top: Radius.circular(22)) : null,
      ),
      child: SafeArea(
        top: false,
        child: Row(children: [
          for (var i = 0; i < _items.length; i++) Expanded(child: _item(context, t, i, pool)),
        ]),
      ),
    );
  }

  Widget _item(BuildContext context, SipTheme t, int i, bool pool) {
    final (icon, activeIcon, label) = _items[i];
    final on = i == selected;
    final colour = on ? t.navActive : t.navInactive;
    final glyph = Icon(on ? activeIcon : icon, color: colour, size: 22);
    return Semantics(
      selected: on,
      button: true,
      child: InkWell(
        onTap: () => onSelected(i),
        // At least 70 tall; taller when the phone's text is large.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 70),
          child: Stack(alignment: Alignment.center, children: [
          if (pool && on)
            Positioned(
              top: 0,
              child: Container(
                  width: 32,
                  height: 3,
                  decoration: BoxDecoration(
                      color: t.navActive, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(3))))),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (!pool && on)
              Container(
                width: 52,
                height: 30,
                decoration: BoxDecoration(color: t.chip, borderRadius: BorderRadius.circular(999)),
                alignment: Alignment.center,
                child: glyph,
              )
            else
              SizedBox(height: 30, child: Center(child: glyph)),
            const SizedBox(height: 3),
            Text(label,
                textAlign: TextAlign.center,
                style: t.body(12, weight: on ? FontWeight.w700 : FontWeight.w500, color: colour)),
          ]),
          ),
        ]),
        ),
      ),
    );
  }
}
