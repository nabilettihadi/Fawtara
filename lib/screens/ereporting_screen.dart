import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../ereporting.dart';
import '../format.dart';
import '../l10n.dart';
import '../mandates.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class EReportingScreen extends StatefulWidget {
  const EReportingScreen({super.key});

  @override
  State<EReportingScreen> createState() => _EReportingScreenState();
}

class _EReportingScreenState extends State<EReportingScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  IconData _icon(ReportCategory c) => switch (c) {
    ReportCategory.domesticB2B => Icons.business,
    ReportCategory.b2c => Icons.person_outline,
    ReportCategory.crossBorderB2B => Icons.flight_takeoff,
  };

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('rep.title'))),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final from = _month;
          final to = DateTime(_month.year, _month.month + 1).subtract(const Duration(milliseconds: 1));
          final report = EReport.build(store.invoices, from, to);
          final currency = mandateFor(store.seller.country)?.currency ?? 'EUR';
          final monthLabel = toBeginningOfSentenceCase(DateFormat('MMMM yyyy', context.lang).format(_month));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: context.t('rep.prev'),
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
                      ),
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            monthLabel,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: context.t('rep.next'),
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (report.lines.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(child: Text(context.t('rep.empty'), textAlign: TextAlign.center)),
                ),
              for (final l in report.lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: l.category == ReportCategory.domesticB2B
                                ? Theme.of(context).colorScheme.secondaryContainer
                                : Theme.of(context).colorScheme.tertiaryContainer,
                            child: Icon(_icon(l.category)),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.t(categoryKey(l.category)),
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                Text(context.t('rep.line', {'r': l.vatRate, 'n': l.count})),
                                const SizedBox(height: 6),
                                Text(context.t('rep.net', {'v': context.money(l.net, currency)})),
                                Text(
                                  context.t('rep.vat', {'v': context.money(l.vat, currency)}),
                                  style: TextStyle(fontWeight: FontWeight.w700, color: accent(context, Colors.indigo)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              if (report.reportable.isNotEmpty)
                FilledButton.icon(
                  icon: const Icon(Icons.copy),
                  label: Text(context.t('rep.copyJson')),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: report.toJson()));
                    if (context.mounted) toast(context, context.t('common.copied'));
                  },
                ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(child: Text(context.t('rep.help'), style: Theme.of(context).textTheme.bodySmall)),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
