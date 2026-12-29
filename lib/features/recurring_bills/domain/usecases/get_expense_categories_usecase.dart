import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/recurring_bills/domain/entities/expense_category_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class GetExpenseCategoriesUseCase {
  final RecurringBillRepository _repository;

  const GetExpenseCategoriesUseCase(this._repository);

  Future<Result<List<ExpenseCategoryEntity>>> call() {
    return _repository.getExpenseCategories();
  }
}
