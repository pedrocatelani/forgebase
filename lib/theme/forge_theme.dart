import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

enum HouseTheme {
  padrao('Padrão', 0, null, null),
  geistoid('Geistoid', 30, 'geistoid', 'geistoid'),
  redemption('Redemption', 40, 'redemption', 'redemption'),
  sanctum('Sanctum', 40, 'sanctum', 'sanctum'),
  skyborn('Skyborn', 40, 'skyborn', 'skyborn'),
  untamed('Untamed', 40, 'untamed', 'untamed'),
  saurian('Saurian', 40, 'saurian', 'saurian'),
  shadows('Shadows', 40, 'shadows', 'shadows');

  const HouseTheme(this.label, this.price, this._symbol, this._house);

  final String label;
  final int price;
  final String? _symbol;
  final String? _house;

  String get id => name;
  bool get isFree => price == 0;
  String? get symbolAsset =>
      _symbol == null ? null : 'assets/icons/themes/$_symbol.svg';
  String? get houseAsset => _house == null ? null : 'assets/houses/$_house.png';

  static HouseTheme fromId(Object? id) {
    for (final theme in HouseTheme.values) {
      if (theme.id == id) return theme;
    }
    return HouseTheme.padrao;
  }
}

Color _c(int rgb) => Color(0xFF000000 | rgb);

@immutable
class ForgeTheme extends ThemeExtension<ForgeTheme> {
  const ForgeTheme({
    required this.house,
    required this.top,
    required this.base,
    required this.surface,
    required this.sunken,
    required this.btn,
    required this.ink,
    required this.shadow,
    required this.hdr,
    required this.divider,
    required this.text,
    required this.title,
    required this.muted,
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.strong,
    required this.action,
    required this.navBg,
    required this.navIcon,
    required this.navActive,
    required this.ring,
    this.symColor,
    this.symOp = 0,
    this.symbol,
  });

  final HouseTheme house;
  final Color top;
  final Color base;
  final Color surface;
  final Color sunken;
  final Color btn;
  final Color ink;
  final Color shadow;
  final Color hdr;
  final Color divider;
  final Color text;
  final Color title;
  final Color muted;
  final Color primary;
  final Color onPrimary;
  final Color secondary;
  final Color strong;
  final Color action;
  final Color navBg;
  final Color navIcon;
  final Color navActive;
  final List<Color> ring;
  final Color? symColor;
  final double symOp;
  final String? symbol;

  Color get subtle => Color.lerp(muted, base, 0.16)!;

  @override
  ForgeTheme copyWith({
    HouseTheme? house,
    Color? top,
    Color? base,
    Color? surface,
    Color? sunken,
    Color? btn,
    Color? ink,
    Color? shadow,
    Color? hdr,
    Color? divider,
    Color? text,
    Color? title,
    Color? muted,
    Color? primary,
    Color? onPrimary,
    Color? secondary,
    Color? strong,
    Color? action,
    Color? navBg,
    Color? navIcon,
    Color? navActive,
    List<Color>? ring,
    Color? symColor,
    double? symOp,
    String? symbol,
  }) {
    return ForgeTheme(
      house: house ?? this.house,
      top: top ?? this.top,
      base: base ?? this.base,
      surface: surface ?? this.surface,
      sunken: sunken ?? this.sunken,
      btn: btn ?? this.btn,
      ink: ink ?? this.ink,
      shadow: shadow ?? this.shadow,
      hdr: hdr ?? this.hdr,
      divider: divider ?? this.divider,
      text: text ?? this.text,
      title: title ?? this.title,
      muted: muted ?? this.muted,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      secondary: secondary ?? this.secondary,
      strong: strong ?? this.strong,
      action: action ?? this.action,
      navBg: navBg ?? this.navBg,
      navIcon: navIcon ?? this.navIcon,
      navActive: navActive ?? this.navActive,
      ring: ring ?? this.ring,
      symColor: symColor ?? this.symColor,
      symOp: symOp ?? this.symOp,
      symbol: symbol ?? this.symbol,
    );
  }

  @override
  ForgeTheme lerp(ThemeExtension<ForgeTheme>? other, double t) {
    if (other is! ForgeTheme) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    final showOther = t >= 0.5;
    final fromColor = symColor ?? other.symColor;
    final toColor = other.symColor ?? symColor;
    final fromOp = symbol == null ? 0.0 : symOp;
    final toOp = other.symbol == null ? 0.0 : other.symOp;
    return ForgeTheme(
      house: showOther ? other.house : house,
      top: mix(top, other.top),
      base: mix(base, other.base),
      surface: mix(surface, other.surface),
      sunken: mix(sunken, other.sunken),
      btn: mix(btn, other.btn),
      ink: mix(ink, other.ink),
      shadow: mix(shadow, other.shadow),
      hdr: mix(hdr, other.hdr),
      divider: mix(divider, other.divider),
      text: mix(text, other.text),
      title: mix(title, other.title),
      muted: mix(muted, other.muted),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      secondary: mix(secondary, other.secondary),
      strong: mix(strong, other.strong),
      action: mix(action, other.action),
      navBg: mix(navBg, other.navBg),
      navIcon: mix(navIcon, other.navIcon),
      navActive: mix(navActive, other.navActive),
      ring: [
        for (var i = 0; i < ring.length && i < other.ring.length; i++)
          mix(ring[i], other.ring[i]),
      ],
      symColor:
          fromColor == null || toColor == null
              ? null
              : Color.lerp(fromColor, toColor, t),
      symOp: lerpDouble(fromOp, toOp, t)!,
      symbol: showOther ? other.symbol : symbol,
    );
  }
}

