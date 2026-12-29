import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  final String message;

  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

final class DatabaseFailure extends Failure {
  const DatabaseFailure([super.message = 'خطا در پایگاه داده']);
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

final class StorageFailure extends Failure {
  const StorageFailure([super.message = 'خطا در ذخیره‌سازی فایل']);
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'خطای غیرمنتظره‌ای رخ داد']);
}
