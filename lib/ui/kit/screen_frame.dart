import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_bar_row.dart';
import 'tokens.dart';

/// Standard screen skeleton: optional bar, scrolling body, and a pinned
/// action area that stays reachable at large font scales (§10.6).
class ScreenFrame extends StatelessWidget {
  final String? title;
  final bool largeTitle;
  final VoidCallback? onBack;
  final Widget? trailing;
  final Widget? topBanner;
  final List<Widget> children;
  final List<Widget> actions;
  final String? note;
  final Color background;
  final bool light;
  final CrossAxisAlignment crossAxis;

  const ScreenFrame({
    super.key,
    this.title,
    this.largeTitle = false,
    this.onBack,
    this.trailing,
    this.topBanner,
    required this.children,
    this.actions = const [],
    this.note,
    this.background = AppColors.canvas,
    this.light = true,
    this.crossAxis = CrossAxisAlignment.stretch,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: light
          ? SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
            )
          : SystemUiOverlayStyle.light.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
            ),
      child: Scaffold(
        backgroundColor: background,
        body: Column(
          children: [
            ?topBanner,
            Expanded(
              child: SafeArea(
                bottom: actions.isEmpty && note == null,
                top: topBanner == null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (title != null || onBack != null)
                      AppBarRow(
                        title: title ?? '',
                        onBack: onBack,
                        trailing: trailing,
                        large: largeTitle,
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screen,
                          8,
                          AppSpacing.screen,
                          16,
                        ),
                        child: Column(
                          crossAxisAlignment: crossAxis,
                          children: children,
                        ),
                      ),
                    ),
                    if (note != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screen + 8,
                          0,
                          AppSpacing.screen + 8,
                          10,
                        ),
                        child: Text(
                          note!,
                          textAlign: TextAlign.center,
                          style: AppText.caption
                              .copyWith(color: AppColors.textTertiary),
                        ),
                      ),
                    if (actions.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.screen,
                          0,
                          AppSpacing.screen,
                          12 + MediaQuery.paddingOf(context).bottom,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < actions.length; i++) ...[
                              if (i > 0) const SizedBox(height: 8),
                              actions[i],
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section heading with an optional right-aligned action ("Needs attention · See all").
class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppText.h2)),
          if (action != null)
            InkWell(
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Text(
                  action!,
                  style: AppText.smallMedium
                      .copyWith(color: AppColors.textSecondary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Muted, uppercase label above a settings group.
class GroupLabel extends StatelessWidget {
  final String text;

  const GroupLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8, left: 2),
        child: Text(
          text.toUpperCase(),
          style: AppText.overline.copyWith(color: AppColors.textTertiary),
        ),
      );
}
