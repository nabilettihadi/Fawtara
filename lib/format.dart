import 'package:intl/intl.dart';

import 'models.dart';

String money(double v, String currency) => '${NumberFormat('#,##0.00', 'fr').format(v)} $currency';
String day(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

String statusText(InvoiceStatus s) => switch (s) {
  InvoiceStatus.draft => 'Brouillon',
  InvoiceStatus.issued => 'Émise',
  InvoiceStatus.sent => 'Transmise',
  InvoiceStatus.rejected => 'Rejetée',
  InvoiceStatus.paid => 'Payée',
};

String docLabel(Invoice inv) {
  if (inv.number.isNotEmpty) return inv.number;
  return inv.isCreditNote ? 'Avoir (brouillon)' : 'Brouillon';
}
