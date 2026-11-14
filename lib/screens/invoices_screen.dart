import 'package:flutter/material.dart';

import '../format.dart';
import '../mandates.dart';
import '../models.dart';
import '../store.dart';
import 'invoice_detail_screen.dart';
import 'invoice_editor_screen.dart';

enum _Filter { all, drafts, unpaid, overdue, creditNotes }

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  _Filter _filter = _Filter.all;
  String _query = '';

  static Color statusColor(InvoiceStatus s) => switch (s) {
    InvoiceStatus.draft => Colors.grey.shade700,
    InvoiceStatus.issued => Colors.blue.shade700,
    InvoiceStatus.sent => Colors.indigo.shade700,
    InvoiceStatus.rejected => Colors.red.shade700,
    InvoiceStatus.paid => Colors.green.shade700,
  };

  bool _matches(Invoice inv, DateTime today) {
    final ok = switch (_filter) {
      _Filter.all => true,
      _Filter.drafts => inv.status == InvoiceStatus.draft,
      _Filter.unpaid => Store.instance.outstanding(inv) > 0,
      _Filter.overdue => Store.instance.outstanding(inv) > 0 && inv.isOverdue(today),
      _Filter.creditNotes => inv.isCreditNote,
    };
    if (!ok) return false;
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return inv.number.toLowerCase().contains(q) || inv.buyer.name.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Factures')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.invoices.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Aucune facture.\nRenseignez d\'abord votre société, ajoutez un client, puis créez une facture.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final today = DateTime.now();
          final list = store.invoices.where((i) => _matches(i, today)).toList();
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _Dashboard(today: today)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'N° ou client',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _query = v.trim()),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      for (final (f, label) in [
                        (_Filter.all, 'Toutes'),
                        (_Filter.drafts, 'Brouillons'),
                        (_Filter.unpaid, 'Impayées'),
                        (_Filter.overdue, 'En retard'),
                        (_Filter.creditNotes, 'Avoirs'),
                      ])
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(label),
                            selected: _filter == f,
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (list.isEmpty)
                const SliverFillRemaining(hasScrollBody: false, child: Center(child: Text('Aucun résultat'))),
              SliverList.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final inv = list[i];
                  final overdue = inv.isOverdue(today);
                  return ListTile(
                    leading: Icon(
                      inv.isCreditNote ? Icons.undo : Icons.receipt_long,
                      color: inv.isCreditNote ? Colors.purple : null,
                    ),
                    title: Text(docLabel(inv)),
                    subtitle: Text('${inv.buyer.name} · ${day(inv.issueDate)}'),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          money(inv.sign * inv.totalGross, inv.currency),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          overdue ? 'En retard' : statusText(inv.status),
                          style: TextStyle(
                            color: overdue ? Colors.red.shade700 : statusColor(inv.status),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    onTap: () =>
                        Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailScreen(invoice: inv))),
                  );
                },
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 88)),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Facture'),
        onPressed: () {
          if (store.seller.name.isEmpty || store.customers.isEmpty) {
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Renseignez votre société et au moins un client.')));
            return;
          }
          Navigator.push(context, MaterialPageRoute(builder: (_) => const InvoiceEditorScreen()));
        },
      ),
    );
  }
}

/// Indicateurs clés : chiffre d'affaires du mois, encours client, retards.
class _Dashboard extends StatelessWidget {
  final DateTime today;
  const _Dashboard({required this.today});

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    final cur = mandateFor(store.seller.country)?.currency ?? 'EUR';
    final issued = store.invoices.where((i) => i.status != InvoiceStatus.draft && i.currency == cur);
    final month = issued.where((i) => i.issueDate.year == today.year && i.issueDate.month == today.month);
    final revenue = month.fold(0.0, (s, i) => s + i.sign * i.totalNet);
    final unpaid = issued.where((i) => store.outstanding(i) > 0);
    final unpaidTotal = unpaid.fold(0.0, (s, i) => s + store.outstanding(i));
    final overdue = unpaid.where((i) => i.isOverdue(today));
    final overdueTotal = overdue.fold(0.0, (s, i) => s + store.outstanding(i));

    Widget tile(String label, String value, String sub, Color color, IconData icon) => Expanded(
      child: Card(
        margin: const EdgeInsets.all(4),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 6),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall),
              FittedBox(
                child: Text(
                  value,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color),
                ),
              ),
              Text(sub, maxLines: 1, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: Row(
        children: [
          tile(
            'CA HT du mois',
            money(revenue, cur),
            '${month.length} doc.',
            Theme.of(context).colorScheme.primary,
            Icons.trending_up,
          ),
          tile(
            'À encaisser',
            money(unpaidTotal, cur),
            '${unpaid.length} fact.',
            Colors.orange.shade800,
            Icons.hourglass_bottom,
          ),
          tile(
            'En retard',
            money(overdueTotal, cur),
            '${overdue.length} fact.',
            Colors.red.shade700,
            Icons.warning_amber,
          ),
        ],
      ),
    );
  }
}
