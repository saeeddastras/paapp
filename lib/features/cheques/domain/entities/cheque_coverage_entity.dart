import 'package:equatable/equatable.dart';

class ChequeCoverageEntity extends Equatable {
  final int accountId;
  final String accountName;
  final int accountBalance;
  final int windowDays;
  final int totalDueAmount;
  final int chequeCount;
  final int deficitAmount;
  final int earliestDueDateEpoch;

  const ChequeCoverageEntity({
    required this.accountId,
    required this.accountName,
    required this.accountBalance,
    required this.windowDays,
    required this.totalDueAmount,
    required this.chequeCount,
    required this.deficitAmount,
    required this.earliestDueDateEpoch,
  });

  @override
  List<Object?> get props => [
        accountId,
        accountName,
        accountBalance,
        windowDays,
        totalDueAmount,
        chequeCount,
        deficitAmount,
        earliestDueDateEpoch,
      ];
}
