abstract final class AppStrings {
  static const String appName = 'حسابداری شخصی';
  static const String toman = 'تومان';

  // Navigation / Screen titles
  static const String dashboardTitle = 'داشبورد';
  static const String navDashboard = 'داشبورد';
  static const String navAccounts = 'حساب‌ها';
  static const String navInstallments = 'اقساط';
  static const String navPersons = 'اشخاص';
  static const String installmentsTitle = 'اقساط و تعهدات';
  static const String bankInstallmentsTitle = 'مدیریت اقساط بانکی';
  static const String addInstallmentPlanTitle = 'تعریف طرح قسطی جدید';
  static const String editInstallmentPlanTitle = 'ویرایش طرح قسطی';
  static const String planDetailTitle = 'جزئیات طرح قسطی';
  static const String personsTitle = 'اشخاص و بدهی‌ها';
  static const String accountsTitle = 'حساب‌های بانکی';

  // Dashboard & Privacy Mode
  static const String maskedAmount = '••••••';
  static const String togglePrivacyModeTooltip = 'مخفی یا نمایش مبالغ';
  static const String toggleThemeTooltip = 'تغییر تم روشن و تیره';
  static const String safeToSpend = 'مبلغ آزاد قابل خرج';
  static const String monthlyFinancialStatus = 'وضعیت مالی این ماه';
  static const String healthyBalanceStatus = 'وضعیت پایدار';
  static const String deficitBalanceStatus = 'کسری تا پایان ماه';
  static const String totalBalance = 'موجودی کل حساب‌ها';
  static const String monthlyInstallmentsCommitment = 'اقساط تا پایان ماه';
  static const String overdueInstallments = 'اقساط معوق';
  static const String overdueAlertTitle = 'اقساط نیازمند پیگیری فوری';
  static const String viewOverdueAction = 'مشاهده معوقه‌ها';
  static const String quickActionsTitle = 'دسترسی سریع';
  static const String quickActionAddInstallment = 'ثبت قسط';
  static const String quickActionSyncSms = 'بروزرسانی پیامکی';
  static const String quickActionAccounts = 'حساب‌ها';
  static const String quickActionPersons = 'اشخاص';
  static const String upcomingCommitmentsTitle = 'اقساط پیش‌رو و سررسید';
  static const String seeAllAction = 'مشاهده همه';
  static const String noUpcomingCommitments =
      'در حال حاضر قسط معوق یا در انتظار سررسیدی ندارید.';
  static const String personsReceivableLabel = 'طلب از اشخاص';
  static const String personsDebtLabel = 'بدهی به اشخاص';
  static const String accountsActiveSummary = 'حساب‌های فعال';
  static const String accountsSearchHint = 'جستجو در نام حساب یا شماره کارت...';
  static const String accountsFilterActive = 'فعال';
  static const String accountsFilterExcluded = 'خارج از جمع کل';
  static const String accountsFilterInactive = 'راکد (+۱۸۰ روز)';
  static const String personsSearchHint = 'جستجو در نام یا شماره تماس...';
  static const String personsFilterOwesMe = 'طلبکارم';
  static const String personsFilterIOwe = 'بدهکارم';
  static const String personsFilterSettled = 'تسویه';
  static const String noPersonsEmpty =
      'هنوز حساب شخص یا بدهی‌ای ثبت نشده است.';
  static const String noFilteredResults = 'موردی با این فیلتر یافت نشد.';

  // Common actions & states
  static const String emptyStateDefault = 'داده‌ای برای نمایش وجود ندارد';
  static const String unexpectedError = 'خطای غیرمنتظره‌ای رخ داده است';
  static const String databaseError = 'خطا در خواندن یا ذخیره اطلاعات پایگاه داده';
  static const String invalidAmountError = 'مبلغ وارد شده معتبر نیست';
  static const String requiredFieldError = 'تکمیل این فیلد الزامی است';
  static const String retry = 'تلاش مجدد';
  static const String save = 'ذخیره';
  static const String cancel = 'لغو';
  static const String confirm = 'تایید';
  static const String delete = 'حذف';
  static const String edit = 'ویرایش';
  static const String close = 'بستن';
  static const String optional = '(اختیاری)';
  static const String searchHint = 'جستجو در عنوان یا نام بانک...';

  // Installment Filters
  static const String filterAll = 'همه';
  static const String filterBank = 'بانکی';
  static const String filterNonBank = 'غیربانکی';
  static const String filterStoreBnpl = 'خرید قسطی';
  static const String filterOverdue = 'معوق';
  static const String filterCompleted = 'تسویه‌شده';
  static const String filterCancelled = 'لغوشده';

  // Installment Categories
  static const String categoryBankLoan = 'اقساط بانکی';
  static const String categoryNonBank = 'اقساط غیربانکی';
  static const String categoryStoreBnpl = 'خرید قسطی / چکی';
  static const String categoryHomeFund = 'صندوق وام خانگی';

  // Guarantee Types
  static const String guaranteeNone = 'بدون ضمانت';
  static const String guaranteeGuarantor = 'ضامن';
  static const String guaranteeCheque = 'چک صیادی';
  static const String guaranteePromissoryNote = 'سفته';

  // Interval Types
  static const String intervalMonthly = 'ماهانه';
  static const String intervalBimonthly = 'دو ماه یک‌بار';
  static const String intervalCustom = 'بازه دلخواه (روزه)';

