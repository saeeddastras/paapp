import 'package:equatable/equatable.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';

class PersonEntity extends Equatable {
  final int? id;
  final String name;
  final String? phone;
  final String? cardNumber;
  final String? iban;
  final String groupTag;
  final bool includeInNetWorth;
  final int netBalance;
  final int openEntriesCount;
  final int createdAt;

  const PersonEntity({
    this.id,
    required this.name,
    this.phone,
    this.cardNumber,
    this.iban,
    this.groupTag = 'OTHER',
    this.includeInNetWorth = true,
    this.netBalance = 0,
    this.openEntriesCount = 0,
    required this.createdAt,
  });

  PersonGroupTag get group => PersonGroupTag.fromCode(groupTag);

  PersonEntity copyWith({
    int? id,
    String? name,
    String? phone,
    String? cardNumber,
    String? iban,
    String? groupTag,
    bool? includeInNetWorth,
    int? netBalance,
    int? openEntriesCount,
    int? createdAt,
  }) {
    return PersonEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      cardNumber: cardNumber ?? this.cardNumber,
      iban: iban ?? this.iban,
      groupTag: groupTag ?? this.groupTag,
      includeInNetWorth: includeInNetWorth ?? this.includeInNetWorth,
      netBalance: netBalance ?? this.netBalance,
      openEntriesCount: openEntriesCount ?? this.openEntriesCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        phone,
        cardNumber,
        iban,
        groupTag,
        includeInNetWorth,
        netBalance,
        openEntriesCount,
        createdAt,
      ];
}
