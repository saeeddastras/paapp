import 'package:paapp/features/persons/data/models/person.dart';
import 'package:paapp/features/persons/data/models/person_entry.dart';
import 'package:paapp/features/persons/data/models/person_entry_item.dart';
import 'package:paapp/features/persons/data/models/settlement_checkpoint.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_item_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:paapp/features/persons/domain/entities/settlement_checkpoint_entity.dart';

extension PersonMapper on Person {
  PersonEntity toEntity({
    int netBalance = 0,
    int openEntriesCount = 0,
  }) =>
      PersonEntity(
        id: id,
        name: name,
        phone: phone,
        cardNumber: cardNumber,
        iban: iban,
        groupTag: groupTag,
        includeInNetWorth: includeInNetWorth,
        netBalance: netBalance,
        openEntriesCount: openEntriesCount,
        createdAt: createdAt,
      );
}

extension PersonEntryItemMapper on PersonEntryItem {
  PersonEntryItemEntity toEntity() => PersonEntryItemEntity(
        id: id,
        entryId: entryId,
        itemTitle: itemTitle,
        itemAmount: itemAmount,
      );
}

extension PersonEntryMapper on PersonEntry {
  PersonEntryEntity toEntity({
    List<PersonEntryItemEntity> items = const [],
    int? linkedAccountId,
    int settledAmount = 0,
  }) =>
      PersonEntryEntity(
        id: id,
        personId: personId,
        type: PersonEntryType.fromCode(type),
        amount: amount,
        title: title,
        note: note,
        entryDate: entryDate,
        dueDate: dueDate,
        trackingCode: trackingCode,
        receiptPath: receiptPath,
        linkedAccountTxId: linkedAccountTxId,
        linkedAccountId: linkedAccountId,
        settlementId: settlementId,
        targetEntryId: targetEntryId,
        settledAmount: settledAmount,
        items: items,
      );
}

extension SettlementCheckpointMapper on SettlementCheckpoint {
  SettlementCheckpointEntity toEntity({
    List<PersonEntryEntity> entries = const [],
  }) =>
      SettlementCheckpointEntity(
        id: id!,
        personId: personId,
        settledAt: settledAt,
        note: note,
        entries: entries,
      );
}
