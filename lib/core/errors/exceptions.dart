class LocalDatabaseException implements Exception {
  final String message;

  const LocalDatabaseException(this.message);

  @override
  String toString() => 'LocalDatabaseException: $message';
}

class FileStorageException implements Exception {
  final String message;

  const FileStorageException(this.message);

  @override
  String toString() => 'FileStorageException: $message';
}
