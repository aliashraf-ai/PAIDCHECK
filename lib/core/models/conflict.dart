import 'enums.dart';

/// Two orders competing for one payment (PRD §6.4).
class Conflict {
  final int id;
  final int paymentId;

  /// The existing claimant.
  final int checkAId;

  /// The new claimant.
  final int checkBId;
  final int createdAt;
  final int? resolvedAt;
  final ConflictResolution? resolution;

  const Conflict({
    required this.id,
    required this.paymentId,
    required this.checkAId,
    required this.checkBId,
    required this.createdAt,
    this.resolvedAt,
    this.resolution,
  });

  bool get isOpen => resolvedAt == null;
}
