import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'l10n.dart';
import 'models.dart';

/// Montant avec séparateurs : « 1 234,50 MAD » (fr, ar) ou « 1,234.50 MAD » (en).
String money(double v, String currency, {String lang = 'fr'}) =>
    '${NumberFormat('#,##0.00', lang == 'en' ? 'en' : 'fr').format(v)} $currency';

String day(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

/// Numéro définitif, ou libellé « brouillon » traduit.
String docLabelIn(String lang, Invoice inv) {
  if (inv.number.isNotEmpty) return inv.number;
  return translate(lang, inv.isCreditNote ? 'doc.draftCredit' : 'doc.draftInvoice');
}

extension FormatContext on BuildContext {
  /// En arabe, le montant est isolé en gauche-à-droite (U+2066…U+2069) pour garder « -1 650,00 MAD ».
  String money(double v, String currency) {
    final m = _money(v, currency, lang: lang);
    return lang == 'ar' ? '\u2066$m\u2069' : m;
  }

  String status(InvoiceStatus s) => t('status.${s.name}');
  String docLabel(Invoice inv) => docLabelIn(lang, inv);
  String docType(Invoice inv) => t(inv.isCreditNote ? 'doc.creditNote' : 'doc.invoice');
  String country(String code) => t('country.$code');
}

const _money = money;
