import 'package:fawtara/ereporting.dart';
import 'package:fawtara/invoice_pdf.dart';
import 'package:fawtara/models.dart';
import 'package:fawtara/store.dart';
import 'package:fawtara/ubl.dart';
import 'package:fawtara/validation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xml/xml.dart';

import 'core_test.dart' show sample;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Invoice issued() => sample()..status = InvoiceStatus.issued;

  test('avoir : UBL CreditNote avec référence à la facture d\'origine', () {
    final credit = issued().toCreditNote('2', DateTime(2026, 11, 20))..number = 'AV2026-00001';
    expect(credit.isCreditNote, isTrue);
    expect(credit.status, InvoiceStatus.draft);
    expect(credit.precedingNumber, 'F2026-00001');

    final doc = XmlDocument.parse(UblGenerator.generate(credit));
    expect(doc.rootElement.name.local, 'CreditNote');
    expect(doc.rootElement.namespaceUri, 'urn:oasis:names:specification:ubl:schema:xsd:CreditNote-2');
    String text(String n) => doc.findAllElements(n, namespace: '*').first.innerText;
    expect(text('CreditNoteTypeCode'), '381');
    expect(doc.findAllElements('CreditNoteLine', namespace: '*').length, 3);
    expect(doc.findAllElements('CreditedQuantity', namespace: '*').length, 3);
    expect(doc.findAllElements('DueDate', namespace: '*'), isEmpty);
    expect(text('PaymentDueDate'), isNotEmpty);
    final ref = doc.findAllElements('InvoiceDocumentReference', namespace: '*').first;
    expect(ref.findElements('ID', namespace: '*').first.innerText, 'F2026-00001');
  });

  test('avoir sans facture d\'origine refusé', () {
    final credit = issued().toCreditNote('2', DateTime(2026, 11, 20))..precedingNumber = '';
    expect(validateInvoice(credit).map((i) => i.rule), contains('BR-55'));
  });

  test('IBAN : clé de contrôle et moyen de paiement', () {
    expect(ibanIsValid('FR76 3000 6000 0112 3456 7890 189'), isTrue);
    expect(ibanIsValid('FR76 3000 6000 0112 3456 7890 188'), isFalse);
    expect(ibanIsValid('DE89370400440532013000'), isTrue);

    final fr = sample()..seller.iban = 'FR7630006000011234567890189';
    var doc = XmlDocument.parse(UblGenerator.generate(fr));
    expect(doc.findAllElements('PaymentMeansCode', namespace: '*').first.innerText, '58');

    final ma = sample()..seller.iban = '011519000001205000534921';
    doc = XmlDocument.parse(UblGenerator.generate(ma));
    expect(doc.findAllElements('PaymentMeansCode', namespace: '*').first.innerText, '30');

    final bad = sample()..seller.iban = 'FR7630006000011234567890188';
    expect(canIssue(bad), isFalse);
  });

  test('e-reporting : un avoir B2C vient en déduction', () {
    final b2c = sample(
      buyer: Party(name: 'Particulier', country: 'MA'),
    )..status = InvoiceStatus.issued;
    final credit = b2c.toCreditNote('9', DateTime(2026, 11, 20))..status = InvoiceStatus.issued;
    credit.lines = [InvoiceLine(description: 'Remise', quantity: 1, unitPrice: 300.30, vatRate: 20)];
    final r = EReport.build([b2c, credit], DateTime(2026, 11), DateTime(2026, 11, 30));
    final l = r.reportable.firstWhere((l) => l.vatRate == 20);
    expect(l.net, 2700.0);
    expect(l.vat, 540.0);
  });

  test('retard et duplication', () {
    final inv = issued();
    expect(inv.isOverdue(DateTime(2026, 12, 13)), isFalse);
    expect(inv.isOverdue(DateTime(2026, 12, 14)), isTrue);
    expect((inv..status = InvoiceStatus.paid).isOverdue(DateTime(2027)), isFalse);

    final dup = issued().duplicate('3', DateTime(2027, 1, 5));
    expect(dup.number, isEmpty);
    expect(dup.status, InvoiceStatus.draft);
    expect(dup.dueDate, DateTime(2027, 2, 4));
    expect(dup.totalGross, sample().totalGross);
  });

  test('PDF généré', () async {
    final bytes = await InvoicePdf.build(issued()..seller.iban = 'FR7630006000011234567890189');
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(5000));
  });

  test('reste à encaisser : avoirs déduits, numérotation séparée', () async {
    SharedPreferences.setMockInitialValues({});
    final store = Store.instance;
    await store.load();
    final inv = sample()..number = '';
    await store.saveDraft(inv);
    await store.issue(inv);
    expect(inv.number, 'F2026-00001');
    expect(store.outstanding(inv), 4350.34);

    final credit = inv.toCreditNote('c1', DateTime(2026, 11, 20))
      ..lines = [InvoiceLine(description: 'Remise', quantity: 1, unitPrice: 100, vatRate: 20)];
    await store.saveDraft(credit);
    expect(store.outstanding(inv), 4350.34, reason: 'un brouillon d\'avoir ne compte pas');
    await store.issue(credit);
    expect(credit.number, 'AV2026-00001');
    expect(store.outstanding(inv), 4230.34);

    await store.setStatus(inv, InvoiceStatus.paid);
    expect(store.outstanding(inv), 0);
  });
}
