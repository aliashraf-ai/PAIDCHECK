import '../models/repositories.dart';
import 'database.dart';

/// drift implementation of [TransactionRunner]. Repositories built on the
/// same database join the open transaction automatically.
class DriftTransactionRunner implements TransactionRunner {
  final PaidCheckDatabase _db;

  DriftTransactionRunner(this._db);

  @override
  Future<T> run<T>(Future<T> Function() action) => _db.transaction(action);
}
