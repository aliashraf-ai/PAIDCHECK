import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../kit/kit.dart';

/// "Reading screenshot…" progress (H4). [step] is how many of the three
/// stages are finished (0–3); the flow bumps it as OCR, extraction and
/// matching complete.
class ReadingScreen extends StatelessWidget {
  final int step;
  final String? amountText;
  final VoidCallback? onBack;

  const ReadingScreen({
    super.key,
    required this.step,
    this.amountText,
    this.onBack,
  });

  static const _steps = [
    'Read text on this phone',
    'Found transaction ID and amount',
    'Matching against your payments',
  ];

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      title: 'Checking payment',
      onBack: onBack,
      note: null,
      children: [
        const SizedBox(height: 28),
        Center(child: _ScanPreview(amountText: amountText, scanning: step < 3)),
        const SizedBox(height: 32),
        Text(
          'Reading screenshot…',
          textAlign: TextAlign.center,
          style: AppText.h1,
        ),
        const SizedBox(height: 24),
        for (var i = 0; i < _steps.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 12),
            child: _StepRow(
              label: _steps[i],
              state: i < step
                  ? _StepState.done
                  : (i == step ? _StepState.active : _StepState.pending),
            ),
          ),
        const SizedBox(height: 40),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(LucideIcons.eyeOff, size: 14, color: AppColors.textTertiary),
            const SizedBox(width: 6),
            Text(
              'Nothing leaves this phone',
              style: AppText.small.copyWith(color: AppColors.textTertiary),
            ),
          ],
        ),
      ],
    );
  }
}

enum _StepState { done, active, pending }

class _StepRow extends StatelessWidget {
  final String label;
  final _StepState state;

  const _StepRow({required this.label, required this.state});

  @override
  Widget build(BuildContext context) {
    final icon = switch (state) {
      _StepState.done => const Icon(LucideIcons.check, size: 18, color: AppColors.verified),
      _StepState.active => const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.ink900,
          ),
        ),
      _StepState.pending => const Icon(LucideIcons.circle, size: 18, color: AppColors.border),
    };
    return Row(
      children: [
        SizedBox(width: 24, child: Center(child: icon)),
        const SizedBox(width: 10),
        Expanded(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: AppText.bodyMedium.copyWith(
              color: state == _StepState.pending
                  ? AppColors.textTertiary
                  : AppColors.textPrimary,
            ),
            child: Text(label),
          ),
        ),
      ],
    );
  }
}

/// Stylised receipt with a scan line sweeping over it. The line stops once
/// reading is done.
class _ScanPreview extends StatefulWidget {
  final String? amountText;
  final bool scanning;

  const _ScanPreview({required this.amountText, required this.scanning});

  @override
  State<_ScanPreview> createState() => _ScanPreviewState();
}

class _ScanPreviewState extends State<_ScanPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    if (widget.scanning) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_ScanPreview old) {
    super.didUpdateWidget(old);
    if (widget.scanning && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!widget.scanning) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget bar(double w) => Container(
          width: w,
          height: 8,
          margin: const EdgeInsets.only(top: 8),
          decoration: BoxDecoration(
            color: AppColors.subtle,
            borderRadius: BorderRadius.circular(4),
          ),
        );

    return SizedBox(
      width: 180,
      height: 236,
      child: Stack(
        children: [
          Positioned.fill(
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: AppColors.verifiedTint,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(LucideIcons.check, size: 16, color: AppColors.verified),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Payment sent',
                    style: AppText.caption.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 2),
                  Text(widget.amountText ?? 'Rs ••••', style: AppText.h2),
                  const SizedBox(height: 14),
                  bar(120),
                  bar(100),
                  bar(110),
                  bar(80),
                  bar(96),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => Align(
                alignment: Alignment(0, -0.35 + 1.2 * Curves.easeInOut.transform(_c.value)),
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.verified,
                    borderRadius: BorderRadius.circular(1),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.verified.withValues(alpha: 0.35),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
