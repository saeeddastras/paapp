import 'package:equatable/equatable.dart';

enum SmsSyncStage {
  checkingPermission,
  countingMessages,
  scanningMessages,
  savingAccounts,
  completed,
  permissionDenied,
}

class SmsSyncProgressEntity extends Equatable {
  final SmsSyncStage stage;
  final double progress;
  final int scannedCount;
  final int totalCount;
  final int discoveredAccountsCount;

  const SmsSyncProgressEntity({
    required this.stage,
    required this.progress,
    this.scannedCount = 0,
    this.totalCount = 0,
    this.discoveredAccountsCount = 0,
  });

  const SmsSyncProgressEntity.initial()
      : stage = SmsSyncStage.checkingPermission,
        progress = 0.0,
        scannedCount = 0,
        totalCount = 0,
        discoveredAccountsCount = 0;

  int get percentage => (progress.clamp(0.0, 1.0) * 100).round();

  @override
  List<Object?> get props => [
        stage,
        progress,
        scannedCount,
        totalCount,
        discoveredAccountsCount,
      ];
}
