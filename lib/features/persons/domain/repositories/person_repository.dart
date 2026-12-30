import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/persons/domain/entities/person_detail_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_item_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';

class CreatePersonParams {
  final String name;
  final String? phone;
  final String? cardNumber;
  final String? iban;
  final PersonGroupTag groupTag;
  final bool includeInNetWorth;

  const CreatePersonParams({
    required this.name,
    this.phone,
    this.cardNumber,
    this.iban,
    this.groupTag = PersonGroupTag.other,
    this.includeInNetWorth = true,
  });
}

class UpdatePersonParams {
  final int id;
  final String name;
  final String? phone;
  final String? cardNumber;
  final String? iban;
  final PersonGroupTag groupTag;
  final bool includeInNetWorth;

  const UpdatePersonParams({
    required this.id,
    required this.name,
    this.phone,
    this.cardNumber,
    this.iban,
    this.groupTag = PersonGroupTag.other,
    this.includeInNetWorth = true,
  });
}

class CreatePersonEntryParams {
  final int personId;
  final PersonEntryType type;
  final int amount;
  final String title;
  final String? note;
  final int entryDate;
  final int? dueDate;
  final String? trackingCode;
  final String? receiptPath;
  final int? accountId;
  final int? targetEntryId;
  final List<PersonEntryItemEntity> items;

  const CreatePersonEntryParams({
    required this.personId,
    required this.type,
    required this.amount,
    required this.title,
    this.note,
    required this.entryDate,
    this.dueDate,
    this.trackingCode,
    this.receiptPath,
    this.accountId,
    this.targetEntryId,
    this.items = const [],
  });
}

class UpdatePersonEntryParams {
  final int id;
  final int personId;
  final PersonEntryType type;
  final int amount;
  final String title;
  final String? note;
  final int entryDate;
  final int? dueDate;
  final String? trackingCode;
  final String? receiptPath;
  final int? accountId;
  final List<PersonEntryItemEntity> items;

  const UpdatePersonEntryParams({
    required this.id,
    required this.personId,
    required this.type,
    required this.amount,
    required this.title,
    this.note,
    required this.entryDate,
    this.dueDate,
    this.trackingCode,
    this.receiptPath,
    this.accountId,
    this.items = const [],
  });
}

abstract interface class PersonRepository {
  Future<Result<List<PersonEntity>>> getAllPersons();

  Future<Result<PersonDetailEntity>> getPersonDetail(int personId);

  Future<Result<int>> createPerson(CreatePersonParams params);

  Future<Result<void>> updatePerson(UpdatePersonParams params);

  Future<Result<void>> deletePerson(int personId);

  Future<Result<int>> createPersonEntry(CreatePersonEntryParams params);

  Future<Result<void>> updatePersonEntry(UpdatePersonEntryParams params);

  Future<Result<void>> deletePersonEntry(int entryId);

  Future<Result<int>> closeSettlementPeriod({
    required int personId,
    String? note,
  });

  Future<Result<void>> reopenSettlementPeriod({
    required int personId,
    required int checkpointId,
  });

  Future<Result<List<PersonEntryEntity>>> getOpenEntriesWithDueDate();
}
