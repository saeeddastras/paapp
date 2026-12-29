import 'package:equatable/equatable.dart';
import 'package:paapp/features/sms_sync/domain/entities/parsed_bank_sms_entity.dart';

class ParsedBankSmsTransactionEntity extends Equatable {
  final ParsedBankSmsEntity parsedSms;
  final bool isDeposit;
  final int amountToman;
  final String title;

  const ParsedBankSmsTransactionEntity({
    required this.parsedSms,
    required this.isDeposit,
    required this.amountToman,
    required this.title,
  });

  @override
  List<Object?> get props => [parsedSms, isDeposit, amountToman, title];
}