extension ForgeThemeContext on BuildContext {
  ForgeTheme get fb => Theme.of(this).extension<ForgeTheme>()!;
}

ForgeTheme _tokens(HouseTheme house) {
  Color a(int r, int g, int b, double o) => Color.fromRGBO(r, g, b, o);
  switch (house) {
    case HouseTheme.padrao:
      return ForgeTheme(
        house: house,
        top: _c(0x7323FF),
        base: _c(0x1C1B22),
        surface: _c(0x2A2930),
        sunken: _c(0x25232D),
        btn: _c(0x39364B),
        ink: _c(0x1B1020),
        shadow: _c(0x15121C),
        hdr: _c(0x3E3358),
        divider: _c(0x3E3A4E),
        text: _c(0xECEAF2),
        title: _c(0xF6EEDB),
        muted: _c(0xC4BFD6),
        primary: _c(0xB692F6),
        onPrimary: _c(0x1C1B22),
        secondary: _c(0xFFB800),
        strong: _c(0x8347E6),
        action: _c(0x8A109F),
        navBg: a(50, 49, 52, 0.95),
        navIcon: _c(0x9D6BF2),
        navActive: a(138, 80, 238, 0.25),
        ring: [_c(0xF7C548), _c(0xB692F6), _c(0x5A3BA8)],
      );
    case HouseTheme.geistoid:
      return ForgeTheme(
        house: house,
        top: _c(0x46278A),
        base: _c(0x14121B),
        surface: _c(0x221F2D),
        sunken: _c(0x1C1A26),
        btn: _c(0x332E47),
        ink: _c(0x0D0A14),
        shadow: _c(0x0A0810),
        hdr: _c(0x3B2D63),
        divider: _c(0x3A3452),
        text: _c(0xECE8F7),
        title: _c(0xF0E8FF),
        muted: _c(0xBEB5D9),
        primary: _c(0xC7AEFF),
        onPrimary: _c(0x14121B),
        secondary: _c(0xFF9F43),
        strong: _c(0x7448D8),
        action: _c(0x6D3FCF),
        navBg: a(36, 32, 50, 0.95),
        navIcon: _c(0xA88CF0),
        navActive: a(199, 174, 255, 0.22),
        ring: [_c(0xFF9F43), _c(0xC7AEFF), _c(0x46278A)],
        symColor: _c(0xC7AEFF),
        symOp: 0.11,
        symbol: house.symbolAsset,
      );
    case HouseTheme.redemption:
      return ForgeTheme(
        house: house,
        top: _c(0x9E1F2A),
        base: _c(0x1B1617),
        surface: _c(0x2B2223),
        sunken: _c(0x241D1E),
        btn: _c(0x3E3031),
        ink: _c(0x140B0C),
        shadow: _c(0x110A0B),
        hdr: _c(0x5A282D),
        divider: _c(0x4A393A),
        text: _c(0xF2E9E7),
        title: _c(0xFFF1E4),
        muted: _c(0xD9C5C3),
        primary: _c(0xF27467),
        onPrimary: _c(0x1B1617),
        secondary: _c(0xF4C95D),
        strong: _c(0xC23A3A),
        action: _c(0xB0303A),
        navBg: a(48, 38, 39, 0.95),
        navIcon: _c(0xE3877E),
        navActive: a(242, 116, 103, 0.22),
        ring: [_c(0xF4C95D), _c(0xF27467), _c(0x7A1820)],
        symColor: _c(0xFFF1E4),
        symOp: 0.08,
        symbol: house.symbolAsset,
      );
    case HouseTheme.sanctum:
      return ForgeTheme(
        house: house,
        top: _c(0x1D58C8),
        base: _c(0x131824),
        surface: _c(0x1E2536),
        sunken: _c(0x192030),
        btn: _c(0x2B3550),
        ink: _c(0x0A0F1A),
        shadow: _c(0x080C15),
        hdr: _c(0x2A3E6E),
        divider: _c(0x34405C),
        text: _c(0xE9EDF6),
        title: _c(0xFFF5D8),
        muted: _c(0xB8C5DE),
        primary: _c(0x86B4FF),
        onPrimary: _c(0x101828),
        secondary: _c(0xF5C542),
        strong: _c(0x3B6FD9),
        action: _c(0x2F5FC4),
        navBg: a(32, 40, 58, 0.95),
        navIcon: _c(0x6F9DEF),
        navActive: a(134, 180, 255, 0.22),
        ring: [_c(0xF5C542), _c(0x86B4FF), _c(0x1D4FA8)],
        symColor: _c(0xF5C542),
        symOp: 0.09,
        symbol: house.symbolAsset,
      );
    case HouseTheme.skyborn:
      return ForgeTheme(
        house: house,
        top: _c(0x2A6EA6),
        base: _c(0x111921),
        surface: _c(0x1D2934),
        sunken: _c(0x18232D),
        btn: _c(0x293948),
        ink: _c(0x091017),
        shadow: _c(0x070E14),
        hdr: _c(0x2D4E6A),
        divider: _c(0x324657),
        text: _c(0xE8EEF2),
        title: _c(0xF5EBD6),
        muted: _c(0xBCCEDA),
        primary: _c(0x6ACDE8),
        onPrimary: _c(0x0E1A22),
        secondary: _c(0xF2913D),
        strong: _c(0x2B86B5),
        action: _c(0x21739E),
        navBg: a(30, 43, 54, 0.95),
        navIcon: _c(0x5DB6D4),
        navActive: a(106, 205, 232, 0.2),
        ring: [_c(0xF2913D), _c(0xF5EBD6), _c(0x2A6EA6)],
        symColor: _c(0xF5EBD6),
        symOp: 0.09,
        symbol: house.symbolAsset,
      );
    case HouseTheme.untamed:
      return ForgeTheme(
        house: house,
        top: _c(0x1E7A44),
        base: _c(0x121A15),
        surface: _c(0x1E2A22),
        sunken: _c(0x19241D),
        btn: _c(0x2A3A2F),
        ink: _c(0x09110C),
        shadow: _c(0x070F0A),
        hdr: _c(0x2C5236),
        divider: _c(0x344A3B),
        text: _c(0xE8F0EA),
        title: _c(0xF3F0DA),
        muted: _c(0xBED3C3),
        primary: _c(0x6FD69A),
        onPrimary: _c(0x0F1C14),
        secondary: _c(0xFF8A3D),
        strong: _c(0x2E9E5E),
        action: _c(0x238450),
        navBg: a(31, 44, 36, 0.95),
        navIcon: _c(0x5BC387),
        navActive: a(111, 214, 154, 0.2),
        ring: [_c(0xFF8A3D), _c(0x6FD69A), _c(0x1E7A44)],
        symColor: _c(0x6FD69A),
        symOp: 0.1,
        symbol: house.symbolAsset,
      );
    case HouseTheme.saurian:
      return ForgeTheme(
        house: house,
        top: _c(0x0F7F74),
        base: _c(0x111A1A),
        surface: _c(0x1D2A29),
        sunken: _c(0x182322),
        btn: _c(0x273A38),
        ink: _c(0x091110),
        shadow: _c(0x070E0D),
        hdr: _c(0x22504B),
        divider: _c(0x324948),
        text: _c(0xE7F1EF),
        title: _c(0xF7EFD6),
        muted: _c(0xBCD5D1),
        primary: _c(0x45D1BC),
        onPrimary: _c(0x0D1A19),
        secondary: _c(0xE9B93A),
        strong: _c(0x1C9786),
        action: _c(0x167F71),
        navBg: a(30, 44, 43, 0.95),
        navIcon: _c(0x41BBA9),
        navActive: a(69, 209, 188, 0.2),
        ring: [_c(0xE9B93A), _c(0x45D1BC), _c(0x0F7F74)],
        symColor: _c(0xF7EFD6),
        symOp: 0.09,
        symbol: house.symbolAsset,
      );
    case HouseTheme.shadows:
      return ForgeTheme(
        house: house,
        top: _c(0x353A4E),
        base: _c(0x121318),
        surface: _c(0x1E2028),
        sunken: _c(0x191B22),
        btn: _c(0x2C2F3B),
        ink: _c(0x08090C),
        shadow: _c(0x060709),
        hdr: _c(0x393D50),
        divider: _c(0x353845),
        text: _c(0xE9EAF0),
        title: _c(0xF6ECCF),
        muted: _c(0xBEC0CD),
        primary: _c(0xF2B632),
        onPrimary: _c(0x141418),
        secondary: _c(0x9AABFF),
        strong: _c(0x4B4FA8),
        action: _c(0x43479A),
        navBg: a(32, 34, 43, 0.95),
        navIcon: _c(0xC9A240),
        navActive: a(242, 182, 50, 0.2),
        ring: [_c(0xF2B632), _c(0xC9CBD6), _c(0x2C2F3B)],
        symColor: _c(0xC9CBD6),
        symOp: 0.09,
        symbol: house.symbolAsset,
      );
  }
}

ThemeData buildTheme(HouseTheme house) {
  final fb = _tokens(house);
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: fb.base,
    primaryColor: fb.primary,
    colorScheme: ColorScheme.dark(
      primary: fb.primary,
      onPrimary: house == HouseTheme.padrao ? Colors.black : fb.onPrimary,
      secondary: fb.secondary,
      surface: fb.surface,
      onSurface: house == HouseTheme.padrao ? Colors.white : fb.text,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: fb.btn,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    extensions: [fb],
  );
}
