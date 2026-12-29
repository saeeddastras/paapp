enum InstallmentCategory {
  bankLoan('BANK_LOAN', 'اقساط بانکی'),
  personalInstallment('PERSONAL_INSTALLMENT', 'اقساط غیربانکی'),
  storeBnpl('STORE_BNPL', 'خرید قسطی / چکی');

  final String code;
  final String label;

  const InstallmentCategory(this.code, this.label);

  bool get isBankLoan => this == InstallmentCategory.bankLoan;
  bool get isPersonalInstallment =>
      this == InstallmentCategory.personalInstallment;
  bool get isStoreBnpl => this == InstallmentCategory.storeBnpl;

  static InstallmentCategory fromCode(String code) {
    if (code == 'HOME_FUND') {
      return InstallmentCategory.personalInstallment;
    }
    return InstallmentCategory.values.firstWhere(
      (e) => e.code == code,
      orElse: () => InstallmentCategory.bankLoan,
    );
  }

  String get shortDescription => switch (this) {
        InstallmentCategory.bankLoan => 'وام و تسهیلات بانک‌ها و مؤسسات',
        InstallmentCategory.personalInstallment =>
          'صندوق خانگی، قرض، اداره، لیزینگ، بیمه',
        InstallmentCategory.storeBnpl =>
          'خرید چکی، فروشگاهی یا پلتفرم اعتباری',
      };

  String get titleLabel => switch (this) {
        InstallmentCategory.bankLoan => 'عنوان وام / تسهیلات',
        InstallmentCategory.personalInstallment => 'عنوان تعهد قسطی',
        InstallmentCategory.storeBnpl => 'نام کالا یا خرید',
      };

  String get titleHint => switch (this) {
        InstallmentCategory.bankLoan => 'مثلاً: وام مسکن، ازدواج یا مرابحه',
        InstallmentCategory.personalInstallment =>
          'مثلاً: صندوق وام خانگی، قرض، بیمه بدنه',
        InstallmentCategory.storeBnpl => 'مثلاً: گوشی موبایل، یخچال، لپ‌تاپ',
      };

  String get providerLabel => switch (this) {
        InstallmentCategory.bankLoan => 'نام بانک / مؤسسه',
        InstallmentCategory.personalInstallment => 'وام‌دهنده / صندوق / مرجع',
        InstallmentCategory.storeBnpl => 'فروشنده / پلتفرم اعتباری',
      };

  String get providerHint => switch (this) {
        InstallmentCategory.bankLoan => 'مثلاً: بانک ملت، ملی، رسالت، بلو...',
        InstallmentCategory.personalInstallment =>
          'مثلاً: صندوق اداره، صندوق فامیلی، شرکت بیمه...',
        InstallmentCategory.storeBnpl =>
          'مثلاً: فروشگاه، اسنپ‌پی، دیجی‌پی، ازکی‌وام...',
      };

  String get principalLabel => switch (this) {
        InstallmentCategory.bankLoan => 'مبلغ اصل وام دریافتی',
        InstallmentCategory.personalInstallment => 'مبلغ اصل وام / تعهد',
        InstallmentCategory.storeBnpl => 'قیمت نقدی کالا',
      };

  String get earlySettleLabel => switch (this) {
        InstallmentCategory.bankLoan => 'تسویه کامل وام',
        InstallmentCategory.personalInstallment => 'تسویه زودهنگام',
        InstallmentCategory.storeBnpl => 'تسویه زودهنگام خرید',
      };

  String get discountLabel => switch (this) {
        InstallmentCategory.bankLoan => 'مبلغ بخشودگی سود',
        InstallmentCategory.personalInstallment => 'مبلغ تخفیف / کسر',
        InstallmentCategory.storeBnpl => 'مبلغ تخفیف تسویه',
      };

  bool get supportsDownPayment => this == InstallmentCategory.storeBnpl;

  bool get supportsUpfrontFee =>
      this == InstallmentCategory.bankLoan ||
      this == InstallmentCategory.storeBnpl;

  bool get supportsInterestRate => this == InstallmentCategory.bankLoan;

  bool get supportsGuarantee => this != InstallmentCategory.storeBnpl;

  bool get supportsReferenceCode => this != InstallmentCategory.storeBnpl;

  bool get supportsPenalty => this != InstallmentCategory.storeBnpl;

  bool get supportsPerson => this != InstallmentCategory.bankLoan;

  InstallmentSubType get defaultSubType => switch (this) {
        InstallmentCategory.bankLoan => InstallmentSubType.bankGeneral,
        InstallmentCategory.personalInstallment =>
          InstallmentSubType.personalLoan,
        InstallmentCategory.storeBnpl => InstallmentSubType.storeCheque,
      };

  List<InstallmentSubType> get availableSubTypes => InstallmentSubType.values
      .where((sub) => sub.parentCategory == this)
      .toList(growable: false);

  List<InstallmentPaymentMethod> get availablePaymentMethods => switch (this) {
        InstallmentCategory.bankLoan => const [
            InstallmentPaymentMethod.autoDebit,
            InstallmentPaymentMethod.manual,
            InstallmentPaymentMethod.salaryDeduction,
            InstallmentPaymentMethod.cheque,
          ],
        InstallmentCategory.personalInstallment => const [
            InstallmentPaymentMethod.manual,
            InstallmentPaymentMethod.cheque,
            InstallmentPaymentMethod.salaryDeduction,
            InstallmentPaymentMethod.cash,
            InstallmentPaymentMethod.autoDebit,
          ],
        InstallmentCategory.storeBnpl => const [
            InstallmentPaymentMethod.cheque,
            InstallmentPaymentMethod.platformWallet,
            InstallmentPaymentMethod.manual,
            InstallmentPaymentMethod.cash,
          ],
      };
}

