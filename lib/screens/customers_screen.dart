import 'package:flutter/material.dart';

import '../mandates.dart';
import '../models.dart';
import '../store.dart';
import 'party_form.dart';

class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});

  void _open(BuildContext context, {int? index}) {
    final store = Store.instance;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => PartyForm(
          title: index == null ? 'Nouveau client' : 'Modifier le client',
          initial: index == null ? Party(country: store.seller.country) : store.customers[index],
          onSave: (p) async {
            await store.saveCustomer(p, index: index);
            if (ctx.mounted) Navigator.pop(ctx);
          },
          onDelete: index == null
              ? null
              : () async {
                  await store.deleteCustomer(index);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Clients')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => store.customers.isEmpty
            ? const Center(child: Text('Aucun client. Ajoutez-en un avec +'))
            : ListView.separated(
                itemCount: store.customers.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final c = store.customers[i];
                  return ListTile(
                    leading: Text(mandateFor(c.country)?.flag ?? '🏳️', style: const TextStyle(fontSize: 28)),
                    title: Text(c.name),
                    subtitle: Text(c.isBusiness ? 'B2B · ${c.vatId}' : 'Particulier (B2C)'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(context, index: i),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => _open(context), child: const Icon(Icons.add)),
    );
  }
}
