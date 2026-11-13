import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import 'invoice_detail_screen.dart';
import 'invoice_editor_screen.dart';

class InvoicesScreen extends StatelessWidget {
  const InvoicesScreen({super.key});

  Color _statusColor(InvoiceStatus s) => switch (s) {
        InvoiceStatus.draft => Colors.grey.shade700,
        InvoiceStatus.issued => Colors.blue.shade700,
        InvoiceStatus.sent => Colors.indigo.shade700,
        InvoiceStatus.rejected => Colors.red.shade700,
        InvoiceStatus.paid => Colors.green.shade700,
      };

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
          return ListView.separated(
            itemCount: store.invoices.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final inv = store.invoices[i];
              return ListTile(
                title: Text(inv.number.isEmpty ? 'Brouillon' : inv.number),
                subtitle: Text('${inv.buyer.name} · ${day(inv.issueDate)}'),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(money(inv.totalGross, inv.currency), style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(statusText(inv.status), style: TextStyle(color: _statusColor(inv.status), fontSize: 12)),
                ]),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailScreen(invoice: inv))),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Facture'),
        onPressed: () {
          if (store.seller.name.isEmpty || store.customers.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Renseignez votre société et au moins un client.'),
            ));
            return;
          }
          Navigator.push(context, MaterialPageRoute(builder: (_) => const InvoiceEditorScreen()));
        },
      ),
    );
  }
}