  // Installment Statuses
  static const String statusPaid = 'پرداخت‌شده';
  static const String statusPartiallyPaid = 'پرداخت جزئی';
  static const String statusOverdue = 'معوق';
  static const String statusDueToday = 'سررسید امروز';
  static const String statusUpcoming = 'در انتظار سررسید';

  // Plan Form Labels
  static const String planCategoryLabel = 'نوع تعهد';
  static const String planSubTypeLabel = 'زیرنوع تعهد';
  static const String planPaymentMethodLabel = 'روش پرداخت';
  static const String planDefaultAccountLabel = 'حساب پیش‌فرض پرداخت';
  static const String planPersonLabel = 'شخص مرتبط';
  static const String noLinkedPerson = 'بدون اتصال به شخص';
  static const String planTitleLabel = 'عنوان وام یا خرید';
  static const String planTitleHint = 'مثلاً: وام مسکن یا قسط خودرو';
  static const String providerNameLabel = 'نام بانک / ارائه‌دهنده';
  static const String providerNameHint = 'مثلاً: بانک ملت، رسالت، بلو...';
  static const String principalAmountLabel = 'مبلغ اصل وام / قیمت نقدی';
  static const String downPaymentLabel = 'پیش‌پرداخت';
  static const String upfrontFeeLabel = 'کارمزد / هزینه اولیه';
  static const String interestRateLabel = 'نرخ سود سالانه (٪)';
  static const String disbursementDateLabel = 'تاریخ دریافت / خرید';
  static const String totalAmountLabel = 'مبلغ کل بازپرداخت';
  static const String installmentAmountLabel = 'مبلغ هر قسط';
  static const String totalCountLabel = 'تعداد کل اقساط';
  static const String initialPaidCountLabel = 'تعداد اقساط پرداخت‌شده تا الان';
  static const String initialPaidCountHint = '۰ (برای وام جدید)';
  static const String firstDueDateLabel = 'تاریخ اولین سررسید';
  static const String intervalTypeLabel = 'الگوی تکرار';
  static const String customIntervalDaysLabel = 'فاصله اقساط (روز)';
  static const String guaranteeTypeLabel = 'نوع ضمانت';
  static const String guaranteesTitle = 'ضمانت‌های طرح';
  static const String addGuaranteeLabel = 'افزودن ضمانت';
  static const String guarantorNameLabel = 'نام ضامن / صادرکننده';
  static const String guarantorPhoneLabel = 'شماره تماس';
  static const String guaranteeAmountLabel = 'مبلغ سفته / چک ضمانت';
  static const String referenceCodeLabel = 'شماره قرارداد / تسهیلات';
  static const String penaltyRateLabel = 'نرخ جریمه دیرکرد سالانه (٪)';
  static const String reminderDaysLabel = 'یادآور قبل از سررسید';
  static const String previewScheduleTitle = 'پیش‌نمایش جدول اقساط';
  static const String createPlanSuccess = 'طرح قسطی با موفقیت ثبت شد';
  static const String updatePlanSuccess = 'تغییرات طرح با موفقیت ذخیره شد';
  static const String cancelPlanAction = 'لغو / مرجوعی طرح';
  static const String restorePlanAction = 'بازگردانی طرح به جریان';
  static const String cancelPlanConfirm =
      'اقساط پرداخت‌شده در تاریخچه باقی می‌مانند، اما اقساط باز از بدهی کل و یادآورها حذف می‌شوند. ادامه می‌دهید؟';
  static const String planCancelledSuccess = 'طرح به وضعیت لغوشده تغییر یافت';
  static const String planRestoredSuccess = 'طرح دوباره فعال شد';
  static const String serialChequesTitle = 'ورود سریالی چک‌های صیادی';
  static const String serialChequesButton = 'ورود سریالی چک‌ها';
  static const String serialChequesUpdatedSuccess =
      'شناسه‌های صیادی چک‌ها با موفقیت ذخیره شد';

  // Plan Detail & Actions
  static const String earlySettlement = 'تسویه زودهنگام';
  static const String undoEarlySettlement = 'لغو تسویه زودهنگام';
  static const String exportPdfReport = 'خروجی PDF کارنامه';
  static const String deletePlanTitle = 'حذف طرح قسطی';
  static const String deletePlanConfirm =
      'آیا از حذف کامل این طرح و تمام اقساط و رسیدهای آن مطمئن هستید؟ تراکنش‌های بانکی قبلی برگشت داده نمی‌شوند مگر قبل از حذف پرداخت‌ها را لغو کنید.';
  static const String totalPlanAmount = 'جمع کل';
  static const String paidSoFar = 'پرداخت‌شده';
  static const String waivedSoFar = 'بخشودگی سود';
  static const String remainingTotal = 'مانده کل';
  static const String endDateLabel = 'تاریخ اتمام';
  static const String installmentsListEmpty = 'هیچ قسطی در این طرح ثبت نشده است';
  static const String noPlansEmpty =
      'هنوز طرح قسطی ثبت نکرده‌اید.\nبرای شروع روی دکمه + بزنید.';

