import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../ereporting.dart';
import '../format.dart';
import '../mandates.dart';
import '../store.dart';

class EReportingScreen extends StatefulWidget {
  const EReportingScreen({super.key});

  @override
  State<EReportingScreen> createState() => _EReportingScreenState();
}

class _EReportingScreenState extends State<EReportingScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('E-reporting')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final from = _month;
          final to = DateTime(_month.year, _month.month + 1).subtract(const Duration(milliseconds: 1));
          final report = EReport.build(store.invoices, from, to);
          final currency = mandateFor(store.seller.country)?.currency ?? 'EUR';
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
                  ),
                  Text(DateFormat('MMMM yyyy', 'fr').format(_month), style: Theme.of(context).textTheme.titleLarge),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (report.lines.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('Aucune facture émise sur cette période.')),
                ),
              for (final l in report.lines)
                Card(
                  child: ListTile(
                    title: Text(categoryLabel(l.category)),
                    subtitle: Text('TVA ${l.vatRate} % · ${l.count} facture(s)'),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('HT ${money(l.net, currency)}'),
                        Text('TVA ${money(l.vat, currency)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              if (report.reportable.isNotEmpty)
                FilledButton.icon(
                  icon: const Icon(Icons.copy),
                  label: const Text('Copier les données e-reporting (JSON)'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: report.toJson()));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Données copiées')));
                    }
                  },
                ),
              const SizedBox(height: 12),
              Text(
                'Le B2B domestique est couvert par la facture électronique. Les ventes B2C et '
                'internationales sont à transmettre en e-reporting via votre plateforme agréée.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}
