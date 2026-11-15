import 'package:flutter/material.dart';

import '../format.dart';
import '../l10n.dart';
import '../mandates.dart';
import '../models.dart';
import '../settings.dart';
import '../store.dart';
import '../widgets.dart';

class InvoiceEditorScreen extends StatefulWidget {
  final Invoice? invoice;
  const InvoiceEditorScreen({super.key, this.invoice});

  @override
  State<InvoiceEditorScreen> createState() => _InvoiceEditorScreenState();
}

class _InvoiceEditorScreenState extends State<InvoiceEditorScreen> {
  final store = Store.instance;
  late Invoice inv;
  late int _customer;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final m = mandateFor(store.seller.country);
    inv = widget.invoice != null
        ? Invoice.fromJson(widget.invoice!.toJson())
        : Invoice(
            id: store.newId(),
            issueDate: today,
            dueDate: today.add(Duration(days: AppSettings.instance.paymentDays)),
            currency: m?.currency ?? 'EUR',
            seller: store.seller.copy(),
            buyer: store.customers.first.copy(),
            lines: [InvoiceLine(vatRate: m?.vatRates.first ?? 20)],
          );
    // Un brouillon reprend toujours les coordonnées à jour de la société.
    if (inv.status == InvoiceStatus.draft) inv.seller = store.seller.copy();
    _customer = store.customers.indexWhere((c) => c.name == inv.buyer.name && c.vatId == inv.buyer.vatId);
    if (_customer < 0) _customer = 0;
  }

  List<double> get _rates {
    final rates = {...?mandateFor(inv.seller.country)?.vatRates, ...inv.lines.map((l) => l.vatRate)}.toList();
    rates.sort((a, b) => b.compareTo(a));
    return rates;
  }

  Future<void> _pickDate(bool due) async {
    final d = await showDatePicker(
      context: context,
      initialDate: due ? inv.dueDate : inv.issueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => due ? inv.dueDate = d : inv.issueDate = d);
  }

  Future<void> _addFromCatalog() async {
    if (store.products.isEmpty) {
      toast(context, context.t('ed.catalogEmpty'));
      return;
    }
    final p = await showModalBottomSheet<Product>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (c, scroll) => ListView(
          controller: scroll,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(c.t('ed.fromCatalog'), style: Theme.of(c).textTheme.titleLarge),
            ),
            for (final p in store.products)
              ListTile(
                leading: const Icon(Icons.sell_outlined),
                title: Text(p.name),
                subtitle: Text('${c.t('unit.${p.unitCode}')} · ${c.t('ed.vat')} ${p.vatRate} %'),
                trailing: Text(c.money(p.unitPrice, inv.currency)),
                onTap: () => Navigator.pop(c, p),
              ),
          ],
        ),
      ),
    );
    if (p == null) return;
    setState(() {
      // Remplace la première ligne si elle est encore vide.
      if (inv.lines.length == 1 && inv.lines.first.description.isEmpty && inv.lines.first.unitPrice == 0) {
        inv.lines.clear();
      }
      inv.lines.add(p.toLine());
    });
  }

  double? _parse(String v) => double.tryParse(v.replaceAll(',', '.').replaceAll(' ', ''));

  Widget _lineCard(int i) {
    final l = inv.lines[i];
    return Padding(
      key: ObjectKey(l),
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: l.description,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(labelText: context.t('ed.line', {'n': i + 1})),
                      onChanged: (v) => l.description = v,
                    ),
                  ),
                  IconButton(
                    tooltip: context.t('ed.removeLine', {'n': i + 1}),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: inv.lines.length > 1 ? () => setState(() => inv.lines.removeAt(i)) : null,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        initialValue: _fmt(l.quantity),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: context.t('ed.qty')),
                        onChanged: (v) => setState(() => l.quantity = _parse(v) ?? 0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 5,
                      child: TextFormField(
                        initialValue: l.unitPrice == 0 ? '' : _fmt(l.unitPrice),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: context.t('ed.unitPrice'), suffixText: inv.currency),
                        onChanged: (v) => setState(() => l.unitPrice = _parse(v) ?? 0),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 130,
                      child: DropdownButtonFormField<double>(
                        initialValue: l.vatRate,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: context.t('ed.vat')),
                        items: [for (final r in _rates) DropdownMenuItem(value: r, child: Text('$r %'))],
                        onChanged: (v) => setState(() => l.vatRate = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        context.t('ed.lineTotal', {'v': context.money(l.netAmount, inv.currency)}),
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.t(
            widget.invoice == null
                ? 'inv.new'
                : inv.isCreditNote
                ? 'ed.editCredit'
                : 'ed.editDraft',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          if (inv.isCreditNote)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                color: scheme.tertiaryContainer,
                child: ListTile(
                  leading: Icon(Icons.undo, color: scheme.onTertiaryContainer),
                  title: Text(context.t('ed.creditOf', {'n': inv.precedingNumber})),
                  subtitle: Text(context.t('ed.creditHint')),
                ),
              ),
            ),
          DropdownButtonFormField<int>(
            initialValue: _customer,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.t('ed.customer'),
              prefixIcon: const Icon(Icons.person_outline),
            ),
            items: [
              for (var i = 0; i < store.customers.length; i++)
                DropdownMenuItem(
                  value: i,
                  child: Row(
                    children: [
                      Flag(mandateFor(store.customers[i].country)?.flag ?? '', size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(store.customers[i].name, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
            ],
            onChanged: (i) => setState(() {
              _customer = i!;
              inv.buyer = store.customers[i].copy();
            }),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text(context.t('ed.issueDate', {'d': day(inv.issueDate)})),
                onPressed: () => _pickDate(false),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.event_available),
                label: Text(context.t('ed.dueDate', {'d': day(inv.dueDate)})),
                onPressed: () => _pickDate(true),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: inv.buyerReference,
                  decoration: InputDecoration(labelText: context.t('ed.reference')),
                  onChanged: (v) => inv.buyerReference = v,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 96,
                child: TextFormField(
                  initialValue: inv.currency,
                  maxLength: 3,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(labelText: context.t('ed.currency'), counterText: ''),
                  onChanged: (v) => setState(() => inv.currency = v.trim().toUpperCase()),
                ),
              ),
            ],
          ),
          SectionTitle(context.t('det.lines')),
          for (var i = 0; i < inv.lines.length; i++) _lineCard(i),
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                icon: const Icon(Icons.inventory_2_outlined),
                label: Text(context.t('ed.fromCatalog')),
                onPressed: _addFromCatalog,
              ),
              TextButton.icon(
                icon: const Icon(Icons.add),
                label: Text(context.t('ed.addLine')),
                onPressed: () => setState(() => inv.lines.add(InvoiceLine(vatRate: _rates.first))),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (final v in inv.vatBreakdown)
                    AmountRow(
                      context.t('ed.vatOn', {'r': v.rate, 'b': context.money(v.taxable, inv.currency)}),
                      context.money(v.tax, inv.currency),
                    ),
                  AmountRow(context.t('tot.net'), context.money(inv.totalNet, inv.currency)),
                  const Divider(height: 16),
                  AmountRow(context.t('tot.gross'), context.money(inv.totalGross, inv.currency), emphasized: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: inv.note,
            maxLines: 3,
            minLines: 2,
            decoration: InputDecoration(labelText: context.t('ed.note')),
            onChanged: (v) => inv.note = v,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            icon: const Icon(Icons.save_outlined),
            label: Text(context.t('ed.saveDraft')),
            onPressed: () async {
              await store.saveDraft(inv);
              if (context.mounted) Navigator.pop(context, inv);
            },
          ),
        ),
      ),
    );
  }
}
