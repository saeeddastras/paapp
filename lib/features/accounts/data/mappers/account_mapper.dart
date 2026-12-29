import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';

extension AccountMapper on Account {
  AccountEntity toEntity() => AccountEntity(
        id: id,
        name: name,
        cardNumber: cardNumber,
        initialBalance: initialBalance,
        currentBalance: currentBalance,
        colorHex: colorHex,
        includeInTotal: includeInTotal,
        isArchived: isArchived,
        isManual: isManual,
        syncFromSms: syncFromSms,
        sortOrder: sortOrder,
        bankKey: bankKey,
        accountIdentifier: accountIdentifier,
        lastSmsSyncEpoch: lastSmsSyncEpoch,
      );
}

extension AccountEntityMapper on AccountEntity {
  Account toModel() => Account(
        id: id,
        name: name,
        cardNumber: cardNumber,
        initialBalance: initialBalance,
        currentBalance: currentBalance,
        colorHex: colorHex,
        includeInTotal: includeInTotal,
        isArchived: isArchived,
        isManual: isManual,
        syncFromSms: syncFromSms,
        sortOrder: sortOrder,
        bankKey: bankKey,
        accountIdentifier: accountIdentifier,
        lastSmsSyncEpoch: lastSmsSyncEpoch,
      );
}
