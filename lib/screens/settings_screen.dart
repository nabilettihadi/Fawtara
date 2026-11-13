import 'package:flutter/material.dart';

import '../store.dart';
import 'party_form.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => PartyForm(
        key: ValueKey(store.seller.toJson().toString()),
        title: 'Ma société',
        isSeller: true,
        initial: store.seller,
        onSave: (p) async {
          await store.saveSeller(p);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Société enregistrée')));
          }
        },
      ),
    );
  }
}
