import 'package:flutter/material.dart';

import '../format.dart';
import '../l10n.dart';
import '../mandates.dart';
import '../models.dart';
import '../settings.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'customers_screen.dart';
import 'invoice_detail_screen.dart';
import 'invoice_editor_screen.dart';
import 'settings_screen.dart';

enum _Filter { all, drafts, unpaid, overdue, credits }

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  static void newInvoice(BuildContext context) {
    final store = Store.instance;
    if (!store.companyReady || store.customers.isEmpty) {
      toast(context, context.t('inv.needSetup'));
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => const InvoiceEditorScreen()));
  }

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  _Filter _filter = _Filter.all;
  String _query = '';

  bool _matches(Store store, Invoice inv, DateTime today) {
    final ok = switch (_filter) {
      _Filter.all => true,
      _Filter.drafts => inv.status == InvoiceStatus.draft,
      _Filter.unpaid => store.outstanding(inv) > 0,
      _Filter.overdue => store.outstanding(inv) > 0 && inv.isOverdue(today),
      _Filter.credits => inv.isCreditNote,
    };
    if (!ok) return false;
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return inv.number.toLowerCase().contains(q) || inv.buyer.name.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    final settings = AppSettings.instance;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('inv.title'))),
      body: ListenableBuilder(
        listenable: Listenable.merge([store, settings]),
        builder: (context, _) {
          final today = DateTime.now();
          final list = store.invoices.where((i) => _matches(store, i, today)).toList();
          final showOnboarding =
              !settings.onboardingHidden && (!store.companyReady || store.customers.isEmpty || store.invoices.isEmpty);
          return CustomScrollView(
            slivers: [
              if (showOnboarding) const SliverToBoxAdapter(child: _Onboarding()),
              if (store.invoices.isNotEmpty) ...[
                SliverToBoxAdapter(child: _Dashboard(today: today)),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: SearchField(
                      hint: context.t('inv.searchHint'),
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
                        for (final (f, key) in const [
                          (_Filter.all, 'inv.filter.all'),
                          (_Filter.drafts, 'inv.filter.drafts'),
                          (_Filter.unpaid, 'inv.filter.unpaid'),
                          (_Filter.overdue, 'inv.filter.overdue'),
                          (_Filter.credits, 'inv.filter.credits'),
                        ])
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: FilterChip(
                              label: Text(context.t(key)),
                              selected: _filter == f,
                              onSelected: (_) => setState(() => _filter = f),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              if (store.invoices.isEmpty && !showOnboarding)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.receipt_long_outlined,
                    message: context.t('inv.empty'),
                    actionLabel: context.t('inv.new'),
                    onAction: () => InvoicesScreen.newInvoice(context),
                  ),
                ),
              if (store.invoices.isNotEmpty && list.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(child: Text(context.t('common.noResults'))),
                  ),
                ),
              SliverList.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(indent: 72),
                itemBuilder: (_, i) => _InvoiceTile(invoice: list[i], today: today),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-invoices',
        tooltip: context.t('inv.new'),
        icon: const Icon(Icons.add),
        label: Text(context.t('inv.fab')),
        onPressed: () => InvoicesScreen.newInvoice(context),
      ),
    );
  }
}

class _InvoiceTile extends StatelessWidget {
  final Invoice invoice;
  final DateTime today;
  const _InvoiceTile({required this.invoice, required this.today});

