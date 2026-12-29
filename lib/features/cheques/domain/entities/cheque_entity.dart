import 'package:equatable/equatable.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:shamsi_date/shamsi_date.dart';

class ChequeEntity extends Equatable {
  final int? id;
  final ChequeType type;
  final String? sayadiId;
  final int amount;
  final int dueDate;
  final String bankName;
  final int? accountId;
  final int? personId;
  final int? installmentId;
  final int? billOccurrenceId;
  final ChequeStatus status;
  final bool isSayadRegistered;
  final int? linkedAccountTxId;
  final String? receiptPath;
  final String? note;

  const ChequeEntity({
    this.id,
    this.type = ChequeType.issued,
    this.sayadiId,
    required this.amount,
    required this.dueDate,
    required this.bankName,
    this.accountId,
    this.personId,
    this.installmentId,
    this.billOccurrenceId,
    this.status = ChequeStatus.pending,
    this.isSayadRegistered = true,
    this.linkedAccountTxId,
    this.receiptPath,
    this.note,
  });

  Jalali get dueJalali => JalaliDateUtils.jalaliFromEpoch(dueDate);

  int get daysOffsetFromToday => JalaliDateUtils.daysBetweenJalali(
        JalaliDateUtils.todayJalali(),
        dueJalali,
      );

  bool get isOverdue => status.isPending && daysOffsetFromToday < 0;

  bool get isDueToday => status.isPending && daysOffsetFromToday == 0;

  bool get isActiveCommitment => status.isPending || status.isBounced;

  bool get isLinkedToCommitment =>
      installmentId != null || billOccurrenceId != null;

  String? get maskedSayadi {
    final s = sayadiId?.trim() ?? '';
    if (s.isEmpty) return null;
    if (s.length <= 4) return s;
    return '•••• ${s.substring(s.length - 4)}';
  }

  ChequeEntity copyWith({
    int? id,
    ChequeType? type,
    String? sayadiId,
    bool clearSayadiId = false,
    int? amount,
    int? dueDate,
    String? bankName,
    int? accountId,
    bool clearAccountId = false,
    int? personId,
    bool clearPersonId = false,
    int? installmentId,
    bool clearInstallmentId = false,
    int? billOccurrenceId,
    bool clearBillOccurrenceId = false,
    ChequeStatus? status,
    bool? isSayadRegistered,
    int? linkedAccountTxId,
    bool clearLinkedAccountTxId = false,
    String? receiptPath,
    bool clearReceiptPath = false,
    String? note,
    bool clearNote = false,
  }) {
    return ChequeEntity(
      id: id ?? this.id,
      type: type ?? this.type,
      sayadiId: clearSayadiId ? null : (sayadiId ?? this.sayadiId),
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      bankName: bankName ?? this.bankName,
      accountId: clearAccountId ? null : (accountId ?? this.accountId),
      personId: clearPersonId ? null : (personId ?? this.personId),
      installmentId:
          clearInstallmentId ? null : (installmentId ?? this.installmentId),
      billOccurrenceId: clearBillOccurrenceId
          ? null
          : (billOccurrenceId ?? this.billOccurrenceId),
      status: status ?? this.status,
      isSayadRegistered: isSayadRegistered ?? this.isSayadRegistered,
      linkedAccountTxId: clearLinkedAccountTxId
          ? null
          : (linkedAccountTxId ?? this.linkedAccountTxId),
      receiptPath: clearReceiptPath ? null : (receiptPath ?? this.receiptPath),
      note: clearNote ? null : (note ?? this.note),
    );
  }

  @override
  List<Object?> get props => [
        id,
        type,
        sayadiId,
        amount,
        dueDate,
        bankName,
        accountId,
        personId,
        installmentId,
        billOccurrenceId,
        status,
        isSayadRegistered,
        linkedAccountTxId,
        receiptPath,
        note,
      ];
}
