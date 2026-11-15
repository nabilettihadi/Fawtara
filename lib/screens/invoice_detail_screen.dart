import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../cii.dart';
import '../ereporting.dart';
import '../format.dart';
import '../invoice_pdf.dart';
import '../l10n.dart';
import '../mandates.dart';
import '../models.dart';
import '../store.dart';
import '../ubl.dart';
import '../validation.dart';
import '../widgets.dart';
import 'invoice_editor_screen.dart';

enum _Export { ubl, cii, pdf }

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
        icon: const Icon(Icons.verified_outlined),
        title: Text(c.t(inv.isCreditNote ? 'det.issueCredit' : 'det.issueInvoice')),
        content: Text(c.t('det.issueConfirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.t('det.issue'))),
        ],
      ),
    );
    if (ok == true) {
      await store.issue(inv);
      setState(() {});
    }
  }

  String _xml(_Export f) => f == _Export.cii ? CiiGenerator.generate(inv) : UblGenerator.generate(inv);

  Future<void> _export(_Export f) async {
    final label = context.docLabel(inv);
    if (f == _Export.pdf) {
      final bytes = await InvoicePdf.build(inv, appLang: context.lang);
      await Printing.sharePdf(bytes: bytes, filename: '$label.pdf');
      return;
    }
    final xml = _xml(f);
    final name = '$label-${f.name.toUpperCase()}.xml';
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(utf8.encode(xml), mimeType: 'application/xml', name: name)],
          fileNameOverrides: [name],
        ),
      );
    } catch (_) {
      // Partage de fichiers indisponible (certains navigateurs) : copie dans le presse-papiers.
      await Clipboard.setData(ClipboardData(text: xml));
      if (mounted) toast(context, context.t('common.copied'));
    }
  }

  void _viewXml(_Export f) {
    final xml = _xml(f);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (c) => Scaffold(
          appBar: AppBar(
            title: Text(f == _Export.cii ? 'CII · EN 16931' : 'UBL 2.1 · Peppol BIS 3.0'),
            actions: [
              IconButton(
                tooltip: c.t('common.copy'),
                icon: const Icon(Icons.copy),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: xml));
                  if (c.mounted) toast(c, c.t('common.copied'));
                },
              ),
            ],
          ),
          body: Directionality(
            textDirection: TextDirection.ltr,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: SelectableText(xml, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openNew(Invoice draft) async {
    await store.saveDraft(draft);
    if (!mounted) return;
    await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => InvoiceDetailScreen(invoice: draft)));
  }

  Future<void> _deleteDraft() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.t('common.confirmDelete')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.t('common.delete'))),
        ],
      ),
    );
    if (ok == true) {
      await store.deleteDraft(inv);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final issues = validateInvoice(inv);
    final draft = inv.status == InvoiceStatus.draft;
    final m = mandateFor(inv.seller.country);
    final cur = inv.currency;
    final credits = inv.isCreditNote ? <Invoice>[] : store.creditNotesFor(inv);
    final rest = store.outstanding(inv);
    final overdue = rest > 0 && inv.isOverdue(DateTime.now());
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.docLabel(inv)),
        actions: [
          if (draft)
            IconButton(
              tooltip: context.t('common.edit'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final edited = await Navigator.push<Invoice>(
                  context,
                  MaterialPageRoute(builder: (_) => InvoiceEditorScreen(invoice: inv)),
                );
                if (edited != null) setState(() => inv = edited);
              },
            ),
          PopupMenuButton<String>(
            tooltip: context.t('common.more'),
            onSelected: (v) {
              final now = DateTime.now();
              switch (v) {
                case 'dup':
                  _openNew(inv.duplicate(store.newId(), now));
                case 'credit':
                  _openNew(inv.toCreditNote(store.newId(), now));
                case 'delete':
                  _deleteDraft();
              }
            },
            itemBuilder: (c) => [
              PopupMenuItem(
                value: 'dup',
                child: ListTile(leading: const Icon(Icons.copy_all), title: Text(c.t('det.duplicate'))),
              ),
              if (!draft && !inv.isCreditNote)
                PopupMenuItem(
                  value: 'credit',
                  child: ListTile(leading: const Icon(Icons.undo), title: Text(c.t('det.createCredit'))),
                ),
              if (draft)
                PopupMenuItem(
                  value: 'delete',
                  child: ListTile(leading: const Icon(Icons.delete_outline), title: Text(c.t('det.deleteDraft'))),
                ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusBadge(status: inv.status, overdue: overdue),
                      Text(context.t(categoryKey(categorize(inv))), style: Theme.of(context).textTheme.labelMedium),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(inv.buyer.name, style: Theme.of(context).textTheme.headlineSmall),
                  Text(
                    [
                      if (inv.buyer.city.isNotEmpty) inv.buyer.city,
                      context.country(inv.buyer.country),
                      inv.buyer.vatId.isEmpty ? context.t('det.particular') : inv.buyer.vatId,
                    ].join(' · '),
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  Text(context.t('det.dates', {'i': day(inv.issueDate), 'd': day(inv.dueDate)})),
                  if (inv.isCreditNote && inv.precedingNumber.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        context.t('ed.creditOf', {'n': inv.precedingNumber}),
                        style: TextStyle(color: scheme.tertiary, fontWeight: FontWeight.w700),
                      ),
                    ),
                  const Divider(height: 28),
                  for (final l in inv.lines)
                    AmountRow(
                      '${l.description.isEmpty ? '—' : l.description}  ×${_fmt(l.quantity)}',
                      context.money(l.netAmount, cur),
                    ),
                  const Divider(height: 28),
                  for (final v in inv.vatBreakdown)
                    AmountRow('${context.t('ed.vat')} ${v.rate} %', context.money(v.tax, cur)),
                  AmountRow(context.t('tot.net'), context.money(inv.totalNet, cur)),
                  const SizedBox(height: 4),
                  AmountRow(context.t('tot.gross'), context.money(inv.totalGross, cur), emphasized: true),
                  if (rest > 0 && rest != inv.totalGross)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        context.t('det.remaining', {'v': context.money(rest, cur)}),
                        style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _ValidationCard(issues: issues),
          if (credits.isNotEmpty) ...[
            SectionTitle(context.t('det.credits')),
            Card(
              child: Column(
                children: [
                  for (final c in credits)
                    ListTile(
                      leading: const Icon(Icons.undo),
                      title: Text(c.number),
                      subtitle: Text(day(c.issueDate)),
                      trailing: Text(context.money(-c.totalGross, c.currency)),
                    ),
                ],
              ),
            ),
          ],
          if (m != null) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: Flag(m.flag, size: 28),
                title: Text('${context.country(m.code)} · ${m.model}'),
                subtitle: Text(
                  '${context.t('det.transmission', {'p': m.platform})}\n'
                  '${context.t('det.formats', {'f': m.formats.join(', ')})}',
                ),
                isThreeLine: true,
              ),
            ),
          ],
          if (!draft) ...[
            SectionTitle(context.t('det.markAs')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in [InvoiceStatus.issued, InvoiceStatus.sent, InvoiceStatus.rejected, InvoiceStatus.paid])
                  ChoiceChip(
                    avatar: Icon(_statusIcon(s), size: 18),
                    label: Text(context.status(s)),
                    selected: inv.status == s,
                    onSelected: (_) async {
                      await store.setStatus(inv, s);
                      setState(() {});
                    },
                  ),
              ],
            ),
            SectionTitle(context.t('det.viewXml')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.code, size: 18),
                  label: const Text('UBL'),
                  onPressed: () => _viewXml(_Export.ubl),
                ),
                ActionChip(
                  avatar: const Icon(Icons.code, size: 18),
                  label: const Text('CII'),
                  onPressed: () => _viewXml(_Export.cii),
                ),
              ],
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: draft
              ? FilledButton.icon(
                  icon: const Icon(Icons.verified_outlined),
                  label: Text(context.t(inv.isCreditNote ? 'det.issueCredit' : 'det.issueInvoice')),
                  onPressed: canIssue(inv) ? _issue : null,
                )
              : MenuAnchor(
                  builder: (context, controller, _) => FilledButton.icon(
                    icon: const Icon(Icons.ios_share),
                    label: Text(context.t('det.export')),
                    onPressed: () => controller.isOpen ? controller.close() : controller.open(),
                  ),
                  menuChildren: [
                    MenuItemButton(
                      leadingIcon: const Icon(Icons.picture_as_pdf_outlined),
                      onPressed: () => _export(_Export.pdf),
                      child: Text(context.t('det.exportPdf')),
                    ),
                    MenuItemButton(
                      leadingIcon: const Icon(Icons.code),
                      onPressed: () => _export(_Export.ubl),
                      child: Text(context.t('det.exportUbl')),
                    ),
                    MenuItemButton(
                      leadingIcon: const Icon(Icons.code),
                      onPressed: () => _export(_Export.cii),
                      child: Text(context.t('det.exportCii')),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  static String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  static IconData _statusIcon(InvoiceStatus s) => switch (s) {
    InvoiceStatus.draft => Icons.edit_note,
    InvoiceStatus.issued => Icons.check_circle_outline,
    InvoiceStatus.sent => Icons.send_outlined,
    InvoiceStatus.rejected => Icons.block,
    InvoiceStatus.paid => Icons.task_alt,
  };
}

class _ValidationCard extends StatelessWidget {
  final List<ValidationIssue> issues;
  const _ValidationCard({required this.issues});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (issues.isEmpty) {
      return Card(
        child: ListTile(
          leading: Icon(Icons.verified, color: Colors.green.shade600),
          title: Text(context.t('det.valid')),
        ),
      );
    }
    return Card(
      child: Column(
        children: [
          for (final i in issues)
            ListTile(
              leading: Icon(
                i.blocking ? Icons.error_outline : Icons.info_outline,
                color: i.blocking ? scheme.error : scheme.tertiary,
              ),
              title: Text(context.t(i.messageKey, i.params)),
              subtitle: Text(i.rule),
            ),
        ],
      ),
    );
  }
}
