import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_coverage_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:shamsi_date/shamsi_date.dart';

abstract final class ChequeCoverageCalculator {
  /// Calculates per-account 7-day and 30-day deficit alerts for active issued
  /// cheques assigned to a checking account.
  static List<ChequeCoverageEntity> calculateWarnings({
    required List<ChequeEntity> cheques,
    required List<AccountEntity> accounts,
    Jalali? today,
  }) {
    final refToday = today ?? JalaliDateUtils.todayJalali();
    final activeAccountsById = {
      for (final a in accounts)
        if (a.id != null && !a.isArchived) a.id!: a,
    };

    final issuedPendingByAccount = <int, List<ChequeEntity>>{};
    for (final ch in cheques) {
      if (!ch.type.isIssued || !ch.status.isPending) continue;
      final accId = ch.accountId;
      if (accId == null || !activeAccountsById.containsKey(accId)) continue;
      issuedPendingByAccount.putIfAbsent(accId, () => []).add(ch);
    }

    final warnings = <ChequeCoverageEntity>[];
    for (final entry in issuedPendingByAccount.entries) {
      final account = activeAccountsById[entry.key]!;
      final items = entry.value..sort((a, b) => a.dueDate.compareTo(b.dueDate));

      var total7 = 0;
      var count7 = 0;
      int? earliest7;
      var total30 = 0;
      var count30 = 0;
      int? earliest30;

      for (final ch in items) {
        final offset = JalaliDateUtils.daysBetweenJalali(refToday, ch.dueJalali);
        if (offset <= 7) {
          total7 += ch.amount;
          count7++;
          earliest7 ??= ch.dueDate;
        }
        if (offset <= 30) {
          total30 += ch.amount;
          count30++;
          earliest30 ??= ch.dueDate;
        }
      }

      if (count7 > 0 && total7 > account.currentBalance) {
        warnings.add(
          ChequeCoverageEntity(
            accountId: account.id!,
            accountName: account.name,
            accountBalance: account.currentBalance,
            windowDays: 7,
            totalDueAmount: total7,
            chequeCount: count7,
            deficitAmount: total7 - account.currentBalance,
            earliestDueDateEpoch: earliest7!,
          ),
        );
      } else if (count30 > 0 && total30 > account.currentBalance) {
        warnings.add(
          ChequeCoverageEntity(
            accountId: account.id!,
            accountName: account.name,
            accountBalance: account.currentBalance,
            windowDays: 30,
            totalDueAmount: total30,
            chequeCount: count30,
            deficitAmount: total30 - account.currentBalance,
            earliestDueDateEpoch: earliest30!,
          ),
        );
      }
    }

    warnings.sort((a, b) {
      final w = a.windowDays.compareTo(b.windowDays);
      if (w != 0) return w;
      return b.deficitAmount.compareTo(a.deficitAmount);
    });
    return warnings;
  }
}
