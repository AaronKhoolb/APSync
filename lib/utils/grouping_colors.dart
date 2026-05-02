import 'package:flutter/material.dart';

/// 12-color creamy macaron palette. Hues are spread ~30° apart around the
/// colour wheel so every swatch is visually distinct (no two pinks, no two
/// blues, etc.). Each module gets 4 paired colours:
///   bg     — top-left of card gradient (very light, almost-white)
///   bgDeep — bottom-right of card gradient (slightly more saturated)
///   accent — strip / interactive elements (mid-tone, readable)
///   fg     — text on card (deep enough for AA contrast on bg)
const _bgColors = [
  Color(0xFFFFE4EC), // 樱花 Sakura      350°
  Color(0xFFFFDED2), // 珊瑚 Coral        15°
  Color(0xFFFFE6C8), // 杏 Apricot       35°
  Color(0xFFFFF4D2), // 奶油黄 Butter    50°
  Color(0xFFECF2C8), // 开心果 Pistachio 75°
  Color(0xFFDDF2D8), // 薄荷 Mint       110°
  Color(0xFFD8F0E8), // 海沫 Seafoam    165°
  Color(0xFFDCEDFC), // 天空蓝 Sky      210°
  Color(0xFFDEE0FC), // 长春花 Periwinkle 235°
  Color(0xFFECDCFC), // 薰衣草 Lavender  270°
  Color(0xFFF2D8EE), // 紫梅 Plum       310°
  Color(0xFFFCD8E2), // 莓果 Berry      340°
];

const _bgColorsDeep = [
  Color(0xFFFFCBD9), // Sakura deep
  Color(0xFFFFC2AE), // Coral deep
  Color(0xFFFFD2A0), // Apricot deep
  Color(0xFFFFE9A8), // Butter deep
  Color(0xFFDBE898), // Pistachio deep
  Color(0xFFBDE5B8), // Mint deep
  Color(0xFFB0E2D4), // Seafoam deep
  Color(0xFFB6D8F8), // Sky deep
  Color(0xFFBDC0F0), // Periwinkle deep
  Color(0xFFD4B6F2), // Lavender deep
  Color(0xFFE2B4DC), // Plum deep
  Color(0xFFF8B0C4), // Berry deep
];

const _accentColors = [
  Color(0xFFE88AA5), // Sakura
  Color(0xFFEE8B6E), // Coral
  Color(0xFFEE9F45), // Apricot
  Color(0xFFE0BD3A), // Butter
  Color(0xFFA8C04F), // Pistachio
  Color(0xFF66BC72), // Mint
  Color(0xFF54B8A0), // Seafoam
  Color(0xFF5C9FE0), // Sky
  Color(0xFF6878DC), // Periwinkle
  Color(0xFF9D6FE0), // Lavender
  Color(0xFFC470B4), // Plum
  Color(0xFFDE5070), // Berry
];

const _fgColors = [
  Color(0xFF9B4860), // Sakura
  Color(0xFFA04A28), // Coral
  Color(0xFF9C601C), // Apricot
  Color(0xFF907418), // Butter
  Color(0xFF647C20), // Pistachio
  Color(0xFF2E783C), // Mint
  Color(0xFF1F7060), // Seafoam
  Color(0xFF1E5A98), // Sky
  Color(0xFF2E3E94), // Periwinkle
  Color(0xFF502E94), // Lavender
  Color(0xFF7A2870), // Plum
  Color(0xFF88284C), // Berry
];

/// Total swatches in the palette. Exposed for the picker UI.
const paletteSize = 12;

/// Bg color for swatch index `i` — used by the color picker UI.
Color paletteBg(int i) => _bgColors[i % paletteSize];

/// Accent color for swatch index `i` — used by the color picker UI.
Color paletteAccent(int i) => _accentColors[i % paletteSize];

/// Deterministic default index based on the module base name's hash.
/// Stable across cold starts (unlike the previous in-memory counter).
int _defaultIndex(String moduleBase) =>
    moduleBase.hashCode.abs() % paletteSize;

/// Resolve which palette index a module currently uses, taking user
/// overrides into account.
int colorIndexFor(String modId, [Map<String, int> overrides = const {}]) {
  final base = moduleBaseName(modId);
  final override = overrides[base];
  if (override != null) return override % paletteSize;
  return _defaultIndex(base);
}

/// Extract the module base name from modId.
///
/// e.g. "AAPP002-4-2-IAI-T-13" → "AAPP002-4-2-IAI"
///      "AICT012-4-2-NWT-LAB-12" → "AICT012-4-2-NWT"
String moduleBaseName(String modId) {
  final parts = modId.split('-');
  for (var i = 0; i < parts.length; i++) {
    final token = parts[i].trim().toUpperCase();
    if (token == 'L' ||
        token == 'T' ||
        token == 'P' ||
        token == 'LAB' ||
        token == 'LEC' ||
        token == 'L T' ||
        token == 'L LAB') {
      if (i > 0) return parts.sublist(0, i).join('-');
    }
  }
  return modId;
}

/// Extract the class type from modId.
String classType(String modId) {
  final parts = modId.split('-');
  for (final p in parts.reversed) {
    final token = p.trim().toUpperCase();
    switch (token) {
      case 'L':
      case 'LEC':
        return 'Lecture';
      case 'T':
        return 'Tutorial';
      case 'LAB':
        return 'Lab';
      case 'P':
        return 'Practical';
      case 'L T':
        return 'Lecture + Tutorial';
      case 'L LAB':
        return 'Lecture + Lab';
    }
  }
  return '';
}

Color moduleCardBg(String modId, [Map<String, int> overrides = const {}]) =>
    _bgColors[colorIndexFor(modId, overrides)];

Color moduleCardBgDeep(String modId,
        [Map<String, int> overrides = const {}]) =>
    _bgColorsDeep[colorIndexFor(modId, overrides)];

Color moduleCardFg(String modId, [Map<String, int> overrides = const {}]) =>
    _fgColors[colorIndexFor(modId, overrides)];

Color moduleAccentColor(String modId,
        [Map<String, int> overrides = const {}]) =>
    _accentColors[colorIndexFor(modId, overrides)];

/// Soft diagonal gradient for class cards: light top-left → slightly deeper
/// bottom-right, giving the cream/macaron feel without looking flat.
LinearGradient moduleCardGradient(String modId,
        [Map<String, int> overrides = const {}]) =>
    LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        moduleCardBg(modId, overrides),
        moduleCardBgDeep(modId, overrides),
      ],
    );
