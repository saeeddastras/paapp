import 'dart:convert';

import 'package:paapp/features/accounts/data/models/category.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';
import 'package:paapp/features/recurring_bills/data/models/recurring_bill.dart';
import 'package:paapp/features/recurring_bills/domain/entities/bill_occurrence_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/expense_category_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';

extension RecurringBillMapper on RecurringBill {
  RecurringBillEntity toEntity() {
    return RecurringBillEntity(
      id: id,
      title: title,
      billKind: RecurringBillKind.fromCode(billKind),
      billIdentifier: billIdentifier,
      categoryId: categoryId,
      defaultAmount: defaultAmount,
      isVariableAmount: isVariableAmount,
      billingCycle: BillingCycle.fromCode(billingCycle),
      dueDayOfMonth: dueDayOfMonth,
      paymentMethod: BillPaymentMethod.fromCode(paymentMethod),
      activeMonthsMask: activeMonthsMask,
      personId: personId,
      defaultAccountId: defaultAccountId,
      reminderDays: _parseReminderDays(reminderDaysJson),
      renewalReminderDays: renewalReminderDays,
      startDate: startDate,
      endDate: endDate,
      isActive: isActive,
      note: note,
      createdAt: createdAt,
    );
  }
}

extension RecurringBillEntityMapper on RecurringBillEntity {
  RecurringBill toModel() {
    return RecurringBill(
      id: id,
      title: title,
      billKind: billKind.code,
      billIdentifier: billIdentifier,
      categoryId: categoryId,
      defaultAmount: defaultAmount,
      isVariableAmount: isVariableAmount,
      billingCycle: billingCycle.code,
      dueDayOfMonth: dueDayOfMonth,
      paymentMethod: paymentMethod.code,
      activeMonthsMask: activeMonthsMask,
      personId: personId,
      defaultAccountId: defaultAccountId,
      reminderDaysJson: jsonEncode(reminderDays),
      renewalReminderDays: renewalReminderDays,
      startDate: startDate,
      endDate: endDate,
      isActive: isActive,
      note: note,
      createdAt: createdAt,
    );
  }
}

extension BillOccurrenceMapper on BillOccurrence {
  BillOccurrenceEntity toEntity() {
    return BillOccurrenceEntity(
      id: id,
      billId: billId,
      periodKey: periodKey,
      dueDate: dueDate,
      expectedAmount: expectedAmount,
      paidAmount: paidAmount,
      status: BillOccurrenceStatus.fromCode(status),
      paidDate: paidDate,
      trackingCode: trackingCode,
      receiptPath: receiptPath,
      linkedAccountTxId: linkedAccountTxId,
      note: note,
    );
  }
}

extension BillOccurrenceEntityMapper on BillOccurrenceEntity {
  BillOccurrence toModel() {
    return BillOccurrence(
      id: id,
      billId: billId,
      periodKey: periodKey,
      dueDate: dueDate,
      expectedAmount: expectedAmount,
      paidAmount: paidAmount,
      status: status.code,
      paidDate: paidDate,
      trackingCode: trackingCode,
      receiptPath: receiptPath,
      linkedAccountTxId: linkedAccountTxId,
      note: note,
    );
  }
}

extension ExpenseCategoryMapper on Category {
  ExpenseCategoryEntity toExpenseCategoryEntity() {
    return ExpenseCategoryEntity(
      id: id,
      name: name,
      type: type,
      iconName: iconName,
      colorHex: colorHex,
      monthlyBudget: monthlyBudget,
    );
  }
}

List<int> _parseReminderDays(String rawJson) {
  try {
    final decoded = jsonDecode(rawJson);
    if (decoded is List) {
      return decoded.whereType<num>().map((e) => e.toInt()).toList();
    }
  } catch (_) {
    // Fallback below.
  }
  return const [2, 0];
}
