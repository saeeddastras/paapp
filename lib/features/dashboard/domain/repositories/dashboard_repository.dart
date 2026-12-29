import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/dashboard/domain/entities/dashboard_summary_entity.dart';

abstract interface class DashboardRepository {
  Future<Result<DashboardSummaryEntity>> getSummary();
}
