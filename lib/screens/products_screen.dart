import 'package:flutter/material.dart';

import '../format.dart';
import '../l10n.dart';
import '../mandates.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Catalogue des produits et services facturés régulièrement.
class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  static Future<void> openForm(BuildContext context, [Product? existing]) async {
    final store = Store.instance;
    final rates = mandateFor(store.seller.country)?.vatRates ?? const [20.0, 10.0, 0.0];
    final p = existing != null ? Product.fromJson(existing.toJson()) : Product(id: store.newId(), vatRate: rates.first);
    final formKey = GlobalKey<FormState>();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(c).bottom + 24),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    c.t(existing == null ? 'prod.new' : 'prod.edit'),
                    style: Theme.of(c).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: p.name,
                  autofocus: existing == null,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: '${c.t('prod.name')} *'),
                  validator: (v) => (v ?? '').trim().isEmpty ? c.t('common.required') : null,
                  onSaved: (v) => p.name = v!.trim(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: p.unitPrice == 0 ? '' : p.unitPrice.toString(),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: '${c.t('ed.unitPrice')} *',
                    suffixText: mandateFor(store.seller.country)?.currency,
                  ),
                  validator: (v) =>
                      double.tryParse((v ?? '').replaceAll(',', '.')) == null ? c.t('common.required') : null,
                  onSaved: (v) => p.unitPrice = double.parse(v!.replaceAll(',', '.')),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<double>(
                        initialValue: {...rates, p.vatRate}.contains(p.vatRate) ? p.vatRate : rates.first,
                        decoration: InputDecoration(labelText: c.t('ed.vat')),
                        items: [
                          for (final r in {...rates, p.vatRate}) DropdownMenuItem(value: r, child: Text('$r %')),
                        ],
                        onChanged: (v) => p.vatRate = v!,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: unitCodes.contains(p.unitCode) ? p.unitCode : 'C62',
                        isExpanded: true,
                        decoration: InputDecoration(labelText: c.t('prod.unit')),
                        items: [for (final u in unitCodes) DropdownMenuItem(value: u, child: Text(c.t('unit.$u')))],
                        onChanged: (v) => p.unitCode = v!,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    formKey.currentState!.save();
                    Navigator.pop(c, true);
                  },
                  child: Text(c.t('common.save')),
                ),
                if (existing != null) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    icon: const Icon(Icons.delete_outline),
                    label: Text(c.t('common.delete')),
                    style: TextButton.styleFrom(foregroundColor: Theme.of(c).colorScheme.error),
                    onPressed: () async {
                      await store.deleteProduct(existing);
                      if (c.mounted) Navigator.pop(c, false);
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    if (saved == true) await store.saveProduct(p);
  }

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    final currency = mandateFor(store.seller.country)?.currency ?? 'EUR';
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('prod.title'))),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.products.isEmpty) {
            return EmptyState(
              icon: Icons.inventory_2_outlined,
              message: context.t('prod.empty'),
              actionLabel: context.t('prod.add'),
              onAction: () => openForm(context),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: store.products.length,
            separatorBuilder: (_, _) => const Divider(indent: 72),
            itemBuilder: (_, i) {
              final p = store.products[i];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: scheme.tertiaryContainer,
                  foregroundColor: scheme.onTertiaryContainer,
                  child: const Icon(Icons.sell_outlined),
                ),
                title: Text(p.name),
                subtitle: Text('${context.t('unit.${p.unitCode}')} · ${context.t('ed.vat')} ${p.vatRate} %'),
                trailing: Text(
                  context.money(p.unitPrice, currency),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () => openForm(context, p),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-products',
        tooltip: context.t('prod.add'),
        onPressed: () => openForm(context),
        icon: const Icon(Icons.add),
        label: Text(context.t('common.add')),
      ),
    );
  }
}
