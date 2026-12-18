import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgebase/theme/forge_theme.dart';

void main() {
  test('todo tema gera ThemeData com a extensão ForgeTheme', () {
    for (final house in HouseTheme.values) {
      final data = buildTheme(house);
      final fb = data.extension<ForgeTheme>();
      expect(fb, isNotNull, reason: house.id);
      expect(fb!.house, house);
      expect(fb.ring.length, 3);
      expect(data.scaffoldBackgroundColor, fb.base);
    }
  });

  test('Padrão reproduz o geistoidTheme anterior', () {
    final data = buildTheme(HouseTheme.padrao);
    expect(data.brightness, Brightness.dark);
    expect(data.scaffoldBackgroundColor, const Color(0xFF1C1B22));
    expect(data.primaryColor, const Color(0xFFB692F6));
    expect(data.colorScheme.primary, const Color(0xFFB692F6));
    expect(data.colorScheme.secondary, const Color(0xFFFFB800));
    expect(data.colorScheme.surface, const Color(0xFF2A2930));
    expect(data.colorScheme.onSurface, Colors.white);
    final button = data.elevatedButtonTheme.style!;
    expect(button.backgroundColor!.resolve({}), const Color(0xFF39364B));
    final fb = data.extension<ForgeTheme>()!;
    expect(fb.symbol, isNull);
    expect(fb.symColor, isNull);
  });

  test('temas das casas têm silhueta, cor e opacidade', () {
    for (final house in HouseTheme.values.where((h) => h != HouseTheme.padrao)) {
      final fb = buildTheme(house).extension<ForgeTheme>()!;
      expect(fb.symbol, 'assets/icons/themes/${house.id}.svg');
      expect(fb.symColor, isNotNull);
      expect(fb.symOp, greaterThan(0));
    }
  });

  test('tokens da tabela (amostra)', () {
    final untamed = buildTheme(HouseTheme.untamed).extension<ForgeTheme>()!;
    expect(untamed.top, const Color(0xFF1E7A44));
    expect(untamed.primary, const Color(0xFF6FD69A));
    expect(untamed.symOp, 0.1);
    expect(untamed.ring, const [
      Color(0xFFFF8A3D),
      Color(0xFF6FD69A),
      Color(0xFF1E7A44),
    ]);
    final padrao = buildTheme(HouseTheme.padrao).extension<ForgeTheme>()!;
    expect(padrao.navBg, const Color.fromRGBO(50, 49, 52, 0.95));
  });

  test('lerp nas pontas devolve os tokens de cada tema', () {
    final a = buildTheme(HouseTheme.padrao).extension<ForgeTheme>()!;
    final b = buildTheme(HouseTheme.shadows).extension<ForgeTheme>()!;
    expect(a.lerp(b, 0).top, a.top);
    expect(a.lerp(b, 1).top, b.top);
    expect(a.lerp(b, 1).symbol, b.symbol);
    expect(a.lerp(b, 0).symOp, 0);
  });

  test('precos e ids', () {
    expect(HouseTheme.padrao.price, 0);
    expect(HouseTheme.geistoid.price, 30);
    expect(HouseTheme.fromId('untamed'), HouseTheme.untamed);
    expect(HouseTheme.fromId('xyz'), HouseTheme.padrao);
    expect(HouseTheme.fromId(null), HouseTheme.padrao);
  });
}
