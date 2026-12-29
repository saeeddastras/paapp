import 'package:equatable/equatable.dart';

class BulkDeleteAccountsResult extends Equatable {
  final int deletedCount;
  final int skippedWithTransactionsCount;

  const BulkDeleteAccountsResult({
    required this.deletedCount,
    required this.skippedWithTransactionsCount,
  });

  @override
  List<Object?> get props => [deletedCount, skippedWithTransactionsCount];
}
