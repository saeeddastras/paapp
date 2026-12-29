import 'package:equatable/equatable.dart';

class AccountEntity extends Equatable {
  static const int inactiveThresholdDays = 180;

  final int? id;
  final String name;
  final String? cardNumber;
  final int initialBalance;
  final int currentBalance;
  final String colorHex;
  final bool includeInTotal;
  final bool isArchived;
  final bool isManual;
  final bool syncFromSms;
  final int sortOrder;
  final String? bankKey;
  final String? accountIdentifier;
  final int? lastSmsSyncEpoch;

  const AccountEntity({
    this.id,
    required this.name,
    this.cardNumber,
    required this.initialBalance,
    required this.currentBalance,
    this.colorHex = '#1E88E5',
    this.includeInTotal = true,
    this.isArchived = false,
    this.isManual = false,
    this.syncFromSms = false,
    this.sortOrder = 0,
    this.bankKey,
    this.accountIdentifier,
    this.lastSmsSyncEpoch,
  });

  bool isInactiveSmsAccount({DateTime? referenceTime}) {
    if (isManual) return false;
    final syncEpoch = lastSmsSyncEpoch;
    if (syncEpoch == null) return false;
    final nowMs = (referenceTime ?? DateTime.now()).millisecondsSinceEpoch;
    const thresholdMs = inactiveThresholdDays * 24 * 60 * 60 * 1000;
    return (nowMs - syncEpoch) > thresholdMs;
  }

  AccountEntity copyWith({
    int? id,
    String? name,
    String? cardNumber,
    int? initialBalance,
    int? currentBalance,
    String? colorHex,
    bool? includeInTotal,
    bool? isArchived,
    bool? isManual,
    bool? syncFromSms,
    int? sortOrder,
    String? bankKey,
    String? accountIdentifier,
    int? lastSmsSyncEpoch,
  }) {
    return AccountEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      cardNumber: cardNumber ?? this.cardNumber,
      initialBalance: initialBalance ?? this.initialBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      colorHex: colorHex ?? this.colorHex,
      includeInTotal: includeInTotal ?? this.includeInTotal,
      isArchived: isArchived ?? this.isArchived,
      isManual: isManual ?? this.isManual,
      syncFromSms: syncFromSms ?? this.syncFromSms,
      sortOrder: sortOrder ?? this.sortOrder,
      bankKey: bankKey ?? this.bankKey,
      accountIdentifier: accountIdentifier ?? this.accountIdentifier,
      lastSmsSyncEpoch: lastSmsSyncEpoch ?? this.lastSmsSyncEpoch,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        cardNumber,
        initialBalance,
        currentBalance,
        colorHex,
        includeInTotal,
        isArchived,
        isManual,
        syncFromSms,
        sortOrder,
        bankKey,
        accountIdentifier,
        lastSmsSyncEpoch,
      ];
}
