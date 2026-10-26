import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../state/providers.dart';
import '../../core/pin_service.dart';
import '../kit/kit.dart';

/// Asks for the Owner PIN in a bottom sheet (§10.2 item 7). Resolves to true
/// only after a correct PIN; dismissing resolves to false.
Future<bool> showOwnerPinSheet(
  BuildContext context, {
  String message = 'This is an owner action. Hand the phone to the owner.',
}) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    showDragHandle: false,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => OwnerPinSheet(message: message),
  );
  return ok ?? false;
}

class OwnerPinSheet extends ConsumerStatefulWidget {
  final String message;

  const OwnerPinSheet({super.key, required this.message});

  @override
  ConsumerState<OwnerPinSheet> createState() => _OwnerPinSheetState();
}

class _OwnerPinSheetState extends ConsumerState<OwnerPinSheet> {
  String _entered = '';
  int _length = PinService.minLength;
  int _errorTick = 0;
  String? _error;
  bool _busy = false;
  Timer? _ticker;
  Duration? _lockLeft;

  PinService get _pin => ref.read(pinServiceProvider);

  @override
  void initState() {
    super.initState();
    _pin.length.then((l) {
      if (mounted) setState(() => _length = l);
    });
    _syncLock();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _syncLock() {
    final left = _pin.lockedFor;
    setState(() => _lockLeft = left);
    _ticker?.cancel();
    if (left != null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
        final l = _pin.lockedFor;
        if (!mounted) return;
        setState(() => _lockLeft = l);
        if (l == null) {
          t.cancel();
          setState(() => _error = null);
        }
      });
    }
  }

  Future<void> _digit(String d) async {
    if (_busy || _lockLeft != null || _entered.length >= _length) return;
    setState(() {
      _entered += d;
      _error = null;
    });
    if (_entered.length < _length) return;

    setState(() => _busy = true);
    final result = await _pin.verify(_entered);
    if (!mounted) return;
    switch (result) {
      case PinResult.ok:
        Navigator.of(context).pop(true);
      case PinResult.wrong:
        setState(() {
          _entered = '';
          _busy = false;
          _errorTick++;
          _error = 'Wrong PIN. ${_pin.triesLeft} '
              '${_pin.triesLeft == 1 ? 'try' : 'tries'} left.';
        });
      case PinResult.lockedOut:
        setState(() {
          _entered = '';
          _busy = false;
          _errorTick++;
        });
        _syncLock();
    }
  }

  void _delete() {
    if (_entered.isEmpty || _busy) return;
    setState(() => _entered = _entered.substring(0, _entered.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final locked = _lockLeft != null;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 10, 24, 16 + bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.subtle,
                shape: BoxShape.circle,
              ),
              child: const Icon(LucideIcons.lock, size: 24),
            ),
            const SizedBox(height: 14),
            Text('Owner PIN required', style: AppText.h2),
            const SizedBox(height: 6),
            Text(
              widget.message,
              textAlign: TextAlign.center,
              style: AppText.small.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            PinDots(
              filled: _entered.length,
              total: _length,
              errorTick: _errorTick,
            ),
            SizedBox(
              height: 28,
              child: Center(
                child: Text(
                  locked
                      ? 'Too many tries. Try again in ${_lockLeft!.inSeconds + 1} s.'
                      : (_error ?? ''),
                  style: AppText.caption.copyWith(color: AppColors.none),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Opacity(
              opacity: locked ? 0.4 : 1,
              child: PinKeypad(onDigit: _digit, onDelete: _delete),
            ),
            const SizedBox(height: 12),
            Text(
              "Staff can't skip this step",
              style: AppText.small.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
