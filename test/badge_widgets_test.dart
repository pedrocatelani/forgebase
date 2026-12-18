import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgebase/components/badge_icon.dart';
import 'package:forgebase/components/featured_badge.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/badges.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/shared_preferences'),
          (call) async => call.method == 'getAll' ? <String, Object>{} : null,
        );
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('BadgeIcon and FeaturedBadge render and stay accessible', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('pt', 'BR')],
        path: 'assets/translations',
        fallbackLocale: const Locale('pt', 'BR'),
        child: Builder(
          builder:
              (context) => MaterialApp(
                theme: buildTheme(HouseTheme.padrao),
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                locale: context.locale,
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: Column(
                      children: [
                        const BadgeIcon(
                          badge: ForgeBadge.sas,
                          tier: BadgeTier.unforged,
                          width: 104,
                        ),
                        FeaturedBadge(
                          badge: ForgeBadge.decks,
                          tier: BadgeTier.darkAember,
                          showEdit: true,
                          onTap: () => taps++,
                        ),
                        MediaQuery(
                          data: const MediaQueryData(
                            textScaler: TextScaler.linear(2),
                          ),
                          child: const SizedBox(
                            width: 150,
                            child: FeaturedBadge(
                              badge: ForgeBadge.sas,
                              tier: BadgeTier.darkAember,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();

    final icon = tester.getSize(find.byType(SvgPicture).first);
    expect(icon.width, closeTo(104, 0.01));
    expect(icon.height, closeTo(114, 0.01));

    expect(
      find.bySemanticsLabel('Badge Top 5 SAS, Não forjado'),
      findsOneWidget,
    );
    expect(find.text('Æmber negro'), findsNWidgets(2));
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);

    await tester.tap(find.text('Decks'));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });
}
