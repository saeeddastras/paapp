import 'package:equatable/equatable.dart';

class InstallmentPaymentEntity extends Equatable {
  final int? id;
  final int installmentId;
  final int amount;
  final int paidDate;
  final bool isEarlySettlement;
  final String? trackingCode;
  final String? receiptPath;
  final int? linkedAccountTxId;
  final String? note;
  final int createdAt;

  const InstallmentPaymentEntity({
    this.id,
    required this.installmentId,
    required this.amount,
    required this.paidDate,
    this.isEarlySettlement = false,
    this.trackingCode,
    this.receiptPath,
    this.linkedAccountTxId,
    this.note,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        installmentId,
        amount,
        paidDate,
        isEarlySettlement,
        trackingCode,
        receiptPath,
        linkedAccountTxId,
        note,
        createdAt,
      ];
}
