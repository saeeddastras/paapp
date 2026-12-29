import 'package:floor/floor.dart';

@Entity(tableName: 'accounts')
class Account {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  final String name;
  @ColumnInfo(name: 'card_number')
  final String? cardNumber;
  @ColumnInfo(name: 'initial_balance')
  final int initialBalance;
  @ColumnInfo(name: 'current_balance')
  final int currentBalance;
  @ColumnInfo(name: 'color_hex')
  final String colorHex;
  @ColumnInfo(name: 'include_in_total')
  final bool includeInTotal;
  @ColumnInfo(name: 'is_archived')
  final bool isArchived;
  @ColumnInfo(name: 'is_manual')
  final bool isManual;
  @ColumnInfo(name: 'sync_from_sms')
  final bool syncFromSms;
  @ColumnInfo(name: 'sort_order')
  final int sortOrder;
  @ColumnInfo(name: 'bank_key')
  final String? bankKey;
  @ColumnInfo(name: 'account_identifier')
  final String? accountIdentifier;
  @ColumnInfo(name: 'last_sms_sync_epoch')
  final int? lastSmsSyncEpoch;

  const Account({
    this.id,
    required this.name,
    this.cardNumber,
    required this.initialBalance,
    required this.currentBalance,
    required this.colorHex,
    this.includeInTotal = true,
    this.isArchived = false,
    this.isManual = false,
    this.syncFromSms = false,
    this.sortOrder = 0,
    this.bankKey,
    this.accountIdentifier,
    this.lastSmsSyncEpoch,
  });
}
