import 'package:equatable/equatable.dart';

class SmsMessageEntity extends Equatable {
  final int id;
  final String sender;
  final String body;
  final int receivedAtEpoch;

  const SmsMessageEntity({
    required this.id,
    required this.sender,
    required this.body,
    required this.receivedAtEpoch,
  });

  @override
  List<Object?> get props => [id, sender, body, receivedAtEpoch];
}
