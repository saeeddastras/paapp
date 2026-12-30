import 'package:equatable/equatable.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:paapp/features/persons/domain/entities/person_linked_commitment_entity.dart';
import 'package:paapp/features/persons/domain/entities/settlement_checkpoint_entity.dart';

class PersonDetailEntity extends Equatable {
  final PersonEntity person;
  final List<PersonEntryEntity> openEntries;
  final List<SettlementCheckpointEntity> closedPeriods;
  final List<PersonLinkedInstallmentPlanEntity> linkedPlans;
  final List<PersonLinkedRecurringBillEntity> linkedBills;
  final List<PersonLinkedChequeEntity> linkedCheques;

  const PersonDetailEntity({
    required this.person,
    this.openEntries = const [],
    this.closedPeriods = const [],
    this.linkedPlans = const [],
    this.linkedBills = const [],
    this.linkedCheques = const [],
  });

  int get netBalance => person.netBalance;

  bool get canCloseSettlement => netBalance == 0 && openEntries.isNotEmpty;

  int get openDebtIncreasesTotal => openEntries
      .where((e) => e.type == PersonEntryType.debtIncrease)
      .fold<int>(0, (sum, e) => sum + e.amount);

  int get openCreditIncreasesTotal => openEntries
      .where((e) => e.type == PersonEntryType.creditIncrease)
      .fold<int>(0, (sum, e) => sum + e.amount);

  int get openDebtSettlementsTotal => openEntries
      .where((e) => e.type == PersonEntryType.paymentMade)
      .fold<int>(0, (sum, e) => sum + e.amount);

  int get openCreditSettlementsTotal => openEntries
      .where((e) => e.type == PersonEntryType.paymentReceived)
      .fold<int>(0, (sum, e) => sum + e.amount);

  int get openSettlementsTotal =>
      openDebtSettlementsTotal + openCreditSettlementsTotal;

  int get openCreditsTotal => openEntries
      .where(
        (e) =>
            e.type == PersonEntryType.creditIncrease ||
            e.type == PersonEntryType.paymentMade,
      )
      .fold<int>(0, (sum, e) => sum + e.amount);

  int get openDebtsTotal => openEntries
      .where(
        (e) =>
            e.type == PersonEntryType.debtIncrease ||
            e.type == PersonEntryType.paymentReceived,
      )
      .fold<int>(0, (sum, e) => sum + e.amount);

  bool get hasLinkedCommitments =>
      linkedPlans.isNotEmpty ||
      linkedBills.isNotEmpty ||
      linkedCheques.isNotEmpty;

  int get linkedInstallmentsRemainingTotal => linkedPlans
      .where((p) => !p.isCancelled && !p.isCompleted)
      .fold<int>(0, (sum, p) => sum + p.remainingAmount);

  @override
  List<Object?> get props => [
        person,
        openEntries,
        closedPeriods,
        linkedPlans,
        linkedBills,
        linkedCheques,
      ];
}
