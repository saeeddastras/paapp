import 'package:equatable/equatable.dart';

class SmsBalanceSyncSummaryEntity extends Equatable {
  final int scannedSmsCount;
  final int matchedBankSmsCount;
  final int discoveredSenderCount;
  final int createdAccountsCount;
  final int updatedAccountsCount;
  final bool hasPermission;

  const SmsBalanceSyncSummaryEntity({
    this.scannedSmsCount = 0,
    this.matchedBankSmsCount = 0,
    this.discoveredSenderCount = 0,
    this.createdAccountsCount = 0,
    this.updatedAccountsCount = 0,
    this.hasPermission = true,
  });

  const SmsBalanceSyncSummaryEntity.withoutPermission()
      : scannedSmsCount = 0,
        matchedBankSmsCount = 0,
        discoveredSenderCount = 0,
        createdAccountsCount = 0,
        updatedAccountsCount = 0,
        hasPermission = false;

  bool get hasAccountChanges =>
      createdAccountsCount > 0 || updatedAccountsCount > 0;

  @override
  List<Object?> get props => [
        scannedSmsCount,
        matchedBankSmsCount,
        discoveredSenderCount,
        createdAccountsCount,
        updatedAccountsCount,
        hasPermission,
      ];
}
