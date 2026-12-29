import 'package:floor/floor.dart';

@Entity(
  tableName: 'sms_bank_sources',
  indices: [
    Index(value: ['sender_address'], unique: true),
  ],
)
class DiscoveredBankSender {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  @ColumnInfo(name: 'sender_address')
  final String senderAddress;
  @ColumnInfo(name: 'bank_key')
  final String bankKey;
  @ColumnInfo(name: 'bank_display_name')
  final String bankDisplayName;
  @ColumnInfo(name: 'last_seen_epoch')
  final int lastSeenEpoch;

  const DiscoveredBankSender({
    this.id,
    required this.senderAddress,
    required this.bankKey,
    required this.bankDisplayName,
    required this.lastSeenEpoch,
  });
}
