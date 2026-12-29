import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_message_entity.dart';

class SmsInboxBatchResult {
  final List<SmsMessageEntity> messages;
  final int nextOffset;
  final int totalCount;
  final bool hasMore;

  const SmsInboxBatchResult({
    required this.messages,
    required this.nextOffset,
    required this.totalCount,
    required this.hasMore,
  });

  const SmsInboxBatchResult.empty()
      : messages = const [],
        nextOffset = 0,
        totalCount = 0,
        hasMore = false;
}

abstract interface class SmsInboxDataSource {
  bool get isSupported;

  Future<bool> hasPermission();

  Future<bool> requestPermission();

  Future<int> countCandidateInboxMessages({int sinceEpoch = 0});

  Future<SmsInboxBatchResult> readCandidateInboxBatch({
    int sinceEpoch = 0,
    int offset = 0,
    int limit = 100,
  });
}

class MethodChannelSmsInboxDataSource implements SmsInboxDataSource {
  static const MethodChannel _channel =
      MethodChannel('com.sdco.app.paapp/sms_inbox');

  const MethodChannelSmsInboxDataSource();

  @override
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get _isAndroid => isSupported;

  @override
  Future<bool> hasPermission() async {
    if (!_isAndroid) return false;
    try {
      final granted = await _channel.invokeMethod<bool>('hasReadSmsPermission');
      return granted ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_isAndroid) return false;
    try {
      final granted =
          await _channel.invokeMethod<bool>('requestReadSmsPermission');
      return granted ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<int> countCandidateInboxMessages({int sinceEpoch = 0}) async {
    if (!_isAndroid) return 0;
    try {
      final count = await _channel.invokeMethod<int>(
        'countCandidateInboxMessages',
        {'sinceEpoch': sinceEpoch},
      );
      return count ?? 0;
    } on MissingPluginException {
      return 0;
    } on PlatformException {
      return 0;
    }
  }

  @override
  Future<SmsInboxBatchResult> readCandidateInboxBatch({
    int sinceEpoch = 0,
    int offset = 0,
    int limit = 100,
  }) async {
    if (!_isAndroid) return const SmsInboxBatchResult.empty();
    try {
      final payload = await _channel.invokeMapMethod<String, dynamic>(
        'readCandidateInboxBatch',
        {
          'sinceEpoch': sinceEpoch,
          'offset': offset,
          'limit': limit,
        },
      );
      if (payload == null) return const SmsInboxBatchResult.empty();

      final rawItems = payload['messages'];
      final messages = <SmsMessageEntity>[];
      if (rawItems is List) {
        for (final item in rawItems) {
          if (item is! Map) continue;
          final id = (item['id'] as num?)?.toInt() ?? 0;
          final sender = item['sender'] as String? ?? '';
          final body = item['body'] as String? ?? '';
          final receivedAtEpoch =
              (item['receivedAtEpoch'] as num?)?.toInt() ?? 0;
          if (sender.isEmpty || body.isEmpty || receivedAtEpoch <= 0) continue;
          messages.add(
            SmsMessageEntity(
              id: id,
              sender: sender,
              body: body,
              receivedAtEpoch: receivedAtEpoch,
            ),
          );
        }
      }

      return SmsInboxBatchResult(
        messages: messages,
        nextOffset: (payload['nextOffset'] as num?)?.toInt() ?? offset,
        totalCount: (payload['totalCount'] as num?)?.toInt() ?? 0,
        hasMore: payload['hasMore'] as bool? ?? false,
      );
    } on MissingPluginException {
      return const SmsInboxBatchResult.empty();
    } on PlatformException {
      return const SmsInboxBatchResult.empty();
    }
  }
}
