import 'package:fawtara/main.dart';
import 'package:fawtara/settings.dart';
import 'package:fawtara/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core_test.dart' show sample;

Future<void> boot(
  WidgetTester tester, {
  String lang = 'fr',
  ThemeMode theme = ThemeMode.light,
  bool data = true,
}) async {
  SharedPreferences.setMockInitialValues({'lang': lang, 'themeMode': theme.name, 'onboardingHidden': data});
  await initializeDateFormatting();
  await AppSettings.instance.load();
  final store = Store.instance;
  await store.load();
  if (data) {
    await store.saveSeller(sample().seller);
    await store.saveCustomer(sample().buyer);
    final inv = sample()..number = '';
    await store.saveDraft(inv);
    await store.issue(inv);
  }
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  HomeShell.tab.value = 0;
  await tester.pumpWidget(const FawtaraApp());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('démarre en français avec la liste des factures', (tester) async {
    await boot(tester);
    expect(find.text('Factures'), findsWidgets);
    expect(find.text('F2026-00001'), findsOneWidget);
    expect(find.text('À encaisser'), findsOneWidget);
  });

  testWidgets('arabe : interface de droite à gauche', (tester) async {
    await boot(tester, lang: 'ar');
    expect(find.text('الفواتير'), findsWidgets);
    final dir = Directionality.of(tester.element(find.text('F2026-00001')));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('anglais et mode sombre', (tester) async {
    await boot(tester, lang: 'en', theme: ThemeMode.dark);
    expect(find.text('Invoices'), findsWidgets);
    final ctx = tester.element(find.text('F2026-00001'));
    expect(Theme.of(ctx).brightness, Brightness.dark);
  });

  testWidgets('changer de langue depuis les réglages', (tester) async {
    await boot(tester);
    await tester.tap(find.text('Réglages').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    expect(AppSettings.instance.lang, 'en');
  });

  testWidgets('guide de démarrage pour un nouvel utilisateur', (tester) async {
    await boot(tester, data: false);
    expect(find.text('Bien démarrer'), findsOneWidget);
    expect(find.text('Renseigner ma société'), findsOneWidget);
  });

  for (final lang in ['fr', 'ar']) {
    for (final theme in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('accessibilité ($lang, ${theme.name})', (tester) async {
        final handle = tester.ensureSemantics();
        await boot(tester, lang: lang, theme: theme);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  }

  testWidgets('accessibilité de l\'écran de détail', (tester) async {
    final handle = tester.ensureSemantics();
    await boot(tester);
    await tester.tap(find.text('F2026-00001'));
    await tester.pumpAndSettle();
    expect(find.text('Exporter'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });

  testWidgets('police agrandie (200 %) sans débordement', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await boot(tester);
    expect(tester.takeException(), isNull);
    final list = find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('F2026-00001'), 300, scrollable: list);
    await tester.tap(find.text('F2026-00001'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
