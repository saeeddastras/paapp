enum ChequeType {
  issued('ISSUED', 'چک صادره'),
  received('RECEIVED', 'چک دریافتی');

  final String code;
  final String label;

  const ChequeType(this.code, this.label);

  static ChequeType fromCode(String? code) {
    final normalized = code?.trim().toUpperCase();
    return ChequeType.values.firstWhere(
      (e) => e.code == normalized,
      orElse: () => ChequeType.issued,
    );
  }

  bool get isIssued => this == ChequeType.issued;
  bool get isReceived => this == ChequeType.received;
}

enum ChequeStatus {
  pending('PENDING', 'در انتظار وصول'),
  passed('PASSED', 'پاس‌شده'),
  bounced('BOUNCED', 'برگشت‌خورده'),
  returned('RETURNED', 'مستردشده / ابطال');

  final String code;
  final String label;

  const ChequeStatus(this.code, this.label);

  static ChequeStatus fromCode(String? code) {
    final normalized = code?.trim().toUpperCase();
    return ChequeStatus.values.firstWhere(
      (e) => e.code == normalized,
      orElse: () => ChequeStatus.pending,
    );
  }

  bool get isPending => this == ChequeStatus.pending;
  bool get isPassed => this == ChequeStatus.passed;
  bool get isBounced => this == ChequeStatus.bounced;
  bool get isReturned => this == ChequeStatus.returned;
}

enum ChequeFilter {
  all('همه'),
  issued('صادره'),
  received('دریافتی'),
  pending('در انتظار'),
  bounced('برگشتی'),
  passed('پاس‌شده'),
  unregistered('ثبت‌نشده صیاد');

  final String label;

  const ChequeFilter(this.label);
}