enum InstallmentSubType {
  // Bank Loan subtypes
  bankGeneral('BANK_GENERAL', 'وام عادی / مرابحه', InstallmentCategory.bankLoan),
  bankQarz('BANK_QARZ', 'وام قرض‌الحسنه', InstallmentCategory.bankLoan),
  bankHousing('BANK_HOUSING', 'وام مسکن / جعاله', InstallmentCategory.bankLoan),
  bankAuto('BANK_AUTO', 'وام خودرو / کالا', InstallmentCategory.bankLoan),

  // Non-Bank Installment subtypes
  homeFund(
    'HOME_FUND',
    'صندوق وام خانگی',
    InstallmentCategory.personalInstallment,
  ),
  employerFund(
    'EMPLOYER_FUND',
    'صندوق اداره / کارفرما',
    InstallmentCategory.personalInstallment,
  ),
  personalLoan(
    'PERSONAL_LOAN',
    'قرض از شخص / آشنا',
    InstallmentCategory.personalInstallment,
  ),
  leasing(
    'LEASING',
    'لیزینگ',
    InstallmentCategory.personalInstallment,
  ),
  insurance(
    'INSURANCE',
    'قسط بیمه',
    InstallmentCategory.personalInstallment,
  ),
  medicalEducation(
    'MEDICAL_EDUCATION',
    'درمان / شهریه',
    InstallmentCategory.personalInstallment,
  ),
  government(
    'GOVERNMENT',
    'تقسیط دولتی / مالیات',
    InstallmentCategory.personalInstallment,
  ),
  legal(
    'LEGAL',
    'تعهد حقوقی / مهریه',
    InstallmentCategory.personalInstallment,
  ),
  otherNonBank(
    'OTHER_NON_BANK',
    'سایر اقساط غیربانکی',
    InstallmentCategory.personalInstallment,
  ),

  // Store / BNPL subtypes
  storeCheque(
    'STORE_CHEQUE',
    'خرید فروشگاهی / چکی',
    InstallmentCategory.storeBnpl,
  ),
  bnplPlatform(
    'BNPL_PLATFORM',
    'پلتفرم اعتباری (اسنپ‌پی، دیجی‌پی...)',
    InstallmentCategory.storeBnpl,
  );

