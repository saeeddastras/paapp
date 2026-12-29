enum RecurringBillKind {
  housing('HOUSING', 'مسکن و شارژ'),
  utility('UTILITY', 'قبوض (آب، برق، گاز...)'),
  subscription('SUBSCRIPTION', 'اینترنت و اشتراک‌ها'),
  insurance('INSURANCE', 'بیمه دوره‌ای'),
  educationCommute('EDUCATION_COMMUTE', 'آموزش و ایاب‌ذهاب'),
  other('OTHER', 'سایر هزینه‌های ثابت');

  final String code;
  final String label;

  const RecurringBillKind(this.code, this.label);

  static RecurringBillKind fromCode(String? code) {
    if (code == null || code.isEmpty) return RecurringBillKind.utility;
    return RecurringBillKind.values.firstWhere(
      (e) => e.code == code,
      orElse: () => RecurringBillKind.utility,
    );
  }

  String get shortDescription => switch (this) {
        RecurringBillKind.housing => 'اجاره خانه، شارژ ساختمان، پارکینگ',
        RecurringBillKind.utility => 'قبض برق، گاز، آب، تلفن ثابت و موبایل',
        RecurringBillKind.subscription => 'اینترنت، بسته‌ها و اشتراک‌های دوره‌ای',
        RecurringBillKind.insurance => 'بیمه ثالث، بدنه، تکمیلی یا عمر',
        RecurringBillKind.educationCommute => 'سرویس مدرسه، شهریه، باشگاه',
        RecurringBillKind.other => 'سایر پرداخت‌های ثابت و دوره‌ای',
      };

  bool get supportsIdentifier =>
      this == RecurringBillKind.utility ||
      this == RecurringBillKind.subscription ||
      this == RecurringBillKind.insurance;

  String get identifierLabel => switch (this) {
        RecurringBillKind.utility => 'شناسه قبض',
        RecurringBillKind.subscription => 'کد اشتراک / شماره خط',
        RecurringBillKind.insurance => 'شماره بیمه‌نامه',
        _ => 'کد پیگیری / شناسه',
      };

  bool get supportsPerson =>
      this == RecurringBillKind.housing ||
      this == RecurringBillKind.educationCommute ||
      this == RecurringBillKind.other;

  String get personLabel => switch (this) {
        RecurringBillKind.housing => 'صاحب‌خانه / مدیر ساختمان',
        RecurringBillKind.educationCommute => 'راننده / آموزشگاه / مربی',
        _ => 'طرف حساب مرتبط',
      };

  bool get supportsEndDate =>
      this == RecurringBillKind.housing ||
      this == RecurringBillKind.insurance ||
      this == RecurringBillKind.subscription ||
      this == RecurringBillKind.educationCommute;

  bool get defaultIsVariable => this == RecurringBillKind.utility;

  List<String> get suggestedTitles => switch (this) {
        RecurringBillKind.housing => const [
            'اجاره خانه',
            'شارژ ساختمان',
            'اجاره پارکینگ',
          ],
        RecurringBillKind.utility => const [
            'قبض برق',
            'قبض گاز',
            'قبض آب',
            'قبض تلفن ثابت',
            'قبض موبایل',
          ],
        RecurringBillKind.subscription => const [
            'اینترنت خانگی',
            'بسته اینترنت موبایل',
            'اشتراک سرویس',
          ],
        RecurringBillKind.insurance => const [
            'بیمه شخص ثالث',
            'بیمه تکمیلی',
            'بیمه بدنه',
          ],
        RecurringBillKind.educationCommute => const [
            'سرویس مدرسه',
            'شهریه کلاس',
            'شهریه باشگاه',
          ],
        RecurringBillKind.other => const [
            'هزینه ثابت ماهانه',
            'نذری / کمک دوره‌ای',
          ],
      };

  List<BillPaymentMethod> get availablePaymentMethods => switch (this) {
        RecurringBillKind.housing => const [
            BillPaymentMethod.manual,
            BillPaymentMethod.cheque,
            BillPaymentMethod.autoDebit,
            BillPaymentMethod.cash,
          ],
        RecurringBillKind.utility => const [
            BillPaymentMethod.manual,
            BillPaymentMethod.autoDebit,
            BillPaymentMethod.platformWallet,
            BillPaymentMethod.cash,
          ],
        RecurringBillKind.subscription => const [
            BillPaymentMethod.manual,
            BillPaymentMethod.platformWallet,
            BillPaymentMethod.autoDebit,
          ],
        RecurringBillKind.insurance => const [
            BillPaymentMethod.manual,
            BillPaymentMethod.salaryDeduction,
            BillPaymentMethod.autoDebit,
            BillPaymentMethod.cheque,
          ],
        RecurringBillKind.educationCommute || RecurringBillKind.other => const [
            BillPaymentMethod.manual,
            BillPaymentMethod.cash,
            BillPaymentMethod.autoDebit,
            BillPaymentMethod.salaryDeduction,
          ],
      };
}

