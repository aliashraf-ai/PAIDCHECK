import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the plan gate says. Real values come from signed license tokens
/// (PRD §13, licensing module); until then everyone is on the free plan.
class PlanInfo {
  final bool isPro;
  final int freeChecksLeft;
  final int freeChecksTotal;

  const PlanInfo({
    required this.isPro,
    required this.freeChecksLeft,
    this.freeChecksTotal = 5,
  });
}

final planProvider = FutureProvider<PlanInfo>(
  // TODO(licensing): replace with PlanGate backed by verified plan tokens.
  (ref) async => const PlanInfo(isPro: false, freeChecksLeft: 5),
);
