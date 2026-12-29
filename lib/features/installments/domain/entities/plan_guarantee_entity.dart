import 'package:equatable/equatable.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';

class PlanGuaranteeEntity extends Equatable {
  final int? id;
  final int? planId;
  final GuaranteeType guaranteeType;
  final String? name;
  final String? phone;
  final int? amount;
  final String? sayadiId;
  final String? note;

  const PlanGuaranteeEntity({
    this.id,
    this.planId,
    required this.guaranteeType,
    this.name,
    this.phone,
    this.amount,
    this.sayadiId,
    this.note,
  });

  PlanGuaranteeEntity copyWith({
    int? id,
    int? planId,
    GuaranteeType? guaranteeType,
    String? name,
    String? phone,
    int? amount,
    String? sayadiId,
    String? note,
  }) {
    return PlanGuaranteeEntity(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      guaranteeType: guaranteeType ?? this.guaranteeType,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      amount: amount ?? this.amount,
      sayadiId: sayadiId ?? this.sayadiId,
      note: note ?? this.note,
    );
  }

  @override
  List<Object?> get props => [
        id,
        planId,
        guaranteeType,
        name,
        phone,
        amount,
        sayadiId,
        note,
      ];
}
