import 'package:flutter/material.dart';

import '../format.dart';
import '../l10n.dart';
import '../mandates.dart';
import '../theme.dart';
import '../widgets.dart';

class MandatesScreen extends StatefulWidget {
  const MandatesScreen({super.key});

  @override
  State<MandatesScreen> createState() => _MandatesScreenState();
}

class _MandatesScreenState extends State<MandatesScreen> {
  MandateStatus? _filter;

  Color _color(BuildContext context, MandateStatus s) => switch (s) {
    MandateStatus.inForce => accent(context, Colors.green),
    MandateStatus.phasingIn => accent(context, Colors.orange),
    MandateStatus.planned => accent(context, Colors.blue),
  };

  @override
  Widget build(BuildContext context) {
    final list = mandates.where((m) => _filter == null || m.status == _filter).toList()
      ..sort((a, b) => context.country(a.code).compareTo(context.country(b.code)));
    return Scaffold(
      appBar: AppBar(title: Text(context.t('man.title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(context.t('man.all')),
                selected: _filter == null,
                onSelected: (_) => setState(() => _filter = null),
              ),
              for (final s in MandateStatus.values)
                ChoiceChip(
                  label: Text(context.t(statusKey(s))),
                  selected: _filter == s,
                  onSelected: (_) => setState(() => _filter = s),
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (final m in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  shape: const Border(),
                  leading: Flag(m.flag, size: 28),
                  title: Text(context.country(m.code), style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    context.t(statusKey(m.status)),
                    style: TextStyle(color: _color(context, m.status), fontWeight: FontWeight.w600),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _row(context, 'man.model', m.model),
                    _row(context, 'man.formats', m.formats.join(', ')),
                    _row(context, 'man.platform', m.platform),
                    _row(context, 'man.reporting', m.eReporting),
                    _row(context, 'man.vat', m.vatRates.map((r) => '$r %').join(' · ')),
                    _label(context, 'man.timeline'),
                    for (final t in m.timeline) Padding(padding: const EdgeInsets.only(top: 2), child: Text('•  $t')),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(context.t('man.disclaimer', {'d': lastReviewed}), style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _label(BuildContext context, String key) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(
      context.t(key),
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700),
    ),
  );

  /// Libellé au-dessus de la valeur : reste lisible avec de grandes tailles de police.
  Widget _row(BuildContext context, String key, String value) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_label(context, key), Text(value)]);
}
