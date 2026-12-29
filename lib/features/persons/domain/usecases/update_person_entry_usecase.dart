import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_item_entity.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';

class UpdatePersonEntryUseCase {
  final PersonRepository _repository;

  const UpdatePersonEntryUseCase(this._repository);

  Future<Result<void>> call(UpdatePersonEntryParams params) {
    if (params.id <= 0 || params.personId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه ردیف یا شخص معتبر نیست')),
      );
    }
    final trimmedTitle = params.title.trim();
    if (trimmedTitle.isEmpty) {
      return Future.value(
        const Err(ValidationFailure('عنوان رویداد نمی‌تواند خالی باشد')),
      );
    }

    final normalizedItems = <PersonEntryItemEntity>[];
    for (final item in params.items) {
      final itemTitle = item.itemTitle.trim();
      if (itemTitle.isEmpty) {
        return Future.value(
          const Err(ValidationFailure('شرح تمام اقلام ریز باید تکمیل شود')),
        );
      }
      if (item.itemAmount <= 0) {
        return Future.value(
          const Err(ValidationFailure('مبلغ هر قلم ریز باید بزرگ‌تر از صفر باشد')),
        );
      }
      normalizedItems.add(
        item.copyWith(itemTitle: itemTitle),
      );
    }

    final effectiveAmount = normalizedItems.isNotEmpty
        ? normalizedItems.fold<int>(0, (sum, item) => sum + item.itemAmount)
        : params.amount;

    if (effectiveAmount <= 0) {
      return Future.value(
        const Err(ValidationFailure('مبلغ رویداد باید بزرگ‌تر از صفر باشد')),
      );
    }

    final normalizedEntryDate =
        JalaliDateUtils.normalizeEpochToNoon(params.entryDate);
    final normalizedDueDate = params.dueDate == null
        ? null
        : JalaliDateUtils.normalizeEpochToNoon(params.dueDate!);

    return _repository.updatePersonEntry(
      UpdatePersonEntryParams(
        id: params.id,
        personId: params.personId,
        type: params.type,
        amount: effectiveAmount,
        title: trimmedTitle,
        note: _trimOrNull(params.note),
        entryDate: normalizedEntryDate,
        dueDate: normalizedDueDate,
        trackingCode: _trimOrNull(params.trackingCode),
        receiptPath: _trimOrNull(params.receiptPath),
        accountId: params.accountId,
        items: normalizedItems,
      ),
    );
  }

  static String? _trimOrNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
