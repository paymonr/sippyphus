import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import '../theme/sip_theme.dart';

/// A screen in the look's style: its background, the string lights at the
/// top, then [children] in a padded scrolling column.
class ThemedPage extends StatelessWidget {
  const ThemedPage({super.key, required this.lights, required this.children, this.floatingActionButton, this.after});
  final Widget lights;
  final List<Widget> children;
  final Widget? floatingActionButton;

  /// A sliver after [children], for long lists built only as they scroll into view.
  final Widget? after;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final bottom = floatingActionButton == null ? 24.0 : 96.0;
    return Scaffold(
      backgroundColor: t.background.colors.first,
      floatingActionButton: floatingActionButton,
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: t.look == Look.pool ? null : t.background),
        child: CustomPaint(
          painter: t.look == Look.pool ? PoolTilesPainter(t.isDark) : null,
          child: SafeArea(
            bottom: false,
            child: Column(children: [
              lights,
              Expanded(
                child: CustomScrollView(slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(20, 14, 20, after == null ? bottom : 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        for (var i = 0; i < children.length; i++) ...[
                          if (i > 0) const SizedBox(height: 14),
                          children[i],
                        ],
                      ]),
                    ),
                  ),
                  if (after != null)
                    SliverPadding(padding: EdgeInsets.fromLTRB(20, 14, 20, bottom), sliver: after),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Pool's tiled floor behind its screens.
class PoolTilesPainter extends CustomPainter {
  PoolTilesPainter(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()..color = dark ? const Color(0xFF14343E) : const Color(0xFFC2E1EC);
    for (var y = 0.0; y < size.height; y += 30) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), line);
    }
    for (var x = 0.0; x < size.width; x += 30) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 1, size.height), line);
    }
  }

  @override
  bool shouldRepaint(PoolTilesPainter old) => old.dark != dark;
}

/// A card in the look's style; Pool's are chunky with a hard shadow.
class SipCard extends StatelessWidget {
  const SipCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsetsGeometry padding;

  /// The card's look, also for slivers drawn as a card. Ocean's are sea glass.
  static Decoration decoration(SipTheme t) {
    if (t.look == Look.ocean) {
      return SeaGlassDecoration(
        fill: t.card.withValues(alpha: t.isDark ? .82 : .86),
        edge: Color.fromRGBO(255, 255, 255, t.isDark ? .14 : .7),
        radius: t.cardRadius,
        shadow: BoxShadow(
            offset: const Offset(0, 14),
            blurRadius: 30,
            spreadRadius: -16,
            color: t.isDark ? const Color.fromRGBO(0, 0, 0, .5) : const Color.fromRGBO(18, 50, 74, .5)),
      );
    }
    final pool = t.look == Look.pool;
    return BoxDecoration(
      color: t.card,
      borderRadius: BorderRadius.circular(pool ? 22 : t.cardRadius + 2),
      border: Border.all(color: t.cardBorder, width: t.borderWidth),
      boxShadow: pool ? [BoxShadow(offset: const Offset(0, 4), color: t.cardBorder)] : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: decoration(SipTheme.of(context)),
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

/// Ocean's sea-glass panel: a translucent fill, a pale 1 px edge and a soft
/// shadow. Unlike a [BoxDecoration]'s, the shadow is drawn only outside the
/// panel (as CSS does), so it never shows through the glass.
@immutable
class SeaGlassDecoration extends Decoration {
  const SeaGlassDecoration({required this.fill, required this.edge, required this.radius, required this.shadow});
  final Color fill, edge;
  final double radius;
  final BoxShadow shadow;

  @override
  EdgeInsetsGeometry get padding => const EdgeInsets.all(1);

  @override
  Path getClipPath(Rect rect, TextDirection textDirection) =>
      Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _SeaGlassPainter(this);

  @override
  bool operator ==(Object other) =>
      other is SeaGlassDecoration && other.fill == fill && other.edge == edge && other.radius == radius && other.shadow == shadow;

  @override
  int get hashCode => Object.hash(fill, edge, radius, shadow);
}

class _SeaGlassPainter extends BoxPainter {
  _SeaGlassPainter(this.d);
  final SeaGlassDecoration d;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final rect = offset & configuration.size!;
    final panel = RRect.fromRectAndRadius(rect, Radius.circular(d.radius));
    final s = d.shadow;
    final reach = s.blurRadius + s.spreadRadius.abs() + s.offset.distance;
    canvas.save();
    canvas.clipPath(Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(reach + 8))
      ..addRRect(panel));
    canvas.drawRRect(panel.shift(s.offset).inflate(s.spreadRadius), s.toPaint());
    canvas.restore();
    canvas.drawRRect(panel, Paint()..color = d.fill);
    canvas.drawRRect(
        panel.deflate(.5),
        Paint()
          ..color = d.edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
  }
}

/// A pushed screen's heading: a back button, the title and an optional line under it.
class BackHeader extends StatelessWidget {
  const BackHeader({super.key, required this.title, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    return Row(children: [
      IconButton(
        tooltip: 'Back',
        icon: const Icon(Icons.arrow_back_rounded),
        color: t.text,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      const SizedBox(width: 4),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(header: true, child: Text(title, style: t.display(26))),
          if (subtitle != null) Text(subtitle!, style: t.body(13, color: t.muted)),
        ]),
      ),
    ]);
  }
}

/// A small uppercase heading over a section.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    return Semantics(
      header: true,
      child: Text(text.toUpperCase(),
          style: t.body(12, weight: FontWeight.w700, color: t.muted).copyWith(letterSpacing: 1)),
    );
  }
}

/// A pill with an optional icon, in the look's chip colours.
class SipChip extends StatelessWidget {
  const SipChip({super.key, required this.text, this.icon, this.background, this.foreground});
  final String text;
  final IconData? icon;
  final Color? background, foreground;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final fg = foreground ?? t.onChip;
    final pool = t.look == Look.pool;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: background ?? t.chip,
        borderRadius: BorderRadius.circular(999),
        border: pool ? Border.all(color: t.text, width: 1.5) : Border.all(color: fg.withValues(alpha: .24)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 6)],
        Flexible(child: Text(text, style: t.body(12, weight: FontWeight.w600, color: fg))),
      ]),
    );
  }
}

/// A two-or-more-way switch shaped like a pill, e.g. 7 days / 30 days.
class RangeSwitch<T> extends StatelessWidget {
  const RangeSwitch({super.key, required this.options, required this.label, required this.selected, required this.onChanged});
  final List<T> options;
  final String Function(T) label;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final pool = t.look == Look.pool;
    // Shrinks as a whole when the phone's text is too large for the row.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: t.cardBorder, width: t.borderWidth),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final o in options)
          Semantics(
            selected: o == selected,
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => onChanged(o),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 15),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: o == selected ? (pool ? t.highlight : t.text) : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(label(o),
                    style: t.body(13,
                        weight: FontWeight.w700,
                        color: o == selected ? (pool ? t.onPrimary : t.background.colors.first) : t.muted)),
              ),
            ),
          ),
      ]),
      ),
    );
  }
}

/// A thin rounded progress bar.
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.fraction, required this.colour, this.height = 6});
  final double fraction;
  final Color colour;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: height,
        width: double.infinity,
        color: t.chip,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(widthFactor: fraction.clamp(0.0, 1.0), heightFactor: 1, child: ColoredBox(color: colour)),
      ),
    );
  }
}
