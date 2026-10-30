import 'package:flutter/material.dart';

import '../kit/kit.dart';

/// Edit-shop-name dialog. Pops the typed text on Save, null on Cancel.
/// It owns its controller so the controller is disposed only after the
/// dialog's close animation, not while the field is still on screen.
class ShopNameDialog extends StatefulWidget {
  final String current;
  const ShopNameDialog({super.key, required this.current});

  @override
  State<ShopNameDialog> createState() => _ShopNameDialogState();
}

class _ShopNameDialogState extends State<ShopNameDialog> {
  late final _c = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text('Shop name', style: AppText.h2),
      content: TextField(
        controller: _c,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        style: AppText.bodyMedium,
        decoration: const InputDecoration(hintText: 'e.g. Sweet Crumbs'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(context, _c.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
