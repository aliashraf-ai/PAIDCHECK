import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import '../kit/kit.dart';
import 'license_text.dart';

/// Enter license key. One field; the key is checked with the license server
/// once, then Pro works offline until the signed token runs out.
class LicenseKeyScreen extends ConsumerStatefulWidget {
  const LicenseKeyScreen({super.key});

  @override
  ConsumerState<LicenseKeyScreen> createState() => _LicenseKeyScreenState();
}

class _LicenseKeyScreenState extends ConsumerState<LicenseKeyScreen> {
  final _key = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _activate() async {
    final entered = _key.text.trim();
    if (entered.isEmpty) {
      setState(() => _error = 'Enter the key you were given.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(planActionsProvider).activate(entered);
    if (!mounted) return;
    if (result == ActivationResult.activated) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = activationMessage(result);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      title: 'License key',
      onBack: () => Navigator.of(context).maybePop(),
      actions: [
        AppButton(
          label: _busy ? 'Checking…' : 'Activate',
          onPressed: _busy ? null : _activate,
        ),
      ],
      children: [
        Text(
          'Type the key you were given. It looks like PC-XXXX-XXXX-XXXX.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 18),
        AppField(
          label: 'License key',
          controller: _key,
          hint: 'PC-XXXX-XXXX-XXXX',
          errorText: _error,
          capitalization: TextCapitalization.characters,
          formatters: [
            TextInputFormatter.withFunction((old, value) {
              final text = LicenseManager.formatKey(value.text);
              return TextEditingValue(
                text: text,
                selection: TextSelection.collapsed(offset: text.length),
              );
            }),
          ],
        ),
        const SizedBox(height: 16),
        const NoteBanner(
          'A key works on one phone. Only the key and a random app ID are sent to the license server. Your payments never leave this phone.',
        ),
      ],
    );
  }
}
