import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_item_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:shamsi_date/shamsi_date.dart';

class PersonEntryEntity extends Equatable {
  final int? id;
  final int personId;
  final PersonEntryType type;
  final int amount;
  final String title;
  final String? note;
  final int entryDate;
  final int? dueDate;
  final String? trackingCode;
  final String? receiptPath;
  final int? linkedAccountTxId;
  final int? linkedAccountId;
  final int? settlementId;
  final int? targetEntryId;
  final int settledAmount;
  final List<PersonEntryItemEntity> items;

  const PersonEntryEntity({
    this.id,
    required this.personId,
    required this.type,
    required this.amount,
    required this.title,
    this.note,
    required this.entryDate,
    this.dueDate,
    this.trackingCode,
    this.receiptPath,
    this.linkedAccountTxId,
    this.linkedAccountId,
    this.settlementId,
    this.targetEntryId,
    this.settledAmount = 0,
    this.items = const [],
  });

  bool get isClosed => settlementId != null;

  bool get hasItems => items.isNotEmpty;

  int get signedAmount => type.signedDelta(amount);

  int get remainingAmount =>
      type.isSettlement ? 0 : math.max(0, amount - settledAmount);

  bool get isItemSettled => !type.isSettlement && remainingAmount == 0;

  bool get hasPartialSettlement =>
      !type.isSettlement && settledAmount > 0 && remainingAmount > 0;

  Jalali get entryJalali => JalaliDateUtils.jalaliFromEpoch(entryDate);

  Jalali? get dueJalali =>
      dueDate == null ? null : JalaliDateUtils.jalaliFromEpoch(dueDate!);

  bool isOverdueAt(Jalali today) {
    if (isClosed || dueDate == null) return false;
    return JalaliDateUtils.compareJalaliDay(today, dueJalali!) > 0;
  }

  bool isDueTodayAt(Jalali today) {
    if (isClosed || dueDate == null) return false;
    return JalaliDateUtils.compareJalaliDay(today, dueJalali!) == 0;
  }

  int? daysOffsetFrom(Jalali today) {
    if (dueDate == null) return null;
    return JalaliDateUtils.daysBetweenJalali(today, dueJalali!);
  }

  PersonEntryEntity copyWith({
    int? id,
    int? personId,
    PersonEntryType? type,
    int? amount,
    String? title,
    String? note,
    int? entryDate,
    int? dueDate,
    bool clearDueDate = false,
    String? trackingCode,
    String? receiptPath,
    bool clearReceiptPath = false,
    int? linkedAccountTxId,
    int? linkedAccountId,
    int? settlementId,
    int? targetEntryId,
    int? settledAmount,
    List<PersonEntryItemEntity>? items,
  }) {
    return PersonEntryEntity(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      title: title ?? this.title,
      note: note ?? this.note,
      entryDate: entryDate ?? this.entryDate,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      trackingCode: trackingCode ?? this.trackingCode,
      receiptPath:
          clearReceiptPath ? null : (receiptPath ?? this.receiptPath),
      linkedAccountTxId: linkedAccountTxId ?? this.linkedAccountTxId,
      linkedAccountId: linkedAccountId ?? this.linkedAccountId,
      settlementId: settlementId ?? this.settlementId,
      targetEntryId: targetEntryId ?? this.targetEntryId,
      settledAmount: settledAmount ?? this.settledAmount,
      items: items ?? this.items,
    );
  }

  @override
  List<Object?> get props => [
        id,
        personId,
        type,
        amount,
        title,
        note,
        entryDate,
        dueDate,
        trackingCode,
        receiptPath,
        linkedAccountTxId,
        linkedAccountId,
        settlementId,
        targetEntryId,
        settledAmount,
        items,
      ];
}
