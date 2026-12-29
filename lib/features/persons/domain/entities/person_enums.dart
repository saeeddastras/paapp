enum PersonGroupTag {
  family('FAMILY', 'خانواده'),
  friend('FRIEND', 'دوست'),
  colleague('COLLEAGUE', 'همکار'),
  shop('SHOP', 'فروشگاه / خدماتی'),
  other('OTHER', 'سایر');

  final String code;
  final String label;

  const PersonGroupTag(this.code, this.label);

  static PersonGroupTag fromCode(String? code) {
    return PersonGroupTag.values.firstWhere(
      (e) => e.code == code,
      orElse: () => PersonGroupTag.other,
    );
  }
}

enum PersonEntryType {
  debtIncrease(
    'DEBT_INCREASE',
    'بدهکار شدم',
    'افزایش بدهی شما به این شخص',
    -1,
  ),
  creditIncrease(
    'CREDIT_INCREASE',
    'طلبکار شدم',
    'افزایش طلب شما از این شخص',
    1,
  ),
  paymentMade(
    'PAYMENT_MADE',
    'پرداخت کردم',
    'پرداخت وجه به شخص و کاهش بدهی',
    1,
  ),
  paymentReceived(
    'PAYMENT_RECEIVED',
    'دریافت کردم',
    'دریافت وجه از شخص و کاهش طلب',
    -1,
  );

  final String code;
  final String label;
  final String description;
  final int sign;

  const PersonEntryType(this.code, this.label, this.description, this.sign);

  int signedDelta(int amount) => sign * amount;

  /// True when linking a bank account deducts money from that account.
  bool get isOutflowFromBank =>
      this == PersonEntryType.paymentMade ||
      this == PersonEntryType.creditIncrease;

  /// True when linking a bank account deposits money into that account.
  bool get isInflowToBank =>
      this == PersonEntryType.paymentReceived ||
      this == PersonEntryType.debtIncrease;

  String get accountTxType =>
      isOutflowFromBank ? 'PERSON_SETTLEMENT_OUT' : 'PERSON_SETTLEMENT_IN';

  static PersonEntryType fromCode(String? code) {
    return PersonEntryType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => PersonEntryType.debtIncrease,
    );
  }
}
