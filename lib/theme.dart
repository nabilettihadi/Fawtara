import 'package:flutter/material.dart';

import 'models.dart';

const brandColor = Color(0xFF1D4E89);

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(seedColor: brandColor, brightness: brightness);
  final radius = BorderRadius.circular(16);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: scheme.surface,
      surfaceTintColor: scheme.surfaceTint,
      titleTextStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    chipTheme: ChipThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4)),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
  );
}

/// Couleurs et icône d'un statut, lisibles en clair comme en sombre.
/// L'information n'est jamais portée par la couleur seule : un libellé et une icône l'accompagnent.
class StatusStyle {
  final Color foreground;
  final Color background;
  final IconData icon;
  const StatusStyle(this.foreground, this.background, this.icon);

  static StatusStyle of(BuildContext context, InvoiceStatus status, {bool overdue = false}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    StatusStyle make(MaterialColor c, IconData icon) =>
        StatusStyle(dark ? c.shade200 : c.shade800, dark ? c.shade900.withValues(alpha: 0.55) : c.shade50, icon);
    if (overdue) return make(Colors.red, Icons.warning_amber_rounded);
    return switch (status) {
      InvoiceStatus.draft => make(Colors.blueGrey, Icons.edit_note),
      InvoiceStatus.issued => make(Colors.blue, Icons.check_circle_outline),
      InvoiceStatus.sent => make(Colors.indigo, Icons.send_outlined),
      InvoiceStatus.rejected => make(Colors.deepOrange, Icons.block),
      InvoiceStatus.paid => make(Colors.green, Icons.task_alt),
    };
  }
}

/// Couleur d'accent par indicateur, adaptée au thème.
Color accent(BuildContext context, MaterialColor c) =>
    Theme.of(context).brightness == Brightness.dark ? c.shade200 : c.shade800;
