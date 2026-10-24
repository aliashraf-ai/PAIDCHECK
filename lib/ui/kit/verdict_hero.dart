import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'tokens.dart';
import 'verdict_style.dart';

/// Coloured verdict header: solid verdict colour with a white sheen fading
/// top to bottom (16 % → 0 %), icon, title and subtitle (§10.4).
class VerdictHero extends StatelessWidget {
  final VerdictStyle style;
  final String caption;
  final VoidCallback? onClose;

  const VerdictHero({
    super.key,
    required this.style,
    required this.caption,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    // Solid verdict colour underneath, white sheen on top. (A single
    // BoxDecoration would drop `color` once a gradient is set.)
    return ColoredBox(
      color: style.color,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x29FFFFFF), Color(0x00FFFFFF)],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, top + 8, 24, 28),
          child: Column(
            children: [
              SizedBox(
                height: AppSpacing.minTouch,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (onClose != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Transform.translate(
                          offset: const Offset(-12, 0),
                          child: IconButton(
                            onPressed: onClose,
                            tooltip: 'Close',
                            icon: const Icon(
                              LucideIcons.x,
                              size: 22,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    Text(
                      caption,
                      style: AppText.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // One-off entrance: the icon settles in, nothing loops.
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.85, end: 1),
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                builder: (context, v, child) => Opacity(
                  opacity: ((v - 0.85) / 0.15).clamp(0.0, 1.0),
                  child: Transform.scale(scale: v, child: child),
                ),
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(style.icon, size: 40, color: Colors.white),
                ),
              ),
              const SizedBox(height: 20),
              Semantics(
                header: true,
                child: Text(
                  style.title,
                  textAlign: TextAlign.center,
                  style: AppText.display.copyWith(color: Colors.white),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                style.subtitle,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(
                  color: Colors.white.withValues(alpha: 0.88),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
