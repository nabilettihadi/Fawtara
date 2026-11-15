import 'package:flutter/material.dart';

import '../format.dart';
import '../l10n.dart';
import '../mandates.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';
import 'party_form.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  /// Ouvre le formulaire client (création si [index] est nul).
  static Future<void> openForm(BuildContext context, {int? index}) {
    final store = Store.instance;
    return Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => PartyForm(
          title: ctx.t(index == null ? 'cust.new' : 'cust.edit'),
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
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    final currency = mandateFor(store.seller.country)?.currency ?? 'EUR';
    return Scaffold(
      appBar: AppBar(title: Text(context.t('cust.title'))),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.customers.isEmpty) {
            return EmptyState(
              icon: Icons.people_outline,
              message: context.t('cust.empty'),
              actionLabel: context.t('cust.add'),
              onAction: () => CustomersScreen.openForm(context),
            );
          }
          final q = _query.toLowerCase();
          final indexes = [
            for (var i = 0; i < store.customers.length; i++)
              if (q.isEmpty ||
                  store.customers[i].name.toLowerCase().contains(q) ||
                  store.customers[i].vatId.toLowerCase().contains(q))
                i,
          ];
          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: SearchField(
                  hint: context.t('common.search'),
                  onChanged: (v) => setState(() => _query = v.trim()),
                ),
              ),
              if (indexes.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(child: Text(context.t('common.noResults'))),
                ),
              for (final i in indexes) _tile(context, store, i, currency),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-customers',
        tooltip: context.t('cust.add'),
        onPressed: () => CustomersScreen.openForm(context),
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(context.t('common.add')),
      ),
    );
  }

  Widget _tile(BuildContext context, Store store, int i, String currency) {
    final c = store.customers[i];
    final m = mandateFor(c.country);
    final due = store.outstandingForCustomer(c);
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: scheme.secondaryContainer,
        foregroundColor: scheme.onSecondaryContainer,
        child: Text(initials(c.name)),
      ),
      title: Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              if (m != null) context.country(c.country),
              c.isBusiness ? context.t('cust.b2b', {'id': c.vatId}) : context.t('cust.b2c'),
            ].join(' · '),
          ),
          if (due > 0)
            Text(
              context.t('cust.due', {'v': context.money(due, currency)}),
              style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600),
            ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => CustomersScreen.openForm(context, index: i),
    );
  }
}
