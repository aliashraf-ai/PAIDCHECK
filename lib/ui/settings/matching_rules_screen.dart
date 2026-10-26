import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/models.dart';
import '../../state/providers.dart';
import '../kit/kit.dart';

/// Matching rules (S2). Reached only after the Owner PIN.
class MatchingRulesScreen extends ConsumerStatefulWidget {
  const MatchingRulesScreen({super.key});

  @override
  ConsumerState<MatchingRulesScreen> createState() => _MatchingRulesScreenState();
}

class _MatchingRulesScreenState extends ConsumerState<MatchingRulesScreen> {
  static const _windows = [10, 15, 20, 30];
  static const _lookbacks = [3, 7, 14, 30];
  static const _minRupees = 1000.0;
  static const _baseMaxRupees = 20000.0;

  late int _ceilingRupees;
  late int _window;
  late int _lookback;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider).asData?.value ?? AppSettings.defaults;
    _ceilingRupees = s.ceilingPaisa ~/ 100;
    _window = s.matchWindowMinutes;
    _lookback = s.lookbackDays;
  }

  double get _maxRupees =>
      _ceilingRupees > _baseMaxRupees ? _ceilingRupees.toDouble() : _baseMaxRupees;

  Future<void> _save() async {
    await ref.read(settingsProvider.notifier).setMatching(
          ceilingPaisa: _ceilingRupees * 100,
          matchWindowMinutes: _window,
          lookbackDays: _lookback,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(
      title: 'Matching rules',
      onBack: () => Navigator.of(context).maybePop(),
      actions: [AppButton(label: 'Save changes', onPressed: _save)],
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: StatusChip(
            label: 'Owner unlocked',
            color: AppColors.conflict,
            tint: AppColors.conflictTint,
            icon: LucideIcons.lockOpen,
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Value limit', style: AppText.title),
              const SizedBox(height: 4),
              Text(
                'Bank transfers above this ask you to check your bank app before delivering.',
                style: AppText.small.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Text(formatRs(_ceilingRupees * 100), style: AppText.h1.copyWith(fontWeight: FontWeight.w800)),
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 4,
                  activeTrackColor: AppColors.ink900,
                  inactiveTrackColor: AppColors.subtle,
                  thumbColor: AppColors.surface,
                  overlayColor: AppColors.ink900.withValues(alpha: 0.08),
                  thumbShape: const _RingThumb(),
                  trackShape: const RoundedRectSliderTrackShape(),
                ),
                child: Slider(
                  min: _minRupees,
                  max: _maxRupees,
                  divisions: ((_maxRupees - _minRupees) / 500).round(),
                  value: _ceilingRupees.clamp(_minRupees, _maxRupees).toDouble(),
                  semanticFormatterCallback: (v) => formatRs(v.round() * 100),
                  onChanged: (v) => setState(() => _ceilingRupees = v.round()),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(formatRs(_minRupees.round() * 100),
                      style: AppText.caption.copyWith(color: AppColors.textTertiary)),
                  Text(formatRs(_maxRupees.round() * 100),
                      style: AppText.caption.copyWith(color: AppColors.textTertiary)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Match window', style: AppText.title),
              const SizedBox(height: 4),
              Text(
                'How far apart a screenshot and its bank alert can be.',
                style: AppText.small.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Segmented<int>(
                values: _windows,
                selected: _window,
                labelOf: (v) => v == 30 ? '30 min' : '$v',
                onChanged: (v) => setState(() => _window = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Too old to check after', style: AppText.title),
              const SizedBox(height: 4),
              Text(
                'Older screenshots ask you to check your bank app instead.',
                style: AppText.small.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Segmented<int>(
                values: _lookbacks,
                selected: _lookback,
                labelOf: (v) => v == 30 ? '30 days' : '$v',
                onChanged: (v) => setState(() => _lookback = v),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// White thumb with an ink ring, as in the Figma slider.
class _RingThumb extends SliderComponentShape {
  const _RingThumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(24, 24);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(
      center,
      11,
      Paint()..color = AppColors.surface,
    );
    canvas.drawCircle(
      center,
      11,
      Paint()
        ..color = AppColors.ink900
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }
}
