import 'package:paapp/features/sms_sync/domain/entities/discovered_bank_sender_entity.dart';
import 'package:paapp/features/sms_sync/domain/entities/parsed_bank_sms_entity.dart';
import 'package:paapp/features/sms_sync/domain/entities/parsed_bank_sms_transaction_entity.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_message_entity.dart';

class BankCatalogItem {
  final String bankKey;
  final String displayName;
  final String colorHex;

  const BankCatalogItem({
    required this.bankKey,
    required this.displayName,
    required this.colorHex,
  });
}

class _BankCatalogEntry {
  final String bankKey;
  final String displayName;
  final String colorHex;
  final List<String> bodyKeywords;
  final List<String> senderAliases;

  const _BankCatalogEntry({
    required this.bankKey,
    required this.displayName,
    required this.colorHex,
    required this.bodyKeywords,
    required this.senderAliases,
  });
}

class SmsBalanceObservation {
  final ParsedBankSmsEntity parsedSms;
  final int? txDeltaToman;

  const SmsBalanceObservation({
    required this.parsedSms,
    this.txDeltaToman,
  });
}

class SmsBalanceExtractionBatch {
  final List<ParsedBankSmsEntity> latestAccountBalances;
  final List<DiscoveredBankSenderEntity> discoveredSenders;
  final int matchedBankSmsCount;

  const SmsBalanceExtractionBatch({
    required this.latestAccountBalances,
    required this.discoveredSenders,
    required this.matchedBankSmsCount,
  });
}

class IranianBankSmsParser {
  const IranianBankSmsParser();

  static const int defaultRecentTransactionLimit = 40;
  static const int defaultActiveAccountWindowDays = 180;
  static const int staleCardOnlyThresholdMs = 90 * 24 * 60 * 60 * 1000;
  static const int balanceContinuityFeeToleranceToman = 5000;
  static const Map<String, String> _mergedBankSuccessors = {
    'AYANDEH': 'MELLI',
  };

  static String _canonicalBankFamily(String bankKey) =>
      _mergedBankSuccessors[bankKey] ?? bankKey;

  static List<BankCatalogItem> get supportedBanks => [
    for (final entry in _bankCatalog)
      BankCatalogItem(
        bankKey: entry.bankKey,
        displayName: entry.displayName,
        colorHex: entry.colorHex,
      ),
  ];

  static BankCatalogItem? findBankByKey(String? bankKey) {
    if (bankKey == null || bankKey.trim().isEmpty) return null;
    for (final entry in _bankCatalog) {
      if (entry.bankKey == bankKey) {
        return BankCatalogItem(
          bankKey: entry.bankKey,
          displayName: entry.displayName,
          colorHex: entry.colorHex,
        );
      }
    }
    return null;
  }

