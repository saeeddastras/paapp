import 'dart:math' as math;

import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/mappers/account_mapper.dart';
import 'package:paapp/features/cheques/data/datasources/cheque_local_datasource.dart';
import 'package:paapp/features/cheques/data/mappers/cheque_mapper.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_coverage_entity.dart';
import 'package:paapp/features/cheques/domain/services/cheque_coverage_calculator.dart';
import 'package:paapp/features/dashboard/domain/entities/dashboard_summary_entity.dart';
import 'package:paapp/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:paapp/features/installments/data/datasources/installment_local_datasource.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/persons/data/datasources/person_local_datasource.dart';
import 'package:paapp/features/persons/data/repositories/person_repository_impl.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:paapp/features/recurring_bills/data/datasources/recurring_bill_local_datasource.dart';
import 'package:paapp/features/recurring_bills/data/mappers/recurring_bill_mapper.dart';
import 'package:paapp/features/recurring_bills/domain/entities/bill_occurrence_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/domain/services/bill_occurrence_generator.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  final AccountLocalDataSource _accountLocalDataSource;
  final InstallmentLocalDataSource _installmentLocalDataSource;
  final PersonLocalDataSource? _personLocalDataSource;
  final RecurringBillLocalDataSource? _recurringBillLocalDataSource;
  final ChequeLocalDataSource? _chequeLocalDataSource;

  const DashboardRepositoryImpl({
    required AccountLocalDataSource accountLocalDataSource,
    required InstallmentLocalDataSource installmentLocalDataSource,
    PersonLocalDataSource? personLocalDataSource,
    RecurringBillLocalDataSource? recurringBillLocalDataSource,
    ChequeLocalDataSource? chequeLocalDataSource,
  })  : _accountLocalDataSource = accountLocalDataSource,
        _installmentLocalDataSource = installmentLocalDataSource,
        _personLocalDataSource = personLocalDataSource,
        _recurringBillLocalDataSource = recurringBillLocalDataSource,
        _chequeLocalDataSource = chequeLocalDataSource;

  @override
  Future<Result<DashboardSummaryEntity>> getSummary() async {
    try {
      final accountModels = await _accountLocalDataSource.getActiveAccounts();
      final accounts = accountModels.map((e) => e.toEntity()).toList();
      final totalBalance = accounts
          .where((a) => a.includeInTotal)
          .fold<int>(0, (sum, account) => sum + account.currentBalance);
      final activeAccountsCount = accounts
          .where((a) => !a.isInactiveSmsAccount())
          .length;

      final today = JalaliDateUtils.todayJalali();
      final monthStart = JalaliDateUtils.startOfJalaliMonth(today);
      final monthEnd = JalaliDateUtils.endOfJalaliMonth(today);
      final plans = await _installmentLocalDataSource.getAllPlans();
      final planById = {
        for (final plan in plans)
          if (plan.id != null) plan.id!: plan,
      };
      final activePlansCount = plans
          .where(
            (p) =>
                InstallmentPlanStatus.fromCode(p.status) !=
                    InstallmentPlanStatus.cancelled &&
                !p.isCompleted,
          )
          .length;
      final allInstallments =
          await _installmentLocalDataSource.getAllInstallments();

      var overdueCount = 0;
      var overdueAmount = 0;
      var monthInstallmentsAmount = 0;
      var monthlyPaidAmount = 0;
      var next7DaysCommitmentsAmount = 0;
      var next7DaysCommitmentsCount = 0;
      var totalRemainingInstallmentsDebt = 0;
      var totalRemainingInstallmentsCount = 0;
      final categoryRemaining = <InstallmentCategory, int>{};
      final categoryPlanIds = <InstallmentCategory, Set<int>>{};
      final overdueCandidates = <UpcomingInstallmentPreviewEntity>[];
      final upcomingCandidates = <UpcomingInstallmentPreviewEntity>[];

      for (final item in allInstallments) {
        final plan = planById[item.planId];
        if (plan != null &&
            InstallmentPlanStatus.fromCode(plan.status) ==
                InstallmentPlanStatus.cancelled) {
          continue;
        }

        final paymentMethod = InstallmentPaymentMethod.fromCode(
          plan?.paymentMethod,
        );
        final category = InstallmentCategory.fromCode(
          plan?.category ?? InstallmentCategory.bankLoan.code,
        );
        final dueJalali = JalaliDateUtils.jalaliFromEpoch(item.dueDate);

        if (paymentMethod.deductsFromSafeToSpend &&
            JalaliDateUtils.compareJalaliDay(dueJalali, monthStart) >= 0 &&
            JalaliDateUtils.compareJalaliDay(dueJalali, monthEnd) <= 0) {
          final settledPortion = math.min(
            item.paidAmount,
            math.max(0, item.amount - item.waivedAmount),
          );
          if (settledPortion > 0) {
            monthlyPaidAmount += settledPortion;
          }
        }

        final remaining = math.max(
          0,
          item.amount - item.paidAmount - item.waivedAmount,
        );
        if (remaining <= 0) continue;

        totalRemainingInstallmentsCount++;
        totalRemainingInstallmentsDebt += remaining;
        categoryRemaining[category] =
            (categoryRemaining[category] ?? 0) + remaining;
        categoryPlanIds.putIfAbsent(category, () => <int>{}).add(item.planId);

        final daysOffset = JalaliDateUtils.daysBetweenJalali(today, dueJalali);
        final isOverdue = daysOffset < 0;
        final isDueToday = daysOffset == 0;

        if (isOverdue) {
          overdueCount++;
          overdueAmount += remaining;
        } else if (daysOffset <= 7 && paymentMethod.deductsFromSafeToSpend) {
          next7DaysCommitmentsCount++;
          next7DaysCommitmentsAmount += remaining;
        }
        if (paymentMethod.deductsFromSafeToSpend &&
            JalaliDateUtils.compareJalaliDay(dueJalali, monthEnd) <= 0) {
          monthInstallmentsAmount += remaining;
        }

        if (plan != null) {
          final preview = UpcomingInstallmentPreviewEntity(
            planId: item.planId,
            planTitle: plan.title,
            providerName: plan.providerName,
            installmentNumber: item.installmentNumber,
            remainingAmount: remaining,
            dueDateEpoch: item.dueDate,
            category: category,
            paymentMethod: paymentMethod,
            isOverdue: isOverdue,
            isDueToday: isDueToday,
            daysOffsetFromToday: daysOffset,
          );
          if (isOverdue) {
            overdueCandidates.add(preview);
          } else {
            upcomingCandidates.add(preview);
          }
        }
      }

      overdueCandidates.sort(
        (a, b) => a.dueDateEpoch.compareTo(b.dueDateEpoch),
      );
      final overduePreview = overdueCandidates.take(5).toList();

      upcomingCandidates.sort(
        (a, b) => a.dueDateEpoch.compareTo(b.dueDateEpoch),
      );
      final upcomingPreview = upcomingCandidates.take(5).toList();

      final categoryDebtBreakdown = <CategoryDebtSummaryEntity>[
        for (final cat in InstallmentCategory.values)
          if ((categoryRemaining[cat] ?? 0) > 0)
            CategoryDebtSummaryEntity(
              category: cat,
              remainingAmount: categoryRemaining[cat]!,
              activePlanCount: categoryPlanIds[cat]?.length ?? 0,
            ),
      ]..sort((a, b) => b.remainingAmount.compareTo(a.remainingAmount));

      // Recurring bills lazy generation & Safe-to-Spend integration
      var overdueBillsCount = 0;
      var overdueBillsAmount = 0;
      var monthBillsAmount = 0;
      final upcomingBillCandidates = <UpcomingBillPreviewEntity>[];

      final billDataSource = _recurringBillLocalDataSource;
      if (billDataSource != null) {
        final billModels = await billDataSource.getAllBills();
        final existingOccurrences = await billDataSource.getAllOccurrences();

        final billEntities = billModels.map((b) => b.toEntity()).toList();
        final existingEntities =
            existingOccurrences.map((o) => o.toEntity()).toList();
        final generated = BillOccurrenceGenerator.generateForMonth(
          bills: billEntities.where((b) => b.isActive).toList(),
          targetMonth: today,
          existingOccurrences: existingEntities,
        );
        if (generated.isNotEmpty) {
          await billDataSource.insertOccurrencesIgnore(
            generated.map((o) => o.toModel()).toList(),
          );
        }

        final refreshedOccurrences =
            (await billDataSource.getAllOccurrences())
                .map((o) => o.toEntity())
                .toList();
        final occurrencesByBill = <int, List<BillOccurrenceEntity>>{};
        for (final occ in refreshedOccurrences) {
          occurrencesByBill.putIfAbsent(occ.billId, () => []).add(occ);
        }

        for (final bill in billEntities) {
          final billId = bill.id;
          if (billId == null) continue;
          final summary = RecurringBillSummaryEntity(
            bill: bill,
            occurrences: occurrencesByBill[billId] ?? const [],
          );
          for (final occ in summary.occurrences) {
            if (occ.id == null) continue;
            final dueJalali = occ.dueJalali;
            if (occ.isPaid) {
              if (bill.paymentMethod.deductsFromSafeToSpend &&
                  JalaliDateUtils.compareJalaliDay(dueJalali, monthStart) >=
                      0 &&
                  JalaliDateUtils.compareJalaliDay(dueJalali, monthEnd) <= 0) {
                monthlyPaidAmount += occ.paidAmount;
              }
              continue;
            }
            if (!occ.isPending) continue;
            final effectiveAmount = summary.effectiveAmountFor(occ);
            final daysOffset = JalaliDateUtils.daysBetweenJalali(
              today,
              dueJalali,
            );
            final isOverdue = daysOffset < 0;
            final isDueToday = daysOffset == 0;

            if (isOverdue) {
              overdueBillsCount++;
              overdueBillsAmount += effectiveAmount;
            } else if (daysOffset <= 7 &&
                bill.paymentMethod.deductsFromSafeToSpend) {
              next7DaysCommitmentsCount++;
              next7DaysCommitmentsAmount += effectiveAmount;
            }
            if (bill.paymentMethod.deductsFromSafeToSpend &&
                JalaliDateUtils.compareJalaliDay(dueJalali, monthEnd) <= 0) {
              monthBillsAmount += effectiveAmount;
            }
            if (isOverdue || daysOffset <= 30) {
              upcomingBillCandidates.add(
                UpcomingBillPreviewEntity(
                  billId: billId,
                  occurrenceId: occ.id!,
                  billTitle: bill.title,
                  periodKey: occ.periodKey,
                  expectedAmount: effectiveAmount,
                  dueDateEpoch: occ.dueDate,
                  billKind: bill.billKind,
                  paymentMethod: bill.paymentMethod,
                  isVariableAmount: bill.isVariableAmount,
                  isOverdue: isOverdue,
                  isDueToday: isDueToday,
                  daysOffsetFromToday: daysOffset,
                ),
              );
            }
          }
        }
      }

      upcomingBillCandidates.sort(
        (a, b) => a.dueDateEpoch.compareTo(b.dueDateEpoch),
      );
      final upcomingBills = upcomingBillCandidates.take(5).toList();

      // Standalone cheques Safe-to-Spend + full nearest cheques & portfolio summary
      var overdueChequesCount = 0;
      var overdueChequesAmount = 0;
      var monthChequesAmount = 0;
      var pendingIssuedChequesCount = 0;
      var pendingIssuedChequesAmount = 0;
      var pendingReceivedChequesCount = 0;
      var pendingReceivedChequesAmount = 0;
      var bouncedChequesCount = 0;
      final upcomingChequeCandidates = <UpcomingChequePreviewEntity>[];
      var chequeCoverageWarnings = const <ChequeCoverageEntity>[];

      final chequeDataSource = _chequeLocalDataSource;
      if (chequeDataSource != null) {
        final chequeModels = await chequeDataSource.getAllCheques();
        final chequeEntities = chequeModels.map((c) => c.toEntity()).toList();
        chequeCoverageWarnings = ChequeCoverageCalculator.calculateWarnings(
          cheques: chequeEntities,
          accounts: accounts,
          today: today,
        );

        for (final ch in chequeEntities) {
          final dueJalali = ch.dueJalali;
          if (ch.status.isPassed &&
              ch.type.isIssued &&
              !ch.isLinkedToCommitment &&
              JalaliDateUtils.compareJalaliDay(dueJalali, monthStart) >= 0 &&
              JalaliDateUtils.compareJalaliDay(dueJalali, monthEnd) <= 0) {
            monthlyPaidAmount += ch.amount;
          }
          if (ch.status.isBounced) {
            bouncedChequesCount++;
          }
          if (!ch.isActiveCommitment || ch.id == null) continue;

          if (ch.type.isIssued) {
            pendingIssuedChequesCount++;
            pendingIssuedChequesAmount += ch.amount;
          } else {
            pendingReceivedChequesCount++;
            pendingReceivedChequesAmount += ch.amount;
          }

          final daysOffset = JalaliDateUtils.daysBetweenJalali(today, dueJalali);
          final isOverdue = ch.status.isBounced || daysOffset < 0;
          final isDueToday = daysOffset == 0;

          if (ch.type.isIssued && !ch.isLinkedToCommitment) {
            if (isOverdue) {
              overdueChequesCount++;
              overdueChequesAmount += ch.amount;
            } else if (daysOffset <= 7) {
              next7DaysCommitmentsCount++;
              next7DaysCommitmentsAmount += ch.amount;
            }
            if (JalaliDateUtils.compareJalaliDay(dueJalali, monthEnd) <= 0) {
              monthChequesAmount += ch.amount;
            }
          }

          upcomingChequeCandidates.add(
            UpcomingChequePreviewEntity(
              chequeId: ch.id!,
              type: ch.type,
              bankName: ch.bankName,
              sayadiId: ch.sayadiId,
              amount: ch.amount,
              dueDateEpoch: ch.dueDate,
              isSayadRegistered: ch.isSayadRegistered,
              isBounced: ch.status.isBounced,
              isLinkedToCommitment: ch.isLinkedToCommitment,
              note: ch.note,
              isOverdue: isOverdue,
              isDueToday: isDueToday,
              daysOffsetFromToday: daysOffset,
            ),
          );
        }
      }
      upcomingChequeCandidates.sort(
        (a, b) => a.dueDateEpoch.compareTo(b.dueDateEpoch),
      );
      final upcomingCheques = upcomingChequeCandidates.take(5).toList();

      var totalReceivableFromPersons = 0;
      var totalDebtToPersons = 0;
      const monthPersonsDebtAmount = 0;
      final upcomingPersonDebtCandidates = <UpcomingPersonDebtPreviewEntity>[];
      if (_personLocalDataSource != null) {
        final persons = await _personLocalDataSource.getAllPersons();
        final openEntries = await _personLocalDataSource.getAllOpenEntries();
        final personNameById = <int, String>{
          for (final person in persons)
            if (person.id != null) person.id!: person.name,
        };
        final settledByTargetId = <int, int>{};
        final balanceByPerson = <int, int>{};
        for (final entry in openEntries) {
          final entryType = PersonEntryType.fromCode(entry.type);
          final delta = PersonRepositoryImpl.deltaForEntryType(
            entry.type,
            entry.amount,
          );
          balanceByPerson.update(
            entry.personId,
            (prev) => prev + delta,
            ifAbsent: () => delta,
          );
          if (entry.targetEntryId != null && entryType.isSettlement) {
            settledByTargetId.update(
              entry.targetEntryId!,
              (prev) => prev + entry.amount,
              ifAbsent: () => entry.amount,
            );
          }
        }
        for (final person in persons) {
          if (person.id == null) continue;
          final net = balanceByPerson[person.id!] ?? 0;
          if (net > 0) {
            totalReceivableFromPersons += net;
          } else if (net < 0) {
            totalDebtToPersons += net.abs();
          }
        }
        for (final entry in openEntries) {
          final entryId = entry.id;
          final dueDateEpoch = entry.dueDate;
          if (entryId == null || dueDateEpoch == null) continue;
          final entryType = PersonEntryType.fromCode(entry.type);
          if (entryType != PersonEntryType.debtIncrease) continue;
          final remaining = math.max(
            0,
            entry.amount - (settledByTargetId[entryId] ?? 0),
          );
          if (remaining <= 0) continue;
          final dueJalali = JalaliDateUtils.jalaliFromEpoch(dueDateEpoch);
          final daysOffset = JalaliDateUtils.daysBetweenJalali(
            today,
            dueJalali,
          );
          upcomingPersonDebtCandidates.add(
            UpcomingPersonDebtPreviewEntity(
              entryId: entryId,
              personId: entry.personId,
              personName: personNameById[entry.personId] ?? 'شخص',
              title: entry.title,
              remainingAmount: remaining,
              dueDateEpoch: dueDateEpoch,
              isOverdue: daysOffset < 0,
              isDueToday: daysOffset == 0,
              daysOffsetFromToday: daysOffset,
            ),
          );
        }
      }
      upcomingPersonDebtCandidates.sort(
        (a, b) => a.dueDateEpoch.compareTo(b.dueDateEpoch),
      );
      final upcomingPersonDebts = upcomingPersonDebtCandidates.take(5).toList();

      final totalMonthlyCommitments = monthInstallmentsAmount +
          monthBillsAmount +
          monthChequesAmount +
          monthPersonsDebtAmount;
      final safeToSpend = totalBalance - totalMonthlyCommitments;

      return Success(
        DashboardSummaryEntity(
          totalBalance: totalBalance,
          overdueAmount: overdueAmount,
          overdueCount: overdueCount,
          overdueBillsAmount: overdueBillsAmount,
          overdueBillsCount: overdueBillsCount,
          overdueChequesAmount: overdueChequesAmount,
          overdueChequesCount: overdueChequesCount,
          safeToSpend: safeToSpend,
          monthlyObligations: totalMonthlyCommitments,
          monthlyPaidAmount: monthlyPaidAmount,
          monthlyInstallmentsCommitment: monthInstallmentsAmount,
          monthlyBillsCommitment: monthBillsAmount,
          monthlyChequesCommitment: monthChequesAmount,
          monthlyPersonsDebtCommitment: monthPersonsDebtAmount,
          next7DaysCommitmentsAmount: next7DaysCommitmentsAmount,
          next7DaysCommitmentsCount: next7DaysCommitmentsCount,
          activeAccountsCount: activeAccountsCount,
          totalAccountsCount: accounts.length,
          activePlansCount: activePlansCount,
          totalRemainingInstallmentsDebt: totalRemainingInstallmentsDebt,
          totalRemainingInstallmentsCount: totalRemainingInstallmentsCount,
          pendingIssuedChequesCount: pendingIssuedChequesCount,
          pendingIssuedChequesAmount: pendingIssuedChequesAmount,
          pendingReceivedChequesCount: pendingReceivedChequesCount,
          pendingReceivedChequesAmount: pendingReceivedChequesAmount,
          bouncedChequesCount: bouncedChequesCount,
          totalReceivableFromPersons: totalReceivableFromPersons,
          totalDebtToPersons: totalDebtToPersons,
          categoryDebtBreakdown: categoryDebtBreakdown,
          overdueInstallments: overduePreview,
          upcomingInstallments: upcomingPreview,
          upcomingBills: upcomingBills,
          upcomingCheques: upcomingCheques,
          upcomingPersonDebts: upcomingPersonDebts,
          chequeCoverageWarnings: chequeCoverageWarnings,
        ),
      );
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }
}
