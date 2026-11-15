import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'l10n.dart';
import 'screens/customers_screen.dart';
import 'screens/ereporting_screen.dart';
import 'screens/invoices_screen.dart';
import 'screens/products_screen.dart';
import 'screens/settings_screen.dart';
import 'settings.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  await AppSettings.instance.load();
  await Store.instance.load();
  runApp(const FawtaraApp());
}

class FawtaraApp extends StatelessWidget {
  const FawtaraApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => AppScope(
        settings: settings,
        child: MaterialApp(
          title: 'Fawtara',
          debugShowCheckedModeBanner: false,
          locale: settings.locale,
          supportedLocales: [for (final l in supportedLangs) Locale(l)],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: settings.themeMode,
          home: const HomeShell(),
        ),
      ),
    );
  }
}

/// Navigation principale : barre du bas sur téléphone, rail latéral sur tablette et web.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  /// Onglet courant ; permet à un écran d'ouvrir un autre onglet.
  static final tab = ValueNotifier<int>(0);

  static const _pages = [InvoicesScreen(), CustomersScreen(), ProductsScreen(), EReportingScreen(), SettingsScreen()];

  static const _icons = [
    (Icons.receipt_long_outlined, Icons.receipt_long, 'nav.invoices'),
    (Icons.people_outline, Icons.people, 'nav.customers'),
    (Icons.inventory_2_outlined, Icons.inventory_2, 'nav.products'),
    (Icons.insights_outlined, Icons.insights, 'nav.reporting'),
    (Icons.settings_outlined, Icons.settings, 'nav.settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: tab,
      builder: (context, index, _) {
        final body = IndexedStack(index: index, children: _pages);
        return LayoutBuilder(
          builder: (context, c) {
            if (c.maxWidth >= 840) {
              return Scaffold(
                body: Row(
                  children: [
                    NavigationRail(
                      selectedIndex: index,
                      onDestinationSelected: (i) => tab.value = i,
                      labelType: NavigationRailLabelType.all,
                      leading: const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: _Logo()),
                      destinations: [
                        for (final (o, s, k) in _icons)
                          NavigationRailDestination(icon: Icon(o), selectedIcon: Icon(s), label: Text(context.t(k))),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: body),
                  ],
                ),
              );
            }
            return Scaffold(
              body: body,
              bottomNavigationBar: NavigationBar(
                selectedIndex: index,
                onDestinationSelected: (i) => tab.value = i,
                destinations: [
                  for (final (o, s, k) in _icons)
                    NavigationDestination(icon: Icon(o), selectedIcon: Icon(s), label: context.t(k)),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Fawtara',
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(12)),
        child: Text(
          'F',
          style: TextStyle(color: scheme.onPrimary, fontSize: 22, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
