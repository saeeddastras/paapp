import 'package:equatable/equatable.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:shamsi_date/shamsi_date.dart';

class SettlementCheckpointEntity extends Equatable {
  final int id;
  final int personId;
  final int settledAt;
  final String? note;
  final List<PersonEntryEntity> entries;

  const SettlementCheckpointEntity({
    required this.id,
    required this.personId,
    required this.settledAt,
    this.note,
    this.entries = const [],
  });

  Jalali get settledJalali => JalaliDateUtils.jalaliFromEpoch(settledAt);

  int get totalCreditTurnover => entries
      .where((e) => e.signedAmount > 0)
      .fold<int>(0, (sum, e) => sum + e.amount);

  @override
  List<Object?> get props => [id, personId, settledAt, note, entries];
}
