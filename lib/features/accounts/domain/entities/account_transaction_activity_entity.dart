import 'package:equatable/equatable.dart';

enum AccountTransactionDirection { deposit, withdrawal }

enum AccountActivitySource { sms, localTransaction }

class AccountTransactionActivityEntity extends Equatable {
  final String id;
  final AccountTransactionDirection direction;
  final int amountToman;
  final int? balanceAfterToman;
  final String title;
  final String? note;
  final int occurredAtEpoch;
  final AccountActivitySource source;

  const AccountTransactionActivityEntity({
    required this.id,
    required this.direction,
    required this.amountToman,
    this.balanceAfterToman,
    required this.title,
    this.note,
    required this.occurredAtEpoch,
    required this.source,
  });

  bool get isDeposit => direction == AccountTransactionDirection.deposit;

  @override
  List<Object?> get props => [
        id,
        direction,
        amountToman,
        balanceAfterToman,
        title,
        note,
        occurredAtEpoch,
        source,
      ];
}
