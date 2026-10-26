import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/models.dart';
import 'data_providers.dart';

/// Payments, newest first, kept live.
final paymentsProvider = StreamProvider<List<LedgerPayment>>(
  (ref) => ref.watch(ledgerRepositoryProvider).watchAll(),
);

/// Screenshot checks, newest first, kept live.
final checksProvider = StreamProvider<List<ScreenshotCheck>>(
  (ref) => ref.watch(checkRepositoryProvider).watchAll(),
);
