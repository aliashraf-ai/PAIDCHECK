import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'tokens.dart';

/// 3×4 numeric keypad. [keyColor] is `bg/subtle` on white sheets and white on
/// the canvas (Create owner PIN).
class PinKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final Color keyColor;

  const PinKeypad({
    super.key,
    required this.onDigit,
    required this.onDelete,
    this.keyColor = AppColors.subtle,
  });

  @override
  Widget build(BuildContext context) {
    Widget key(Widget child, VoidCallback onTap, String semantics) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Semantics(
            button: true,
            label: semantics,
            excludeSemantics: true,
            child: Material(
              color: keyColor,
              borderRadius: BorderRadius.circular(AppRadii.field),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onTap();
                },
                child: SizedBox(height: 52, child: Center(child: child)),
              ),
            ),
          ),
        ),
      );
    }

    Widget digit(String d) => key(
          Text(d, style: AppText.h2),
          () => onDigit(d),
          d,
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(children: [for (final d in row) digit(d)]),
        Row(
          children: [
            const Expanded(child: SizedBox()),
            digit('0'),
            key(
              const Icon(LucideIcons.delete, size: 22, color: AppColors.ink900),
              onDelete,
              'Delete',
            ),
          ],
        ),
      ],
    );
  }
}

/// PIN progress dots. Shakes when [errorTick] changes.
class PinDots extends StatefulWidget {
  final int filled;
  final int total;
  final int errorTick;

  const PinDots({
    super.key,
    required this.filled,
    this.total = 4,
    this.errorTick = 0,
  });

  @override
  State<PinDots> createState() => _PinDotsState();
}

class _PinDotsState extends State<PinDots> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );

  @override
  void didUpdateWidget(PinDots old) {
    super.didUpdateWidget(old);
    if (widget.errorTick != old.errorTick) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) {
        final dx = (1 - _shake.value) *
            10 *
            (_shake.value == 0 ? 0 : (((_shake.value * 8).floor() % 2) * 2 - 1));
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Semantics(
        label: '${widget.filled} of ${widget.total} digits entered',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < widget.total; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                margin: const EdgeInsets.symmetric(horizontal: 8),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      i < widget.filled ? AppColors.ink900 : AppColors.border,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
