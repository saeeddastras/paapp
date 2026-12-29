import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';

abstract interface class ReminderScheduler {
  Future<void> syncInstallmentReminders(
    List<InstallmentPlanSummaryEntity> plans,
  );
}
