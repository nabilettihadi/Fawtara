import 'package:flutter/material.dart';

import '../mandates.dart';
import '../models.dart';

/// Formulaire commun pour le vendeur (Société) et les clients.
class PartyForm extends StatefulWidget {
  final Party initial;
  final String title;
  final bool isSeller;
  final Future<void> Function(Party) onSave;
  final VoidCallback? onDelete;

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

  /// Codes EAS les plus courants pour l'identifiant de réception.
  static const _schemes = {
    'EM': 'E-mail',
    '0009': 'SIRET (France)',
    '0225': 'SIREN (France)',
    '0208': 'N° entreprise (Belgique)',
    '9930': 'TVA (Allemagne)',
    '0088': 'GLN',
    '0235': 'TIN (EAU)',
  };

  Widget _field(
    String label,
    String value,
    void Function(String) set, {
    bool required = false,
    TextInputType? type,
    String? help,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        initialValue: value,
        keyboardType: type,
        decoration: InputDecoration(labelText: label, helperText: help, border: const OutlineInputBorder()),
        validator: required ? (v) => (v == null || v.trim().isEmpty) ? 'Obligatoire' : null : null,
        onSaved: (v) => set((v ?? '').trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (widget.onDelete != null) IconButton(icon: const Icon(Icons.delete_outline), onPressed: widget.onDelete),
        ],
      ),
      body: Form(
        key: _key,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _field('Raison sociale / Nom', _p.name, (v) => _p.name = v, required: true),
            _field(
              'N° TVA / ICE / NIF',
              _p.vatId,
              (v) => _p.vatId = v,
              required: widget.isSeller,
              help: widget.isSeller ? null : 'Laisser vide pour un particulier (B2C)',
            ),
            _field('N° d\'immatriculation (RC, SIREN...)', _p.registrationId, (v) => _p.registrationId = v),
            _field('Adresse', _p.street, (v) => _p.street = v),
            Row(
              children: [
                Expanded(child: _field('Code postal', _p.postalCode, (v) => _p.postalCode = v)),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: _field('Ville', _p.city, (v) => _p.city = v)),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String>(
                initialValue: mandateFor(_p.country) != null ? _p.country : null,
                decoration: const InputDecoration(labelText: 'Pays', border: OutlineInputBorder()),
                items: [for (final m in mandates) DropdownMenuItem(value: m.code, child: Text('${m.flag}  ${m.name}'))],
                validator: (v) => v == null ? 'Obligatoire' : null,
                onChanged: (v) => setState(() => _p.country = v!),
                onSaved: (v) => _p.country = v!,
              ),
            ),
            _field('E-mail', _p.email, (v) => _p.email = v, type: TextInputType.emailAddress),
            const Divider(height: 32),
            Text('Adresse de facturation électronique', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String>(
                initialValue: _schemes.containsKey(_p.endpointScheme) ? _p.endpointScheme : 'EM',
                decoration: const InputDecoration(labelText: 'Type d\'identifiant (EAS)', border: OutlineInputBorder()),
                items: [
                  for (final e in _schemes.entries)
                    DropdownMenuItem(value: e.key, child: Text('${e.key} — ${e.value}')),
                ],
                onChanged: (v) => _p.endpointScheme = v!,
                onSaved: (v) => _p.endpointScheme = v!,
              ),
            ),
            _field(
              'Identifiant de réception',
              _p.endpointId,
              (v) => _p.endpointId = v,
              help: 'Vide = utilise l\'e-mail',
            ),
            if (widget.isSeller) ...[
              const Divider(height: 32),
              Text('Coordonnées bancaires', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 12),
              _field(
                'IBAN ou RIB',
                _p.iban,
                (v) => _p.iban = v.toUpperCase(),
                help: 'Ex : MA64 0115 1900 0001 2050 0053 4921',
              ),
              _field('BIC / SWIFT', _p.bic, (v) => _p.bic = v.toUpperCase()),
            ],
            const SizedBox(height: 8),
            FilledButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Enregistrer'),
              onPressed: () async {
                if (!_key.currentState!.validate()) return;
                _key.currentState!.save();
                await widget.onSave(_p);
              },
            ),
          ],
        ),
      ),
    );
  }
}
