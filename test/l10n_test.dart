import 'dart:io';

import 'package:fawtara/ereporting.dart';
import 'package:fawtara/l10n.dart';
import 'package:fawtara/mandates.dart';
import 'package:fawtara/models.dart';
import 'package:fawtara/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chaque clé est traduite dans toutes les langues', () {
    for (final e in strings.entries) {
      for (final l in supportedLangs) {
        expect(e.value[l], isNotNull, reason: '${e.key} manque en $l');
        expect(e.value[l]!.trim(), isNotEmpty, reason: '${e.key} vide en $l');
      }
    }
  });

  test('les paramètres {x} sont les mêmes dans toutes les langues', () {
    final param = RegExp(r'\{(\w+)\}');
    for (final e in strings.entries) {
      final ref = param.allMatches(e.value['fr']!).map((m) => m[1]).toSet();
      for (final l in supportedLangs) {
        expect(param.allMatches(e.value[l]!).map((m) => m[1]).toSet(), ref, reason: '${e.key} ($l)');
      }
    }
  });

  test('toutes les clés utilisées dans le code existent', () {
    final literal = RegExp(r"""\bt\(\s*'([a-zA-Z]+\.[a-zA-Z0-9.\-]+)'""");
    final missing = <String>{};
    for (final f in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      for (final m in literal.allMatches(f.readAsStringSync())) {
        if (!strings.containsKey(m[1])) missing.add('${m[1]} (${f.path})');
      }
      // Clés passées en constantes dans des listes : ('inv.filter.all', ...)
      for (final m in RegExp(r"'((?:inv|onb|nav)\.[a-zA-Z.]+)'").allMatches(f.readAsStringSync())) {
        if (!strings.containsKey(m[1])) missing.add('${m[1]} (${f.path})');
      }
    }
    expect(missing, isEmpty);
  });

  test('les clés dynamiques sont toutes couvertes', () {
    final dynamicKeys = [
      for (final s in InvoiceStatus.values) 'status.${s.name}',
      for (final u in unitCodes) 'unit.$u',
      for (final m in mandates) 'country.${m.code}',
      for (final c in ReportCategory.values) categoryKey(c),
      for (final s in MandateStatus.values) statusKey(s),
      for (final r in [
        'BR-02', 'BR-05', 'BR-06', 'BR-07', 'BR-09', 'BR-11', 'BR-16', 'BR-22', 'BR-25', 'BR-27', 'BR-55', //
        'BR-CO', 'BR-S-02', 'BR-S-05', 'BT-84', 'DUE', 'IBAN', 'PEPPOL-R010', 'PEPPOL-R020', 'XB',
      ])
        'val.$r',
    ];
    expect(dynamicKeys.where((k) => !strings.containsKey(k)), isEmpty);
  });

  test('remplacement des paramètres', () {
    expect(translate('fr', 'ed.line', {'n': 2}), 'Désignation ligne 2');
    expect(translate('en', 'ed.line', {'n': 2}), 'Line 2 description');
    expect(translate('ar', 'ed.line', {'n': 2}), 'وصف السطر 2');
    expect(translate('xx', 'nav.invoices'), 'Factures', reason: 'repli sur le français');
  });
}
