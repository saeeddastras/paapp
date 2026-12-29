import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';

abstract interface class ChequeReminderScheduler {
  Future<void> syncChequeReminders(List<ChequeEntity> cheques);
}
