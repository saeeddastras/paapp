import 'package:equatable/equatable.dart';

enum PlanAttachmentKind {
  contract('CONTRACT', 'قرارداد'),
  invoice('INVOICE', 'فاکتور'),
  warranty('WARRANTY', 'ضمانت‌نامه'),
  chequeImage('CHEQUE_IMAGE', 'تصویر چک'),
  other('OTHER', 'سایر مدارک');

  final String code;
  final String label;

  const PlanAttachmentKind(this.code, this.label);

  static PlanAttachmentKind fromCode(String? code) {
    final normalized = code?.trim().toUpperCase();
    return PlanAttachmentKind.values.firstWhere(
      (e) => e.code == normalized,
      orElse: () => PlanAttachmentKind.other,
    );
  }
}

class PlanAttachmentEntity extends Equatable {
  final int? id;
  final int? planId;
  final int? billId;
  final PlanAttachmentKind kind;
  final String? title;
  final String filePath;
  final int createdAt;

  const PlanAttachmentEntity({
    this.id,
    this.planId,
    this.billId,
    required this.kind,
    this.title,
    required this.filePath,
    required this.createdAt,
  });

  String get displayTitle {
    final trimmed = title?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    return kind.label;
  }

  @override
  List<Object?> get props => [
        id,
        planId,
        billId,
        kind,
        title,
        filePath,
        createdAt,
      ];
}