  @override
  Widget build(BuildContext context) {
    final inv = invoice;
    final store = Store.instance;
    final overdue = store.outstanding(inv) > 0 && inv.isOverdue(today);
    final amount = inv.sign * inv.totalGross;
    final scheme = Theme.of(context).colorScheme;
    void open() => Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailScreen(invoice: inv)));
    return Semantics(
      button: true,
      label: invoiceA11yLabel(context, inv, amount, overdue: overdue),
      excludeSemantics: true,
      onTap: open,
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: LayoutBuilder(
            builder: (context, c) {
              final avatar = CircleAvatar(
                backgroundColor: inv.isCreditNote ? scheme.tertiaryContainer : scheme.primaryContainer,
                foregroundColor: inv.isCreditNote ? scheme.onTertiaryContainer : scheme.onPrimaryContainer,
                child: Icon(inv.isCreditNote ? Icons.undo : Icons.receipt_long),
              );
              final info = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.docLabel(inv), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  Text(inv.buyer.name, style: TextStyle(color: scheme.onSurfaceVariant)),
                  Text(day(inv.issueDate), style: TextStyle(color: scheme.onSurfaceVariant)),
                ],
              );
              final money = Text(
                context.money(amount, inv.currency),
                style: const TextStyle(fontWeight: FontWeight.w700),
              );
              final badge = StatusBadge(status: inv.status, overdue: overdue);
              // Grande police ou écran étroit : montant et statut passent sous les informations.
              final stacked = c.maxWidth / MediaQuery.textScalerOf(context).scale(1) < 300;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  avatar,
                  const SizedBox(width: 16),
                  Expanded(
                    child: stacked
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              info,
                              const SizedBox(height: 6),
                              Wrap(spacing: 8, runSpacing: 4, children: [money, badge]),
                            ],
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: info),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [money, const SizedBox(height: 6), badge],
                              ),
                            ],
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Indicateurs clés : chiffre d'affaires du mois, reste à encaisser, retards.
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

    final tiles = [
      _Kpi(
        icon: Icons.trending_up,
        color: Theme.of(context).colorScheme.primary,
        label: context.t('dash.revenue'),
        value: context.money(revenue, cur),
        sub: context.t('dash.docs', {'n': month.length}),
      ),
      _Kpi(
        icon: Icons.hourglass_bottom,
        color: accent(context, Colors.orange),
        label: context.t('dash.outstanding'),
        value: context.money(unpaidTotal, cur),
        sub: context.t('dash.invoices', {'n': unpaid.length}),
      ),
      _Kpi(
        icon: Icons.warning_amber_rounded,
        color: accent(context, Colors.red),
        label: context.t('dash.overdue'),
        value: context.money(overdueTotal, cur),
        sub: context.t('dash.invoices', {'n': overdue.length}),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: LayoutBuilder(
        builder: (context, c) {
          // Trois colonnes si la place le permet (y compris avec grande police), sinon empilées.
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final perRow = c.maxWidth / scale >= 340 ? 3 : 1;
          if (perRow == 1) {
            return Column(
              children: [for (final t in tiles) Padding(padding: const EdgeInsets.only(bottom: 8), child: t)],
            );
          }
          // Hauteur commune aux trois cartes.
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < tiles.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: tiles[i]),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String sub;
  const _Kpi({required this.icon, required this.color, required this.label, required this.value, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label, $value, $sub',
      excludeSemantics: true,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 6),
              Text(label, maxLines: 2, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: color),
              ),
              Text(sub, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// Guide de démarrage en 3 étapes pour les nouveaux utilisateurs.
class _Onboarding extends StatelessWidget {
  const _Onboarding();

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    final scheme = Theme.of(context).colorScheme;
    final steps = [
      (store.companyReady, 'onb.company', Icons.storefront, () => SettingsScreen.openCompany(context)),
      (store.customers.isNotEmpty, 'onb.customer', Icons.person_add_alt_1, () => CustomersScreen.openForm(context)),
      (store.invoices.isNotEmpty, 'onb.invoice', Icons.receipt_long, () => InvoicesScreen.newInvoice(context)),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Card(
        color: scheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        context.t('onb.title'),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700, color: scheme.onPrimaryContainer),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => AppSettings.instance.setOnboardingHidden(true),
                    child: Text(context.t('onb.hide')),
                  ),
                ],
              ),
              for (final (i, (done, key, icon, action)) in steps.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: done ? scheme.primary : scheme.surface,
                    foregroundColor: done ? scheme.onPrimary : scheme.primary,
                    child: done ? const Icon(Icons.check) : Text('${i + 1}'),
                  ),
                  title: Text(
                    context.t(key),
                    style: TextStyle(
                      color: scheme.onPrimaryContainer,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  subtitle: Text(
                    context.t(done ? 'onb.done' : 'onb.todo'),
                    style: TextStyle(color: scheme.onPrimaryContainer.withValues(alpha: 0.8)),
                  ),
                  trailing: done ? null : Icon(icon, color: scheme.onPrimaryContainer),
                  onTap: done ? null : action,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
