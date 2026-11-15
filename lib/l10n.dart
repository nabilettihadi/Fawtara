import 'package:flutter/widgets.dart';

import 'settings.dart';

/// Rend les réglages accessibles à tout l'arbre et reconstruit les widgets
/// dépendants quand la langue ou le thème change.
class AppScope extends InheritedNotifier<AppSettings> {
  const AppScope({super.key, required AppSettings settings, required super.child}) : super(notifier: settings);
}

extension L10nContext on BuildContext {
  String get lang => dependOnInheritedWidgetOfExactType<AppScope>()?.notifier?.lang ?? 'fr';

  /// Traduit [key] dans la langue courante ; `{nom}` est remplacé par params['nom'].
  String t(String key, [Map<String, Object?> params = const {}]) => translate(lang, key, params);
}

String translate(String lang, String key, [Map<String, Object?> params = const {}]) {
  final entry = strings[key];
  var s = entry?[lang] ?? entry?['fr'] ?? key;
  params.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  return s;
}

/// Toutes les chaînes de l'interface. Chaque clé doit exister en fr, en et ar
/// (vérifié par test/l10n_test.dart).
const Map<String, Map<String, String>> strings = {
  // Navigation
  'nav.invoices': {'fr': 'Factures', 'en': 'Invoices', 'ar': 'الفواتير'},
  'nav.customers': {'fr': 'Clients', 'en': 'Customers', 'ar': 'الزبناء'},
  'nav.products': {'fr': 'Catalogue', 'en': 'Catalog', 'ar': 'الكتالوج'},
  'nav.reporting': {'fr': 'E-reporting', 'en': 'E-reporting', 'ar': 'التصريح'},
  'nav.settings': {'fr': 'Réglages', 'en': 'Settings', 'ar': 'الإعدادات'},

  // Commun
  'common.save': {'fr': 'Enregistrer', 'en': 'Save', 'ar': 'حفظ'},
  'common.cancel': {'fr': 'Annuler', 'en': 'Cancel', 'ar': 'إلغاء'},
  'common.delete': {'fr': 'Supprimer', 'en': 'Delete', 'ar': 'حذف'},
  'common.edit': {'fr': 'Modifier', 'en': 'Edit', 'ar': 'تعديل'},
  'common.add': {'fr': 'Ajouter', 'en': 'Add', 'ar': 'إضافة'},
  'common.search': {'fr': 'Rechercher', 'en': 'Search', 'ar': 'بحث'},
  'common.required': {'fr': 'Obligatoire', 'en': 'Required', 'ar': 'إجباري'},
  'common.noResults': {'fr': 'Aucun résultat', 'en': 'No results', 'ar': 'لا توجد نتائج'},
  'common.copied': {'fr': 'Copié dans le presse-papiers', 'en': 'Copied to clipboard', 'ar': 'تم النسخ'},
  'common.saved': {'fr': 'Enregistré', 'en': 'Saved', 'ar': 'تم الحفظ'},
  'common.copy': {'fr': 'Copier', 'en': 'Copy', 'ar': 'نسخ'},
  'common.share': {'fr': 'Partager', 'en': 'Share', 'ar': 'مشاركة'},
  'common.back': {'fr': 'Retour', 'en': 'Back', 'ar': 'رجوع'},
  'common.more': {'fr': 'Plus d\'actions', 'en': 'More actions', 'ar': 'إجراءات أخرى'},
  'common.confirmDelete': {'fr': 'Supprimer définitivement ?', 'en': 'Delete permanently?', 'ar': 'حذف نهائي؟'},

  // Statuts
  'status.draft': {'fr': 'Brouillon', 'en': 'Draft', 'ar': 'مسودة'},
  'status.issued': {'fr': 'Émise', 'en': 'Issued', 'ar': 'صادرة'},
  'status.sent': {'fr': 'Transmise', 'en': 'Sent', 'ar': 'مُرسلة'},
  'status.rejected': {'fr': 'Rejetée', 'en': 'Rejected', 'ar': 'مرفوضة'},
  'status.paid': {'fr': 'Payée', 'en': 'Paid', 'ar': 'مدفوعة'},
  'status.overdue': {'fr': 'En retard', 'en': 'Overdue', 'ar': 'متأخرة'},
  'doc.invoice': {'fr': 'Facture', 'en': 'Invoice', 'ar': 'فاتورة'},
  'doc.creditNote': {'fr': 'Avoir', 'en': 'Credit note', 'ar': 'إشعار دائن'},
  'doc.draftInvoice': {'fr': 'Facture (brouillon)', 'en': 'Invoice (draft)', 'ar': 'فاتورة (مسودة)'},
  'doc.draftCredit': {'fr': 'Avoir (brouillon)', 'en': 'Credit note (draft)', 'ar': 'إشعار دائن (مسودة)'},

  // Factures
  'inv.title': {'fr': 'Factures', 'en': 'Invoices', 'ar': 'الفواتير'},
  'inv.new': {'fr': 'Nouvelle facture', 'en': 'New invoice', 'ar': 'فاتورة جديدة'},
  'inv.fab': {'fr': 'Facture', 'en': 'Invoice', 'ar': 'فاتورة'},
  'inv.searchHint': {'fr': 'N° ou client', 'en': 'Number or customer', 'ar': 'الرقم أو الزبون'},
  'inv.filter.all': {'fr': 'Toutes', 'en': 'All', 'ar': 'الكل'},
  'inv.filter.drafts': {'fr': 'Brouillons', 'en': 'Drafts', 'ar': 'المسودات'},
  'inv.filter.unpaid': {'fr': 'Impayées', 'en': 'Unpaid', 'ar': 'غير مدفوعة'},
  'inv.filter.overdue': {'fr': 'En retard', 'en': 'Overdue', 'ar': 'متأخرة'},
  'inv.filter.credits': {'fr': 'Avoirs', 'en': 'Credit notes', 'ar': 'الإشعارات الدائنة'},
  'inv.empty': {'fr': 'Aucune facture pour le moment.', 'en': 'No invoices yet.', 'ar': 'لا توجد فواتير بعد.'},
  'inv.needSetup': {
    'fr': 'Renseignez votre société et ajoutez au moins un client.',
    'en': 'Set up your company and add at least one customer.',
    'ar': 'أدخل معلومات شركتك وأضف زبونًا واحدًا على الأقل.',
  },
  'inv.a11y.item': {
    'fr': '{doc} {number}, {customer}, {amount}, {status}',
    'en': '{doc} {number}, {customer}, {amount}, {status}',
    'ar': '{doc} {number}، {customer}، {amount}، {status}',
  },

  // Tableau de bord
  'dash.revenue': {'fr': 'CA HT du mois', 'en': 'Revenue this month', 'ar': 'رقم المعاملات هذا الشهر'},
  'dash.outstanding': {'fr': 'À encaisser', 'en': 'Outstanding', 'ar': 'المبالغ المستحقة'},
  'dash.overdue': {'fr': 'En retard', 'en': 'Overdue', 'ar': 'متأخرة'},
  'dash.docs': {'fr': '{n} doc.', 'en': '{n} doc.', 'ar': '{n} وثيقة'},
  'dash.invoices': {'fr': '{n} fact.', 'en': '{n} inv.', 'ar': '{n} فاتورة'},

  // Démarrage
  'onb.title': {'fr': 'Bien démarrer', 'en': 'Getting started', 'ar': 'لنبدأ'},
  'onb.company': {'fr': 'Renseigner ma société', 'en': 'Set up my company', 'ar': 'إدخال معلومات شركتي'},
  'onb.customer': {'fr': 'Ajouter un client', 'en': 'Add a customer', 'ar': 'إضافة زبون'},
  'onb.invoice': {'fr': 'Créer ma première facture', 'en': 'Create my first invoice', 'ar': 'إنشاء أول فاتورة'},
  'onb.hide': {'fr': 'Masquer', 'en': 'Hide', 'ar': 'إخفاء'},
  'onb.done': {'fr': 'Étape terminée', 'en': 'Step done', 'ar': 'تمت الخطوة'},
  'onb.todo': {'fr': 'Étape à faire', 'en': 'Step to do', 'ar': 'خطوة متبقية'},

  // Éditeur
  'ed.editDraft': {'fr': 'Modifier le brouillon', 'en': 'Edit draft', 'ar': 'تعديل المسودة'},
  'ed.editCredit': {'fr': 'Modifier l\'avoir', 'en': 'Edit credit note', 'ar': 'تعديل الإشعار الدائن'},
  'ed.customer': {'fr': 'Client', 'en': 'Customer', 'ar': 'الزبون'},
  'ed.issueDate': {'fr': 'Émise le {d}', 'en': 'Issued {d}', 'ar': 'تاريخ الإصدار {d}'},
  'ed.dueDate': {'fr': 'Échéance {d}', 'en': 'Due {d}', 'ar': 'تاريخ الاستحقاق {d}'},
  'ed.reference': {
    'fr': 'Référence client / bon de commande',
    'en': 'Customer reference / PO number',
    'ar': 'مرجع الزبون / سند الطلب',
  },
  'ed.currency': {'fr': 'Devise', 'en': 'Currency', 'ar': 'العملة'},
  'ed.line': {'fr': 'Désignation ligne {n}', 'en': 'Line {n} description', 'ar': 'وصف السطر {n}'},
  'ed.qty': {'fr': 'Qté', 'en': 'Qty', 'ar': 'الكمية'},
  'ed.unitPrice': {'fr': 'Prix unitaire HT', 'en': 'Unit price (excl. tax)', 'ar': 'ثمن الوحدة دون ضريبة'},
  'ed.vat': {'fr': 'TVA', 'en': 'VAT', 'ar': 'الضريبة'},
  'ed.lineTotal': {'fr': 'Total HT : {v}', 'en': 'Net total: {v}', 'ar': 'المجموع دون ضريبة: {v}'},
  'ed.removeLine': {'fr': 'Supprimer la ligne {n}', 'en': 'Remove line {n}', 'ar': 'حذف السطر {n}'},
  'ed.addLine': {'fr': 'Ligne vide', 'en': 'Blank line', 'ar': 'سطر فارغ'},
  'ed.fromCatalog': {'fr': 'Depuis le catalogue', 'en': 'From catalog', 'ar': 'من الكتالوج'},
  'ed.catalogEmpty': {
    'fr': 'Catalogue vide. Ajoutez vos produits dans l\'onglet Catalogue.',
    'en': 'Catalog is empty. Add products in the Catalog tab.',
    'ar': 'الكتالوج فارغ. أضف منتجاتك في تبويب الكتالوج.',
  },
  'ed.note': {
    'fr': 'Note (mentions, conditions de paiement)',
    'en': 'Note (legal mentions, payment terms)',
    'ar': 'ملاحظة (البيانات القانونية، شروط الأداء)',
  },
  'ed.saveDraft': {'fr': 'Enregistrer le brouillon', 'en': 'Save draft', 'ar': 'حفظ المسودة'},
  'ed.creditOf': {
    'fr': 'Avoir sur la facture {n}',
    'en': 'Credit note for invoice {n}',
    'ar': 'إشعار دائن للفاتورة {n}',
  },
  'ed.creditHint': {
    'fr': 'Ajustez les quantités pour un avoir partiel.',
    'en': 'Adjust quantities for a partial credit note.',
    'ar': 'عدّل الكميات للحصول على إشعار دائن جزئي.',
  },
  'ed.vatOn': {'fr': 'TVA {r} % sur {b}', 'en': 'VAT {r}% on {b}', 'ar': 'ضريبة {r}٪ على {b}'},
  'tot.net': {'fr': 'Total HT', 'en': 'Net total', 'ar': 'المجموع دون ضريبة'},
  'tot.vat': {'fr': 'Total TVA', 'en': 'Total VAT', 'ar': 'مجموع الضريبة'},
  'tot.gross': {'fr': 'Total TTC', 'en': 'Total incl. VAT', 'ar': 'المجموع مع الضريبة'},

  // Détail
  'det.issue': {'fr': 'Émettre', 'en': 'Issue', 'ar': 'إصدار'},
  'det.issueInvoice': {'fr': 'Émettre la facture', 'en': 'Issue invoice', 'ar': 'إصدار الفاتورة'},
  'det.issueCredit': {'fr': 'Émettre l\'avoir', 'en': 'Issue credit note', 'ar': 'إصدار الإشعار الدائن'},
  'det.issueConfirm': {
    'fr':
        'Un numéro définitif sera attribué. Le document ne pourra plus être modifié : '
        'toute correction se fera par un avoir.',
    'en':
        'A final number will be assigned. The document can no longer be changed: '
        'corrections are made with a credit note.',
    'ar': 'سيُمنح رقم نهائي ولن يمكن تعديل الوثيقة بعد ذلك، وأي تصحيح يتم بإشعار دائن.',
  },
  'det.duplicate': {'fr': 'Dupliquer', 'en': 'Duplicate', 'ar': 'نسخ الفاتورة'},
  'det.createCredit': {'fr': 'Créer un avoir', 'en': 'Create credit note', 'ar': 'إنشاء إشعار دائن'},
  'det.deleteDraft': {'fr': 'Supprimer le brouillon', 'en': 'Delete draft', 'ar': 'حذف المسودة'},
  'det.valid': {
    'fr': 'Conforme aux contrôles EN 16931 de base',
    'en': 'Passes core EN 16931 checks',
    'ar': 'مطابقة للمراقبات الأساسية EN 16931',
  },
  'det.particular': {'fr': 'Particulier', 'en': 'Individual', 'ar': 'شخص ذاتي'},
  'det.dates': {'fr': 'Émise le {i} · Échéance {d}', 'en': 'Issued {i} · Due {d}', 'ar': 'صدرت في {i} · تستحق في {d}'},
  'det.transmission': {'fr': 'Transmission : {p}', 'en': 'Transmission: {p}', 'ar': 'الإرسال: {p}'},
  'det.formats': {'fr': 'Formats : {f}', 'en': 'Formats: {f}', 'ar': 'الصيغ: {f}'},
  'det.export': {'fr': 'Exporter', 'en': 'Export', 'ar': 'تصدير'},
  'det.exportUbl': {'fr': 'XML UBL (Peppol)', 'en': 'UBL XML (Peppol)', 'ar': 'XML UBL (Peppol)'},
  'det.exportCii': {'fr': 'XML CII (France)', 'en': 'CII XML (France)', 'ar': 'XML CII (فرنسا)'},
  'det.exportPdf': {'fr': 'PDF', 'en': 'PDF', 'ar': 'PDF'},
  'det.viewXml': {'fr': 'Voir le XML', 'en': 'View XML', 'ar': 'عرض XML'},
  'det.markAs': {'fr': 'Marquer comme', 'en': 'Mark as', 'ar': 'تحديد كـ'},
  'det.credits': {'fr': 'Avoirs émis', 'en': 'Issued credit notes', 'ar': 'الإشعارات الدائنة الصادرة'},
  'det.remaining': {'fr': 'Reste à encaisser : {v}', 'en': 'Outstanding: {v}', 'ar': 'المبلغ المتبقي: {v}'},
  'det.lines': {'fr': 'Lignes', 'en': 'Lines', 'ar': 'الأسطر'},

  // Catégories e-reporting
  'cat.domesticB2B': {
    'fr': 'B2B domestique (e-invoicing)',
    'en': 'Domestic B2B (e-invoicing)',
    'ar': 'B2B داخلي (فوترة إلكترونية)',
  },
  'cat.b2c': {'fr': 'B2C (e-reporting)', 'en': 'B2C (e-reporting)', 'ar': 'B2C (تصريح إلكتروني)'},
  'cat.crossBorderB2B': {
    'fr': 'B2B international (e-reporting)',
    'en': 'Cross-border B2B (e-reporting)',
    'ar': 'B2B دولي (تصريح إلكتروني)',
  },

  // E-reporting
  'rep.title': {'fr': 'E-reporting', 'en': 'E-reporting', 'ar': 'التصريح الإلكتروني'},
  'rep.prev': {'fr': 'Mois précédent', 'en': 'Previous month', 'ar': 'الشهر السابق'},
  'rep.next': {'fr': 'Mois suivant', 'en': 'Next month', 'ar': 'الشهر التالي'},
  'rep.empty': {
    'fr': 'Aucune facture émise sur cette période.',
    'en': 'No invoices issued in this period.',
    'ar': 'لا توجد فواتير صادرة في هذه الفترة.',
  },
  'rep.line': {'fr': 'TVA {r} % · {n} document(s)', 'en': 'VAT {r}% · {n} document(s)', 'ar': 'ضريبة {r}٪ · {n} وثيقة'},
  'rep.net': {'fr': 'HT {v}', 'en': 'Net {v}', 'ar': 'دون ضريبة {v}'},
  'rep.vat': {'fr': 'TVA {v}', 'en': 'VAT {v}', 'ar': 'الضريبة {v}'},
  'rep.copyJson': {
    'fr': 'Copier les données e-reporting (JSON)',
    'en': 'Copy e-reporting data (JSON)',
    'ar': 'نسخ بيانات التصريح (JSON)',
  },
  'rep.help': {
    'fr':
        'Le B2B domestique est couvert par la facture électronique. Les ventes B2C et internationales '
        'sont à transmettre en e-reporting via votre plateforme agréée.',
    'en':
        'Domestic B2B is covered by e-invoicing. B2C and cross-border sales must be sent as '
        'e-reporting through your certified platform.',
    'ar': 'المعاملات B2B الداخلية تغطيها الفوترة الإلكترونية. أما مبيعات B2C والمبيعات الدولية فيجب التصريح بها عبر منصتك المعتمدة.',
  },

  // Clients
  'cust.title': {'fr': 'Clients', 'en': 'Customers', 'ar': 'الزبناء'},
  'cust.new': {'fr': 'Nouveau client', 'en': 'New customer', 'ar': 'زبون جديد'},
  'cust.edit': {'fr': 'Modifier le client', 'en': 'Edit customer', 'ar': 'تعديل الزبون'},
  'cust.empty': {
    'fr': 'Aucun client. Ajoutez-en un avec le bouton +.',
    'en': 'No customers. Add one with the + button.',
    'ar': 'لا يوجد زبناء. أضف زبونًا بالزر +.',
  },
  'cust.b2b': {'fr': 'Entreprise · {id}', 'en': 'Business · {id}', 'ar': 'شركة · {id}'},
  'cust.b2c': {'fr': 'Particulier (B2C)', 'en': 'Individual (B2C)', 'ar': 'شخص ذاتي (B2C)'},
  'cust.due': {'fr': 'Doit {v}', 'en': 'Owes {v}', 'ar': 'عليه {v}'},
  'cust.add': {'fr': 'Ajouter un client', 'en': 'Add customer', 'ar': 'إضافة زبون'},

  // Formulaire société / client
  'pf.company': {'fr': 'Ma société', 'en': 'My company', 'ar': 'شركتي'},
  'pf.name': {'fr': 'Raison sociale / Nom', 'en': 'Company / Name', 'ar': 'الاسم التجاري / الاسم'},
  'pf.vat': {'fr': 'N° TVA / ICE / NIF', 'en': 'VAT / Tax ID', 'ar': 'رقم الضريبة / ICE'},
  'pf.vatHelp': {
    'fr': 'Laisser vide pour un particulier (B2C)',
    'en': 'Leave empty for an individual (B2C)',
    'ar': 'اتركه فارغًا إذا كان شخصًا ذاتيًا (B2C)',
  },
  'pf.reg': {
    'fr': 'N° d\'immatriculation (RC, SIREN...)',
    'en': 'Registration no.',
    'ar': 'رقم التسجيل (السجل التجاري...)',
  },
  'pf.street': {'fr': 'Adresse', 'en': 'Address', 'ar': 'العنوان'},
  'pf.zip': {'fr': 'Code postal', 'en': 'Postal code', 'ar': 'الرمز البريدي'},
  'pf.city': {'fr': 'Ville', 'en': 'City', 'ar': 'المدينة'},
  'pf.country': {'fr': 'Pays', 'en': 'Country', 'ar': 'البلد'},
  'pf.email': {'fr': 'E-mail', 'en': 'Email', 'ar': 'البريد الإلكتروني'},
  'pf.einvoice': {
    'fr': 'Adresse de facturation électronique',
    'en': 'E-invoicing address',
    'ar': 'عنوان الفوترة الإلكترونية',
  },
  'pf.scheme': {'fr': 'Type d\'identifiant (EAS)', 'en': 'Identifier type (EAS)', 'ar': 'نوع المعرّف (EAS)'},
  'pf.endpoint': {'fr': 'Identifiant de réception', 'en': 'Receiving identifier', 'ar': 'معرّف الاستقبال'},
  'pf.endpointHelp': {
    'fr': 'Vide = utilise l\'e-mail',
    'en': 'Empty = use email',
    'ar': 'فارغ = استعمال البريد الإلكتروني',
  },
  'pf.bank': {'fr': 'Coordonnées bancaires', 'en': 'Bank details', 'ar': 'المعلومات البنكية'},
  'pf.iban': {'fr': 'IBAN ou RIB', 'en': 'IBAN or bank account', 'ar': 'IBAN أو RIB'},
  'pf.bic': {'fr': 'BIC / SWIFT', 'en': 'BIC / SWIFT', 'ar': 'BIC / SWIFT'},
  'pf.ibanInvalid': {'fr': 'IBAN invalide', 'en': 'Invalid IBAN', 'ar': 'IBAN غير صالح'},
  'pf.identity': {'fr': 'Identité', 'en': 'Identity', 'ar': 'الهوية'},

  // Catalogue
  'prod.title': {'fr': 'Catalogue', 'en': 'Catalog', 'ar': 'الكتالوج'},
  'prod.new': {'fr': 'Nouveau produit / service', 'en': 'New product / service', 'ar': 'منتج / خدمة جديدة'},
  'prod.edit': {'fr': 'Modifier le produit', 'en': 'Edit product', 'ar': 'تعديل المنتج'},
  'prod.empty': {
    'fr': 'Ajoutez les produits et services que vous facturez souvent.',
    'en': 'Add the products and services you invoice often.',
    'ar': 'أضف المنتجات والخدمات التي تفوترها كثيرًا.',
  },
  'prod.name': {'fr': 'Désignation', 'en': 'Description', 'ar': 'الوصف'},
  'prod.unit': {'fr': 'Unité', 'en': 'Unit', 'ar': 'الوحدة'},
  'prod.add': {'fr': 'Ajouter un produit', 'en': 'Add product', 'ar': 'إضافة منتج'},
  'unit.C62': {'fr': 'Unité', 'en': 'Unit', 'ar': 'وحدة'},
  'unit.HUR': {'fr': 'Heure', 'en': 'Hour', 'ar': 'ساعة'},
  'unit.DAY': {'fr': 'Jour', 'en': 'Day', 'ar': 'يوم'},
  'unit.MON': {'fr': 'Mois', 'en': 'Month', 'ar': 'شهر'},
  'unit.KGM': {'fr': 'Kilogramme', 'en': 'Kilogram', 'ar': 'كيلوغرام'},
  'unit.LTR': {'fr': 'Litre', 'en': 'Litre', 'ar': 'لتر'},

  // Réglages
  'set.title': {'fr': 'Réglages', 'en': 'Settings', 'ar': 'الإعدادات'},
  'set.company': {'fr': 'Ma société', 'en': 'My company', 'ar': 'شركتي'},
  'set.companyMissing': {'fr': 'À renseigner', 'en': 'Not set', 'ar': 'غير محدد'},
  'set.preferences': {'fr': 'Préférences', 'en': 'Preferences', 'ar': 'التفضيلات'},
  'set.language': {'fr': 'Langue', 'en': 'Language', 'ar': 'اللغة'},
  'set.theme': {'fr': 'Apparence', 'en': 'Appearance', 'ar': 'المظهر'},
  'set.theme.system': {'fr': 'Système', 'en': 'System', 'ar': 'النظام'},
  'set.theme.light': {'fr': 'Clair', 'en': 'Light', 'ar': 'فاتح'},
  'set.theme.dark': {'fr': 'Sombre', 'en': 'Dark', 'ar': 'داكن'},
  'set.paymentDays': {
    'fr': 'Délai de paiement par défaut',
    'en': 'Default payment terms',
    'ar': 'أجل الأداء الافتراضي',
  },
  'set.days': {'fr': '{n} jours', 'en': '{n} days', 'ar': '{n} يومًا'},
  'set.compliance': {'fr': 'Conformité', 'en': 'Compliance', 'ar': 'المطابقة'},
  'set.mandates': {'fr': 'Obligations par pays', 'en': 'Mandates by country', 'ar': 'الالتزامات حسب البلد'},
  'set.mandatesSub': {'fr': '{n} pays suivis', 'en': '{n} countries tracked', 'ar': '{n} بلدًا'},
  'set.data': {'fr': 'Données', 'en': 'Data', 'ar': 'البيانات'},
  'set.backup': {'fr': 'Exporter une sauvegarde', 'en': 'Export a backup', 'ar': 'تصدير نسخة احتياطية'},
  'set.backupSub': {
    'fr': 'Fichier JSON avec société, clients, catalogue et factures',
    'en': 'JSON file with company, customers, catalog and invoices',
    'ar': 'ملف JSON يضم الشركة والزبناء والكتالوج والفواتير',
  },
  'set.restore': {'fr': 'Restaurer une sauvegarde', 'en': 'Restore a backup', 'ar': 'استرجاع نسخة احتياطية'},
  'set.restoreHint': {
    'fr': 'Collez le contenu du fichier de sauvegarde. Les données actuelles seront remplacées.',
    'en': 'Paste the backup file content. Current data will be replaced.',
    'ar': 'الصق محتوى ملف النسخة الاحتياطية. ستُستبدل البيانات الحالية.',
  },
  'set.restoreDone': {'fr': 'Sauvegarde restaurée', 'en': 'Backup restored', 'ar': 'تم استرجاع النسخة الاحتياطية'},
  'set.restoreError': {
    'fr': 'Fichier de sauvegarde invalide',
    'en': 'Invalid backup file',
    'ar': 'ملف نسخة احتياطية غير صالح',
  },
  'set.restoreAction': {'fr': 'Restaurer', 'en': 'Restore', 'ar': 'استرجاع'},
  'set.about': {'fr': 'À propos', 'en': 'About', 'ar': 'حول التطبيق'},
  'set.aboutText': {
    'fr':
        'Fawtara génère des factures EN 16931 (UBL, CII) et prépare l\'e-reporting. '
        'Vérifiez toujours les obligations auprès de l\'administration fiscale de votre pays.',
    'en':
        'Fawtara creates EN 16931 invoices (UBL, CII) and prepares e-reporting. '
        'Always check obligations with your country\'s tax authority.',
    'ar':
        'يُنشئ فوترة فواتير وفق EN 16931 (UBL وCII) ويحضّر التصريح الإلكتروني. '
        'تحقق دائمًا من الالتزامات لدى الإدارة الضريبية في بلدك.',
  },

  // Pays
  'man.title': {'fr': 'Obligations par pays', 'en': 'Mandates by country', 'ar': 'الالتزامات حسب البلد'},
  'man.all': {'fr': 'Tous', 'en': 'All', 'ar': 'الكل'},
  'man.inForce': {'fr': 'En vigueur', 'en': 'In force', 'ar': 'سارية'},
  'man.phasingIn': {'fr': 'Déploiement en cours', 'en': 'Phasing in', 'ar': 'قيد التطبيق التدريجي'},
  'man.planned': {'fr': 'Prévu', 'en': 'Planned', 'ar': 'مُقرّرة'},
  'man.model': {'fr': 'Modèle', 'en': 'Model', 'ar': 'النموذج'},
  'man.formats': {'fr': 'Formats', 'en': 'Formats', 'ar': 'الصيغ'},
  'man.platform': {'fr': 'Plateforme', 'en': 'Platform', 'ar': 'المنصة'},
  'man.reporting': {'fr': 'E-reporting', 'en': 'E-reporting', 'ar': 'التصريح'},
  'man.vat': {'fr': 'TVA', 'en': 'VAT', 'ar': 'الضريبة'},
  'man.timeline': {'fr': 'Calendrier', 'en': 'Timeline', 'ar': 'الجدول الزمني'},
  'man.disclaimer': {
    'fr':
        'Informations revues en {d}. Les calendriers évoluent souvent : vérifiez toujours auprès de '
        'l\'administration fiscale du pays. Détails réglementaires en français.',
    'en':
        'Reviewed in {d}. Timelines change often: always check with the country\'s tax authority. '
        'Regulatory details are in French.',
    'ar':
        'آخر مراجعة: {d}. تتغير الآجال كثيرًا، فتحقق دائمًا لدى الإدارة الضريبية للبلد. التفاصيل التنظيمية بالفرنسية.',
  },

  // Validation
  'val.BR-02': {
    'fr': 'Numéro de facture obligatoire.',
    'en': 'Invoice number is required.',
    'ar': 'رقم الفاتورة إجباري.',
  },
  'val.BR-05': {
    'fr': 'Code devise ISO 4217 invalide.',
    'en': 'Invalid ISO 4217 currency code.',
    'ar': 'رمز العملة غير صالح.',
  },
  'val.DUE': {
    'fr': 'L\'échéance est antérieure à la date d\'émission.',
    'en': 'Due date is before the issue date.',
    'ar': 'تاريخ الاستحقاق قبل تاريخ الإصدار.',
  },
  'val.BR-06': {
    'fr': 'Raison sociale du vendeur obligatoire.',
    'en': 'Seller name is required.',
    'ar': 'اسم البائع إجباري.',
  },
  'val.BR-09': {'fr': 'Pays du vendeur obligatoire.', 'en': 'Seller country is required.', 'ar': 'بلد البائع إجباري.'},
  'val.BR-S-02': {
    'fr': 'N° TVA / ICE du vendeur obligatoire.',
    'en': 'Seller VAT ID is required.',
    'ar': 'الرقم الضريبي للبائع إجباري.',
  },
  'val.PEPPOL-R020': {
    'fr': 'Adresse électronique du vendeur obligatoire.',
    'en': 'Seller electronic address is required.',
    'ar': 'العنوان الإلكتروني للبائع إجباري.',
  },
  'val.BR-07': {'fr': 'Nom du client obligatoire.', 'en': 'Customer name is required.', 'ar': 'اسم الزبون إجباري.'},
  'val.BR-11': {'fr': 'Pays du client obligatoire.', 'en': 'Customer country is required.', 'ar': 'بلد الزبون إجباري.'},
  'val.PEPPOL-R010': {
    'fr': 'Adresse électronique du client obligatoire en B2B.',
    'en': 'Customer electronic address is required for B2B.',
    'ar': 'العنوان الإلكتروني للزبون إجباري في B2B.',
  },
  'val.XB': {
    'fr': 'Vente B2C internationale : à déclarer en e-reporting dans certains pays.',
    'en': 'Cross-border B2C sale: must be e-reported in some countries.',
    'ar': 'بيع B2C دولي: يجب التصريح به في بعض البلدان.',
  },
  'val.BR-16': {
    'fr': 'Au moins une ligne est requise.',
    'en': 'At least one line is required.',
    'ar': 'يجب إدخال سطر واحد على الأقل.',
  },
  'val.BR-25': {
    'fr': 'Ligne {n} : désignation obligatoire.',
    'en': 'Line {n}: description required.',
    'ar': 'السطر {n}: الوصف إجباري.',
  },
  'val.BR-22': {
    'fr': 'Ligne {n} : quantité obligatoire.',
    'en': 'Line {n}: quantity required.',
    'ar': 'السطر {n}: الكمية إجبارية.',
  },
  'val.BR-27': {
    'fr': 'Ligne {n} : le prix ne peut pas être négatif.',
    'en': 'Line {n}: price cannot be negative.',
    'ar': 'السطر {n}: لا يمكن أن يكون الثمن سالبًا.',
  },
  'val.BR-S-05': {
    'fr': 'Ligne {n} : taux de TVA invalide.',
    'en': 'Line {n}: invalid VAT rate.',
    'ar': 'السطر {n}: نسبة ضريبة غير صالحة.',
  },
  'val.BR-CO': {
    'fr': 'Le total est négatif : utilisez un avoir.',
    'en': 'Total is negative: use a credit note.',
    'ar': 'المجموع سالب: استعمل إشعارًا دائنًا.',
  },
  'val.BR-55': {
    'fr': 'Un avoir doit référencer la facture d\'origine.',
    'en': 'A credit note must reference the original invoice.',
    'ar': 'يجب أن يشير الإشعار الدائن إلى الفاتورة الأصلية.',
  },
  'val.IBAN': {
    'fr': 'L\'IBAN du vendeur est invalide (clé de contrôle).',
    'en': 'Seller IBAN is invalid (check digits).',
    'ar': 'IBAN البائع غير صالح.',
  },
  'val.BT-84': {
    'fr': 'Aucun IBAN / RIB : ajoutez-le dans Réglages › Ma société.',
    'en': 'No IBAN: add it in Settings › My company.',
    'ar': 'لا يوجد IBAN: أضفه في الإعدادات › شركتي.',
  },

  // PDF
  'pdf.invoice': {'fr': 'FACTURE', 'en': 'INVOICE', 'ar': 'FACTURE'},
  'pdf.creditNote': {'fr': 'AVOIR', 'en': 'CREDIT NOTE', 'ar': 'AVOIR'},
  'pdf.number': {'fr': 'N° {n}', 'en': 'No. {n}', 'ar': 'N° {n}'},
  'pdf.date': {'fr': 'Date : {d}', 'en': 'Date: {d}', 'ar': 'Date : {d}'},
  'pdf.due': {'fr': 'Échéance : {d}', 'en': 'Due date: {d}', 'ar': 'Échéance : {d}'},
  'pdf.origin': {'fr': 'Facture d\'origine : {n}', 'en': 'Original invoice: {n}', 'ar': 'Facture d\'origine : {n}'},
  'pdf.ref': {'fr': 'Réf. client : {r}', 'en': 'Customer ref.: {r}', 'ar': 'Réf. client : {r}'},
  'pdf.seller': {'fr': 'ÉMETTEUR', 'en': 'FROM', 'ar': 'ÉMETTEUR'},
  'pdf.buyer': {'fr': 'CLIENT', 'en': 'BILL TO', 'ar': 'CLIENT'},
  'pdf.vatId': {'fr': 'TVA / ICE : {v}', 'en': 'VAT ID: {v}', 'ar': 'TVA / ICE : {v}'},
  'pdf.regId': {'fr': 'Immatriculation : {v}', 'en': 'Registration: {v}', 'ar': 'Immatriculation : {v}'},
  'pdf.col.desc': {'fr': 'Désignation', 'en': 'Description', 'ar': 'Désignation'},
  'pdf.col.qty': {'fr': 'Qté', 'en': 'Qty', 'ar': 'Qté'},
  'pdf.col.price': {'fr': 'Prix unit. HT', 'en': 'Unit price', 'ar': 'Prix unit. HT'},
  'pdf.col.vat': {'fr': 'TVA', 'en': 'VAT', 'ar': 'TVA'},
  'pdf.col.total': {'fr': 'Total HT', 'en': 'Net amount', 'ar': 'Total HT'},
  'pdf.vatOn': {'fr': 'TVA {r} % sur {b}', 'en': 'VAT {r}% on {b}', 'ar': 'TVA {r} % sur {b}'},
  'pdf.net': {'fr': 'Total HT', 'en': 'Net total', 'ar': 'Total HT'},
  'pdf.vat': {'fr': 'Total TVA', 'en': 'Total VAT', 'ar': 'Total TVA'},
  'pdf.payable': {'fr': 'Net à payer TTC', 'en': 'Amount due', 'ar': 'Net à payer TTC'},
  'pdf.creditTotal': {'fr': 'Total avoir TTC', 'en': 'Credit total', 'ar': 'Total avoir TTC'},
  'pdf.transfer': {'fr': 'Paiement par virement', 'en': 'Payment by bank transfer', 'ar': 'Paiement par virement'},
  'pdf.iban': {'fr': 'IBAN / RIB : {v}', 'en': 'IBAN: {v}', 'ar': 'IBAN / RIB : {v}'},
  'pdf.payRef': {
    'fr': 'Référence à indiquer : {v}',
    'en': 'Payment reference: {v}',
    'ar': 'Référence à indiquer : {v}',
  },
  'pdf.page': {'fr': 'Page {p}/{n}', 'en': 'Page {p}/{n}', 'ar': 'Page {p}/{n}'},

  // Pays (noms)
  'country.MA': {'fr': 'Maroc', 'en': 'Morocco', 'ar': 'المغرب'},
  'country.FR': {'fr': 'France', 'en': 'France', 'ar': 'فرنسا'},
  'country.BE': {'fr': 'Belgique', 'en': 'Belgium', 'ar': 'بلجيكا'},
  'country.DE': {'fr': 'Allemagne', 'en': 'Germany', 'ar': 'ألمانيا'},
  'country.PL': {'fr': 'Pologne', 'en': 'Poland', 'ar': 'بولندا'},
  'country.IT': {'fr': 'Italie', 'en': 'Italy', 'ar': 'إيطاليا'},
  'country.ES': {'fr': 'Espagne', 'en': 'Spain', 'ar': 'إسبانيا'},
  'country.HR': {'fr': 'Croatie', 'en': 'Croatia', 'ar': 'كرواتيا'},
  'country.RO': {'fr': 'Roumanie', 'en': 'Romania', 'ar': 'رومانيا'},
  'country.GR': {'fr': 'Grèce', 'en': 'Greece', 'ar': 'اليونان'},
  'country.SK': {'fr': 'Slovaquie', 'en': 'Slovakia', 'ar': 'سلوفاكيا'},
  'country.HU': {'fr': 'Hongrie', 'en': 'Hungary', 'ar': 'المجر'},
  'country.SA': {'fr': 'Arabie saoudite', 'en': 'Saudi Arabia', 'ar': 'السعودية'},
  'country.AE': {'fr': 'Émirats arabes unis', 'en': 'United Arab Emirates', 'ar': 'الإمارات'},
  'country.OM': {'fr': 'Oman', 'en': 'Oman', 'ar': 'عُمان'},
  'country.EG': {'fr': 'Égypte', 'en': 'Egypt', 'ar': 'مصر'},
  'country.IN': {'fr': 'Inde', 'en': 'India', 'ar': 'الهند'},
  'country.MY': {'fr': 'Malaisie', 'en': 'Malaysia', 'ar': 'ماليزيا'},
  'country.MX': {'fr': 'Mexique', 'en': 'Mexico', 'ar': 'المكسيك'},
  'country.BR': {'fr': 'Brésil', 'en': 'Brazil', 'ar': 'البرازيل'},
  'country.TR': {'fr': 'Turquie', 'en': 'Turkey', 'ar': 'تركيا'},
};
