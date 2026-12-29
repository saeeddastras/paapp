import 'package:equatable/equatable.dart';

class PersonEntryItemEntity extends Equatable {
  final int? id;
  final int? entryId;
  final String itemTitle;
  final int itemAmount;

  const PersonEntryItemEntity({
    this.id,
    this.entryId,
    required this.itemTitle,
    required this.itemAmount,
  });

  PersonEntryItemEntity copyWith({
    int? id,
    int? entryId,
    String? itemTitle,
    int? itemAmount,
  }) {
    return PersonEntryItemEntity(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      itemTitle: itemTitle ?? this.itemTitle,
      itemAmount: itemAmount ?? this.itemAmount,
    );
  }

  @override
  List<Object?> get props => [id, entryId, itemTitle, itemAmount];
}