enum BillingCycle {
  monthly('MONTHLY', 'ماهانه', 1),
  bimonthly('BIMONTHLY', 'دو ماه یک‌بار', 2),
  quarterly('QUARTERLY', 'سه‌ماهه (فصلی)', 3),
  semiannual('SEMIANNUAL', 'شش‌ماهه', 6),
  yearly('YEARLY', 'سالانه', 12);

  final String code;
  final String label;
  final int monthStep;

  const BillingCycle(this.code, this.label, this.monthStep);

  static BillingCycle fromCode(String? code) {
    if (code == null || code.isEmpty) return BillingCycle.monthly;
    return BillingCycle.values.firstWhere(
      (e) => e.code == code,
      orElse: () => BillingCycle.monthly,
    );
  }
}

enum BillOccurrenceStatus {
  pending('PENDING', 'در انتظار پرداخت'),
  paid('PAID', 'پرداخت‌شده'),
  skipped('SKIPPED', 'ردشده');

  final String code;
  final String label;

  const BillOccurrenceStatus(this.code, this.label);

  static BillOccurrenceStatus fromCode(String? code) {
    if (code == null || code.isEmpty) return BillOccurrenceStatus.pending;
    return BillOccurrenceStatus.values.firstWhere(
      (e) => e.code == code,
      orElse: () => BillOccurrenceStatus.pending,
    );
  }
}

enum BillOccurrenceDisplayStatus {
  paid('پرداخت‌شده'),
  skipped('ردشده'),
  overdue('معوق'),
  dueToday('سررسید امروز'),
  upcoming('در انتظار سررسید');

  final String label;

  const BillOccurrenceDisplayStatus(this.label);
}

enum BillPaymentMethod {
  manual('MANUAL', 'کارت / اپ دستی'),
  autoDebit('AUTO_DEBIT', 'برداشت خودکار از حساب'),
  cheque('CHEQUE', 'چک صیادی'),
  salaryDeduction('SALARY_DEDUCTION', 'کسر از حقوق'),
  cash('CASH', 'نقدی'),
  platformWallet('PLATFORM_WALLET', 'کیف پول / پرداخت خودکار');

  final String code;
  final String label;

  const BillPaymentMethod(this.code, this.label);

  static BillPaymentMethod fromCode(String? code) {
    if (code == null || code.isEmpty) return BillPaymentMethod.manual;
    return BillPaymentMethod.values.firstWhere(
      (e) => e.code == code,
      orElse: () => BillPaymentMethod.manual,
    );
  }

  bool get isSalaryDeduction => this == BillPaymentMethod.salaryDeduction;

  bool get deductsFromSafeToSpend =>
      this != BillPaymentMethod.salaryDeduction;

  bool get showsDefaultAccount =>
      this != BillPaymentMethod.salaryDeduction &&
      this != BillPaymentMethod.cash;
}

enum RecurringBillFilter {
  all('همه'),
  dueSoon('باز / این ماه'),
  overdue('معوق'),
  variable('مبلغ متغیر'),
  inactive('متوقف / منقضی');

  final String label;

  const RecurringBillFilter(this.label);
}
