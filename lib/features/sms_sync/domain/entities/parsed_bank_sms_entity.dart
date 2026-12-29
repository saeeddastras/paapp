import 'package:equatable/equatable.dart';

class ParsedBankSmsEntity extends Equatable {
  final int smsId;
  final String rawSender;
  final String normalizedSender;
  final String bankKey;
  final String bankDisplayName;
  final String? accountIdentifier;
  final String? fullAccountNumber;
  final String? cardLast4;
  final bool hasExplicitAccountNumber;
  final int balanceToman;
  final String colorHex;
  final int receivedAtEpoch;

  const ParsedBankSmsEntity({
    required this.smsId,
    required this.rawSender,
    required this.normalizedSender,
    required this.bankKey,
    required this.bankDisplayName,
    this.accountIdentifier,
    this.fullAccountNumber,
    this.cardLast4,
    this.hasExplicitAccountNumber = false,
    required this.balanceToman,
    required this.colorHex,
    required this.receivedAtEpoch,
  });

  String get accountGroupKey =>
      '$bankKey:${accountIdentifier ?? 'DEFAULT'}';

  @override
  List<Object?> get props => [
        smsId,
        rawSender,
        normalizedSender,
        bankKey,
        bankDisplayName,
        accountIdentifier,
        fullAccountNumber,
        cardLast4,
        hasExplicitAccountNumber,
        balanceToman,
        colorHex,
        receivedAtEpoch,
      ];
}
