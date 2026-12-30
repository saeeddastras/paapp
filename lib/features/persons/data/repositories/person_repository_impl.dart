import 'dart:math' as math;

import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/persons/data/datasources/person_local_datasource.dart';
import 'package:paapp/features/persons/data/mappers/person_mapper.dart';
import 'package:paapp/features/persons/data/models/person.dart';
import 'package:paapp/features/persons/data/models/person_entry.dart';
import 'package:paapp/features/persons/data/models/person_entry_item.dart';
import 'package:paapp/features/persons/domain/entities/person_detail_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_item_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:paapp/features/persons/domain/entities/person_linked_commitment_entity.dart';
import 'package:paapp/features/persons/domain/entities/settlement_checkpoint_entity.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';

class PersonRepositoryImpl implements PersonRepository {
  final PersonLocalDataSource _localDataSource;
  final ImageStorageService? _imageStorageService;

  const PersonRepositoryImpl(
    this._localDataSource, [
    this._imageStorageService,
  ]);

  static int deltaForEntryType(String type, int amount) {
    return PersonEntryType.fromCode(type).signedDelta(amount);
  }

  @override
  Future<Result<List<PersonEntity>>> getAllPersons() async {
    try {
      final rows = await _localDataSource.getAllPersons();
      final openEntries = await _localDataSource.getAllOpenEntries();
      final balanceByPerson = <int, int>{};
      final countByPerson = <int, int>{};
      for (final entry in openEntries) {
        balanceByPerson.update(
          entry.personId,
          (prev) => prev + deltaForEntryType(entry.type, entry.amount),
          ifAbsent: () => deltaForEntryType(entry.type, entry.amount),
        );
        countByPerson.update(
          entry.personId,
          (prev) => prev + 1,
          ifAbsent: () => 1,
        );
      }

      return Success(
        rows
            .map(
              (e) => e.toEntity(
                netBalance: e.id == null ? 0 : (balanceByPerson[e.id!] ?? 0),
                openEntriesCount: e.id == null ? 0 : (countByPerson[e.id!] ?? 0),
              ),
            )
            .toList(),
      );
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<PersonDetailEntity>> getPersonDetail(int personId) async {
    try {
      final personRow = await _localDataSource.getPersonById(personId);
      if (personRow == null) {
        return const Err(DatabaseFailure('شخص مورد نظر یافت نشد'));
      }

      final entryRows = await _localDataSource.getEntriesByPerson(personId);
      final itemRows = await _localDataSource.getItemsByPerson(personId);
      final checkpointRows =
          await _localDataSource.getCheckpointsByPerson(personId);

      final itemsByEntry = <int, List<PersonEntryItemEntity>>{};
      for (final item in itemRows) {
        itemsByEntry
            .putIfAbsent(item.entryId, () => [])
            .add(item.toEntity());
      }

      final settledByTargetId = <int, int>{};
      for (final row in entryRows) {
        final targetId = row.targetEntryId;
        if (targetId == null) continue;
        if (!PersonEntryType.fromCode(row.type).isSettlement) continue;
        settledByTargetId.update(
          targetId,
          (prev) => prev + row.amount,
          ifAbsent: () => row.amount,
        );
      }

      final openEntries = <PersonEntryEntity>[];
      final closedByCheckpoint = <int, List<PersonEntryEntity>>{};
      var netBalance = 0;

      for (final row in entryRows) {
        final items = row.id == null
            ? const <PersonEntryItemEntity>[]
            : (itemsByEntry[row.id!] ?? const <PersonEntryItemEntity>[]);
        int? linkedAccountId;
        if (row.linkedAccountTxId != null) {
          final tx = await _localDataSource.getAccountTransactionById(
            row.linkedAccountTxId!,
          );
          linkedAccountId = tx?.accountId;
        }
        final entity = row.toEntity(
          items: items,
          linkedAccountId: linkedAccountId,
          settledAmount: row.id == null ? 0 : (settledByTargetId[row.id!] ?? 0),
        );
        if (entity.settlementId == null) {
          openEntries.add(entity);
          netBalance += entity.signedAmount;
        } else {
          closedByCheckpoint
              .putIfAbsent(entity.settlementId!, () => [])
              .add(entity);
        }
      }

      final closedPeriods = <SettlementCheckpointEntity>[
        for (final cp in checkpointRows)
          if (cp.id != null)
            cp.toEntity(
              entries: closedByCheckpoint[cp.id!] ?? const [],
            ),
      ];

      // Read-only linked commitments (installments, recurring bills, cheques)
      final plans = await _localDataSource.getInstallmentPlansByPerson(personId);
      final planInstallments =
          await _localDataSource.getInstallmentsForPersonPlans(personId);
      final instByPlan = <int, List<dynamic>>{};
      for (final inst in planInstallments) {
        instByPlan.putIfAbsent(inst.planId, () => []).add(inst);
      }

      final linkedPlans = <PersonLinkedInstallmentPlanEntity>[];
      for (final plan in plans) {
        if (plan.id == null) continue;
        final rows = planInstallments.where((i) => i.planId == plan.id).toList();
        var remaining = 0;
        var unpaidCount = 0;
        for (final inst in rows) {
          final rem = math.max(0, inst.amount - inst.paidAmount - inst.waivedAmount);
          if (rem > 0) {
            unpaidCount++;
            remaining += rem;
          }
        }
        linkedPlans.add(
          PersonLinkedInstallmentPlanEntity(
            planId: plan.id!,
            title: plan.title,
            providerName: plan.providerName,
            category: InstallmentCategory.fromCode(plan.category),
            remainingAmount: remaining,
            unpaidCount: unpaidCount,
            totalCount: plan.totalCount,
            isCompleted: plan.isCompleted,
            isCancelled: plan.status == 'CANCELLED',
          ),
        );
      }

      final bills = await _localDataSource.getRecurringBillsByPerson(personId);
      final billOccs =
          await _localDataSource.getBillOccurrencesForPersonBills(personId);
      final linkedBills = <PersonLinkedRecurringBillEntity>[];
      for (final bill in bills) {
        if (bill.id == null) continue;
        final occs = billOccs.where((o) => o.billId == bill.id).toList();
        final pendingCount = occs.where((o) => o.status == 'PENDING').length;
        final paidCount = occs.where((o) => o.status == 'PAID').length;
        linkedBills.add(
          PersonLinkedRecurringBillEntity(
            billId: bill.id!,
            title: bill.title,
            billKind: RecurringBillKind.fromCode(bill.billKind),
            billingCycle: BillingCycle.fromCode(bill.billingCycle),
            defaultAmount: bill.defaultAmount,
            isActive: bill.isActive,
            pendingCount: pendingCount,
            paidCount: paidCount,
          ),
        );
      }

      final chequeRows = await _localDataSource.getChequesByPerson(personId);
      final linkedCheques = <PersonLinkedChequeEntity>[
        for (final ch in chequeRows)
          if (ch.id != null)
            PersonLinkedChequeEntity(
              chequeId: ch.id!,
              type: ChequeType.fromCode(ch.type),
              bankName: ch.bankName,
              amount: ch.amount,
              dueDate: ch.dueDate,
              status: ChequeStatus.fromCode(ch.status),
              sayadiId: ch.sayadiId,
            ),
      ];

      return Success(
        PersonDetailEntity(
          person: personRow.toEntity(
            netBalance: netBalance,
            openEntriesCount: openEntries.length,
          ),
          openEntries: openEntries,
          closedPeriods: closedPeriods,
          linkedPlans: linkedPlans,
          linkedBills: linkedBills,
          linkedCheques: linkedCheques,
        ),
      );
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<int>> createPerson(CreatePersonParams params) async {
    try {
      final id = await _localDataSource.insertPerson(
        Person(
          name: params.name,
          phone: params.phone,
          cardNumber: params.cardNumber,
          iban: params.iban,
          groupTag: params.groupTag.code,
          includeInNetWorth: params.includeInNetWorth,
          createdAt: JalaliDateUtils.nowEpochUtc(),
        ),
      );
      return Success(id);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> updatePerson(UpdatePersonParams params) async {
    try {
      final existing = await _localDataSource.getPersonById(params.id);
      if (existing == null) {
        return const Err(DatabaseFailure('شخص مورد نظر یافت نشد'));
      }
      await _localDataSource.updatePerson(
        Person(
          id: existing.id,
          name: params.name,
          phone: params.phone,
          cardNumber: params.cardNumber,
          iban: params.iban,
          groupTag: params.groupTag.code,
          includeInNetWorth: params.includeInNetWorth,
          createdAt: existing.createdAt,
        ),
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> deletePerson(int personId) async {
    try {
      final orphans = await _localDataSource.deletePersonAtomic(personId);
      for (final path in orphans) {
        await _imageStorageService?.deleteReceipt(path);
      }
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<int>> createPersonEntry(CreatePersonEntryParams params) async {
    try {
      final person = await _localDataSource.getPersonById(params.personId);
      if (person == null) {
        return const Err(DatabaseFailure('شخص مورد نظر یافت نشد'));
      }
      final txType = params.accountId == null ? null : params.type.accountTxType;
      final txNote = params.accountId == null
          ? null
          : '${params.type.label}: ${person.name} • ${params.title}';

      final entryId = await _localDataSource.createEntryAtomic(
        entry: PersonEntry(
          personId: params.personId,
          type: params.type.code,
          amount: params.amount,
          title: params.title,
          note: params.note,
          entryDate: params.entryDate,
          dueDate: params.dueDate,
          trackingCode: params.trackingCode,
          receiptPath: params.receiptPath,
          targetEntryId: params.targetEntryId,
        ),
        items: params.items
            .map(
              (i) => PersonEntryItem(
                entryId: 0,
                itemTitle: i.itemTitle,
                itemAmount: i.itemAmount,
              ),
            )
            .toList(),
        accountId: params.accountId,
        txType: txType,
        txNote: txNote,
      );
      return Success(entryId);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> updatePersonEntry(UpdatePersonEntryParams params) async {
    try {
      final person = await _localDataSource.getPersonById(params.personId);
      if (person == null) {
        return const Err(DatabaseFailure('شخص مورد نظر یافت نشد'));
      }
      final txType = params.accountId == null ? null : params.type.accountTxType;
      final txNote = params.accountId == null
          ? null
          : '${params.type.label}: ${person.name} • ${params.title}';

      final orphan = await _localDataSource.updateEntryAtomic(
        entryId: params.id,
        newType: params.type.code,
        newAmount: params.amount,
        newTitle: params.title,
        newNote: params.note,
        newEntryDate: params.entryDate,
        newDueDate: params.dueDate,
        newTrackingCode: params.trackingCode,
        newReceiptPath: params.receiptPath,
        accountId: params.accountId,
        txType: txType,
        txNote: txNote,
        items: params.items
            .map(
              (i) => PersonEntryItem(
                entryId: params.id,
                itemTitle: i.itemTitle,
                itemAmount: i.itemAmount,
              ),
            )
            .toList(),
      );
      if (orphan != null) {
        await _imageStorageService?.deleteReceipt(orphan);
      }
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> deletePersonEntry(int entryId) async {
    try {
      final orphan = await _localDataSource.deleteEntryAtomic(entryId);
      if (orphan != null) {
        await _imageStorageService?.deleteReceipt(orphan);
      }
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<int>> closeSettlementPeriod({
    required int personId,
    String? note,
  }) async {
    try {
      final checkpointId = await _localDataSource.closeSettlementPeriodAtomic(
        personId: personId,
        settledAt: JalaliDateUtils.nowEpochUtc(),
        note: note,
      );
      return Success(checkpointId);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> reopenSettlementPeriod({
    required int personId,
    required int checkpointId,
  }) async {
    try {
      await _localDataSource.reopenSettlementPeriodAtomic(
        personId: personId,
        checkpointId: checkpointId,
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<PersonEntryEntity>>> getOpenEntriesWithDueDate() async {
    try {
      final rows = await _localDataSource.getOpenEntriesWithDueDate();
      return Success(rows.map((e) => e.toEntity()).toList());
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }
}