  // Payment Bottom Sheet & History
  static const String payInstallmentTitle = 'پرداخت قسط';
  static const String paymentHistoryTitle = 'تاریخچه پرداخت‌های این قسط';
  static const String paymentAmountLabel = 'مبلغ پرداخت';
  static const String paymentDateLabel = 'تاریخ پرداخت';
  static const String paymentAccountLabel = 'حساب بانکی مبدأ';
  static const String noLinkedAccount = 'بدون اتصال به حساب بانکی';
  static const String trackingCodeLabel = 'کد پیگیری';
  static const String noteLabel = 'یادداشت';
  static const String attachReceipt = 'افزودن تصویر رسید';
  static const String changeReceipt = 'تغییر رسید';
  static const String removeReceipt = 'حذف رسید';
  static const String receiptFromGallery = 'انتخاب از گالری';
  static const String receiptFromCamera = 'گرفتن عکس با دوربین';
  static const String submitPayment = 'ثبت پرداخت';
  static const String rollbackPayment = 'لغو پرداخت';
  static const String rollbackPaymentConfirm =
      'این پرداخت حذف و در صورت اتصال به حساب بانکی، مبلغ آن به موجودی حساب بازگردانده می‌شود. ادامه می‌دهید؟';
  static const String paymentSuccess = 'پرداخت با موفقیت ثبت شد';
  static const String rollbackSuccess = 'پرداخت با موفقیت لغو و موجودی بازگردانده شد';
  static const String earlySettlementSuccess = 'تسویه زودهنگام با موفقیت انجام شد';
  static const String undoEarlySettlementSuccess = 'تسویه زودهنگام لغو شد';

  // Edit Installment
  static const String editInstallmentAmountTitle = 'ویرایش مبلغ قسط';
  static const String applyToFollowingUnpaid =
      'اعمال روی این قسط و تمام اقساط تسویه‌نشده بعدی';
  static const String sayadiIdLabel = 'شناسه ۱۶ رقمی چک صیادی';
  static const String earlySettlementDiscountLabel = 'مبلغ تخفیف / بخشودگی سود';
  static const String payableAmountLabel = 'مبلغ قابل پرداخت';

  // SMS Startup Sync
  static const String smsSyncTitle = 'بازیابی هوشمند حساب‌ها';
  static const String smsSyncSubtitle =
      'در حال بررسی پیامک‌های بانکی برای شناسایی حساب‌ها و محاسبه موجودی نهایی';
  static const String smsSyncCheckingPermission = 'در حال بررسی مجوز دسترسی به پیامک...';
  static const String smsSyncCountingMessages = 'در حال شمارش پیامک‌های بانکی...';
  static const String smsSyncScanningMessages = 'در حال تحلیل پیامک‌های بانکی...';
  static const String smsSyncSavingAccounts = 'در حال ساخت و به‌روزرسانی حساب‌ها...';
  static const String smsSyncCompleted = 'بازیابی و همگام‌سازی کامل شد';
  static const String smsSyncPermissionDeniedTitle = 'دسترسی پیامک تایید نشد';
  static const String smsSyncPermissionDeniedMessage =
      'برای استخراج خودکار حساب‌های بانکی و موجودی‌ها، مجوز خواندن پیامک لازم است. می‌توانید دوباره تلاش کنید یا بدون همگام‌سازی وارد برنامه شوید.';
  static const String smsSyncRetryPermission = 'تلاش مجدد';
  static const String smsSyncContinueWithoutSms = 'ورود به برنامه';

