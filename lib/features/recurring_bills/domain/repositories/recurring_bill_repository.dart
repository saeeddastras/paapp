import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/expense_category_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:shamsi_date/shamsi_date.dart';

class CreateRecurringBillParams {
  final String title;
  final RecurringBillKind billKind;
  final String? billIdentifier;
  final int? categoryId;
  final int defaultAmount;
  final bool isVariableAmount;
  final BillingCycle billingCycle;
  final int dueDayOfMonth;
  final BillPaymentMethod paymentMethod;
  final int activeMonthsMask;
  final int? personId;
  final int? defaultAccountId;
  final List<int> reminderDays;
  final int? renewalReminderDays;
  final int startDateEpoch;
  final int? endDateEpoch;
  final bool isActive;
  final String? note;

  const CreateRecurringBillParams({
    required this.title,
    required this.billKind,
    this.billIdentifier,
    this.categoryId,
    required this.defaultAmount,
    this.isVariableAmount = false,
    required this.billingCycle,
    required this.dueDayOfMonth,
    this.paymentMethod = BillPaymentMethod.manual,
    this.activeMonthsMask = 4095,
    this.personId,
    this.defaultAccountId,
    this.reminderDays = const [2, 0],
    this.renewalReminderDays,
    required this.startDateEpoch,
    this.endDateEpoch,
    this.isActive = true,
    this.note,
  });
}

class UpdateRecurringBillParams {
  final int billId;
  final String title;
  final RecurringBillKind billKind;
  final String? billIdentifier;
  final int? categoryId;
  final int defaultAmount;
  final bool isVariableAmount;
  final BillingCycle billingCycle;
  final int dueDayOfMonth;
  final BillPaymentMethod paymentMethod;
  final int activeMonthsMask;
  final int? personId;
  final int? defaultAccountId;
  final List<int> reminderDays;
  final int? renewalReminderDays;
  final int startDateEpoch;
  final int? endDateEpoch;
  final bool isActive;
  final String? note;

  const UpdateRecurringBillParams({
    required this.billId,
    required this.title,
    required this.billKind,
    this.billIdentifier,
    this.categoryId,
    required this.defaultAmount,
    this.isVariableAmount = false,
    required this.billingCycle,
    required this.dueDayOfMonth,
    this.paymentMethod = BillPaymentMethod.manual,
    this.activeMonthsMask = 4095,
    this.personId,
    this.defaultAccountId,
    this.reminderDays = const [2, 0],
    this.renewalReminderDays,
    required this.startDateEpoch,
    this.endDateEpoch,
    this.isActive = true,
    this.note,
  });
}

class RenewRecurringBillParams {
  final int oldBillId;
  final int newDefaultAmount;
  final int newStartDateEpoch;
  final int? newEndDateEpoch;
  final int? newDueDayOfMonth;
  final int? renewalReminderDays;
  final String? note;

  const RenewRecurringBillParams({
    required this.oldBillId,
    required this.newDefaultAmount,
    required this.newStartDateEpoch,
    this.newEndDateEpoch,
    this.newDueDayOfMonth,
    this.renewalReminderDays,
    this.note,
  });
}

class PayBillOccurrenceParams {
  final int occurrenceId;
  final int paidAmount;
  final int paidDateEpoch;
  final int? accountId;
  final String? trackingCode;
  final String? receiptPath;
  final String? note;

  const PayBillOccurrenceParams({
    required this.occurrenceId,
    required this.paidAmount,
    required this.paidDateEpoch,
    this.accountId,
    this.trackingCode,
    this.receiptPath,
    this.note,
  });
}

abstract interface class RecurringBillRepository {
  Future<Result<List<RecurringBillSummaryEntity>>> getAllBillSummaries();

  Future<Result<RecurringBillSummaryEntity>> getBillDetail(int billId);

  Future<Result<int>> generateOccurrencesForMonth(
    Jalali targetMonth, {
    bool includeNextMonthForWindow = false,
  });

  Future<Result<int>> createBill(CreateRecurringBillParams params);

  Future<Result<void>> updateBill(UpdateRecurringBillParams params);

  Future<Result<int>> renewBill(RenewRecurringBillParams params);

  Future<Result<void>> toggleBillActive(int billId, bool isActive);

  Future<Result<List<String>>> deleteBill(int billId);

  Future<Result<void>> payOccurrence(PayBillOccurrenceParams params);

  Future<Result<String?>> rollbackOccurrencePayment(int occurrenceId);

  Future<Result<void>> skipOccurrence(int occurrenceId, {String? note});

  Future<Result<void>> unskipOccurrence(int occurrenceId);

  Future<Result<void>> updateOccurrenceExpectedAmount({
    required int occurrenceId,
    required int newExpectedAmount,
    String? note,
  });

  Future<Result<List<ExpenseCategoryEntity>>> getExpenseCategories();

  Future<Result<List<PlanAttachmentEntity>>> getBillAttachments(int billId);

  Future<Result<int>> addBillAttachment({
    required int billId,
    required PlanAttachmentKind kind,
    String? title,
    required String filePath,
  });

  Future<Result<void>> deleteBillAttachment(int attachmentId);
}
