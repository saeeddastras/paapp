import 'package:equatable/equatable.dart';

class DiscoveredBankSenderEntity extends Equatable {
  final int? id;
  final String senderAddress;
  final String bankKey;
  final String bankDisplayName;
  final int lastSeenEpoch;

  const DiscoveredBankSenderEntity({
    this.id,
    required this.senderAddress,
    required this.bankKey,
    required this.bankDisplayName,
    required this.lastSeenEpoch,
  });

  @override
  List<Object?> get props => [
        id,
        senderAddress,
        bankKey,
        bankDisplayName,
        lastSeenEpoch,
      ];
}