  final String code;
  final String label;
  final InstallmentCategory parentCategory;

  const InstallmentSubType(this.code, this.label, this.parentCategory);

  static InstallmentSubType? tryFromCode(String? code) {
    if (code == null || code.isEmpty) return null;
    for (final item in InstallmentSubType.values) {
      if (item.code == code) return item;
    }
    return null;
  }

  InstallmentPaymentMethod get defaultPaymentMethod => switch (this) {
        InstallmentSubType.bankGeneral ||
        InstallmentSubType.bankQarz ||
        InstallmentSubType.bankHousing ||
        InstallmentSubType.bankAuto =>
          InstallmentPaymentMethod.autoDebit,
        InstallmentSubType.employerFund =>
          InstallmentPaymentMethod.salaryDeduction,
        InstallmentSubType.leasing ||
        InstallmentSubType.storeCheque =>
          InstallmentPaymentMethod.cheque,
        InstallmentSubType.bnplPlatform =>
          InstallmentPaymentMethod.platformWallet,
        InstallmentSubType.homeFund ||
        InstallmentSubType.personalLoan ||
        InstallmentSubType.insurance ||
        InstallmentSubType.medicalEducation ||
        InstallmentSubType.government ||
        InstallmentSubType.legal ||
        InstallmentSubType.otherNonBank =>
          InstallmentPaymentMethod.manual,
      };

  bool get supportsReferenceCode => switch (this) {
        InstallmentSubType.storeCheque ||
        InstallmentSubType.bnplPlatform ||
        InstallmentSubType.homeFund ||
        InstallmentSubType.personalLoan =>
          false,
        _ => true,
      };

  String get referenceCodeLabel => switch (this) {
        InstallmentSubType.bankGeneral ||
        InstallmentSubType.bankQarz ||
        InstallmentSubType.bankHousing ||
        InstallmentSubType.bankAuto =>
          'شماره تسهیلات',
        InstallmentSubType.insurance => 'شماره بیمه‌نامه',
        InstallmentSubType.medicalEducation => 'شماره پذیرش / پرونده',
        InstallmentSubType.government => 'شناسه پرداخت / قبض',
        InstallmentSubType.legal => 'شماره پرونده / دادنامه',
        _ => 'شماره قرارداد',
      };

  bool get supportsGuarantee => switch (this) {
        InstallmentSubType.storeCheque ||
        InstallmentSubType.bnplPlatform ||
        InstallmentSubType.homeFund ||
        InstallmentSubType.government ||
        InstallmentSubType.legal =>
          false,
        _ => true,
      };

  bool get supportsPenalty => switch (this) {
        InstallmentSubType.bankGeneral ||
        InstallmentSubType.bankQarz ||
        InstallmentSubType.bankHousing ||
        InstallmentSubType.bankAuto ||
        InstallmentSubType.leasing ||
        InstallmentSubType.government ||
        InstallmentSubType.otherNonBank =>
          true,
        _ => false,
      };

  bool get supportsInterestRate => switch (this) {
        InstallmentSubType.bankGeneral ||
        InstallmentSubType.bankQarz ||
        InstallmentSubType.bankHousing ||
        InstallmentSubType.bankAuto ||
        InstallmentSubType.leasing =>
          true,
        _ => false,
      };

  bool get supportsDownPayment => switch (this) {
        InstallmentSubType.storeCheque ||
        InstallmentSubType.bnplPlatform ||
        InstallmentSubType.leasing =>
          true,
        _ => false,
      };

  bool get supportsUpfrontFee => switch (this) {
        InstallmentSubType.bankGeneral ||
        InstallmentSubType.bankQarz ||
        InstallmentSubType.bankHousing ||
        InstallmentSubType.bankAuto ||
        InstallmentSubType.leasing ||
        InstallmentSubType.storeCheque ||
        InstallmentSubType.bnplPlatform =>
          true,
        _ => false,
      };

