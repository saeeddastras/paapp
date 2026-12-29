import 'package:paapp/features/sms_sync/data/models/discovered_bank_sender.dart';
import 'package:paapp/features/sms_sync/domain/entities/discovered_bank_sender_entity.dart';

extension DiscoveredBankSenderMapper on DiscoveredBankSender {
  DiscoveredBankSenderEntity toEntity() => DiscoveredBankSenderEntity(
        id: id,
        senderAddress: senderAddress,
        bankKey: bankKey,
        bankDisplayName: bankDisplayName,
        lastSeenEpoch: lastSeenEpoch,
      );
}

extension DiscoveredBankSenderEntityMapper on DiscoveredBankSenderEntity {
  DiscoveredBankSender toModel() => DiscoveredBankSender(
        id: id,
        senderAddress: senderAddress,
        bankKey: bankKey,
        bankDisplayName: bankDisplayName,
        lastSeenEpoch: lastSeenEpoch,
      );
}
