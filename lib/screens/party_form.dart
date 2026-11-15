import 'package:flutter/material.dart';

import '../format.dart';
import '../l10n.dart';
import '../mandates.dart';
import '../models.dart';
import '../validation.dart';
import '../widgets.dart';

/// Formulaire commun pour la société (vendeur) et les clients.
class PartyForm extends StatefulWidget {
  final Party initial;
  final String title;
  final bool isSeller;
  final Future<void> Function(Party) onSave;
  final Future<void> Function()? onDelete;

  const PartyForm({
    super.key,
    required this.initial,
    required this.title,
    required this.onSave,
    this.isSeller = false,
    this.onDelete,
  });

  @override
  State<PartyForm> createState() => _PartyFormState();
}

class _PartyFormState extends State<PartyForm> {
  final _key = GlobalKey<FormState>();
  late final Party _p = widget.initial.copy();
  bool _saving = false;

  /// Codes EAS les plus courants pour l'identifiant de réception.
  static const _schemes = {
    'EM': 'E-mail',
    '0009': 'SIRET (FR)',
    '0225': 'SIREN (FR)',
    '0208': 'BCE/KBO (BE)',
    '9930': 'USt-IdNr. (DE)',
    '0088': 'GLN',
    '0235': 'TIN (AE)',
  };

  Widget _field(
    String labelKey,
    String value,
    void Function(String) set, {
    bool required = false,
    TextInputType? type,
    String? help,
    String? Function(String)? validator,
    Iterable<String>? autofill,
    TextCapitalization caps = TextCapitalization.none,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        initialValue: value,
        keyboardType: type,
        textCapitalization: caps,
        autofillHints: autofill,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(labelText: context.t(labelKey) + (required ? ' *' : ''), helperText: help),
        validator: (v) {
          final s = (v ?? '').trim();
          if (required && s.isEmpty) return context.t('common.required');
          return validator?.call(s);
        },
        onSaved: (v) => set((v ?? '').trim()),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_key.currentState!.validate()) return;
    _key.currentState!.save();
    setState(() => _saving = true);
    await widget.onSave(_p);
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.t('common.confirmDelete')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.t('common.delete'))),
        ],
      ),
    );
    if (ok == true) await widget.onDelete!();
  }

  @override
  Widget build(BuildContext context) {
    final countries = [...mandates]..sort((a, b) => context.country(a.code).compareTo(context.country(b.code)));
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (widget.onDelete != null)
            IconButton(tooltip: context.t('common.delete'), icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: Form(
        key: _key,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              SectionTitle(context.t('pf.identity')),
              _field(
                'pf.name',
                _p.name,
                (v) => _p.name = v,
                required: true,
                autofill: const [AutofillHints.organizationName],
                caps: TextCapitalization.words,
              ),
              _field(
                'pf.vat',
                _p.vatId,
                (v) => _p.vatId = v,
                required: widget.isSeller,
                help: widget.isSeller ? null : context.t('pf.vatHelp'),
              ),
              _field('pf.reg', _p.registrationId, (v) => _p.registrationId = v),
              _field('pf.street', _p.street, (v) => _p.street = v, autofill: const [AutofillHints.streetAddressLine1]),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _field(
                      'pf.zip',
                      _p.postalCode,
                      (v) => _p.postalCode = v,
                      autofill: const [AutofillHints.postalCode],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: _field(
                      'pf.city',
                      _p.city,
                      (v) => _p.city = v,
                      autofill: const [AutofillHints.addressCity],
                      caps: TextCapitalization.words,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<String>(
                  initialValue: mandateFor(_p.country) != null ? _p.country : null,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: '${context.t('pf.country')} *'),
                  items: [
                    for (final m in countries)
                      DropdownMenuItem(
                        value: m.code,
                        child: Row(
                          children: [
                            Flag(m.flag, size: 18),
                            const SizedBox(width: 8),
                            Expanded(child: Text(context.country(m.code), overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ),
                  ],
                  validator: (v) => v == null ? context.t('common.required') : null,
                  onChanged: (v) => setState(() => _p.country = v!),
                  onSaved: (v) => _p.country = v!,
                ),
              ),
              _field(
                'pf.email',
                _p.email,
                (v) => _p.email = v,
                type: TextInputType.emailAddress,
                autofill: const [AutofillHints.email],
              ),
              SectionTitle(context.t('pf.einvoice')),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<String>(
                  initialValue: _schemes.containsKey(_p.endpointScheme) ? _p.endpointScheme : 'EM',
                  isExpanded: true,
                  decoration: InputDecoration(labelText: context.t('pf.scheme')),
                  items: [
                    for (final e in _schemes.entries)
                      DropdownMenuItem(value: e.key, child: Text('${e.key} — ${e.value}')),
                  ],
                  onChanged: (v) => _p.endpointScheme = v!,
                  onSaved: (v) => _p.endpointScheme = v!,
                ),
              ),
              _field('pf.endpoint', _p.endpointId, (v) => _p.endpointId = v, help: context.t('pf.endpointHelp')),
              if (widget.isSeller) ...[
                SectionTitle(context.t('pf.bank')),
                _field(
                  'pf.iban',
                  _p.iban,
                  (v) => _p.iban = v.toUpperCase(),
                  help: 'MA64 0115 1900 0001 2050 0053 4921',
                  caps: TextCapitalization.characters,
                  validator: (v) {
                    final iban = v.replaceAll(' ', '').toUpperCase();
                    if (RegExp(r'^[A-Z]{2}').hasMatch(iban) && !ibanIsValid(iban)) return context.t('pf.ibanInvalid');
                    return null;
                  },
                ),
                _field('pf.bic', _p.bic, (v) => _p.bic = v.toUpperCase(), caps: TextCapitalization.characters),
              ],
              const SizedBox(height: 8),
              FilledButton.icon(
                icon: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check),
                label: Text(context.t('common.save')),
                onPressed: _saving ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
