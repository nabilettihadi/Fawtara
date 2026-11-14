import 'package:flutter/material.dart';

import '../format.dart';
import '../mandates.dart';
import '../models.dart';
import '../store.dart';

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
    final m = mandateFor(store.seller.country);
    inv = widget.invoice != null
        ? Invoice.fromJson(widget.invoice!.toJson())
        : Invoice(
            id: now.microsecondsSinceEpoch.toString(),
            issueDate: DateTime(now.year, now.month, now.day),
            dueDate: DateTime(now.year, now.month, now.day + 30),
            currency: m?.currency ?? 'EUR',
            seller: store.seller.copy(),
            buyer: store.customers.first.copy(),
            lines: [InvoiceLine(vatRate: m?.vatRates.first ?? 20)],
          );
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

  Widget _lineCard(int i) {
    final l = inv.lines[i];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: l.description,
                    decoration: InputDecoration(labelText: 'Désignation ligne ${i + 1}'),
                    onChanged: (v) => l.description = v,
                  ),
                ),
                if (inv.lines.length > 1)
                  IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => inv.lines.removeAt(i))),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: l.quantity.toString(),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Qté'),
                    onChanged: (v) => setState(() => l.quantity = double.tryParse(v.replaceAll(',', '.')) ?? 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    initialValue: l.unitPrice == 0 ? '' : l.unitPrice.toString(),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: 'Prix unitaire HT', suffixText: inv.currency),
                    onChanged: (v) => setState(() => l.unitPrice = double.tryParse(v.replaceAll(',', '.')) ?? 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<double>(
                    initialValue: l.vatRate,
                    decoration: const InputDecoration(labelText: 'TVA'),
                    items: [for (final r in _rates) DropdownMenuItem(value: r, child: Text('$r %'))],
                    onChanged: (v) => setState(() => l.vatRate = v!),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Total HT : ${money(l.netAmount, inv.currency)}'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.invoice == null
              ? 'Nouvelle facture'
              : inv.isCreditNote
              ? 'Modifier l\'avoir'
              : 'Modifier le brouillon',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (inv.isCreditNote)
            Card(
              color: Colors.purple.shade50,
              child: ListTile(
                leading: const Icon(Icons.undo, color: Colors.purple),
                title: Text('Avoir sur la facture ${inv.precedingNumber}'),
                subtitle: const Text('Ajustez les quantités pour un avoir partiel.'),
              ),
            ),
          DropdownButtonFormField<int>(
            initialValue: _customer,
            decoration: const InputDecoration(labelText: 'Client', border: OutlineInputBorder()),
            items: [
              for (var i = 0; i < store.customers.length; i++)
                DropdownMenuItem(
                  value: i,
                  child: Text('${mandateFor(store.customers[i].country)?.flag ?? ''}  ${store.customers[i].name}'),
                ),
            ],
            onChanged: (i) => setState(() {
              _customer = i!;
              inv.buyer = store.customers[i].copy();
            }),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text('Émise le ${day(inv.issueDate)}'),
                  onPressed: () => _pickDate(false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.event_available),
                  label: Text('Échéance ${day(inv.dueDate)}'),
                  onPressed: () => _pickDate(true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: inv.buyerReference,
                  decoration: const InputDecoration(
                    labelText: 'Référence client / bon de commande',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => inv.buyerReference = v,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 90,
                child: TextFormField(
                  initialValue: inv.currency,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Devise', border: OutlineInputBorder()),
                  onChanged: (v) => setState(() => inv.currency = v.trim().toUpperCase()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < inv.lines.length; i++) _lineCard(i),
          TextButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Ajouter une ligne'),
            onPressed: () => setState(() => inv.lines.add(InvoiceLine(vatRate: _rates.first))),
          ),
          const Divider(),
          for (final v in inv.vatBreakdown)
            _total('TVA ${v.rate} % sur ${money(v.taxable, inv.currency)}', money(v.tax, inv.currency)),
          _total('Total HT', money(inv.totalNet, inv.currency)),
          _total('Total TTC', money(inv.totalGross, inv.currency), bold: true),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: inv.note,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Note (mentions, conditions de paiement)',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => inv.note = v,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.save),
            label: const Text('Enregistrer le brouillon'),
            onPressed: () async {
              await store.saveDraft(inv);
              if (context.mounted) Navigator.pop(context, inv);
            },
          ),
        ],
      ),
    );
  }

  Widget _total(String k, String v, {bool bold = false}) {
    final style = bold ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 18) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: style),
          Text(v, style: style),
        ],
      ),
    );
  }
}
