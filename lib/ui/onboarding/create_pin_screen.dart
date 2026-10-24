import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/pin_service.dart';
import '../kit/kit.dart';

/// Create owner PIN (O10): 4–6 digits, entered twice.
class CreatePinScreen extends StatefulWidget {
  final VoidCallback onBack;
  final Future<void> Function(String pin) onCreated;

  const CreatePinScreen({super.key, required this.onBack, required this.onCreated});

  @override
  State<CreatePinScreen> createState() => _CreatePinScreenState();
}

class _CreatePinScreenState extends State<CreatePinScreen> {
  String _entered = '';
  String? _first;
  int _errorTick = 0;
  String? _error;
  bool _saving = false;

  bool get _confirming => _first != null;
  bool get _canContinue => _entered.length >= PinService.minLength;

  void _digit(String d) {
    if (_saving || _entered.length >= PinService.maxLength) return;
    setState(() {
      _entered += d;
      _error = null;
    });
  }

  void _delete() {
    if (_entered.isEmpty || _saving) return;
    setState(() => _entered = _entered.substring(0, _entered.length - 1));
  }

  Future<void> _next() async {
    if (!_canContinue) return;
    if (!_confirming) {
      setState(() {
        _first = _entered;
        _entered = '';
      });
      return;
    }
    if (_entered != _first) {
      setState(() {
        _entered = '';
        _first = null;
        _errorTick++;
        _error = "PINs didn't match. Start again.";
      });
      return;
    }
    setState(() => _saving = true);
    await widget.onCreated(_entered);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_confirming,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _confirming) {
          setState(() {
            _first = null;
            _entered = '';
          });
        }
      },
      child: ScreenFrame(
        onBack: () {
          if (_confirming) {
            setState(() {
              _first = null;
              _entered = '';
            });
          } else {
            widget.onBack();
          }
        },
        crossAxis: CrossAxisAlignment.center,
        actions: [
          PinKeypad(
            keyColor: AppColors.surface,
            onDigit: _digit,
            onDelete: _delete,
          ),
          const SizedBox(height: 4),
          AppButton(
            label: _confirming ? 'Save PIN' : 'Continue',
            onPressed: _canContinue && !_saving ? _next : null,
          ),
        ],
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(LucideIcons.lock, size: 24),
          ),
          const SizedBox(height: 14),
          Text(
            _confirming ? 'Confirm your PIN' : 'Create an owner PIN',
            style: AppText.h1,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            _confirming
                ? 'Enter the same PIN once more.'
                : 'Needed for overrides, conflicts and settings. Staff can still check payments without it.',
            textAlign: TextAlign.center,
            style: AppText.small.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),
          PinDots(
            filled: _entered.length,
            total: _entered.length > 4 ? _entered.length : 4,
            errorTick: _errorTick,
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 20,
            child: Text(
              _error ?? '',
              style: AppText.caption.copyWith(color: AppColors.none),
            ),
          ),
          const SizedBox(height: 4),
          const NoteBanner(
            "If you forget it, you'll need to delete PaidCheck data to set a new one. "
            'Payment history will be cleared.',
            icon: LucideIcons.triangleAlert,
            tone: NoteTone.warning,
          ),
        ],
      ),
    );
  }
}