  // Accounts management & 1-month report
  static const String addAccountTitle = 'افزودن حساب بانکی';
  static const String addAccountTargeted = 'معرفی کارت / حساب و یافتن از پیامک';
  static const String addAccountTargetedSubtitle =
      'شماره کارت یا شماره حساب خود را بدهید تا فقط همان‌ها در پیامک‌ها پیدا شوند';
  static const String targetedAccountsSheetTitle = 'معرفی حساب‌ها برای یافتن در پیامک';
  static const String targetedAccountsSheetDesc =
      'مشخصات کارت‌ها یا حساب‌های خود را وارد کنید تا برنامه فقط پیامک‌های مربوط به همین حساب‌ها را پیدا و موجودی‌شان را ثبت کند.';
  static const String addAnotherAccountDraft = 'افزودن حساب دیگر';
  static const String saveAndFindInSms = 'ثبت و یافتن در پیامک‌ها';
  static const String syncRegisteredOnlyOption = 'بروزرسانی فقط حساب‌های ثبت‌شده';
  static const String syncRegisteredOnlySubtitle =
      'آپدیت موجودی حساب‌های فعلی از پیامک بدون ساخت حساب جدید';
  static const String accountBankLabel = 'بانک';
  static const String accountBankSelectHint = 'انتخاب بانک (اختیاری)';
  static const String accountIdentifierLabel = 'شماره حساب';
  static const String accountIdentifierHint =
      'اختیاری (شماره کامل یا ۴ رقم آخر، مثل ۲۲۶-۱۲-۴۵۴۹۴۵۳-۱)';
  static const String accountCardHint = 'اختیاری (۱۶ رقم یا ۴ رقم آخر)';
  static const String accountSyncFromSmsLabel =
      'همگام‌سازی خودکار موجودی و تراکنش‌ها از پیامک';
  static const String accountSyncCriteriaRequiredError =
      'برای همگام‌سازی پیامکی، انتخاب بانک یا وارد کردن حداقل ۴ رقم شماره کارت یا حساب الزامی است.';
  static const String targetedDraftValidationError =
      'لطفاً برای هر ردیف حداقل بانک، ۴ رقم آخر کارت یا شماره حساب را وارد کنید.';
  static const String addAccountManual = 'افزودن دستی';
  static const String addAccountManualSubtitle =
      'ثبت حساب بانکی جدید با نام و موجودی دلخواه';
  static const String addAccountFromSms = 'افزودن از پیامک‌ها';
  static const String addAccountFromSmsSubtitle =
      'پاک‌سازی حساب‌های پیامکی قبلی و ساخت دوباره تمام حساب‌ها از پیامک‌ها';
  static const String editAccountTitle = 'ویرایش حساب بانکی';
  static const String deleteAccountTitle = 'حذف حساب بانکی';
  static const String deleteAccountConfirm =
      'آیا از حذف این حساب بانکی مطمئن هستید؟';
  static const String bulkDeleteMenuTooltip = 'حذف گروهی و همه';
  static const String multiSelectDeleteOption = 'حذف چندتایی';
  static const String deleteAllAccountsOption = 'حذف همه حساب‌ها';
  static const String selectAll = 'انتخاب همه';
  static const String deselectAll = 'لغو انتخاب همه';
  static const String deleteSelectedAccounts = 'حذف انتخاب‌شده‌ها';
  static const String deleteSelectedAccountsTitle = 'حذف حساب‌های انتخاب‌شده';
  static const String deleteSelectedAccountsConfirm =
      'آیا از حذف حساب‌های انتخاب‌شده مطمئن هستید؟';
  static const String deleteAllAccountsTitle = 'حذف همه حساب‌ها';
  static const String deleteAllAccountsConfirm =
      'آیا از حذف تمام حساب‌های بانکی مطمئن هستید؟ (حساب‌های دارای تراکنش ثبت‌شده حذف نمی‌شوند)';
  static const String accountDeleteHasTransactionsError =
      'این حساب دارای تراکنش ثبت‌شده است و امکان حذف مستقیم آن وجود ندارد.';
  static const String accountUpdatedSuccess = 'اطلاعات حساب با موفقیت ویرایش شد';
  static const String accountDeletedSuccess = 'حساب بانکی با موفقیت حذف شد';
  static const String accountCreatedSuccess = 'حساب بانکی با موفقیت ایجاد شد';
  static const String accountIncludeInTotalLabel =
      'احتساب در مجموع موجودی و مبلغ قابل خرج';
  static const String accountUpdateButton = 'بروزرسانی موجودی‌ها';
  static const String accountUpdateSuccess =
      'حساب‌های فعلی بروزرسانی و تراکنش‌های ۷ روز اخیر بررسی شدند';
  static const String accountResyncButton = 'بروزرسانی و خواندن مجدد';
  static const String accountResyncConfirmTitle =
      'افزودن حساب‌ها از پیامک‌ها';
  static const String accountResyncConfirmMessage =
      'تمام حساب‌های پیامکی قبلی از جدول پاک شده (حساب‌های دستی و دارای تراکنش ثبت‌شده حفظ می‌شوند) و تمام حساب‌ها دوباره از پیامک‌ها ساخته می‌شوند. ادامه می‌دهید؟';
  static const String accountResyncSuccess =
      'حساب‌ها از پیامک‌ها بازیابی و ساخته شدند';
  static const String accountResyncPermissionDenied =
      'مجوز خواندن پیامک تایید نشد و تغییری در حساب‌ها اعمال نشد';
  static const String accountDetailTitle = 'گزارش حساب بانکی';
  static const String monthlyReportTitle = 'گزارش یک ماه اخیر واریز و برداشت';
  static const String totalDepositsLabel = 'جمع واریزی‌ها';
  static const String totalWithdrawalsLabel = 'جمع برداشت‌ها';
  static const String netChangeLabel = 'تراز خالص ۱ ماه';
  static const String filterDeposits = 'واریز';
  static const String filterWithdrawals = 'برداشت';
  static const String noMonthlyActivityEmpty =
      'در یک ماه اخیر تراکنش واریز یا برداشتی برای این حساب ثبت یا در پیامک‌ها یافت نشد.';
  static const String noSmsPermissionMonthlyHint =
      'برای مشاهده تراکنش‌های پیامکی، مجوز خواندن پیامک را فعال کنید.';
  static const String smsActivitySourceLabel = 'پیامک بانکی';
  static const String appActivitySourceLabel = 'ثبت در برنامه';
  static const String accountNotFoundError = 'حساب بانکی مورد نظر یافت نشد';
  static const String accountInactiveBadge = 'غیرفعال (+۱۸۰ روز)';
  static const String reorderAccountsTooltip = 'مرتب‌سازی دستی حساب‌ها';
  static const String finishReorder = 'اتمام مرتب‌سازی';
  static const String reorderAccountsHint =
      'برای تغییر ترتیب، حساب را بکشید یا از دکمه‌های بالا و پایین استفاده کنید.';
  static const String moveAccountUp = 'انتقال به بالا';
  static const String moveAccountDown = 'انتقال به پایین';

