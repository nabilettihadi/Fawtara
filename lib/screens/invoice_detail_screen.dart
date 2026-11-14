import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../ereporting.dart';
import '../format.dart';
import '../invoice_pdf.dart';
import '../mandates.dart';
import '../models.dart';
import '../store.dart';
import '../ubl.dart';
import '../validation.dart';
import 'invoice_editor_screen.dart';

class InvoiceDetailScreen extends StatefulWidget {
  final Invoice invoice;
  const InvoiceDetailScreen({super.key, required this.invoice});

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  final store = Store.instance;
  late Invoice inv = widget.invoice;

  Future<void> _issue() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(inv.isCreditNote ? 'Émettre l\'avoir ?' : 'Émettre la facture ?'),
        content: const Text(
          'Un numéro définitif sera attribué. La facture ne pourra plus être modifiée : '
          'toute correction se fera par un avoir.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Émettre')),
        ],
      ),
    );
    if (ok == true) {
      await store.issue(inv);
      setState(() {});
    }
  }

  void _showXml() {
    final xml = UblGenerator.generate(inv);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (c) => Scaffold(
          appBar: AppBar(
            title: const Text('UBL 2.1 · Peppol BIS 3.0'),
            actions: [
              IconButton(
                icon: const Icon(Icons.copy),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: xml));
                  if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('XML copié')));
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: SelectableText(xml, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ),
        ),
      ),
    );
  }

  Future<void> _sharePdf() async {
    final bytes = await InvoicePdf.build(inv);
    await Printing.sharePdf(bytes: bytes, filename: '${docLabel(inv)}.pdf');
  }

  Future<void> _openNew(Invoice draft) async {
    await store.saveDraft(draft);
    if (!mounted) return;
    await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => InvoiceDetailScreen(invoice: draft)));
  }

  @override
  Widget build(BuildContext context) {
    final issues = validateInvoice(inv);
    final credits = inv.isCreditNote ? <Invoice>[] : store.creditNotesFor(inv);
    final overdue = inv.isOverdue(DateTime.now());
    final draft = inv.status == InvoiceStatus.draft;
    final m = mandateFor(inv.seller.country);
    final cur = inv.currency;
    return Scaffold(
      appBar: AppBar(
        title: Text(docLabel(inv)),
        actions: [
          IconButton(tooltip: 'PDF', icon: const Icon(Icons.picture_as_pdf), onPressed: _sharePdf),
          PopupMenuButton<String>(
            onSelected: (v) {
              final now = DateTime.now();
              if (v == 'dup') _openNew(inv.duplicate(store.newId(), now));
              if (v == 'credit') _openNew(inv.toCreditNote(store.newId(), now));
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'dup', child: Text('Dupliquer')),
              if (!draft && !inv.isCreditNote) const PopupMenuItem(value: 'credit', child: Text('Créer un avoir')),
            ],
          ),
          if (draft)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () async {
                final edited = await Navigator.push<Invoice>(
                  context,
                  MaterialPageRoute(builder: (_) => InvoiceEditorScreen(invoice: inv)),
                );
                if (edited != null) setState(() => inv = edited);
              },
            ),
          if (draft)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                await store.deleteDraft(inv);
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Chip(
                        label: Text(overdue ? 'En retard' : statusText(inv.status)),
                        backgroundColor: overdue ? Colors.red.shade50 : null,
                      ),
                      Chip(label: Text(categoryLabel(categorize(inv)))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(inv.buyer.name, style: Theme.of(context).textTheme.titleLarge),
                  Text(
                    '${mandateFor(inv.buyer.country)?.flag ?? ''} ${inv.buyer.city} · ${inv.buyer.vatId.isEmpty ? 'Particulier' : inv.buyer.vatId}',
                  ),
                  const SizedBox(height: 8),
                  Text('Émise le ${day(inv.issueDate)} · Échéance ${day(inv.dueDate)}'),
                  if (inv.isCreditNote && inv.precedingNumber.isNotEmpty)
                    Text(
                      'Avoir sur la facture ${inv.precedingNumber}',
                      style: const TextStyle(color: Colors.purple, fontWeight: FontWeight.w600),
                    ),
                  const Divider(height: 24),
                  for (final l in inv.lines)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Expanded(child: Text('${l.description}  ×${l.quantity}')),
                          Text(money(l.netAmount, cur)),
                        ],
                      ),
                    ),
                  const Divider(height: 24),
                  for (final v in inv.vatBreakdown) _kv('TVA ${v.rate} %', money(v.tax, cur)),
                  _kv('Total HT', money(inv.totalNet, cur)),
                  _kv('Total TTC', money(inv.totalGross, cur), bold: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (issues.isEmpty)
            const Card(
              child: ListTile(
                leading: Icon(Icons.verified, color: Colors.green),
                title: Text('Conforme aux contrôles EN 16931 de base'),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (final i in issues)
                    ListTile(
                      dense: true,
                      leading: Icon(
                        i.blocking ? Icons.error : Icons.warning_amber,
                        color: i.blocking ? Colors.red : Colors.orange,
                      ),
                      title: Text(i.message),
                      subtitle: Text(i.rule),
                    ),
                ],
              ),
            ),
          if (credits.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  for (final c in credits)
                    ListTile(
                      leading: const Icon(Icons.undo, color: Colors.purple),
                      title: Text('Avoir ${c.number}'),
                      trailing: Text(money(-c.totalGross, c.currency)),
                    ),
                ],
              ),
            ),
          ],
          if (m != null) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: Text(m.flag, style: const TextStyle(fontSize: 28)),
                title: Text('${m.name} : ${m.model}'),
                subtitle: Text('Transmission via ${m.platform}\nFormats : ${m.formats.join(', ')}'),
                isThreeLine: true,
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (draft)
            FilledButton.icon(
              icon: const Icon(Icons.send),
              label: Text(inv.isCreditNote ? 'Émettre l\'avoir' : 'Émettre la facture'),
              onPressed: canIssue(inv) ? _issue : null,
            ),
          if (!draft) ...[
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.code),
                    label: const Text('XML UBL'),
                    onPressed: _showXml,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('PDF'),
                    onPressed: _sharePdf,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final s in [InvoiceStatus.sent, InvoiceStatus.rejected, InvoiceStatus.paid])
                  ChoiceChip(
                    label: Text(statusText(s)),
                    selected: inv.status == s,
                    onSelected: (_) async {
                      await store.setStatus(inv, s);
                      setState(() {});
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _kv(String k, String v, {bool bold = false}) {
    final style = bold ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 18) : null;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k, style: style),
        Text(v, style: style),
      ],
    );
  }
}
