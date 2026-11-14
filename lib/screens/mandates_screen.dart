import 'package:flutter/material.dart';

import '../mandates.dart';

class MandatesScreen extends StatefulWidget {
  const MandatesScreen({super.key});

  @override
  State<MandatesScreen> createState() => _MandatesScreenState();
}

class _MandatesScreenState extends State<MandatesScreen> {
  MandateStatus? _filter;

  Color _color(MandateStatus s) => switch (s) {
    MandateStatus.inForce => Colors.green.shade700,
    MandateStatus.phasingIn => Colors.orange.shade800,
    MandateStatus.planned => Colors.blue.shade700,
  };

  @override
  Widget build(BuildContext context) {
    final list = mandates.where((m) => _filter == null || m.status == _filter).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Obligations par pays')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Tous'),
                  selected: _filter == null,
                  onSelected: (_) => setState(() => _filter = null),
                ),
                for (final s in MandateStatus.values) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(statusLabel(s)),
                    selected: _filter == s,
                    onSelected: (_) => setState(() => _filter = s),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                for (final m in list)
                  ExpansionTile(
                    leading: Text(m.flag, style: const TextStyle(fontSize: 28)),
                    title: Text(m.name),
                    subtitle: Text(
                      statusLabel(m.status),
                      style: TextStyle(color: _color(m.status), fontWeight: FontWeight.w600),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _row('Modèle', m.model),
                      _row('Formats', m.formats.join(', ')),
                      _row('Plateforme', m.platform),
                      _row('E-reporting', m.eReporting),
                      _row('TVA', m.vatRates.map((r) => '$r %').join(' · ')),
                      const SizedBox(height: 8),
                      const Text('Calendrier', style: TextStyle(fontWeight: FontWeight.bold)),
                      for (final t in m.timeline) Text('•  $t'),
                    ],
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Informations revues en $lastReviewed. Les calendriers évoluent souvent : '
                    'vérifiez toujours auprès de l\'administration fiscale du pays.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(k, style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        Expanded(child: Text(v)),
      ],
    ),
  );
}