  // Phase 2: Recurring Bills & Fixed Expenses
  static const String rialToTomanButton = 'تبدیل ریال به تومان (÷۱۰)';
  static const String installmentsTabLabel = 'طرح‌های قسطی';
  static const String recurringBillsTabLabel = 'هزینه‌های ثابت و قبوض';
  static const String addRecurringBillTitle = 'ثبت هزینه ثابت / قبض جدید';
  static const String editRecurringBillTitle = 'ویرایش هزینه ثابت / قبض';
  static const String recurringBillDetailTitle = 'جزئیات هزینه ثابت';
  static const String addRecurringBillFab = 'افزودن هزینه ثابت';
  static const String recurringBillsSearchHint =
      'جستجو در عنوان، شناسه قبض یا توضیحات...';
  static const String noRecurringBillsEmpty =
      'هنوز هزینه ثابت یا قبضی ثبت نکرده‌اید.\nبرای شروع روی دکمه + بزنید.';
  static const String monthlyFixedBillsCommitment = 'هزینه‌های ثابت این ماه';
  static const String monthlyTotalCommitments = 'تعهدات این ماه';
  static const String billKindLabel = 'دسته‌بندی هزینه ثابت';
  static const String billTitleLabel = 'عنوان هزینه یا قبض';
  static const String billTitleHint = 'مثلاً: اجاره خانه، قبض برق، شارژ ساختمان';
  static const String billIdentifierLabel = 'شناسه قبض / اشتراک';
  static const String billIdentifierHint = 'شناسه ۱۳ رقمی یا کد اشتراک';
  static const String billDefaultAmountLabel = 'مبلغ ثابت ماهانه';
  static const String billEstimatedAmountLabel = 'مبلغ برآوردی دوره';
  static const String billVariableAmountLabel = 'مبلغ متغیر است (مثل قبض برق و گاز)';
  static const String billVariableAmountHint =
      'برای محاسبه دقیق‌تر «مبلغ آزاد قابل خرج» و بودجه ماهانه، بهتر است یک مبلغ برآوردی وارد کنید.';
  static const String billCycleLabel = 'چرخه تکرار';
  static const String billDueDayLabel = 'روز سررسید در ماه';
  static const String billStartDateLabel = 'تاریخ شروع';
  static const String billEndDateLabel = 'تاریخ پایان قرارداد';
  static const String billHasEndDateLabel = 'دارای تاریخ پایان (مثلاً اجاره یا بیمه)';
  static const String billRenewalReminderLabel = 'یادآور تمدید قبل از پایان';
  static const String billActiveMonthsLabel = 'ماه‌های فعال سال (فصلی)';
  static const String billCategoryLabel = 'دسته‌بندی هزینه در گزارش‌ها';
  static const String billDefaultAccountLabel = 'حساب پیش‌فرض پرداخت';
  static const String billIsActiveLabel = 'فعال بودن تولید دوره‌های جدید';
  static const String billCreateSuccess = 'هزینه ثابت با موفقیت ثبت شد';
  static const String billUpdateSuccess = 'تغییرات هزینه ثابت ذخیره شد';
  static const String billPaySuccess = 'پرداخت دوره با موفقیت ثبت شد';
  static const String billRollbackSuccess =
      'پرداخت دوره لغو و موجودی حساب بازگردانده شد';
  static const String billSkipSuccess = 'این دوره رد (Skip) شد';
  static const String billUnskipSuccess = 'دوره به حالت در انتظار بازگشت';
  static const String billRenewSuccess = 'قرارداد جدید با موفقیت تمدید شد';
  static const String billDeleteTitle = 'حذف هزینه ثابت';
  static const String billDeleteConfirm =
      'آیا از حذف کامل این هزینه ثابت، تمام دوره‌ها و رسیدهای آن مطمئن هستید؟';
  static const String billDeleteSuccess = 'هزینه ثابت حذف شد';
  static const String billPayAction = 'ثبت پرداخت';
  static const String billSkipAction = 'رد کردن دوره (Skip)';
  static const String billUnskipAction = 'بازگردانی از ردشده';
  static const String billEditOccurrenceAmountAction = 'تغییر مبلغ این دوره';
  static const String billRenewAction = 'تمدید قرارداد';
  static const String billOccurrencesHistoryTitle = 'تاریخچه و دوره‌ها';

