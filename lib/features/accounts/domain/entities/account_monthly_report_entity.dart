import 'package:equatable/equatable.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/entities/account_transaction_activity_entity.dart';

class AccountMonthlyReportEntity extends Equatable {
  final AccountEntity account;
  final int totalDepositsToman;
  final int totalWithdrawalsToman;
  final int depositCount;
  final int withdrawalCount;
  final List<AccountTransactionActivityEntity> transactions;
  final bool hasSmsPermission;

  const AccountMonthlyReportEntity({
    required this.account,
    required this.totalDepositsToman,
    required this.totalWithdrawalsToman,
    required this.depositCount,
    required this.withdrawalCount,
    required this.transactions,
    required this.hasSmsPermission,
  });

  int get netChangeToman => totalDepositsToman - totalWithdrawalsToman;

  @override
  List<Object?> get props => [
        account,
        totalDepositsToman,
        totalWithdrawalsToman,
        depositCount,
        withdrawalCount,
        transactions,
        hasSmsPermission,
      ];
}
