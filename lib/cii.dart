import 'package:xml/xml.dart';

import 'models.dart';
import 'ubl.dart';

/// Génère une facture UN/CEFACT Cross Industry Invoice (CII D16B), profil EN 16931.
///
/// C'est la syntaxe XML de Factur-X / ZUGFeRD, acceptée par les plateformes
/// agréées en France et en Allemagne. Pour un Factur-X complet, ce XML doit
/// être embarqué dans un PDF/A-3 (étape réalisée par la plateforme ou un outil dédié).
class CiiGenerator {
  static const guideline = 'urn:cen.eu:en16931:2017';
  static const _rsm = 'urn:un:unece:uncefact:data:standard:CrossIndustryInvoice:100';
  static const _ram = 'urn:un:unece:uncefact:data:standard:ReusableAggregateBusinessInformationEntity:100';
  static const _udt = 'urn:un:unece:uncefact:data:standard:UnqualifiedDataType:100';
  static const _qdt = 'urn:un:unece:uncefact:data:standard:QualifiedDataType:100';

  static String _amt(double v) => v.toStringAsFixed(2);
  static String _num(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
  static String _d(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  static String generate(Invoice inv) {
    final b = XmlBuilder();
    void el(String name, String value, [Map<String, String> attrs = const {}]) =>
        b.element(name, attributes: attrs, nest: value);
    void date(String wrapper, DateTime d, {String prefix = 'udt'}) =>
        b.element(wrapper, nest: () => el('$prefix:DateTimeString', _d(d), {'format': '102'}));

    b.processing('xml', 'version="1.0" encoding="UTF-8"');
    b.element(
      'rsm:CrossIndustryInvoice',
      nest: () {
        b.namespace(_rsm, 'rsm');
        b.namespace(_ram, 'ram');
        b.namespace(_udt, 'udt');
        b.namespace(_qdt, 'qdt');

        b.element(
          'rsm:ExchangedDocumentContext',
          nest: () {
            b.element('ram:GuidelineSpecifiedDocumentContextParameter', nest: () => el('ram:ID', guideline));
          },
        );

        b.element(
          'rsm:ExchangedDocument',
          nest: () {
            el('ram:ID', inv.number);
            el('ram:TypeCode', inv.isCreditNote ? '381' : '380');
            date('ram:IssueDateTime', inv.issueDate);
            if (inv.note.isNotEmpty) b.element('ram:IncludedNote', nest: () => el('ram:Content', inv.note));
          },
        );

        b.element(
          'rsm:SupplyChainTradeTransaction',
          nest: () {
            for (var i = 0; i < inv.lines.length; i++) {
              final l = inv.lines[i];
              b.element(
                'ram:IncludedSupplyChainTradeLineItem',
                nest: () {
                  b.element('ram:AssociatedDocumentLineDocument', nest: () => el('ram:LineID', '${i + 1}'));
                  b.element('ram:SpecifiedTradeProduct', nest: () => el('ram:Name', l.description));
                  b.element(
                    'ram:SpecifiedLineTradeAgreement',
                    nest: () {
                      b.element('ram:NetPriceProductTradePrice', nest: () => el('ram:ChargeAmount', _amt(l.unitPrice)));
                    },
                  );
                  b.element(
                    'ram:SpecifiedLineTradeDelivery',
                    nest: () {
                      el('ram:BilledQuantity', _num(l.quantity), {'unitCode': l.unitCode});
                    },
                  );
                  b.element(
                    'ram:SpecifiedLineTradeSettlement',
                    nest: () {
                      b.element(
                        'ram:ApplicableTradeTax',
                        nest: () {
                          el('ram:TypeCode', 'VAT');
                          el('ram:CategoryCode', l.vatCategory);
                          el('ram:RateApplicablePercent', _num(l.vatRate));
                        },
                      );
                      b.element(
                        'ram:SpecifiedTradeSettlementLineMonetarySummation',
                        nest: () {
                          el('ram:LineTotalAmount', _amt(l.netAmount));
                        },
                      );
                    },
                  );
                },
              );
            }

            b.element(
              'ram:ApplicableHeaderTradeAgreement',
              nest: () {
                el('ram:BuyerReference', inv.buyerReference.isNotEmpty ? inv.buyerReference : inv.number);
                b.element('ram:SellerTradeParty', nest: () => _party(b, el, inv.seller));
                b.element('ram:BuyerTradeParty', nest: () => _party(b, el, inv.buyer));
              },
            );

            b.element('ram:ApplicableHeaderTradeDelivery', nest: () {});

            b.element(
              'ram:ApplicableHeaderTradeSettlement',
              nest: () {
                el('ram:PaymentReference', inv.number);
                el('ram:InvoiceCurrencyCode', inv.currency);
                final iban = inv.seller.iban.replaceAll(' ', '');
                if (iban.isNotEmpty) {
                  b.element(
                    'ram:SpecifiedTradeSettlementPaymentMeans',
                    nest: () {
                      el('ram:TypeCode', UblGenerator.paymentMeansCode(iban));
                      b.element(
                        'ram:PayeePartyCreditorFinancialAccount',
                        nest: () {
                          el(RegExp(r'^[A-Z]{2}\d{2}').hasMatch(iban) ? 'ram:IBANID' : 'ram:ProprietaryID', iban);
                        },
                      );
                      if (inv.seller.bic.isNotEmpty) {
                        b.element(
                          'ram:PayeeSpecifiedCreditorFinancialInstitution',
                          nest: () => el('ram:BICID', inv.seller.bic),
                        );
                      }
                    },
                  );
                }
                for (final v in inv.vatBreakdown) {
                  b.element(
                    'ram:ApplicableTradeTax',
                    nest: () {
                      el('ram:CalculatedAmount', _amt(v.tax));
                      el('ram:TypeCode', 'VAT');
                      el('ram:BasisAmount', _amt(v.taxable));
                      el('ram:CategoryCode', v.category);
                      el('ram:RateApplicablePercent', _num(v.rate));
                    },
                  );
                }
                b.element('ram:SpecifiedTradePaymentTerms', nest: () => date('ram:DueDateDateTime', inv.dueDate));
                b.element(
                  'ram:SpecifiedTradeSettlementHeaderMonetarySummation',
                  nest: () {
                    el('ram:LineTotalAmount', _amt(inv.totalNet));
                    el('ram:TaxBasisTotalAmount', _amt(inv.totalNet));
                    el('ram:TaxTotalAmount', _amt(inv.totalVat), {'currencyID': inv.currency});
                    el('ram:GrandTotalAmount', _amt(inv.totalGross));
                    el('ram:DuePayableAmount', _amt(inv.totalGross));
                  },
                );
                if (inv.precedingNumber.isNotEmpty) {
                  b.element(
                    'ram:InvoiceReferencedDocument',
                    nest: () {
                      el('ram:IssuerAssignedID', inv.precedingNumber);
                      if (inv.precedingDate != null) {
                        date('ram:FormattedIssueDateTime', inv.precedingDate!, prefix: 'qdt');
                      }
                    },
                  );
                }
              },
            );
          },
        );
      },
    );
    return b.buildDocument().toXmlString(pretty: true, indent: '  ');
  }

  static void _party(XmlBuilder b, void Function(String, String, [Map<String, String>]) el, Party p) {
    el('ram:Name', p.name);
    if (p.registrationId.isNotEmpty) {
      b.element('ram:SpecifiedLegalOrganization', nest: () => el('ram:ID', p.registrationId));
    }
    b.element(
      'ram:PostalTradeAddress',
      nest: () {
        if (p.postalCode.isNotEmpty) el('ram:PostcodeCode', p.postalCode);
        if (p.street.isNotEmpty) el('ram:LineOne', p.street);
        if (p.city.isNotEmpty) el('ram:CityName', p.city);
        el('ram:CountryID', p.country);
      },
    );
    final endpoint = p.endpointId.isNotEmpty ? p.endpointId : p.email;
    if (endpoint.isNotEmpty) {
      b.element('ram:URIUniversalCommunication', nest: () => el('ram:URIID', endpoint, {'schemeID': p.endpointScheme}));
    }
    if (p.vatId.isNotEmpty) {
      b.element('ram:SpecifiedTaxRegistration', nest: () => el('ram:ID', p.vatId, {'schemeID': 'VA'}));
    }
  }
}
