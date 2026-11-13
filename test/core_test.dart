import 'package:fawtara/ereporting.dart';
import 'package:fawtara/models.dart';
import 'package:fawtara/ubl.dart';
import 'package:fawtara/validation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

Invoice sample({Party? buyer}) => Invoice(
      id: '1',
      number: 'F2026-00001',
      issueDate: DateTime(2026, 11, 13),
      dueDate: DateTime(2026, 12, 13),
      currency: 'MAD',
      seller: Party(
        name: 'Atlas Services SARL',
        vatId: '001234567000089',
        country: 'MA',
        city: 'Marrakech',
        email: 'factures@atlas.ma',
      ),
      buyer: buyer ??
          Party(name: 'Client SA', vatId: '009876543000012', country: 'MA', email: 'ap@client.ma'),
      lines: [
        InvoiceLine(description: 'Développement', quantity: 3, unitPrice: 1000.10, vatRate: 20),
        InvoiceLine(description: 'Formation', quantity: 1, unitPrice: 500, vatRate: 10),
        InvoiceLine(description: 'Export', quantity: 2, unitPrice: 99.99, vatRate: 0),
      ],
    );

void main() {
  test('totaux et ventilation TVA', () {
    final inv = sample();
    expect(inv.totalNet, 3700.28);
    final b = inv.vatBreakdown;
    expect(b.map((v) => v.category), ['S', 'S', 'Z']);
    expect(b[0].tax, 600.06);
    expect(b[1].tax, 50.0);
    expect(inv.totalVat, 650.06);
    expect(inv.totalGross, 4350.34);
  });

  test('UBL bien formé et cohérent', () {
    final doc = XmlDocument.parse(UblGenerator.generate(sample()));
    String text(String local) => doc.findAllElements(local, namespace: '*').first.innerText;
    expect(doc.rootElement.name.local, 'Invoice');
    expect(text('CustomizationID'), UblGenerator.customizationId);
    expect(text('ID'), 'F2026-00001');
    expect(text('PayableAmount'), '4350.34');
    expect(doc.findAllElements('InvoiceLine', namespace: '*').length, 3);
    expect(doc.findAllElements('TaxSubtotal', namespace: '*').length, 3);
  });

  test('validation : facture complète valide, champs manquants détectés', () {
    expect(canIssue(sample()), isTrue);
    final bad = sample()..lines.clear();
    bad.seller.vatId = '';
    final rules = validateInvoice(bad).map((i) => i.rule);
    expect(rules, containsAll(['BR-16', 'BR-S-02']));
    expect(canIssue(bad), isFalse);
  });

  test('e-reporting : B2C et international séparés du B2B domestique', () {
    final b2b = sample()..status = InvoiceStatus.issued;
    final b2c = sample(buyer: Party(name: 'Particulier', country: 'MA'))..status = InvoiceStatus.issued;
    final export = sample(buyer: Party(name: 'Client FR', vatId: 'FR123', country: 'FR', email: 'a@b.fr'))
      ..status = InvoiceStatus.issued;
    final draft = sample();
    final r = EReport.build([b2b, b2c, export, draft], DateTime(2026, 11), DateTime(2026, 11, 30));
    expect(r.lines.where((l) => l.category == ReportCategory.domesticB2B).length, 3);
    expect(r.reportable.length, 6);
    final b2c20 = r.reportable.firstWhere((l) => l.category == ReportCategory.b2c && l.vatRate == 20);
    expect(b2c20.count, 1);
    expect(b2c20.net, 3000.3);
  });
}