  static String? normalizeAccountIdentifierInput(String? raw) {
    if (raw == null) return null;
    final normalized = normalizeDigits(raw).trim();
    if (normalized.isEmpty) return null;
    final segMatch = _segmentedAccountPattern.firstMatch(normalized);
    if (segMatch != null) {
      final mainSegment = segMatch.group(1) ?? '';
      if (mainSegment.length >= 4) {
        return mainSegment.substring(mainSegment.length - 4);
      }
    }
    final digits = normalized.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 4) return null;
    return digits.substring(digits.length - 4);
  }

  static String? normalizeCardNumberInput(String? raw) {
    if (raw == null) return null;
    final normalized = normalizeDigits(raw).trim();
    if (normalized.isEmpty) return null;
    final digits = normalized.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 4) return null;
    if (digits.length == 4 && !normalized.contains('*')) {
      return '****$digits';
    }
    return normalized;
  }

  static const List<_BankCatalogEntry> _bankCatalog = [
    _BankCatalogEntry(
      bankKey: 'BLU',
      displayName: 'بلوبانک',
      colorHex: '#1E88E5',
      bodyKeywords: ['بلوبانک', 'بلو بانک', 'بلوجونیور', 'blubank', 'blu bank'],
      senderAliases: [
        'blu',
        'blubank',
        'blujunior',
        '989999987641',
        '9999987641',
      ],
    ),
    _BankCatalogEntry(
      bankKey: 'WEPOD',
      displayName: 'ویپاد',
      colorHex: '#00ACC1',
      bodyKeywords: ['ویپاد', 'wepod'],
      senderAliases: ['wepod'],
    ),
    _BankCatalogEntry(
      bankKey: 'BANKINO',
      displayName: 'بانکینو',
      colorHex: '#5E35B1',
      bodyKeywords: ['بانکینو', 'bankino'],
      senderAliases: ['bankino'],
    ),
    _BankCatalogEntry(
      bankKey: 'MELLAT',
      displayName: 'بانک ملت',
      colorHex: '#C62828',
      bodyKeywords: ['بانک ملت', 'ملت'],
      senderAliases: ['mellat', 'bankmellat'],
    ),
    _BankCatalogEntry(
      bankKey: 'MELLI',
      displayName: 'بانک ملی',
      colorHex: '#1565C0',
      bodyKeywords: ['بانک ملی', 'ملی ایران', 'بام ملی'],
      senderAliases: ['meli', 'melli', 'bankmeli', 'bankmelli', 'bmi'],
    ),
    _BankCatalogEntry(
      bankKey: 'SADERAT',
      displayName: 'بانک صادرات',
      colorHex: '#0D47A1',
      bodyKeywords: ['بانک صادرات', 'صادرات ایران', 'صادرات'],
      senderAliases: ['saderat', 'banksaderat', 'bsi', 'sepehr'],
    ),
    _BankCatalogEntry(
      bankKey: 'TEJARAT',
      displayName: 'بانک تجارت',
      colorHex: '#283593',
      bodyKeywords: ['بانک تجارت', 'تجارت'],
      senderAliases: ['tejarat', 'banktejarat', 'bti'],
    ),
    _BankCatalogEntry(
      bankKey: 'SEPAH',
      displayName: 'بانک سپه',
      colorHex: '#2E7D32',
      bodyKeywords: ['بانک سپه', 'سپه'],
      senderAliases: ['sepah', 'banksepah', 'sepahbank'],
    ),
    _BankCatalogEntry(
      bankKey: 'KESHAVARZI',
      displayName: 'بانک کشاورزی',
      colorHex: '#388E3C',
      bodyKeywords: ['بانک کشاورزی', 'کشاورزی'],
      senderAliases: ['keshavarzi', 'bki', 'agri'],
    ),
    _BankCatalogEntry(
      bankKey: 'MASKAN',
      displayName: 'بانک مسکن',
      colorHex: '#EF6C00',
      bodyKeywords: ['بانک مسکن', 'مسکن'],
      senderAliases: ['maskan', 'bankmaskan'],
    ),
    _BankCatalogEntry(
      bankKey: 'REFAH',
      displayName: 'بانک رفاه',
      colorHex: '#0277BD',
      bodyKeywords: ['بانک رفاه', 'رفاه کارگران'],
      senderAliases: ['refah', 'bankrefah'],
    ),
    _BankCatalogEntry(
      bankKey: 'PASARGAD',
      displayName: 'بانک پاسارگاد',
      colorHex: '#F9A825',
      bodyKeywords: [
        'بانک پاسارگاد',
        'بانکداری دیجیتالی پاسارگاد',
        'پاسارگاد',
      ],
      senderAliases: ['pasargad', 'bpi'],
    ),
    _BankCatalogEntry(
      bankKey: 'SAMAN',
      displayName: 'بانک سامان',
      colorHex: '#00838F',
      bodyKeywords: ['بانک سامان', 'سامان'],
      senderAliases: ['saman', 'banksaman', 'sb24'],
    ),
    _BankCatalogEntry(
      bankKey: 'PARSIAN',
      displayName: 'بانک پارسیان',
      colorHex: '#AD1457',
      bodyKeywords: ['بانک پارسیان', 'پارسیان'],
      senderAliases: ['parsian', 'bankparsian', 'pec'],
    ),
    _BankCatalogEntry(
      bankKey: 'EGHTESAD_NOVIN',
      displayName: 'بانک اقتصاد نوین',
      colorHex: '#6A1B9A',
      bodyKeywords: ['اقتصاد نوین', 'اقتصادنوین'],
      senderAliases: ['eghtesad', 'enbank', 'en'],
    ),
    _BankCatalogEntry(
      bankKey: 'SHAHR',
      displayName: 'بانک شهر',
      colorHex: '#D84315',
      bodyKeywords: ['بانک شهر'],
      senderAliases: ['shahr', 'shahrbank'],
    ),
    _BankCatalogEntry(
      bankKey: 'SINA',
      displayName: 'بانک سینا',
      colorHex: '#00695C',
      bodyKeywords: ['بانک سینا'],
      senderAliases: ['sina', 'sinabank'],
    ),
    _BankCatalogEntry(
      bankKey: 'DAY',
      displayName: 'بانک دی',
      colorHex: '#00897B',
      bodyKeywords: ['بانک دی'],
      senderAliases: ['daybank', 'bankday'],
    ),
    _BankCatalogEntry(
      bankKey: 'AYANDEH',
      displayName: 'بانک آینده',
      colorHex: '#4E342E',
      bodyKeywords: ['بانک آینده', 'آینده'],
      senderAliases: ['ayandeh', 'ayandehbank', 'ba24'],
    ),
    _BankCatalogEntry(
      bankKey: 'GARDESHGARI',
      displayName: 'بانک گردشگری',
      colorHex: '#8E24AA',
      bodyKeywords: ['بانک گردشگری', 'گردشگری'],
      senderAliases: ['gardeshgari', 'tourismbank'],
    ),
    _BankCatalogEntry(
      bankKey: 'POST_BANK',
      displayName: 'پست بانک',
      colorHex: '#1B5E20',
      bodyKeywords: ['پست بانک', 'پستبانک'],
      senderAliases: ['postbank'],
    ),
    _BankCatalogEntry(
      bankKey: 'RESALAT',
      displayName: 'بانک رسالت',
      colorHex: '#0288D1',
      bodyKeywords: ['بانک قرض الحسنه رسالت', 'بانک رسالت', 'رسالت'],
      senderAliases: ['resalat', 'resalatbank', 'rqbank'],
    ),
    _BankCatalogEntry(
      bankKey: 'MEHR_IRAN',
      displayName: 'بانک مهر ایران',
      colorHex: '#2E7D32',
      bodyKeywords: [
        'قرض الحسنه مهر ایران',
        'بانک مهر ایران',
        'مهر ایران',
        'قرض الحسنه مهرایران',
        'مهرایران',
      ],
      senderAliases: ['mehriran', 'bqmehriran', 'qmb'],
    ),
    _BankCatalogEntry(
      bankKey: 'KARAFARIN',
      displayName: 'بانک کارآفرین',
      colorHex: '#37474F',
      bodyKeywords: ['بانک کارآفرین', 'کارآفرین'],
      senderAliases: ['karafarin'],
    ),
    _BankCatalogEntry(
      bankKey: 'SARMAYEH',
      displayName: 'بانک سرمایه',
      colorHex: '#4527A0',
      bodyKeywords: ['بانک سرمایه'],
      senderAliases: ['sarmayeh'],
    ),
    _BankCatalogEntry(
      bankKey: 'IRAN_ZAMIN',
      displayName: 'بانک ایران زمین',
      colorHex: '#1976D2',
      bodyKeywords: ['بانک ایران زمین', 'ایران زمین', 'ایرانزمین'],
      senderAliases: ['iranzamin'],
    ),
    _BankCatalogEntry(
      bankKey: 'TOSEE_TAAVON',
      displayName: 'بانک توسعه تعاون',
      colorHex: '#00796B',
      bodyKeywords: ['توسعه تعاون', 'توسعهتعاون'],
      senderAliases: ['ttbank', 'toseetaavon'],
    ),
    _BankCatalogEntry(
      bankKey: 'MIDDLE_EAST',
      displayName: 'بانک خاورمیانه',
      colorHex: '#5D4037',
      bodyKeywords: ['بانک خاورمیانه', 'خاورمیانه'],
      senderAliases: ['middleeast', 'mebank'],
    ),
    _BankCatalogEntry(
      bankKey: 'MELAL',
      displayName: 'موسسه اعتباری ملل',
      colorHex: '#7B1FA2',
      bodyKeywords: ['موسسه اعتباری ملل', 'بانک ملل', 'موسسه ملل'],
      senderAliases: ['melal'],
    ),
  ];

  static const Set<String> _blockedSenders = {
    'echarge',
    'e-charge',
    'irancell',
    '.irancell.',
    'myirancell',
    'hamrahaval',
    'hamrah_aval',
    'mofid',
    'ewano',
    'jibjet',
    'snappfood',
    'tapsi',
    'asiatech',
    'policefata',
    '500031531',
    '983000653002',
    '98300006006100',
    '9820004842',
    '9820008080',
    '985000392000048',
    '9810002147',
    '9820009153022731',
  };

  static const List<String> _otpAndRejectedKeywords = [
    'رمز پویا',
    'رمز دوم پویا',
    'رمز یکبار',
    'رمز یک بار',
    'یکبار مصرف',
    'کد تایید',
    'کد ورود',
    'کد فعالسازی',
    'کد فعال سازی',
    'کد احراز',
    'dynamic password',
    'otp',
    'این پیام محرمانه است',
    'ناموفق',
    'تراکنش ناموفق',
    'انجام نشد',
    'عملیات ناموفق',
    'عدم موفقیت',
    'تکمیل نبودن موجودی',
    'عدم کفایت',
    'کفایت موجودی',
    'کمبود موجودی',
    'کسر موجودی',
    'درحال پردازش',
    'در حال پردازش',
    'سررسید قسط',
    'موعد پرداخت قسط',
    'تکمیل نمایید',
    'تعداد اقساط',
    'قرعه کشی',
    'جشنواره',
    'لغو11',
    'لغو 11',
    'لغو:11',
    'لغو: 11',
    'لغو=11',
    'کد تخفیف',
    'تخفیف',
    'امتیاز',
    'کیف پول',
    'قدرت خرید',
    'شارژ شگفت',
    'مبلغ شارژ دریافتی',
    'موجودی حساب اصلی',
    'با احتساب مالیات بر ارزش افزوده',
    'بسته اینترنت',
    'گیگابایت',
    'مگابایت',
    'کسر پارکینگ',
    'پارکینگ',
    'آنی رو',
    'آزادراه',
    'کارگزاری',
  ];

  static const List<String> _pspNoisePhrases = [
    'به پرداخت ملت',
    'پرداخت الکترونیک سامان',
    'تجارت الکترونیکی',
    'تجارت الکترونیک',
    'مبنا کارت',
    'ایران کیش',
    'آسان پرداخت',
    'فن آوا کارت',
  ];

  static const List<String> _transactionKeywords = [
    'واریز',
    'برداشت',
    'انتقال',
    'خرید',
    'پرداخت',
    'کسر',
    'افزایش',
    'کاهش',
    'حساب',
    'کارت',
    'سپرده',
    'شبا',
    'پایا',
    'ساتنا',
    'خودپرداز',
    'پوز',
    'دریافت',
    'تسهیلات',
    'یارانه',
    'سهام عدالت',
    'اصلاحیه',
    'atm',
    'pos',
  ];

  static const Set<String> _nonCurrencyBalanceUnits = {
    'میلیون',
    'هزار',
    'میلیارد',
    'امتیاز',
    'سکه',
    'گیگابایت',
    'مگابایت',
    'روز',
    'ماه',
    'درصد',
    '%',
  };

  static final RegExp _bidiAndZeroWidthRegex = RegExp(
    r'[\u200B\u200D-\u200F\u202A-\u202E\u2066-\u2069\uFEFF]',
  );

  static final RegExp _arabicDiacriticsAndTatweelRegex = RegExp(
    r'[\u064B-\u065F\u0670\u0640]',
  );

  static final RegExp _bluStandaloneWordRegex = RegExp(
    r'(?:^|[\s*])بلو(?:\s|$)',
  );

  static final RegExp _licensePlatePattern = RegExp(
    r'(?:^|\s)\d{2}\s*[آ-ی]\s*\d{3}(?:\s*[-–]|.*ایران\s*\d{2})',
  );

  static final RegExp _explicitBankOrAccountStructureRegex = RegExp(
    r'بانک|حساب|سپرده|شبا|کارت',
  );

  static final RegExp _balancePattern = RegExp(
    r'(?:مانده|موجودی|باق[یي]مانده|باقیمونده|balance|bal)(?:\s*(?:قابل\s*برداشت|کل|حساب|دیجیتال|فعلی|نهایی|پس\s*از\s*تراکنش|شما)){0,3}\s*([:=\-])?\s*[*#]*(\d{1,3}(?:[,٬،]\d{3})+|\d+)[*#]*(?!\s*[/:\-])(?:\s*(تومان|تومن|ریال|toman|rial|irr|rls|میلیون|هزار|میلیارد|امتیاز|سکه|گیگابایت|مگابایت|روز|ماه|درصد|%))?',
    caseSensitive: false,
  );

  static final RegExp _segmentedAccountPattern = RegExp(
    r'(?<!\d)(?:\d{1,4}[.\-]){1,2}(\d{5,12})[.\-]\d{1,3}(?!\d)',
  );

  static final RegExp _primaryAccountKeywordPattern = RegExp(
    r'(?:شماره[ \t]*حساب|حساب|سپرده|واریز[ \t]*به|واریز[ \t]*سود[ \t]*به|برداشت[ \t]*از(?:[ \t]*حساب)?)[ \t]*[:=\-]?[ \t]*[*#]*(?:[\d.\-/]{1,12}[.\-/]|[*•xX.]+)?(\d{4,20})(?!\d)',
    caseSensitive: false,
  );

  static final RegExp _fallbackTransferKeywordPattern = RegExp(
    r'(از|به)[ \t]*[:=\-][ \t]*[*#]*(?:[\d.\-/]{1,12}[.\-/]|[*•xX.]+)?(\d{4,20})(?!\d)',
    caseSensitive: false,
  );

  static final RegExp _cardKeywordPattern = RegExp(
    r'(?:شماره[ \t]*)?کارت[ \t]*[:=\-]?[ \t]*[*#]*(?:[\d*•xX.\-]{0,18})?(\d{4})(?!\d)',
    caseSensitive: false,
  );

  static final RegExp _maskedCardPattern = RegExp(
    r'\d{4}[-\t *•xX]{2,12}(\d{4})|(?:\*{3,}|•{3,}|x{3,}|\.{2,})[ \t]*(\d{4})',
    caseSensitive: false,
  );

  static final RegExp _labeledTxAmountPattern = RegExp(
    r'مبلغ[ \t]*[:=\-]?[ \t]*[*#]*([+\-])?[ \t]*(\d{1,3}(?:[,٬،]\d{3})+|\d+)[ \t]*([+\-])?[*#]*(?!\s*[\-.\d/:])(?:[ \t]*(تومان|تومن|ریال|toman|rial|irr|rls))?',
    caseSensitive: false,
  );

  static final RegExp _actionLabeledTxAmountPattern = RegExp(
    r'(?:یارانه|پایا|ساتنا|حواله(?:\s*پل)?|انتقال[یي]?(?:\+کارمزد)?|سود(?:\s*سهام\s*عدالت)?|حقوق|قسط|اصلاحیه|واریز|برداشت|خرید|کارمزد)[ \t]*[:=\-][ \t]*[*#]*([+\-])?[ \t]*(\d{1,3}(?:[,٬،]\d{3})+|\d+)(?:[ \t]*([+\-]))?[*#]*(?!\s*[\-.\d/:])(?:[ \t]*(تومان|تومن|ریال|toman|rial|irr|rls))?',
    caseSensitive: false,
  );

  static final RegExp _signedLineTxAmountPattern = RegExp(
    r'(?:^|\n)[ \t]*([+\-])[ \t]*(\d{1,3}(?:[,٬،]\d{3})+)(?:[ \t]*(تومان|تومن|ریال|toman|rial|irr|rls))?[ \t]*(?=\n|$)',
    caseSensitive: false,
  );

  static final RegExp _inlineCurrencyTxAmountPattern = RegExp(
    r'([+\-])?[ \t]*(\d{1,3}(?:[,٬،]\d{3})+)[ \t]*(تومان|تومن|ریال|toman|rial|irr|rls)',
    caseSensitive: false,
  );

  /// Scans recent inbox SMS messages (newest first), inspects up to
  /// [maxTransactionsPerAccount] valid banking transaction SMSs per discovered
  /// bank account, links cards to accounts via full-account matching,
  /// co-occurrence, and balance-continuity chains, and returns the latest
  /// final balance per consolidated account along with discovered senders.
  SmsBalanceExtractionBatch extractLatestAccountSnapshots(
    List<SmsMessageEntity> messages, {
    Map<String, DiscoveredBankSenderEntity> knownSenders = const {},
    int maxTransactionsPerAccount = defaultRecentTransactionLimit,
    int? activeWindowDays,
  }) {
    final sorted = List<SmsMessageEntity>.from(messages)
      ..sort((a, b) => b.receivedAtEpoch.compareTo(a.receivedAtEpoch));

    final observations = <SmsBalanceObservation>[];
    final txCountByAccount = <String, int>{};
    final discoveredSendersByAddress = <String, DiscoveredBankSenderEntity>{};
    var matchedBankSmsCount = 0;

    for (final sms in sorted) {
      final parsed = parseMessage(sms, knownSenders: knownSenders);
      if (parsed == null) continue;

      final groupKey = parsed.accountGroupKey;
      final seenCount = txCountByAccount[groupKey] ?? 0;
      if (seenCount >= maxTransactionsPerAccount) {
        continue;
      }
      txCountByAccount[groupKey] = seenCount + 1;
      matchedBankSmsCount++;

      final txDelta = _extractSignedTxDeltaToman(sms.body);
      observations.add(
        SmsBalanceObservation(
          parsedSms: parsed,
          txDeltaToman: txDelta,
        ),
      );

      final senderRecord = DiscoveredBankSenderEntity(
        senderAddress: parsed.normalizedSender,
        bankKey: parsed.bankKey,
        bankDisplayName: parsed.bankDisplayName,
        lastSeenEpoch: parsed.receivedAtEpoch,
      );
      final existingSender =
          discoveredSendersByAddress[parsed.normalizedSender];
      if (existingSender == null ||
          senderRecord.lastSeenEpoch > existingSender.lastSeenEpoch) {
        discoveredSendersByAddress[parsed.normalizedSender] = senderRecord;
      }
    }

    return SmsBalanceExtractionBatch(
      latestAccountBalances: consolidateAccountObservations(
        observations,
        activeWindowDays: activeWindowDays,
      ),
      discoveredSenders: discoveredSendersByAddress.values.toList(),
      matchedBankSmsCount: matchedBankSmsCount,
    );
  }

  /// Consolidates parsed snapshots when full transaction deltas are not
  /// available (performs merged-bank aliasing, full-account/co-occurrence
  /// linking, null-ID suppression, and stale card pruning).
  static List<ParsedBankSmsEntity> consolidateAccountSnapshots(
    Iterable<ParsedBankSmsEntity> snapshots, {
    int? activeWindowDays,
  }) {
    return consolidateAccountObservations(
      snapshots.map((s) => SmsBalanceObservation(parsedSms: s)),
      activeWindowDays: activeWindowDays,
    );
  }

  /// Consolidates multi-message bank observations into one clean snapshot per
  /// real bank account by:
  /// 1) Merging equivalent accounts across merged banks (e.g. AYANDEH -> MELLI)
  ///    when they share the same full account number or card digits,
  /// 2) Linking card-only SMSs to their underlying explicit bank account using
  ///    explicit co-occurrence or chronological balance-continuity math
  ///    (`prevBalance + txDelta == nextBalance`),
  /// 3) Removing older null-identifier duplicates & stale (>90d) replaced cards,
  /// 4) Optionally filtering out accounts inactive for more than
  ///    [activeWindowDays] relative to the newest bank SMS.
  static List<ParsedBankSmsEntity> consolidateAccountObservations(
    Iterable<SmsBalanceObservation> rawObservations, {
    int? activeWindowDays,
  }) {
    final obsList = rawObservations.toList();
    if (obsList.isEmpty) return const [];

    // Stage 1: Normalize merged banks (e.g. AYANDEH -> MELLI) when the same
    // full account number or card exists under the successor bank, or when an
    // account number >= 8 digits matches identically across banks.
    final normalizedBankObs = _canonicalizeMergedBanks(obsList);

    // Compute newest bank SMS timestamp before consolidating/filtering.
    var newestBankSmsEpoch = 0;
    for (final obs in normalizedBankObs) {
      if (obs.parsedSms.receivedAtEpoch > newestBankSmsEpoch) {
        newestBankSmsEpoch = obs.parsedSms.receivedAtEpoch;
      }
    }

    // Stage 2 & 3: Build card -> account alias map per bank using:
    //   a) direct co-occurrence (same SMS has explicit account & card)
    //   b) identical fullAccountNumber (within same bank)
    //   c) balance-continuity links (prevBalance + delta == nextBalance)
    final aliasMap = _buildGroupAliasMap(normalizedBankObs);

    // Remap each observation to its canonical cluster key and pick newest
    // snapshot per cluster while preserving known cardLast4 & explicit account.
    final clusterObs = <String, List<ParsedBankSmsEntity>>{};
    for (final obs in normalizedBankObs) {
      final rawKey = obs.parsedSms.accountGroupKey;
      final canonicalKey = aliasMap[rawKey] ?? rawKey;
      clusterObs
          .putIfAbsent(canonicalKey, () => <ParsedBankSmsEntity>[])
          .add(obs.parsedSms);
    }

    final mergedSnapshots = <ParsedBankSmsEntity>[];
    for (final entry in clusterObs.entries) {
      final items = entry.value
        ..sort((a, b) => b.receivedAtEpoch.compareTo(a.receivedAtEpoch));
      final newest = items.first;

      ParsedBankSmsEntity? newestExplicit;
      String? bestCardLast4 = newest.cardLast4;
      String? bestFullAcc = newest.fullAccountNumber;
      for (final item in items) {
        if (item.hasExplicitAccountNumber && newestExplicit == null) {
          newestExplicit = item;
        }
        bestCardLast4 ??= item.cardLast4;
        bestFullAcc ??= item.fullAccountNumber;
      }

      final canonicalIdentifier =
          newestExplicit?.accountIdentifier ?? newest.accountIdentifier;
      final hasExplicit = newestExplicit != null || newest.hasExplicitAccountNumber;

      mergedSnapshots.add(
        ParsedBankSmsEntity(
          smsId: newest.smsId,
          rawSender: newest.rawSender,
          normalizedSender: newest.normalizedSender,
          bankKey: newestExplicit?.bankKey ?? newest.bankKey,
          bankDisplayName:
              newestExplicit?.bankDisplayName ?? newest.bankDisplayName,
          accountIdentifier: canonicalIdentifier,
          fullAccountNumber: bestFullAcc,
          cardLast4: bestCardLast4,
          hasExplicitAccountNumber: hasExplicit,
          balanceToman: newest.balanceToman,
          colorHex: newestExplicit?.colorHex ?? newest.colorHex,
          receivedAtEpoch: newest.receivedAtEpoch,
        ),
      );
    }

    // Stage 4: Null-ID suppression, stale >90d card-only suppression across
    // each bank family (including merged predecessor banks & cards already
    // linked to explicit accounts), and optional active-window cutoff.
    final byBankFamily = <String, List<ParsedBankSmsEntity>>{};
    for (final snapshot in mergedSnapshots) {
      byBankFamily
          .putIfAbsent(
            _canonicalBankFamily(snapshot.bankKey),
            () => <ParsedBankSmsEntity>[],
          )
          .add(snapshot);
    }

    final activeCutoffEpoch = activeWindowDays != null && newestBankSmsEpoch > 0
        ? newestBankSmsEpoch - (activeWindowDays * 24 * 60 * 60 * 1000)
        : null;

    final result = <ParsedBankSmsEntity>[];
    for (final group in byBankFamily.values) {
      var maxIdentifiedEpoch = -1;
      var maxCardEpoch = -1;

      for (final item in group) {
        if (item.accountIdentifier != null &&
            item.receivedAtEpoch > maxIdentifiedEpoch) {
          maxIdentifiedEpoch = item.receivedAtEpoch;
        }
        if (item.cardLast4 != null && item.receivedAtEpoch > maxCardEpoch) {
          maxCardEpoch = item.receivedAtEpoch;
        }
      }

      for (final item in group) {
        if (item.accountIdentifier == null &&
            maxIdentifiedEpoch > item.receivedAtEpoch) {
          continue;
        }

        if (!item.hasExplicitAccountNumber &&
            item.cardLast4 != null &&
            maxCardEpoch - item.receivedAtEpoch > staleCardOnlyThresholdMs) {
          continue;
        }

        if (activeCutoffEpoch != null &&
            item.receivedAtEpoch < activeCutoffEpoch) {
          continue;
        }

        result.add(item);
      }
    }

    result.sort((a, b) => b.receivedAtEpoch.compareTo(a.receivedAtEpoch));
    return result;
  }

  static List<SmsBalanceObservation> _canonicalizeMergedBanks(
    List<SmsBalanceObservation> obsList,
  ) {
    final melliFullAccounts = <String>{};
    final melliLongAccounts = <String>{};
    final melliCards = <String>{};
    for (final obs in obsList) {
      final p = obs.parsedSms;
      if (p.bankKey == 'MELLI') {
        if (p.fullAccountNumber != null && p.fullAccountNumber!.length >= 8) {
          melliFullAccounts.add(p.fullAccountNumber!);
          if (p.fullAccountNumber!.length >= 10) {
            melliLongAccounts.add(p.fullAccountNumber!);
          }
        }
        if (p.cardLast4 != null) {
          melliCards.add(p.cardLast4!);
        }
      }
    }

    if (melliFullAccounts.isEmpty && melliCards.isEmpty) {
      return obsList;
    }

    return obsList.map((obs) {
      final p = obs.parsedSms;
      if (p.bankKey != 'AYANDEH') return obs;
      final fullAcc = p.fullAccountNumber;
      final sharesExactAccount = fullAcc != null &&
          fullAcc.length >= 8 &&
          melliFullAccounts.contains(fullAcc);
      final sharesSuffixAccount = fullAcc != null &&
          fullAcc.length >= 5 &&
          melliLongAccounts.any((melliAcc) => melliAcc.endsWith(fullAcc));
      final sharesCard = p.cardLast4 != null && melliCards.contains(p.cardLast4!);
      if (!sharesExactAccount && !sharesSuffixAccount && !sharesCard) return obs;

      return SmsBalanceObservation(
        parsedSms: ParsedBankSmsEntity(
          smsId: p.smsId,
          rawSender: p.rawSender,
          normalizedSender: p.normalizedSender,
          bankKey: 'MELLI',
          bankDisplayName: 'بانک ملی',
          accountIdentifier: p.accountIdentifier,
          fullAccountNumber: p.fullAccountNumber,
          cardLast4: p.cardLast4,
          hasExplicitAccountNumber: p.hasExplicitAccountNumber,
          balanceToman: p.balanceToman,
          colorHex: '#1565C0',
          receivedAtEpoch: p.receivedAtEpoch,
        ),
        txDeltaToman: obs.txDeltaToman,
      );
    }).toList();
  }

  static Map<String, String> _buildGroupAliasMap(
    List<SmsBalanceObservation> observations,
  ) {
    final byBank = <String, List<SmsBalanceObservation>>{};
    for (final obs in observations) {
      byBank
          .putIfAbsent(obs.parsedSms.bankKey, () => <SmsBalanceObservation>[])
          .add(obs);
    }

    final aliasMap = <String, String>{};

    for (final bankObs in byBank.values) {
      // Collect metadata per groupKey in this bank.
      final isExplicitByKey = <String, bool>{};
      final cardToExplicitKey = <String, String>{};
      final explicitKeys = <String>{};

      for (final obs in bankObs) {
        final p = obs.parsedSms;
        final key = p.accountGroupKey;
        isExplicitByKey[key] =
            (isExplicitByKey[key] ?? false) || p.hasExplicitAccountNumber;
        if (p.hasExplicitAccountNumber) {
          explicitKeys.add(key);
          if (p.cardLast4 != null) {
            cardToExplicitKey.putIfAbsent(p.cardLast4!, () => key);
          }
        }
      }

      // Union-find / direct edges between groups (only when at least one side
      // is NOT an explicit account number).
      final directEdges = <String, Map<String, int>>{};

      void addEdge(String a, String b, int weight) {
        if (a == b) return;
        // NEVER merge two distinct explicit account numbers.
        if ((isExplicitByKey[a] ?? false) && (isExplicitByKey[b] ?? false)) {
          return;
        }
        directEdges.putIfAbsent(a, () => <String, int>{})[b] =
            (directEdges[a]?[b] ?? 0) + weight;
        directEdges.putIfAbsent(b, () => <String, int>{})[a] =
            (directEdges[b]?[a] ?? 0) + weight;
      }

      // a) Co-occurrence card -> explicit account
      for (final obs in bankObs) {
        final p = obs.parsedSms;
        if (!p.hasExplicitAccountNumber && p.cardLast4 != null) {
          final target = cardToExplicitKey[p.cardLast4!];
          if (target != null) {
            addEdge(p.accountGroupKey, target, 100);
          }
        }
      }

      // b) Chronological balance continuity within the same bank
      final chrono = List<SmsBalanceObservation>.from(bankObs)
        ..sort((a, b) {
          final cmp = a.parsedSms.receivedAtEpoch.compareTo(
            b.parsedSms.receivedAtEpoch,
          );
          return cmp != 0 ? cmp : a.parsedSms.smsId.compareTo(b.parsedSms.smsId);
        });

      for (var i = 0; i < chrono.length - 1; i++) {
        final prev = chrono[i];
        final prevKey = prev.parsedSms.accountGroupKey;

        for (var j = i + 1; j <= i + 2 && j < chrono.length; j++) {
          final next = chrono[j];
          final delta = next.txDeltaToman;
          if (delta == null) continue;

          final nextKey = next.parsedSms.accountGroupKey;
          if (prevKey == nextKey) continue;
          if ((isExplicitByKey[prevKey] ?? false) &&
              (isExplicitByKey[nextKey] ?? false)) {
            continue;
          }

          final expected = prev.parsedSms.balanceToman + delta;
          final diff = (expected - next.parsedSms.balanceToman).abs();
          if (diff == 0) {
            addEdge(prevKey, nextKey, 10);
          } else if (j == i + 1 &&
              delta < 0 &&
              diff <= balanceContinuityFeeToleranceToman) {
            // Fee tolerance only on direct adjacent outgoing transaction
            addEdge(prevKey, nextKey, 2);
          }
        }
      }

      if (directEdges.isEmpty) continue;

      // Connected components where total strong evidence (>= 4) links nodes,
      // resolving canonical key to the explicit account (if unique in component)
      // or the newest card-only group.
      final newestEpochByKey = <String, int>{};
      for (final obs in bankObs) {
        final k = obs.parsedSms.accountGroupKey;
        final prevMax = newestEpochByKey[k] ?? 0;
        if (obs.parsedSms.receivedAtEpoch > prevMax) {
          newestEpochByKey[k] = obs.parsedSms.receivedAtEpoch;
        }
      }

      final visited = <String>{};
      for (final start in directEdges.keys) {
        if (!visited.add(start)) continue;
        final component = <String>[];
        final queue = <String>[start];
        while (queue.isNotEmpty) {
          final curr = queue.removeLast();
          component.add(curr);
          final neighbors = directEdges[curr] ?? const <String, int>{};
          for (final nb in neighbors.entries) {
            if (nb.value >= 4 && visited.add(nb.key)) {
              queue.add(nb.key);
            }
          }
        }
        if (component.length <= 1) continue;

        final compExplicit = component
            .where((k) => isExplicitByKey[k] ?? false)
            .toList();
        // If two explicit accounts accidentally got bridged through a shared
        // intermediary card, pick the one with the strongest edge or newest
        // activity rather than merging two explicit accounts together.
        String canonical;
        if (compExplicit.length == 1) {
          canonical = compExplicit.single;
        } else if (compExplicit.isEmpty) {
          component.sort(
            (a, b) =>
                (newestEpochByKey[b] ?? 0).compareTo(newestEpochByKey[a] ?? 0),
          );
          canonical = component.first;
        } else {
          // Do not merge two explicit accounts into one another; assign each
          // card-only node to its strongest connected explicit account.
          for (final node in component) {
            if (isExplicitByKey[node] ?? false) continue;
            String? bestExplicit;
            var bestScore = -1;
            for (final exp in compExplicit) {
              final score = directEdges[node]?[exp] ?? 0;
              if (score > bestScore) {
                bestScore = score;
                bestExplicit = exp;
              }
            }
            if (bestExplicit != null) {
              aliasMap[node] = bestExplicit;
            }
          }
          continue;
        }

        for (final node in component) {
          if (node != canonical) {
            aliasMap[node] = canonical;
          }
        }
      }
    }

    return aliasMap;
  }

  /// Parses a single SMS message if it is a valid banking transaction message
  /// containing a final balance. Returns `null` for OTPs, spam, failed
  /// transactions, telecom/parking/loyalty alerts, personal chats, or messages
  /// without a recognizable balance.
  ParsedBankSmsEntity? parseMessage(
    SmsMessageEntity sms, {
    Map<String, DiscoveredBankSenderEntity> knownSenders = const {},
  }) {
    final normalizedSender = normalizeSender(sms.sender);
    if (normalizedSender.isEmpty ||
        _isBlockedSender(normalizedSender) ||
        _isPersonalMobileNumber(normalizedSender)) {
      return null;
    }

    final linePreservingBody = _normalizeLinePreservingText(sms.body);
    if (linePreservingBody.isEmpty) return null;

    final normalizedBody =
        linePreservingBody.replaceAll(RegExp(r'\s+'), ' ').trim();
    final lowerBody = normalizedBody.toLowerCase();

    for (final blocked in _otpAndRejectedKeywords) {
      if (lowerBody.contains(blocked)) {
        return null;
      }
    }

    if (_licensePlatePattern.hasMatch(normalizedBody)) {
      return null;
    }

    final balanceToman = _extractBalanceToman(normalizedBody);
    if (balanceToman == null) return null;

    final senderBank = _matchBankBySender(normalizedSender);
    final bodyBank = _matchBankInBody(linePreservingBody);
    final knownSender = knownSenders[normalizedSender];
    final hasTxCue = _hasTransactionCue(lowerBody);

    final isRecognizedBank =
        senderBank != null || bodyBank != null || knownSender != null;
    if (!isRecognizedBank) {
      if (!hasTxCue || !_explicitBankOrAccountStructureRegex.hasMatch(lowerBody)) {
        return null;
      }
    }
    if (!hasTxCue && senderBank == null && knownSender == null) {
      return null;
    }

    // Sender match always takes precedence over body mentions (prevents POS
    // processor names such as "به پرداخت ملت" or "سامان" inside ENBank bodies
    // from overriding the sender bank).
    final catalogBank = senderBank ?? bodyBank;
    final usableKnownSender =
        (knownSender != null && !knownSender.bankKey.startsWith('DISCOVERED_'))
            ? knownSender
            : null;

    final resolvedBankKey = catalogBank?.bankKey ??
        usableKnownSender?.bankKey ??
        knownSender?.bankKey ??
        'DISCOVERED_${normalizedSender.toUpperCase()}';

    final resolvedBankName = catalogBank?.displayName ??
        usableKnownSender?.bankDisplayName ??
        knownSender?.bankDisplayName ??
        _buildDiscoveredBankName(sms.sender, normalizedSender);

    final resolvedColorHex = catalogBank?.colorHex ??
        _colorForBankKey(resolvedBankKey);

    final txExtracted = _extractTxAmountAndSign(linePreservingBody);
    final txIsDeposit = _resolveTransactionDirection(
      lowerBody: linePreservingBody.toLowerCase(),
      explicitSign: txExtracted?.$2,
    );

    final accountDetails = _extractAccountDetails(
      linePreservingBody,
      isDeposit: txIsDeposit,
    );
    final cardLast4 = _extractCardLast4(
      linePreservingBody,
      isDeposit: txIsDeposit,
    );
    final accountLast4 = accountDetails?.$1;
    final fullAccountNumber = accountDetails?.$2;
    final accountIdentifier = accountLast4 ?? cardLast4;

    return ParsedBankSmsEntity(
      smsId: sms.id,
      rawSender: sms.sender,
      normalizedSender: normalizedSender,
      bankKey: resolvedBankKey,
      bankDisplayName: resolvedBankName,
      accountIdentifier: accountIdentifier,
      fullAccountNumber: fullAccountNumber,
      cardLast4: cardLast4,
      hasExplicitAccountNumber: accountLast4 != null,
      balanceToman: balanceToman,
      colorHex: resolvedColorHex,
      receivedAtEpoch: sms.receivedAtEpoch,
    );
  }

  static String normalizeSender(String sender) {
    final trimmed = normalizeDigits(sender)
        .replaceAll(_bidiAndZeroWidthRegex, '')
        .trim()
        .toLowerCase();
    if (trimmed.isEmpty) return '';
    return trimmed.replaceAll(RegExp(r'[\s\-_]+'), '');
  }

  static String normalizePersianText(String input) {
    return _normalizeLinePreservingText(input)
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _normalizeLinePreservingText(String input) {
    var text = normalizeDigits(input);
    text = text
        .replaceAll('ي', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('\u200c', ' ')
        .replaceAll(_bidiAndZeroWidthRegex, '')
        .replaceAll(_arabicDiacriticsAndTatweelRegex, '');

    final lines = text.split(RegExp(r'[\r\n]+'));
    final cleanedLines = <String>[];
    for (final line in lines) {
      final compact = line.replaceAll(RegExp(r'[ \t]+'), ' ').trim();
      if (compact.isNotEmpty) {
        cleanedLines.add(compact);
      }
    }
    return cleanedLines.join('\n');
  }

  static String normalizeDigits(String input) {
    const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var output = input;
    for (var i = 0; i < 10; i++) {
      output = output.replaceAll(persianDigits[i], '$i');
      output = output.replaceAll(arabicDigits[i], '$i');
    }
    return output;
  }

  bool _isBlockedSender(String normalizedSender) {
    if (_blockedSenders.contains(normalizedSender)) return true;
    final digitsOnly = normalizedSender.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isNotEmpty && _blockedSenders.contains(digitsOnly)) {
      return true;
    }
    return false;
  }

  bool _isPersonalMobileNumber(String normalizedSender) {
    if (normalizedSender.contains('@')) return true;
    final hasLetters = RegExp(r'[a-z\u0600-\u06ff]').hasMatch(normalizedSender);
    if (hasLetters) return false;

    final digitsOnly = normalizedSender.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return true;

    // Double-98 bank shortcodes (e.g. +989830009417 for Bank Melli)
    if (digitsOnly.startsWith('9898') && digitsOnly.length >= 10) {
      return false;
    }
    // BluBank official gateway (+989999987641)
    if (digitsOnly.startsWith('9899999') || digitsOnly.startsWith('99999')) {
      return false;
    }

    if (digitsOnly.length == 11 &&
        RegExp(r'^09(?:0\d|1\d|2\d|3\d|9[0-689])\d{7}$')
            .hasMatch(digitsOnly)) {
      return true;
    }
    if (digitsOnly.length == 12 &&
        RegExp(r'^989(?:0\d|1\d|2\d|3\d|9[0-689])\d{7}$')
            .hasMatch(digitsOnly)) {
      return true;
    }
    if (digitsOnly.length == 14 &&
        RegExp(r'^00989(?:0\d|1\d|2\d|3\d|9[0-689])\d{7}$')
            .hasMatch(digitsOnly)) {
      return true;
    }
    if (digitsOnly.length == 10 &&
        RegExp(r'^9(?:0\d|1\d|2\d|3\d|9[0-689])\d{7}$')
            .hasMatch(digitsOnly)) {
      return true;
    }
    return false;
  }

  bool _hasTransactionCue(String lowerBody) {
    for (final keyword in _transactionKeywords) {
      if (lowerBody.contains(keyword)) return true;
    }
    return RegExp(r'مبلغ\s*[:=\-]|\d[,٬\d]*\s*[+\-]').hasMatch(lowerBody);
  }

  int? _extractBalanceToman(String normalizedBody) {
    final matches = _balancePattern.allMatches(normalizedBody).toList();
    if (matches.isEmpty) return null;

    RegExpMatch? selectedMatch;
    for (final match in matches) {
      final start = match.start;
      final prefixStart = start - 24 < 0 ? 0 : start - 24;
      final prefix = normalizedBody.substring(prefixStart, start).toLowerCase();
      if (prefix.contains('قبلی') ||
          prefix.contains('قبل') ||
          prefix.contains('اقساط') ||
          prefix.contains('امتیاز') ||
          prefix.contains('بسته') ||
          prefix.contains('حجم') ||
          prefix.contains('حداقل') ||
          prefix.contains('کفایت') ||
          prefix.contains('تکمیل') ||
          prefix.contains('کمبود')) {
        continue;
      }

      final unit = (match.group(3) ?? '').trim().toLowerCase();
      if (unit.isNotEmpty && _nonCurrencyBalanceUnits.contains(unit)) {
        continue;
      }

      final separator = match.group(1);
      final rawToken = match.group(2) ?? '';
      final hasThousandsGrouping =
          rawToken.contains(',') ||
          rawToken.contains('٬') ||
          rawToken.contains('،');
      final digitsOnly = rawToken
          .replaceAll(',', '')
          .replaceAll('٬', '')
          .replaceAll('،', '')
          .trim();

      // Prevent unformatted account numbers in notices such as
      // "موجودی حساب 3101004353840 شما..." from being parsed as balances.
      if (separator == null &&
          !hasThousandsGrouping &&
          unit.isEmpty &&
          digitsOnly.length >= 9) {
        continue;
      }

      selectedMatch = match;
    }
    if (selectedMatch == null) return null;

    final rawDigits = selectedMatch
        .group(2)
        ?.replaceAll(',', '')
        .replaceAll('٬', '')
        .replaceAll('،', '')
        .trim();
    if (rawDigits == null || rawDigits.isEmpty) return null;

    final rawValue = int.tryParse(rawDigits);
    if (rawValue == null || rawValue < 0) return null;

    final unit = (selectedMatch.group(3) ?? '').toLowerCase();
    if (unit == 'تومان' || unit == 'تومن' || unit == 'toman') {
      return rawValue;
    }
    return rawValue ~/ 10;
  }

  _BankCatalogEntry? _matchBankInBody(String linePreservingBody) {
    final lines = linePreservingBody
        .split('\n')
        .map((l) => l.replaceAll('*', ' ').trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final headerText = lines.take(2).join(' ').toLowerCase();
    final headerMatch = _matchBankInSanitizedText(headerText);
    if (headerMatch != null) return headerMatch;

    var sanitizedFull =
        linePreservingBody.replaceAll('*', ' ').toLowerCase();
    for (final psp in _pspNoisePhrases) {
      sanitizedFull = sanitizedFull.replaceAll(psp, ' ');
    }
    return _matchBankInSanitizedText(sanitizedFull);
  }

  _BankCatalogEntry? _matchBankInSanitizedText(String lowerText) {
    if (lowerText.isEmpty) return null;
    for (final entry in _bankCatalog) {
      for (final keyword in entry.bodyKeywords) {
        if (lowerText.contains(keyword)) {
          return entry;
        }
      }
    }
    if (_bluStandaloneWordRegex.hasMatch(lowerText)) {
      return _bankCatalog.firstWhere((entry) => entry.bankKey == 'BLU');
    }
    return null;
  }

  _BankCatalogEntry? _matchBankBySender(String normalizedSender) {
    final senderAlpha = normalizedSender.replaceAll(RegExp(r'[^a-z]'), '');
    final senderDigits = normalizedSender.replaceAll(RegExp(r'[^0-9]'), '');

    for (final entry in _bankCatalog) {
      for (final alias in entry.senderAliases) {
        final isNumericAlias = RegExp(r'^\d+$').hasMatch(alias);
        if (isNumericAlias) {
          if (senderDigits.isNotEmpty &&
              (senderDigits == alias || senderDigits.endsWith(alias))) {
            return entry;
          }
          continue;
        }
        if (senderAlpha.isEmpty) continue;
        if (senderAlpha == alias ||
            (alias.length >= 5 && senderAlpha.contains(alias))) {
          return entry;
        }
      }
    }
    return null;
  }

  String _buildDiscoveredBankName(String rawSender, String normalizedSender) {
    final hasLetters = RegExp(r'[a-zA-Z\u0600-\u06FF]').hasMatch(rawSender);
    if (hasLetters) {
      return 'بانک ${rawSender.trim()}';
    }
    var digits = normalizedSender.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0098')) {
      digits = digits.substring(4);
    } else if (digits.startsWith('98') && digits.length > 6) {
      digits = digits.substring(2);
    }
    final shortCode =
        digits.length > 8 ? digits.substring(digits.length - 8) : digits;
    return shortCode.isEmpty ? 'حساب بانکی' : 'حساب بانکی ($shortCode)';
  }

  String _colorForBankKey(String bankKey) {
    for (final entry in _bankCatalog) {
      if (entry.bankKey == bankKey) return entry.colorHex;
    }
    return '#1E88E5';
  }

  int? _extractSignedTxDeltaToman(String rawBody) {
    final linePreservingBody = _normalizeLinePreservingText(rawBody);
    final extracted = _extractTxAmountAndSign(linePreservingBody);
    if (extracted == null || extracted.$1 <= 0) return null;
    final isDeposit = _resolveTransactionDirection(
      lowerBody: linePreservingBody.toLowerCase(),
      explicitSign: extracted.$2,
    );
    if (isDeposit == null) return null;
    return isDeposit ? extracted.$1 : -extracted.$1;
  }

  String? _extractCardLast4(
    String linePreservingBody, {
    required bool? isDeposit,
  }) {
    String? bestCard;
    var bestScore = -1;

    String linePrefixFor(int index) {
      final prevNewline = linePreservingBody.lastIndexOf('\n', index);
      final lineStart = prevNewline < 0 ? 0 : prevNewline + 1;
      return linePreservingBody
          .substring(lineStart, index)
          .replaceAll('*', ' ')
          .replaceAll('#', ' ')
          .trim()
          .toLowerCase();
    }

    bool isCounterpartyPrefix(String linePrefix) {
      if (linePrefix.contains('واریز از') ||
          linePrefix.contains('دریافت از') ||
          linePrefix.contains('مقصد')) {
        return true;
      }
      if (isDeposit == true &&
          (linePrefix.contains('از کارت') || linePrefix.endsWith('از'))) {
        return true;
      }
      if (isDeposit == false &&
          (linePrefix.contains('به کارت') || linePrefix.endsWith('به'))) {
        return true;
      }
      return false;
    }

    for (final match in _cardKeywordPattern.allMatches(linePreservingBody)) {
      final digits = match.group(1);
      if (digits == null) continue;
      final prefix = linePrefixFor(match.start);
      if (isCounterpartyPrefix(prefix)) continue;

      final int score;
      if (prefix.isEmpty) {
        // Standalone "کارت9522" or "شماره کارت: ****5678" line
        score = 3;
      } else if (prefix.contains('حساب') ||
          (isDeposit == false && prefix.contains('از')) ||
          (isDeposit == true && prefix.contains('به'))) {
        score = 2;
      } else {
        score = 1;
      }
      if (score > bestScore) {
        bestScore = score;
        bestCard = digits;
      }
    }
    if (bestCard != null) return bestCard;

    for (final match in _maskedCardPattern.allMatches(linePreservingBody)) {
      final digits = match.group(1) ?? match.group(2);
      if (digits == null) continue;
      final prefix = linePrefixFor(match.start);
      if (isCounterpartyPrefix(prefix)) continue;
      return digits;
    }
    return null;
  }

  (String, String)? _extractAccountDetails(
    String linePreservingBody, {
    required bool? isDeposit,
  }) {
    String linePrefixFor(int index) {
      final prevNewline = linePreservingBody.lastIndexOf('\n', index);
      final lineStart = prevNewline < 0 ? 0 : prevNewline + 1;
      return linePreservingBody
          .substring(lineStart, index)
          .replaceAll('*', ' ')
          .replaceAll('#', ' ')
          .trim()
          .toLowerCase();
    }

    for (final segMatch
        in _segmentedAccountPattern.allMatches(linePreservingBody)) {
      final prefix = linePrefixFor(segMatch.start);
      if (prefix.contains('مقصد')) continue;
      final mainSegment = segMatch.group(1) ?? '';
      if (mainSegment.length >= 4) {
        final last4 = mainSegment.substring(mainSegment.length - 4);
        return (last4, mainSegment);
      }
    }

    for (final primaryMatch
        in _primaryAccountKeywordPattern.allMatches(linePreservingBody)) {
      final prefix = linePrefixFor(primaryMatch.start);
      if (prefix.contains('مقصد')) continue;
      final fullDigits = primaryMatch.group(1);
      if (fullDigits != null && fullDigits.length >= 4) {
        final last4 = fullDigits.substring(fullDigits.length - 4);
        return (last4, fullDigits);
      }
    }

    for (final fallbackMatch
        in _fallbackTransferKeywordPattern.allMatches(linePreservingBody)) {
      final directionWord = fallbackMatch.group(1) ?? '';
      final prefix = linePrefixFor(fallbackMatch.start);
      if (prefix.contains('مقصد')) continue;
      if (directionWord == 'از' && isDeposit == true) continue;
      if (directionWord == 'به' && isDeposit == false) continue;
      final fullDigits = fallbackMatch.group(2);
      if (fullDigits != null && fullDigits.length >= 4) {
        final last4 = fullDigits.substring(fullDigits.length - 4);
        return (last4, fullDigits);
      }
    }

    return null;
  }

  /// Parses an SMS into a deposit or withdrawal transaction entry (including
  /// transaction amount, direction, and descriptive title) if it represents a
  /// valid bank transaction with a balance.
  ParsedBankSmsTransactionEntity? parseTransactionActivity(
    SmsMessageEntity sms, {
    Map<String, DiscoveredBankSenderEntity> knownSenders = const {},
  }) {
    final parsed = parseMessage(sms, knownSenders: knownSenders);
    if (parsed == null) return null;

    final linePreservingBody = _normalizeLinePreservingText(sms.body);
    final extracted = _extractTxAmountAndSign(linePreservingBody);
    if (extracted == null || extracted.$1 <= 0) return null;

    final amountToman = extracted.$1;
    final explicitSign = extracted.$2;
    final lowerBody = linePreservingBody.toLowerCase();

    final isDeposit = _resolveTransactionDirection(
      lowerBody: lowerBody,
      explicitSign: explicitSign,
    );
    if (isDeposit == null) return null;

    final title = _extractTransactionTitle(
      linePreservingBody: linePreservingBody,
      isDeposit: isDeposit,
    );

    return ParsedBankSmsTransactionEntity(
      parsedSms: parsed,
      isDeposit: isDeposit,
      amountToman: amountToman,
      title: title,
    );
  }

  /// Returns `true` if [parsed] belongs to the given account criteria.
  bool matchesAccountCriteria({
    required ParsedBankSmsEntity parsed,
    required String? accountBankKey,
    required String? accountIdentifier,
    required String? accountCardNumber,
    required String accountName,
  }) {
    final accountCardDigits = normalizeDigits(accountCardNumber ?? '')
        .replaceAll(RegExp(r'[^0-9]'), '');
    final normalizedAccountId =
        normalizeAccountIdentifierInput(accountIdentifier);

    if (accountBankKey != null && accountBankKey.isNotEmpty) {
      final isMergedMelliAyandeh =
          (accountBankKey == 'MELLI' && parsed.bankKey == 'AYANDEH') ||
          (accountBankKey == 'AYANDEH' && parsed.bankKey == 'MELLI');
      if (parsed.bankKey != accountBankKey && !isMergedMelliAyandeh) {
        return false;
      }
      if (normalizedAccountId != null && parsed.accountIdentifier != null) {
        if (parsed.accountIdentifier == normalizedAccountId) {
          return true;
        }
      }
      if (accountCardDigits.length >= 4 && parsed.cardLast4 != null) {
        return accountCardDigits.endsWith(parsed.cardLast4!);
      }
      if (normalizedAccountId != null && parsed.accountIdentifier != null) {
        return parsed.accountIdentifier == normalizedAccountId;
      }
      if (accountCardDigits.length >= 4 &&
          parsed.hasExplicitAccountNumber &&
          normalizedAccountId == null) {
        return false;
      }
      return normalizedAccountId == null || parsed.accountIdentifier == null;
    }

    if (normalizedAccountId != null && parsed.accountIdentifier != null) {
      return parsed.accountIdentifier == normalizedAccountId;
    }

    if (accountCardDigits.length >= 4 && parsed.cardLast4 != null) {
      return accountCardDigits.endsWith(parsed.cardLast4!);
    }

    final normalizedAccName = _normalizeBankTitleForMatch(accountName);
    final normalizedParsedBank =
        _normalizeBankTitleForMatch(parsed.bankDisplayName);
    if (normalizedAccName.isNotEmpty &&
        normalizedParsedBank.isNotEmpty &&
        normalizedAccName.contains(normalizedParsedBank)) {
      if (accountCardDigits.length >= 4 &&
          parsed.cardLast4 != null &&
          !accountCardDigits.endsWith(parsed.cardLast4!)) {
        return false;
      }
      return true;
    }

    return false;
  }

  (int, String?)? _extractTxAmountAndSign(String linePreservingBody) {
    final labeledMatch = _labeledTxAmountPattern.firstMatch(linePreservingBody);
    if (labeledMatch != null) {
      final parsed = _parseAmountFromGroups(
        rawDigits: labeledMatch.group(2),
        unit: labeledMatch.group(4),
      );
      if (parsed != null) {
        return (parsed, labeledMatch.group(1) ?? labeledMatch.group(3));
      }
    }

    final actionMatch =
        _actionLabeledTxAmountPattern.firstMatch(linePreservingBody);
    if (actionMatch != null) {
      final parsed = _parseAmountFromGroups(
        rawDigits: actionMatch.group(2),
        unit: actionMatch.group(4),
      );
      if (parsed != null) {
        return (parsed, actionMatch.group(1) ?? actionMatch.group(3));
      }
    }

    final signedLineMatch =
        _signedLineTxAmountPattern.firstMatch(linePreservingBody);
    if (signedLineMatch != null) {
      final parsed = _parseAmountFromGroups(
        rawDigits: signedLineMatch.group(2),
        unit: signedLineMatch.group(3),
      );
      if (parsed != null) {
        return (parsed, signedLineMatch.group(1));
      }
    }

    for (final match
        in _inlineCurrencyTxAmountPattern.allMatches(linePreservingBody)) {
      final prefixStart = match.start - 28 < 0 ? 0 : match.start - 28;
      final prefix =
          linePreservingBody.substring(prefixStart, match.start).toLowerCase();
      if (prefix.contains('مانده') ||
          prefix.contains('موجودی') ||
          prefix.contains('باقیمانده') ||
          prefix.contains('باقی مانده') ||
          prefix.contains('balance')) {
        continue;
      }
      final parsed = _parseAmountFromGroups(
        rawDigits: match.group(2),
        unit: match.group(3),
      );
      if (parsed != null) {
        return (parsed, match.group(1));
      }
    }

    return null;
  }

  int? _parseAmountFromGroups({
    required String? rawDigits,
    required String? unit,
  }) {
    final cleaned = rawDigits
        ?.replaceAll(',', '')
        .replaceAll('٬', '')
        .replaceAll('،', '')
        .trim();
    if (cleaned == null || cleaned.isEmpty) return null;
    final rawValue = int.tryParse(cleaned);
    if (rawValue == null || rawValue <= 0) return null;
    final lowerUnit = (unit ?? '').toLowerCase();
    if (lowerUnit == 'تومان' ||
        lowerUnit == 'تومن' ||
        lowerUnit == 'toman') {
      return rawValue;
    }
    return rawValue ~/ 10;
  }

  bool? _resolveTransactionDirection({
    required String lowerBody,
    required String? explicitSign,
  }) {
    if (explicitSign == '+') return true;
    if (explicitSign == '-') return false;

    const depositCues = [
      'واریز',
      'به حسابت نشست',
      'انتقال به کارت',
      'انتقالی',
      'سود',
      'یارانه',
      'سهام عدالت',
      'اصلاحیه',
      'برگشت',
      'حقوق',
    ];
    const withdrawalCues = [
      'برداشت',
      'از حساب شما پرید',
      'انتقال از کارت',
      'انتقال از',
      'خرید',
      'پرداخت',
      'قبض',
      'قسط',
      'کسر',
      'کارمزد',
    ];

    final hasDeposit = depositCues.any(lowerBody.contains);
    final hasWithdrawal = withdrawalCues.any(lowerBody.contains);

    if (hasDeposit && !hasWithdrawal) return true;
    if (hasWithdrawal && !hasDeposit) return false;
    if (lowerBody.contains('انتقال به کارت') || lowerBody.contains('واریز')) {
      return true;
    }
    if (hasWithdrawal) return false;
    return null;
  }

  String _extractTransactionTitle({
    required String linePreservingBody,
    required bool isDeposit,
  }) {
    final lines = linePreservingBody
        .split('\n')
        .map((l) => l.replaceAll('*', ' ').replaceAll('#', '').trim())
        .where((l) => l.isNotEmpty)
        .toList();

    for (final line in lines) {
      final lower = line.toLowerCase();
      if (_isBankHeaderOnly(lower)) continue;
      if (lower.startsWith('مانده') ||
          lower.startsWith('موجودی') ||
          lower.startsWith('حساب') ||
          lower.startsWith('شماره حساب') ||
          lower.startsWith('کارت') ||
          lower.startsWith('مبلغ') ||
          lower.startsWith('زمان') ||
          lower.startsWith('ساعت') ||
          lower.startsWith('تاريخ') ||
          lower.startsWith('تاریخ') ||
          lower.startsWith('مستند') ||
          lower.startsWith('شرح') ||
          lower.startsWith('مرکزآوا')) {
        continue;
      }
      if (RegExp(r'^[+\-\d,٬،.\s/:_]+(?:\s*(?:ریال|تومان|تومن))?$')
          .hasMatch(line)) {
        continue;
      }
      if (_segmentedAccountPattern.hasMatch(line) && line.length < 36) {
        final stripped = line
            .replaceAll(_segmentedAccountPattern, '')
            .replaceAll(':', '')
            .trim();
        if (stripped.isEmpty ||
            stripped == 'واریز' ||
            stripped == 'واریز به' ||
            stripped == 'برداشت' ||
            stripped == 'برداشت از' ||
            stripped == 'حساب') {
          continue;
        }
      }
      final colonIdx = line.indexOf(':');
      if (colonIdx > 1 && colonIdx < 24) {
        final prefix = line.substring(0, colonIdx).trim();
        if (RegExp(r'[آ-یa-zA-Z]').hasMatch(prefix) &&
            !prefix.contains('140')) {
          return prefix;
        }
      }
      return line.length > 48 ? '${line.substring(0, 48)}...' : line;
    }

    return isDeposit ? 'واریز به حساب' : 'برداشت از حساب';
  }

  bool _isBankHeaderOnly(String lowerLine) {
    if (lowerLine == 'بلو') return true;
    for (final entry in _bankCatalog) {
      if (lowerLine == entry.displayName.toLowerCase() ||
          lowerLine == '${entry.displayName.toLowerCase()} ایران' ||
          lowerLine == 'بانک قرض الحسنه مهر ایران' ||
          lowerLine == 'بانک قرض الحسنه مهرایران' ||
          lowerLine == 'بانک قرض الحسنه رسالت' ||
          lowerLine == 'بانکداری دیجیتالی پاسارگاد') {
        return true;
      }
    }
    return false;
  }

  String _normalizeBankTitleForMatch(String title) {
    return normalizePersianText(title)
        .replaceAll('بانک', '')
        .replaceAll('موسسه اعتباری', '')
        .replaceAll('موسسه', '')
        .replaceAll('قرض الحسنه', '')
        .replaceAll(RegExp(r'\s+'), '')
        .toLowerCase();
  }
}
