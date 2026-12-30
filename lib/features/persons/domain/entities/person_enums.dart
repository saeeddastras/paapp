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
    'ثبت بدهی',
    'افزایش بدهی شما به این شخص (بدون کسر از موجودی قابل خرج)',
    -1,
  ),
  creditIncrease(
    'CREDIT_INCREASE',
    'ثبت بستانکاری',
    'افزایش بستانکاری (طلب) شما از این شخص',
    1,
  ),
  paymentMade(
    'PAYMENT_MADE',
    'تسویه بدهی',
    'پرداخت وجه و کاهش بدهی شما به این شخص',
    1,
  ),
  paymentReceived(
    'PAYMENT_RECEIVED',
    'تسویه طلب',
    'دریافت وجه و کاهش طلب شما از این شخص',
    -1,
  );

  /// Statuses available when creating a standard ledger event.
  /// Settlement actions (`paymentMade` / `paymentReceived`) are triggered
  /// exclusively via the dedicated settlement flow.
  static const List<PersonEntryType> creatableTypes = [
    debtIncrease,
    creditIncrease,
  ];

  final String code;
  final String label;
  final String description;
  final int sign;

  const PersonEntryType(this.code, this.label, this.description, this.sign);

  int signedDelta(int amount) => sign * amount;

  bool get isSettlement =>
      this == PersonEntryType.paymentMade ||
      this == PersonEntryType.paymentReceived;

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
