import 'package:floor/floor.dart';

@Entity(tableName: 'sms_sync_state')
class SmsSyncState {
  @PrimaryKey()
  final int id;
  @ColumnInfo(name: 'last_scanned_sms_epoch')
  final int lastScannedSmsEpoch;
  @ColumnInfo(name: 'last_sync_completed_at')
  final int lastSyncCompletedAt;

  const SmsSyncState({
    this.id = 1,
    required this.lastScannedSmsEpoch,
    required this.lastSyncCompletedAt,
  });
}