  bool get supportsPerson => switch (this) {
        InstallmentSubType.bankGeneral ||
        InstallmentSubType.bankQarz ||
        InstallmentSubType.bankHousing ||
        InstallmentSubType.bankAuto ||
        InstallmentSubType.government =>
          false,
        _ => true,
      };
}

enum InstallmentPaymentMethod {
  autoDebit('AUTO_DEBIT', 'برداشت خودکار از حساب'),
  manual('MANUAL', 'کارت به کارت / دستی'),
  cheque('CHEQUE', 'چک صیادی'),
  salaryDeduction('SALARY_DEDUCTION', 'کسر از حقوق'),
  cash('CASH', 'نقدی'),
  platformWallet('PLATFORM_WALLET', 'کیف پول / اپ اعتباری');

  final String code;
  final String label;

  const InstallmentPaymentMethod(this.code, this.label);

  static InstallmentPaymentMethod fromCode(String? code) {
    if (code == null || code.isEmpty) return InstallmentPaymentMethod.manual;
    return InstallmentPaymentMethod.values.firstWhere(
      (e) => e.code == code,
      orElse: () => InstallmentPaymentMethod.manual,
    );
  }

  bool get isCheque => this == InstallmentPaymentMethod.cheque;

  bool get isSalaryDeduction =>
      this == InstallmentPaymentMethod.salaryDeduction;

  bool get showsDefaultAccount =>
      this != InstallmentPaymentMethod.salaryDeduction &&
      this != InstallmentPaymentMethod.cash;

  bool get deductsFromSafeToSpend =>
      this != InstallmentPaymentMethod.salaryDeduction;
}

enum InstallmentPlanStatus {
  active('ACTIVE', 'در جریان'),
  completed('COMPLETED', 'تسویه‌شده'),
  cancelled('CANCELLED', 'لغوشده');

  final String code;
  final String label;

  const InstallmentPlanStatus(this.code, this.label);

  static InstallmentPlanStatus fromCode(String? code) {
    if (code == null || code.isEmpty) return InstallmentPlanStatus.active;
    return InstallmentPlanStatus.values.firstWhere(
      (e) => e.code == code,
      orElse: () => InstallmentPlanStatus.active,
    );
  }
}

enum GuaranteeType {
  none('NONE', 'بدون ضمانت'),
  guarantor('GUARANTOR', 'ضامن'),
  cheque('CHEQUE', 'چک صیادی ضمانت'),
  promissoryNote('PROMISSORY_NOTE', 'سفته');

  final String code;
  final String label;

  const GuaranteeType(this.code, this.label);

  static GuaranteeType fromCode(String code) {
    return GuaranteeType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => GuaranteeType.none,
    );
  }
}

enum InstallmentIntervalType {
  monthly('MONTHLY', 'ماهانه'),
  bimonthly('BIMONTHLY', 'دو ماه یک‌بار'),
  custom('CUSTOM', 'بازه دلخواه (روزه)');

  final String code;
  final String label;

  const InstallmentIntervalType(this.code, this.label);

  static InstallmentIntervalType fromCode(String code) {
    return InstallmentIntervalType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => InstallmentIntervalType.monthly,
    );
  }
}

enum InstallmentStatus {
  paid('پرداخت‌شده'),
  partiallyPaid('پرداخت جزئی'),
  overdue('معوق'),
  dueToday('سررسید امروز'),
  upcoming('در انتظار سررسید');

  final String label;

  const InstallmentStatus(this.label);
}

enum InstallmentPlanFilter {
  all('همه'),
  bank('بانکی'),
  nonBank('غیربانکی'),
  storeBnpl('خرید قسطی'),
  overdue('معوق'),
  completed('تسویه‌شده');

  final String label;

  const InstallmentPlanFilter(this.label);
}