  // Phase 3: Cheques, Unified Attachments & Loan Principal Deposit
  static const String installmentsShortTabLabel = 'اقساط';
  static const String recurringBillsShortTabLabel = 'قبوض ثابت';
  static const String chequesTabLabel = 'چک‌ها';
  static const String addChequeFab = 'ثبت چک';
  static const String addChequeTitle = 'ثبت چک جدید';
  static const String editChequeTitle = 'ویرایش چک';
  static const String passChequeTitle = 'تایید پاس شدن چک';
  static const String chequesSearchHint =
      'جستجو در بانک، شناسه صیادی یا توضیحات...';
  static const String noChequesEmpty =
      'هنوز چکی ثبت نکرده‌اید.\nبرای ثبت چک صادره یا دریافتی روی + بزنید.';
  static const String chequeTypeLabel = 'نوع چک';
  static const String chequeBankNameLabel = 'نام بانک صادرکننده';
  static const String chequeDueDateLabel = 'تاریخ سررسید چک';
  static const String chequeAccountLabel = 'حساب بانکی مرتبط';
  static const String chequeAccountCoverageHint =
      'با انتخاب حساب جاری، هشدار کسری موجودی ۷ و ۳۰ روزه فعال می‌شود.';
  static const String chequePersonLabel = 'طرف حساب / ذی‌نفع';
  static const String chequeSayadRegisteredLabel =
      'در سامانه صیاد ثبت و تایید شده است';
  static const String chequeSayadUnregisteredWarning =
      'ثبت‌نشده در صیاد';
  static const String chequePassAction = 'پاس شد';
  static const String chequeBounceAction = 'برگشت خورد';
  static const String chequeReturnAction = 'استرداد / ابطال';
  static const String chequeRevertPendingAction = 'بازگشت به در انتظار';
  static const String chequePassSuccess = 'چک پاس شد و تراکنش حساب ثبت گردید';
  static const String chequeBounceSuccess = 'وضعیت چک به برگشت‌خورده تغییر یافت';
  static const String chequeReturnSuccess = 'چک مسترد و ابطال شد';
  static const String chequeRevertSuccess = 'چک به حالت در انتظار بازگشت';
  static const String chequeCreateSuccess = 'چک با موفقیت ثبت شد';
  static const String chequeUpdateSuccess = 'اطلاعات چک ویرایش شد';
  static const String chequeDeleteTitle = 'حذف چک';
  static const String chequeDeleteConfirm =
      'آیا از حذف این چک مطمئن هستید؟ در صورت پاس شدن قبلی، ابتدا وضعیت را به در انتظار برگردانید.';
  static const String chequeDeleteSuccess = 'چک حذف شد';
  static const String chequeCoverageAlertTitle = 'هشدار کسری موجودی برای چک‌ها';
  static const String monthlyChequesCommitment = 'چک‌های صادره این ماه';
  static const String depositLoanPrincipalLabel =
      'واریز مبلغ اصل وام به حساب بانکی';
  static const String depositLoanAccountLabel = 'حساب مقصد واریز وام';
  static const String autoCreateChequesLabel =
      'ثبت خودکار اقساط در لیست چک‌های صادره';
  static const String attachmentsTitle = 'اسناد و مدارک پیوست';
  static const String addAttachmentAction = 'افزودن سند';
  static const String attachmentKindLabel = 'نوع سند';
  static const String attachmentTitleLabel = 'عنوان سند';
  static const String deleteAttachmentTitle = 'حذف سند پیوست';
  static const String deleteAttachmentConfirm =
      'آیا از حذف این سند از مدارک مطمئن هستید؟';

  // Dashboard Extended Reports & Dedicated Sections
  static const String dashboardReportsTitle = 'گزارش‌های تحلیلی و وضعیت مالی';
  static const String monthlyProgressTitle = 'پیشرفت تعهدات ماه جاری';
  static const String next7DaysTitle = 'تعهدات ۷ روز آینده';
  static const String debtPortfolioTitle = 'کارنامه کل بدهی و چک‌ها';
  static const String totalRemainingDebtLabel = 'مانده کل بدهی اقساط';
  static const String netFinancialPositionLabel = 'تراز خالص مالی';
  static const String issuedChequesPendingLabel = 'چک‌های صادره در جریان';
  static const String receivedChequesPendingLabel = 'چک‌های دریافتی در جریان';
  static const String overdueInstallmentsSectionTitle = 'اقساط عقب‌افتاده';
  static const String nearestInstallmentsSectionTitle = 'نزدیک‌ترین اقساط';
  static const String nearestChequesSectionTitle = 'نزدیک‌ترین چک‌ها';
  static const String upcomingBillsSectionTitle = 'هزینه‌های ثابت و قبوض پیش‌رو';
  static const String noNearestInstallments =
      'در حال حاضر قسط در انتظار سررسیدی ندارید.';
  static const String noNearestCheques =
      'در حال حاضر چک در جریانی ثبت نشده است.';
  static const String noUpcomingBills =
      'در حال حاضر هزینه ثابت یا قبض پیش‌رویی ندارید.';
  static const String upcomingPaymentsTitle = 'نزدیک‌ترین پرداختی‌ها';
  static const String dashboardSummaryReportsTitle = 'خلاصه و گزارش‌ها';
  static const String paymentFilterAll = 'همه';
  static const String paymentFilterInstallments = 'اقساط';
  static const String paymentFilterCheques = 'چک';
  static const String paymentFilterDebts = 'قرض';
  static const String paymentFilterBills = 'قبوض';
  static const String noUpcomingPayments =
      'در حال حاضر پرداختی نزدیکی ثبت نشده است.';
  static const String noUpcomingPaymentsInCategory =
      'در این دسته مورد نزدیکی ثبت نشده است.';
  static const String remainingDebtsLabel = 'بدهی به اشخاص';
  static const String receivableFromPersonsLabel = 'طلب از اشخاص';
  static const String moreDetailsAction = 'جزئیات بیشتر';
  static const String lessDetailsAction = 'بستن جزئیات';

