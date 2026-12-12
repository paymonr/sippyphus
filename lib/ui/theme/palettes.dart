import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import 'sip_theme.dart';

LinearGradient _bg(List<int> stops) =>
    LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [
      for (final c in stops.length == 1 ? [stops.first, stops.first] : stops) Color(c),
    ]);

LinearGradient _sky(List<int> colours) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [for (final c in colours) Color(c)],
    stops: const [0, .28, .5, .66, 1]);

/// The ten palettes, taken from the mockups: `Gem<Look>` for each look's own mode,
/// `GemLightDeep` and `GemDark<Look>` for the other. Ocean's light mode is
/// `OceanToday`; its dark mode is a night by the sea made to match.
SipTheme palette(Look look, Brightness b) {
  final dark = b == Brightness.dark;
  switch (look) {
    case Look.deep:
      return dark
          ? SipTheme(
              look: look, brightness: b, displayFont: 'SpaceGrotesk', cardRadius: 18,
              background: _bg([0xFF091D33, 0xFF061322, 0xFF040D18]),
              card: const Color(0xFF10263D), cardBorder: const Color(0xFF1E4A60),
              text: const Color(0xFFEAF4FB), muted: const Color(0xFF9BB8D0), accent: const Color(0xFF74E5F7),
              primary: const Color(0xFF5ED6EC), onPrimary: const Color(0xFF041B26),
              chip: const Color(0xFF12344A), onChip: const Color(0xFF74E5F7),
              waterStops: const [Color(0xFF29AEE0), Color(0xFF1879BA), Color(0xFF0D4B80)], foam: const Color(0xFF63D9F2),
              chartMet: const Color(0xFF5ED6EC), chartShort: const Color(0xFF2690D4), goalLine: const Color(0x99EAF4FB),
              streakBg: const Color(0xFF2A2412), streakFg: const Color(0xFFF2B84B), highlight: const Color(0xFF5ED6EC),
              navBg: const Color(0xFF071423), navActive: const Color(0xFF5ED6EC), navInactive: const Color(0xFF9BB8D0))
          : SipTheme(
              look: look, brightness: b, displayFont: 'SpaceGrotesk', cardRadius: 18,
              background: _bg([0xFFEAF3F9, 0xFFF2F8FC, 0xFFE8F2F8]),
              card: const Color(0xFFF7FBFF), cardBorder: const Color(0xFFB8DCE6),
              text: const Color(0xFF0B2236), muted: const Color(0xFF4A6478), accent: const Color(0xFF0A7593),
              primary: const Color(0xFF0A7593), onPrimary: const Color(0xFFFFFFFF),
              chip: const Color(0xFFDDEEF3), onChip: const Color(0xFF0A6580),
              waterStops: const [Color(0xFF4BC7FA), Color(0xFF4CA4E8), Color(0xFF4C85BF)], foam: const Color(0xFF6DE3FC),
              chartMet: const Color(0xFF0A7593), chartShort: const Color(0xFF4CA4E8), goalLine: const Color(0x990B2236),
              streakBg: const Color(0xFFFFF3DC), streakFg: const Color(0xFF8A5A0B), highlight: const Color(0xFF0A7593),
              navBg: const Color(0xFFE1EFFF), navActive: const Color(0xFF0A7593), navInactive: const Color(0xFF4A6478));
    case Look.hill:
      return dark
          ? SipTheme(
              look: look, brightness: b, displayFont: 'Fraunces', cardRadius: 16,
              background: _bg([0xFF1C1713]),
              card: const Color(0xFF2A231D), cardBorder: const Color(0xFF43331C),
              text: const Color(0xFFF4EBDD), muted: const Color(0xFFC9B9A6), accent: const Color(0xFFF08A5D),
              primary: const Color(0xFFF08A5D), onPrimary: const Color(0xFF2E2620),
              chip: const Color(0xFF3A2418), onChip: const Color(0xFFF4A27E),
              waterStops: const [Color(0xFF02427C), Color(0xFF013363)], foam: const Color(0xFF3A6DA0),
              chartMet: const Color(0xFF3C7FC6), chartShort: const Color(0xFF6E8CA8), goalLine: const Color(0x99F4EBDD),
              streakBg: const Color(0xFF1E1005), streakFg: const Color(0xFFF4A27E), highlight: const Color(0xFFF08A5D),
              navBg: const Color(0xFF2A231D), navActive: const Color(0xFFF08A5D), navInactive: const Color(0xFFC9B9A6))
          : SipTheme(
              look: look, brightness: b, displayFont: 'Fraunces', cardRadius: 16,
              background: _bg([0xFFF4EBDD]),
              card: const Color(0xFFFCF7EF), cardBorder: const Color(0xFFDFCEB6),
              text: const Color(0xFF1F1914), muted: const Color(0xFF5C4E42), accent: const Color(0xFFA3401E),
              primary: const Color(0xFFA3401E), onPrimary: const Color(0xFFFFFFFF),
              chip: const Color(0xFFF8E5D7), onChip: const Color(0xFF8A3316),
              waterStops: const [Color(0xFF2B6CB0), Color(0xFF215791)], foam: const Color(0xFF6FA4DA),
              chartMet: const Color(0xFF2B6CB0), chartShort: const Color(0xFFC8DEF2), goalLine: const Color(0x991F1914),
              streakBg: const Color(0xFFF8E5D7), streakFg: const Color(0xFF8A3316), highlight: const Color(0xFFA3401E),
              navBg: const Color(0xFFFCF7EF), navActive: const Color(0xFFA3401E), navInactive: const Color(0xFF5C4E42));
    case Look.clear:
      return dark
          ? SipTheme(
              look: look, brightness: b, displayFont: 'PlusJakartaSans', cardRadius: 22,
              background: _bg([0xFF0E191F, 0xFF161B1E, 0xFF151A1D]),
              card: const Color(0xFF132A3B), cardBorder: const Color(0xFF1D3D4E),
              text: const Color(0xFFE6F3FA), muted: const Color(0xFF9DB8C8), accent: const Color(0xFF5CCBEF),
              primary: const Color(0xFF5CCBEF), onPrimary: const Color(0xFF132A3B),
              chip: const Color(0xFF09181D), onChip: const Color(0xFF5CCBEF),
              waterStops: const [Color(0xFF5A9EAF), Color(0xFF027CA3), Color(0xFF015F8B)], foam: const Color(0xFF72A4B2),
              chartMet: const Color(0xFF2FA3CF), chartShort: const Color(0xFF2C4A5A), goalLine: const Color(0x99E6F3FA),
              streakBg: const Color(0xFF3A2E12), streakFg: const Color(0xFFF5C55A), highlight: const Color(0xFF5CCBEF),
              navBg: const Color(0xFF132A3B), navActive: const Color(0xFF5CCBEF), navInactive: const Color(0xFF9DB8C8))
          : SipTheme(
              look: look, brightness: b, displayFont: 'PlusJakartaSans', cardRadius: 22,
              background: _bg([0xFFE7F5FC, 0xFFF4FAFD, 0xFFF1F8FB]),
              card: const Color(0xFFFFFFFF), cardBorder: const Color(0xFFD6E9F0),
              text: const Color(0xFF0A2233), muted: const Color(0xFF3F5B6D), accent: const Color(0xFF066A8E),
              primary: const Color(0xFF066A8E), onPrimary: const Color(0xFFFFFFFF),
              chip: const Color(0xFFE1F2F8), onChip: const Color(0xFF066A8E),
              waterStops: const [Color(0xFF9EE3F5), Color(0xFF4BB7E4), Color(0xFF2492CD)], foam: const Color(0xFFB8ECFA),
              chartMet: const Color(0xFF097EA8), chartShort: const Color(0xFFBEE6F4), goalLine: const Color(0x990A2233),
              streakBg: const Color(0xFFFFF4DC), streakFg: const Color(0xFF7A4D00), highlight: const Color(0xFF066A8E),
              navBg: const Color(0xFFFFFFFF), navActive: const Color(0xFF066A8E), navInactive: const Color(0xFF3F5B6D));
    case Look.pool:
      return dark
          ? SipTheme(
              look: look, brightness: b, displayFont: 'BricolageGrotesque', cardRadius: 16, borderWidth: 2,
              background: _bg([0xFF06181D]),
              card: const Color(0xFF142A4A), cardBorder: const Color(0xFFEAF1FF),
              text: const Color(0xFFEAF1FF), muted: const Color(0xFFA9BDD6), accent: const Color(0xFFADC7FE),
              primary: const Color(0xFFFFD23F), onPrimary: const Color(0xFF0B1B33),
              chip: const Color(0xFFE9F1FE), onChip: const Color(0xFF0B1B33),
              waterStops: const [Color(0xFF0025A8), Color(0xFF001B89), Color(0xFF000070)], foam: const Color(0xFF4A73BA),
              chartMet: const Color(0xFF2E5BE0), chartShort: const Color(0xFF4A6CB8), goalLine: const Color(0xCCEAF1FF),
              streakBg: const Color(0xFFFFD23F), streakFg: const Color(0xFF0B1B33), highlight: const Color(0xFFFFD23F),
              navBg: const Color(0xFF0B1B33), navActive: const Color(0xFFFFD23F), navInactive: const Color(0xFFC9D3E3))
          : SipTheme(
              look: look, brightness: b, displayFont: 'BricolageGrotesque', cardRadius: 16, borderWidth: 2,
              background: _bg([0xFFDDF1F7]),
              card: const Color(0xFFFFFFFF), cardBorder: const Color(0xFF0B1B33),
              text: const Color(0xFF0B1B33), muted: const Color(0xFF2D4A68), accent: const Color(0xFF1844BD),
              primary: const Color(0xFFFFD23F), onPrimary: const Color(0xFF0B1B33),
              chip: const Color(0xFFE9F1FF), onChip: const Color(0xFF0B1B33),
              waterStops: const [Color(0xFF1E54E0), Color(0xFF1040C2), Color(0xFF0A2E94)], foam: const Color(0xFF82AEFA),
              chartMet: const Color(0xFF1E54E0), chartShort: const Color(0xFF7398F2), goalLine: const Color(0xCC0B1B33),
              streakBg: const Color(0xFFFFD23F), streakFg: const Color(0xFF0B1B33), highlight: const Color(0xFFFFD23F),
              navBg: const Color(0xFF0B1B33), navActive: const Color(0xFFFFD23F), navInactive: const Color(0xFFC9D3E3));
    case Look.ocean:
      return dark
          ? SipTheme(
              look: look, brightness: b, displayFont: 'ZillaSlab', cardRadius: 18,
              background: _sky([0xFF0A1730, 0xFF10233F, 0xFF16304D, 0xFF1D3550, 0xFF24344A]),
              card: const Color(0xFF10243C), cardBorder: const Color(0x24FFFFFF),
              text: const Color(0xFFEAF2F5), muted: const Color(0xFFA9C3CF), accent: const Color(0xFF6FD3DC),
              primary: const Color(0xFFB4462F), onPrimary: const Color(0xFFFFFFFF),
              chip: const Color(0xFF183A52), onChip: const Color(0xFFCFEFF2),
              waterStops: const [Color(0xFF0B6475), Color(0xFF07415E), Color(0xFF031C36)], foam: const Color(0xFF2E8C99),
              chartMet: const Color(0xFFF3A08A), chartShort: const Color(0xFF2E8C99), goalLine: const Color(0x99EAF2F5),
              streakBg: const Color(0xFF3A1E18), streakFg: const Color(0xFFF4A58E), highlight: const Color(0xFFF3A08A),
              navBg: const Color(0xFF0B1A2E), navActive: const Color(0xFFF3A08A), navInactive: const Color(0xFF9DB4C4))
          : SipTheme(
              look: look, brightness: b, displayFont: 'ZillaSlab', cardRadius: 18,
              background: _sky([0xFFB5DFF0, 0xFFD8EEF4, 0xFFEDF5EE, 0xFFF7EFE0, 0xFFE5D7BC]),
              card: const Color(0xFFFFFBF4), cardBorder: const Color(0x2412324A),
              text: const Color(0xFF12324A), muted: const Color(0xFF2E5B6B), accent: const Color(0xFF0B6E7D),
              primary: const Color(0xFFB4462F), onPrimary: const Color(0xFFFFFFFF),
              chip: const Color(0xFFE3F0EF), onChip: const Color(0xFF12324A),
              waterStops: const [Color(0xFF0E8A9A), Color(0xFF095D7A), Color(0xFF062D4F)], foam: const Color(0xFF5FC9D1),
              chartMet: const Color(0xFFB4462F), chartShort: const Color(0xFF0E8A9A), goalLine: const Color(0x9912324A),
              streakBg: const Color(0xFFFBE4DA), streakFg: const Color(0xFF8E3422), highlight: const Color(0xFFB4462F),
              navBg: const Color(0xFFFFF9EF), navActive: const Color(0xFFB4462F), navInactive: const Color(0xFF3E5F72));
  }
}
