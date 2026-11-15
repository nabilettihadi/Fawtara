import 'package:flutter/material.dart';

import 'format.dart';
import 'l10n.dart';
import 'models.dart';
import 'theme.dart';

/// Badge de statut : icône + libellé + couleur (jamais la couleur seule).
class StatusBadge extends StatelessWidget {
  final InvoiceStatus status;
  final bool overdue;
  const StatusBadge({super.key, required this.status, this.overdue = false});

  @override
  Widget build(BuildContext context) {
    final s = StatusStyle.of(context, status, overdue: overdue);
    final label = overdue ? context.t('status.overdue') : context.status(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: s.background, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(s.icon, size: 14, color: s.foreground),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(color: s.foreground, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// État vide avec explication et action principale.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState({super.key, required this.icon, required this.message, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: scheme.primaryContainer,
                child: Icon(icon, size: 36, color: scheme.onPrimaryContainer),
              ),
            ),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(onPressed: onAction, icon: const Icon(Icons.add), label: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Titre de section (annoncé comme en-tête aux lecteurs d'écran).
class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: Theme.of(context).colorScheme.primary, letterSpacing: 0.8, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

/// Drapeau décoratif, ignoré par les lecteurs d'écran (le nom du pays est lu à la place).
class Flag extends StatelessWidget {
  final String emoji;
  final double size;
  const Flag(this.emoji, {super.key, this.size = 24});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Text(emoji, style: TextStyle(fontSize: size)),
  );
}

/// Ligne libellé / montant pour les totaux.
class AmountRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasized;
  const AmountRow(this.label, this.value, {super.key, this.emphasized = false});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme;
    final style = emphasized ? base.titleLarge?.copyWith(fontWeight: FontWeight.w800) : base.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(label, style: style)),
            const SizedBox(width: 12),
            // Aligné en fin de ligne ; passe à la ligne avec une grande taille de police.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.6),
              child: Text(value, style: style, textAlign: TextAlign.end),
            ),
          ],
        ),
      ),
    );
  }
}

/// Initiales d'un nom pour un avatar.
String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.characters.first.toUpperCase();
  return (parts[0].characters.first + parts[1].characters.first).toUpperCase();
}

/// Message bref en bas d'écran.
void toast(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));

/// Libellé accessible complet d'une facture pour les lecteurs d'écran.
String invoiceA11yLabel(BuildContext context, Invoice inv, double amount, {bool overdue = false}) =>
    context.t('inv.a11y.item', {
      'doc': context.docType(inv),
      'number': context.docLabel(inv),
      'customer': inv.buyer.name,
      'amount': context.money(amount, inv.currency),
      'status': overdue ? context.t('status.overdue') : context.status(inv.status),
    });

/// Champ de recherche accessible (zone tactile de 48 px minimum, libellé lu par les lecteurs d'écran).
class SearchField extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  const SearchField({super.key, required this.hint, required this.onChanged});

  @override
  Widget build(BuildContext context) => TextField(
    onChanged: onChanged,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: hint,
      prefixIcon: const Icon(Icons.search),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
    ),
  );
}