  // Reminders & Alarms Diagnostics
  static const String remindersDiagnosticsTooltip = 'وضعیت آلارم و یادآورها';
  static const String remindersDiagnosticsTitle = 'وضعیت یادآورها و آلارم‌ها';
  static const String remindersDiagnosticsDesc =
      'مجوزهای سیستم، صف یادآورهای ۴۵ روزه و تست لحظه‌ای آلارم دستگاه را اینجا بررسی کنید.';
  static const String reminderNotificationPermissionLabel = 'مجوز نمایش اعلان‌ها';
  static const String reminderExactAlarmPermissionLabel =
      'مجوز زمان‌بندی دقیق آلارم';
  static const String reminderPendingQueueTitle =
      'صف یادآورهای ثبت‌شده در سیستم';
  static const String reminderStatusGranted = 'فعال و مجاز';
  static const String reminderStatusDenied = 'غیرفعال';
  static const String reminderStatusExact = 'دقیق و به‌موقع';
  static const String reminderStatusInexact = 'تقریبی (محدودیت سیستم)';
  static const String reminderGrantPermissionAction = 'فعال‌سازی مجوز';
  static const String reminderOpenSettingsAction = 'تنظیمات سیستم';
  static const String reminderSyncAllAction = 'همگام‌سازی همه یادآورها';
  static const String reminderTestInstantAction = 'تست اعلان فوری';
  static const String reminderTestAlarm10sAction = 'تست آلارم (۱۰ ثانیه بعد)';
  static const String reminderSyncAllSuccess =
      'تمام یادآورهای اقساط، قبوض و چک‌ها در پنجره ۴۵ روزه همگام‌سازی شدند';
  static const String reminderTestAlarmScheduledSuccess =
      'آلارم آزمایشی برای ۱۰ ثانیه دیگر ثبت شد؛ می‌توانید برنامه را به پس‌زمینه ببرید.';
  static const String reminderTestInstantSent = 'اعلان آزمایشی ارسال شد';
  static const String reminderNoPendingQueue =
      'در حال حاضر هیچ یادآوری در صف سیستم ثبت نشده است.';

  // Persons Ledger (دفتر معین اشخاص)
  static const String addPersonTitle = 'افزودن شخص جدید';
  static const String editPersonTitle = 'ویرایش مشخصات شخص';
  static const String addPersonFab = 'شخص جدید';
  static const String personNameLabel = 'نام و نام خانوادگی / عنوان';
  static const String personNameHint = 'مثلاً: علی رضایی، صاحب‌خانه یا فروشگاه افق';
  static const String personPhoneLabel = 'شماره تماس';
  static const String personPhoneHint = 'مثلاً: 09123456789';
  static const String personCardLabel = 'شماره کارت ۱۶ رقمی';
  static const String personIbanLabel = 'شماره شبا';
  static const String personGroupLabel = 'گروه';
  static const String personIncludeInNetWorthLabel =
      'لحاظ در گزارش تراز خالص مالی';
  static const String personDetailTitle = 'دفتر معین شخص';
  static const String personProfileExcludedHint = 'خارج از گزارش تراز خالص';
  static const String personStatusReceivable = 'طلبکار هستید';
  static const String personStatusDebt = 'بدهکار هستید';
  static const String personStatusSettled = 'حساب تسویه است';
  static const String personOpenEntriesTitle = 'رویدادهای دوره جاری';
  static const String personNoOpenEntries =
      'رویداد بازی در این دوره ثبت نشده است.';
  static const String personClosedPeriodsTitle = 'دوره‌های تسویه‌شده قبلی';
  static const String personClosePeriodAction = 'بستن دوره و ثبت تسویه';
  static const String personClosePeriodConfirm =
      'با بستن دوره، تمام ردیف‌های باز فعلی در یک نقطه تسویه بایگانی و فقط‌خواندنی می‌شوند. ادامه می‌دهید؟';
  static const String personClosePeriodNoteLabel = 'یادداشت نقطه تسویه';
  static const String personReopenPeriodAction = 'بازگشایی دوره';
  static const String personReopenLatestConfirm =
      'با بازگشایی این دوره، ردیف‌های آن دوباره به لیست باز برمی‌گردند و قابل ویرایش می‌شوند.';
  static const String personReopenCascadeConfirm =
      'این دوره قدیمی‌تر از آخرین تسویه است. بازگشایی آن تمام دوره‌های تسویه‌شده‌ی بعد از آن را هم باز می‌کند. مطمئن هستید؟';
  static const String personExportStatementAction = 'ارسال صورت‌حساب';
  static const String personExportPdfAction = 'خروجی PDF صورت‌حساب';
  static const String personExportImageAction = 'خروجی تصویر (PNG) صورت‌حساب';
  static const String personLinkedCommitmentsTitle = 'تعهدات مرتبط (ارجاعی)';
  static const String personLinkedCommitmentsHint =
      'اقساط و قبوض زیر صرفاً جهت اطلاع نمایش داده می‌شوند و در تراز دفتر معین دوباره شمرده نمی‌شوند.';
  static const String personAddEntryTitle = 'ثبت رویداد جدید';
  static const String personEditEntryTitle = 'ویرایش رویداد';
  static const String personEntryTypeLabel = 'نوع عملیات';
  static const String personEntryTitleLabel = 'عنوان رویداد';
  static const String personEntryTitleHint = 'مثلاً: خرید مشترک یا تسویه قرض';
  static const String personEntryDateLabel = 'تاریخ رویداد';
  static const String personEntryDueDateLabel = 'تاریخ وعده تسویه';
  static const String personEntryHasDueDateLabel = 'تعیین وعده تسویه و یادآور';
  static const String personEntryItemsTitle = 'ریزِ اقلام (اختیاری)';
  static const String personEntryAddItemAction = 'افزودن قلم';
  static const String personEntryItemTitleHint = 'شرح قلم (مثلاً: نان و میوه)';
  static const String personEntryItemsLockedHint =
      'مبلغ کل به‌صورت خودکار برابر مجموع اقلام ریز قفل شده است.';
  static const String personEntryLinkedAccountLabel = 'حساب بانکی مرتبط';
  static const String personEntryAccountDeductHint =
      'مبلغ از موجودی حساب انتخاب‌شده کسر می‌شود.';
  static const String personEntryAccountDepositHint =
      'مبلغ به موجودی حساب انتخاب‌شده اضافه می‌شود.';
  static const String personDeleteEntryConfirm =
      'آیا از حذف این ردیف مطمئن هستید؟ در صورت اتصال به حساب بانکی، موجودی حساب نیز بازگردانی می‌شود.';
  static const String personDeleteTitle = 'حذف شخص';
  static const String personDeleteConfirm =
      'تمام دفتر معین و نقاط تسویه این شخص حذف و تراکنش‌های بانکی متصل به ردیف‌های او بازگردانی می‌شوند. مطمئن هستید؟';
  static const String personSettleDebtAction = 'تسویه بدهی';
  static const String personSettleReceivableAction = 'تسویه طلب';
  static const String personSettleItemAction = 'تسویه موردی';
  static const String personItemSettledBadge = 'تسویه‌شده';
  static const String personSettleAmountLabel = 'مبلغ تسویه';
  static const String personSettleFullChip = 'تسویه کامل';
  static const String personSettleHalfChip = 'نصف مبلغ';
  static const String personSettleDateLabel = 'تاریخ تسویه';
  static const String personSettleSourceAccountLabel =
      'حساب بانکی مبدأ (کسر از موجودی)';
  static const String personSettleDestAccountLabel =
      'حساب بانکی مقصد (واریز به موجودی)';
  static const String personSettleNoAccountOption =
      'بدون اتصال به حساب (نقدی / تهاتر)';
  static const String personSettleClosePeriodOption =
      'بستن دوره جاری پس از تسویه کامل';
  static const String personSettleSuccess =
      'تسویه با موفقیت ثبت و در محاسبات اعمال شد';
  static const String personNetSummaryLabel = 'تراز خالص با اشخاص';
  static const String copiedToClipboard = 'در حافظه کپی شد';

