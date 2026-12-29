import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/cheques/data/datasources/cheque_local_datasource.dart';
import 'package:paapp/features/cheques/data/mappers/cheque_mapper.dart';
import 'package:paapp/features/cheques/data/models/cheque.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';

class ChequeRepositoryImpl implements ChequeRepository {
  final ChequeLocalDataSource _localDataSource;
  final ImageStorageService? _imageStorageService;

  const ChequeRepositoryImpl(
    this._localDataSource, {
    ImageStorageService? imageStorageService,
  }) : _imageStorageService = imageStorageService;

  @override
  Future<Result<List<ChequeEntity>>> getAllCheques() async {
    try {
      final rows = await _localDataSource.getAllCheques();
      return Success(rows.map((e) => e.toEntity()).toList());
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<ChequeEntity>>> getChequesByInstallment(
    int installmentId,
  ) async {
    try {
      final rows = await _localDataSource.getChequesByInstallment(installmentId);
      return Success(rows.map((e) => e.toEntity()).toList());
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<ChequeEntity>>> getChequesByBillOccurrence(
    int billOccurrenceId,
  ) async {
    try {
      final rows =
          await _localDataSource.getChequesByBillOccurrence(billOccurrenceId);
      return Success(rows.map((e) => e.toEntity()).toList());
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<int>> createCheque(CreateChequeParams params) async {
    try {
      final normalizedDue =
          JalaliDateUtils.normalizeEpochToNoon(params.dueDateEpoch);
      final id = await _localDataSource.insertCheque(
        Cheque(
          type: params.type.code,
          sayadiId: _trimOrNull(params.sayadiId),
          amount: params.amount,
          dueDate: normalizedDue,
          bankName: params.bankName.trim(),
          accountId: params.accountId,
          personId: params.personId,
          installmentId: params.installmentId,
          billOccurrenceId: params.billOccurrenceId,
          status: ChequeStatus.pending.code,
          isSayadRegistered: params.isSayadRegistered,
          receiptPath: _trimOrNull(params.receiptPath),
          note: _trimOrNull(params.note),
        ),
      );
      return Success(id);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> updateCheque(UpdateChequeParams params) async {
    try {
      final existing = await _localDataSource.getChequeById(params.chequeId);
      if (existing == null) {
        return const Err(DatabaseFailure('چک مورد نظر یافت نشد'));
      }
      final nextReceiptPath = params.clearReceiptPath
          ? null
          : (_trimOrNull(params.receiptPath) ?? existing.receiptPath);

      await _localDataSource.updateCheque(
        Cheque(
          id: existing.id,
          type: params.type.code,
          sayadiId: _trimOrNull(params.sayadiId),
          amount: params.amount,
          dueDate: JalaliDateUtils.normalizeEpochToNoon(params.dueDateEpoch),
          bankName: params.bankName.trim(),
          accountId: params.accountId,
          personId: params.personId,
          installmentId: existing.installmentId,
          billOccurrenceId: existing.billOccurrenceId,
          status: existing.status,
          isSayadRegistered: params.isSayadRegistered,
          linkedAccountTxId: existing.linkedAccountTxId,
          receiptPath: nextReceiptPath,
          note: _trimOrNull(params.note),
        ),
      );

      final oldPath = existing.receiptPath;
      if (oldPath != null &&
          oldPath.isNotEmpty &&
          oldPath != nextReceiptPath) {
        final stillReferenced =
            await _localDataSource.isReceiptPathReferenced(oldPath);
        if (!stillReferenced) {
          await _imageStorageService?.deleteReceipt(oldPath);
        }
      }
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> passCheque(PassChequeParams params) async {
    try {
      final existing = await _localDataSource.getChequeById(params.chequeId);
      final normalizedPass =
          JalaliDateUtils.normalizeEpochToNoon(params.passDateEpoch);
      final defaultTxNote = existing == null
          ? 'پاس شدن چک'
          : (existing.type == ChequeType.issued.code
              ? 'پاس شدن چک صادره (${existing.bankName})'
              : 'وصول چک دریافتی (${existing.bankName})');
      await _localDataSource.passChequeAtomic(
        chequeId: params.chequeId,
        accountId: params.accountId,
        passDateEpoch: normalizedPass,
        txNote: _trimOrNull(params.note) ?? defaultTxNote,
        note: _trimOrNull(params.note),
        createdAt: JalaliDateUtils.nowEpochUtc(),
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> bounceCheque(int chequeId, {String? note}) async {
    try {
      await _localDataSource.updateChequeStatusAtomic(
        chequeId,
        ChequeStatus.bounced.code,
        note: _trimOrNull(note),
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> returnCheque(int chequeId, {String? note}) async {
    try {
      await _localDataSource.updateChequeStatusAtomic(
        chequeId,
        ChequeStatus.returned.code,
        note: _trimOrNull(note),
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> revertToPending(int chequeId) async {
    try {
      await _localDataSource.revertChequeToPendingAtomic(chequeId);
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> deleteCheque(int chequeId) async {
    try {
      final orphan =
          await _localDataSource.deleteChequeAndCollectReceiptAtomic(chequeId);
      if (orphan != null && orphan.isNotEmpty) {
        await _imageStorageService?.deleteReceipt(orphan);
      }
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  String? _trimOrNull(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}
