import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'screens/customers_screen.dart';
import 'screens/ereporting_screen.dart';
import 'screens/invoices_screen.dart';
import 'screens/mandates_screen.dart';
import 'screens/settings_screen.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr');
  await Store.instance.load();
  runApp(const FawtaraApp());
}

class FawtaraApp extends StatelessWidget {
  const FawtaraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fawtara',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1D4E89), useMaterial3: true),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  static const _pages = [
    InvoicesScreen(),
    CustomersScreen(),
    MandatesScreen(),
    EReportingScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tab, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Factures'),
          NavigationDestination(icon: Icon(Icons.business), label: 'Clients'),
          NavigationDestination(icon: Icon(Icons.public), label: 'Pays'),
          NavigationDestination(icon: Icon(Icons.analytics), label: 'E-reporting'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Société'),
        ],
      ),
    );
  }
}