  // Backup & Restore
  static const String backupTooltip = 'پشتیبان‌گیری و بازیابی';
  static const String backupSheetTitle = 'پشتیبان‌گیری خودکار و بازیابی';
  static const String backupSheetDesc =
      'بکاپ‌ها شامل دیتابیس و تصاویر رسیدها هستند و در پوشه Download/PAAPP_Backups ذخیره می‌شوند تا حتی پس از حذف اپلیکیشن باقی بمانند.';
  static const String backupAutoTitle = 'پشتیبان‌گیری خودکار شبانه';
  static const String backupAutoSubtitle =
      'هر شب ساعت ۲۳:۳۰ به‌صورت خودکار (چه اپ باز باشد و چه بسته)';
  static const String backupNowAction = 'تهیه بکاپ همین الان';
  static const String backupRestoreAction = 'بازیابی از فایل بکاپ';
  static const String backupShareAction = 'اشتراک‌گذاری';
  static const String backupSavedListTitle = 'نسخه‌های پشتیبان ذخیره‌شده';
  static const String backupNoSavedFiles =
      'هنوز فایل پشتیبانی در پوشه Download/PAAPP_Backups ثبت نشده است.';
  static const String backupLastSuccessLabel = 'آخرین پشتیبان‌گیری';
  static const String backupNextScheduleLabel = 'اجرای خودکار بعدی';
  static const String backupLocationLabel = 'مسیر ذخیره';
  static const String backupExactAlarmWarningTitle =
      'مجوز آلارم دقیق فعال نیست';
  static const String backupExactAlarmWarningDesc =
      'برای اینکه بکاپ دقیقاً ساعت ۲۳:۳۰ اجرا شود، مجوز آلارم دقیق را فعال کنید.';
  static const String backupBatteryWarningTitle =
      'محدودیت بهینه‌سازی باتری فعال است';
  static const String backupBatteryWarningDesc =
      'در برخی گوشی‌ها برای اجرای منظم بکاپ هنگام بسته بودن اپ، اپ را از بهینه‌سازی باتری خارج کنید.';
  static const String backupSuccessMessage =
      'نسخه پشتیبان با موفقیت در Download/PAAPP_Backups ذخیره شد.';
  static const String backupRestoreConfirmTitle = 'تأیید بازیابی اطلاعات';
  static const String backupRestoreSuccess =
      'اطلاعات و رسیدها با موفقیت بازیابی شدند.';
  static const String backupDeleteConfirmTitle = 'حذف فایل پشتیبان';
  static const String backupDeleteConfirmMessage =
      'این فایل پشتیبان از حافظه حذف شود؟';
  static const String backupNotSupportedHint =
      'زمان‌بندی خودکار شبانه در اندروید فعال است؛ در این پلتفرم می‌توانید از بکاپ دستی استفاده کنید.';
}
