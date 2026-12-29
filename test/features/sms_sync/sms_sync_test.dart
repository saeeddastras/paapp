import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/theme_service.dart';
import 'package:paapp/core/theme/app_theme.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/dashboard/domain/entities/dashboard_summary_entity.dart';
import 'package:paapp/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:paapp/features/dashboard/domain/usecases/get_dashboard_summary_usecase.dart';
import 'package:paapp/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_inbox_datasource.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_sync_dao.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_sync_local_datasource.dart';
import 'package:paapp/features/sms_sync/data/models/discovered_bank_sender.dart';
import 'package:paapp/features/sms_sync/data/models/sms_sync_state.dart';
import 'package:paapp/features/sms_sync/data/repositories/sms_sync_repository_impl.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_balance_sync_summary_entity.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_message_entity.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_sync_progress_entity.dart';
import 'package:paapp/features/sms_sync/domain/services/iranian_bank_sms_parser.dart';
import 'package:paapp/features/sms_sync/domain/usecases/sync_bank_balances_from_sms_usecase.dart';
import 'package:paapp/features/sms_sync/presentation/controllers/sms_startup_sync_controller.dart';
import 'package:paapp/features/sms_sync/presentation/screens/sms_startup_sync_screen.dart';
import 'package:paapp/features/sms_sync/presentation/services/sms_balance_sync_service.dart';

class _InMemorySmsSyncDao extends SmsSyncDao {
  int _senderSeq = 0;
  int _accountSeq = 0;

  SmsSyncState? syncState;
  final Map<int, DiscoveredBankSender> senders = {};
  final Map<int, Account> accounts = {};
  final Set<int> accountIdsWithTransactions = {};

  void seedAccount(Account account) {
    final id = account.id ?? ++_accountSeq;
    if (id > _accountSeq) _accountSeq = id;
    accounts[id] = Account(
      id: id,
      name: account.name,
      cardNumber: account.cardNumber,
      initialBalance: account.initialBalance,
      currentBalance: account.currentBalance,
      colorHex: account.colorHex,
      includeInTotal: account.includeInTotal,
      isArchived: account.isArchived,
      isManual: account.isManual,
      syncFromSms: account.syncFromSms,
      sortOrder: account.sortOrder,
      bankKey: account.bankKey,
      accountIdentifier: account.accountIdentifier,
      lastSmsSyncEpoch: account.lastSmsSyncEpoch,
    );
  }

  @override
  Future<SmsSyncState?> getSmsSyncState() async => syncState;

  @override
  Future<void> upsertSmsSyncState(SmsSyncState state) async {
    syncState = state;
  }

  @override
  Future<List<DiscoveredBankSender>> getAllDiscoveredSenders() async {
    final list = senders.values.toList()
      ..sort((a, b) => b.lastSeenEpoch.compareTo(a.lastSeenEpoch));
    return list;
  }

  @override
  Future<DiscoveredBankSender?> findDiscoveredSenderByAddress(
    String senderAddress,
  ) async {
    for (final sender in senders.values) {
      if (sender.senderAddress == senderAddress) return sender;
    }
    return null;
  }

  @override
  Future<int> insertDiscoveredSender(DiscoveredBankSender sender) async {
    final id = ++_senderSeq;
    senders[id] = DiscoveredBankSender(
      id: id,
      senderAddress: sender.senderAddress,
      bankKey: sender.bankKey,
      bankDisplayName: sender.bankDisplayName,
      lastSeenEpoch: sender.lastSeenEpoch,
    );
    return id;
  }

  @override
  Future<void> updateDiscoveredSender(DiscoveredBankSender sender) async {
    senders[sender.id!] = sender;
  }

  @override
  Future<List<Account>> getActiveAccounts() async {
    final list = accounts.values.where((a) => !a.isArchived).toList()
      ..sort((a, b) => (a.id ?? 0).compareTo(b.id ?? 0));
    return list;
  }

  @override
  Future<void> clearSmsSyncState() async {
    syncState = null;
  }

  @override
  Future<void> clearDiscoveredSenders() async {
    senders.clear();
  }

  @override
  Future<void> deleteNonManualAccountsWithoutTransactions() async {
    accounts.removeWhere(
      (id, acc) => !acc.isManual && !accountIdsWithTransactions.contains(id),
    );
  }

  @override
  Future<void> clearNonManualAccountsSyncEpoch() async {
    for (final entry in accounts.entries.toList()) {
      final a = entry.value;
      if (a.isManual) continue;
      accounts[entry.key] = Account(
        id: a.id,
        name: a.name,
        cardNumber: a.cardNumber,
        initialBalance: a.initialBalance,
        currentBalance: a.currentBalance,
        colorHex: a.colorHex,
        includeInTotal: a.includeInTotal,
        isArchived: a.isArchived,
        isManual: a.isManual,
        syncFromSms: a.syncFromSms,
        sortOrder: a.sortOrder,
        bankKey: a.bankKey,
        accountIdentifier: a.accountIdentifier,
        lastSmsSyncEpoch: null,
      );
    }
  }

  @override
  Future<int> insertAccount(Account account) async {
    final id = ++_accountSeq;
    accounts[id] = Account(
      id: id,
      name: account.name,
      cardNumber: account.cardNumber,
      initialBalance: account.initialBalance,
      currentBalance: account.currentBalance,
      colorHex: account.colorHex,
      includeInTotal: account.includeInTotal,
      isArchived: account.isArchived,
      isManual: account.isManual,
      syncFromSms: account.syncFromSms,
      sortOrder: account.sortOrder,
      bankKey: account.bankKey,
      accountIdentifier: account.accountIdentifier,
      lastSmsSyncEpoch: account.lastSmsSyncEpoch,
    );
    return id;
  }

  @override
  Future<void> updateAccount(Account account) async {
    accounts[account.id!] = account;
  }
}

class _FakeSmsInboxDataSource implements SmsInboxDataSource {
  @override
  bool isSupported;
  bool granted;
  bool grantOnRequest;
  List<SmsMessageEntity> messages;
  int? lastCountSinceEpoch;

  _FakeSmsInboxDataSource({
    this.isSupported = true,
    this.granted = true,
    this.grantOnRequest = true,
    this.messages = const [],
  });

  List<SmsMessageEntity> _filtered(int sinceEpoch) {
    final list = messages
        .where((m) => m.receivedAtEpoch > sinceEpoch)
        .toList()
      ..sort((a, b) => b.receivedAtEpoch.compareTo(a.receivedAtEpoch));
    return list;
  }

  @override
  Future<bool> hasPermission() async => granted;

  @override
  Future<bool> requestPermission() async {
    if (grantOnRequest) {
      granted = true;
    }
    return granted;
  }

  @override
  Future<int> countCandidateInboxMessages({int sinceEpoch = 0}) async {
    lastCountSinceEpoch = sinceEpoch;
    if (!granted) return 0;
    return _filtered(sinceEpoch).length;
  }

  @override
  Future<SmsInboxBatchResult> readCandidateInboxBatch({
    int sinceEpoch = 0,
    int offset = 0,
    int limit = 100,
  }) async {
    if (!granted) return const SmsInboxBatchResult.empty();
    final all = _filtered(sinceEpoch);
    if (offset >= all.length) {
      return SmsInboxBatchResult(
        messages: const [],
        nextOffset: all.length,
        totalCount: all.length,
        hasMore: false,
      );
    }
    final end = math.min(offset + limit, all.length);
    return SmsInboxBatchResult(
      messages: all.sublist(offset, end),
      nextOffset: end,
      totalCount: all.length,
      hasMore: end < all.length,
    );
  }
}

class _DynamicFakeDashboardRepository implements DashboardRepository {
  final _InMemorySmsSyncDao dao;

  _DynamicFakeDashboardRepository(this.dao);

  @override
  Future<Result<DashboardSummaryEntity>> getSummary() async {
    final total = dao.accounts.values
        .where((a) => !a.isArchived && a.includeInTotal)
        .fold<int>(0, (sum, a) => sum + a.currentBalance);
    return Success(
      DashboardSummaryEntity(
        totalBalance: total,
        overdueAmount: 0,
        overdueCount: 0,
        safeToSpend: total,
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('IranianBankSmsParser', () {
    const parser = IranianBankSmsParser();

    test('parses Iranian bank SMSs (Rial & Toman) and converts Rial to Toman', () {
      const mellat = SmsMessageEntity(
        id: 1,
        sender: 'BankMellat',
        body: 'بانک ملت\nبرداشت از حساب ...4567\nمبلغ: 2,500,000 ریال\nمانده: 145,800,000 ریال\n1405/10/06',
        receivedAtEpoch: 1766800000000,
      );
      const blu = SmsMessageEntity(
        id: 2,
        sender: 'BLU',
        body: 'بلوبانک\n۲۵۰,۰۰۰ تومان به حساب شما واریز شد\nموجودی: ۱۲,۴۰۰,۰۰۰ تومان',
        receivedAtEpoch: 1766800010000,
      );
      const melli = SmsMessageEntity(
        id: 3,
        sender: '9830001234',
        body: 'بانک ملی ایران\nانتقال از:0105123456789\nمبلغ:15,000,000-\nمانده:32,450,000',
        receivedAtEpoch: 1766800020000,
      );

      final parsedMellat = parser.parseMessage(mellat);
      expect(parsedMellat, isNotNull);
      expect(parsedMellat!.bankKey, 'MELLAT');
      expect(parsedMellat.accountIdentifier, '4567');
      expect(parsedMellat.balanceToman, 14580000);

      final parsedBlu = parser.parseMessage(blu);
      expect(parsedBlu, isNotNull);
      expect(parsedBlu!.bankKey, 'BLU');
      expect(parsedBlu.balanceToman, 12400000);

      final parsedMelli = parser.parseMessage(melli);
      expect(parsedMelli, isNotNull);
      expect(parsedMelli!.bankKey, 'MELLI');
      expect(parsedMelli.accountIdentifier, '6789');
      expect(parsedMelli.balanceToman, 3245000);
    });

    test('auto-discovers unknown bank shortcodes from transaction structure', () {
      const unknownBankSms = SmsMessageEntity(
        id: 10,
        sender: '+983000998877',
        body: 'واریز به حساب 99001122 مبلغ 10,000,000 ریال مانده: 35,000,000 ریال',
        receivedAtEpoch: 1766800030000,
      );

      final parsed = parser.parseMessage(unknownBankSms);
      expect(parsed, isNotNull);
      expect(parsed!.bankKey, 'DISCOVERED_+983000998877');
      expect(parsed.accountIdentifier, '1122');
      expect(parsed.balanceToman, 3500000);
    });

    test('rejects OTPs, failed transactions, spam, and personal mobile chats', () {
      const otpSms = SmsMessageEntity(
        id: 11,
        sender: 'BankMellat',
        body: 'بانک ملت رمز پویا: 482910 مبلغ: 500,000 ریال مانده: 10,000,000',
        receivedAtEpoch: 1766800040000,
      );
      const failedSms = SmsMessageEntity(
        id: 12,
        sender: 'SAMAN',
        body: 'بانک سامان تراکنش ناموفق مبلغ 1,000,000 ریال موجودی: 20,000,000 ریال',
        receivedAtEpoch: 1766800041000,
      );
      const promoSms = SmsMessageEntity(
        id: 13,
        sender: '983000111',
        body: 'جشنواره بانک شهر جایزه موجودی 100,000,000 تومان لغو11',
        receivedAtEpoch: 1766800042000,
      );
      const personalChat = SmsMessageEntity(
        id: 14,
        sender: '09121234567',
        body: 'سلام واریز حساب انجام شد موجودی: 5,000,000 تومان',
        receivedAtEpoch: 1766800043000,
      );

      expect(parser.parseMessage(otpSms), isNull);
      expect(parser.parseMessage(failedSms), isNull);
      expect(parser.parseMessage(promoSms), isNull);
      expect(parser.parseMessage(personalChat), isNull);
    });

    test('parses real Iranian bank formats with BiDi, diacritics, segmented accounts, and double-98 senders', () {
      const enNew = SmsMessageEntity(
        id: 101,
        sender: 'ENBank',
        body: 'واريز:\u202A1808-444-6286236-1\u202C\n+4,500,000ريال\nمانده:79,174,047ريال\n10/6-11:07',
        receivedAtEpoch: 1798357078826,
      );
      const enPosWithPsp = SmsMessageEntity(
        id: 102,
        sender: 'ENBank',
        body: 'برداشت:\u202A1808-444-6286236-1\u202C\n-350,000\nمانده:261,115,000\n9/23-12:54\nشرح:\nخريد کالا و خدمات از پايانه فروش 07037943 به پرداخت ملت از ک 6274121774291348',
        receivedAtEpoch: 1765704293328,
      );
      const sina = SmsMessageEntity(
        id: 103,
        sender: 'Sina Bank',
        body: 'بانک سينا\nبرداشت از \u202A226-12-4549453-1\u202C\nمبلغ  40,000,000 ريال\nمانده 142,990,140 ريال',
        receivedAtEpoch: 1798281065648,
      );
      const resalatNew = SmsMessageEntity(
        id: 104,
        sender: 'ResalatBank',
        body: '10.5440770.1\n+166,600,000\n10/05_13:57\nمانده: 166,635,653',
        receivedAtEpoch: 1798280877240,
      );
      const resalatOld = SmsMessageEntity(
        id: 105,
        sender: 'ResalatBank',
        body: '*بانک قرض الحسنه رسالت*\nسند برگشت عملیات\nواريز به: 10.5440770.1\nمبلغ: 998,000,000 ريال\nمانده: 999,151,080 ريال',
        receivedAtEpoch: 1786692610097,
      );
      const melliDouble98 = SmsMessageEntity(
        id: 106,
        sender: '+989830009417',
        body: 'بانك ملي ايران\nسود سهام عدالت:4,826,845+\nحساب:37005\nمانده:10,951,646\n1224-00:44',
        receivedAtEpoch: 1773542809836,
      );
      const melliTashdidMarkdown = SmsMessageEntity(
        id: 107,
        sender: '981000800',
        body: '*بانک ملّی ایران*\n*#کارمزد*\nمبلغ: *۱,۲۰۶-* ریال\nمانده: *۵۸,۷۶۱,۴۲۱* ریال\nشماره حساب: *#۳۷۰۰۵*\nزمان: ۲۰:۴۹',
        receivedAtEpoch: 1661357982809,
      );
      const bluTransfer = SmsMessageEntity(
        id: 108,
        sender: '+989999987641',
        body: 'بلو\nانتقال پل\nکاربر عزیز، 100,000,000 ریال از حساب شما پرید.\nموجودی: 3,801,796 ریال',
        receivedAtEpoch: 1728972819830,
      );
      const bluTopupCharge = SmsMessageEntity(
        id: 109,
        sender: '+989999987641',
        body: 'بلو\nشارژ شدی\nکاربر عزیز، 220,000 ریال بابت شارژ 09350000000 از حساب شما پرید.\nموجودی: 3,581,796 ریال',
        receivedAtEpoch: 1729489495814,
      );
      const mehrIranNoSpace = SmsMessageEntity(
        id: 110,
        sender: '9830008528',
        body: 'بانک قرض الحسنه مهرايران\nحساب:\u202A3622-700-13540148-1\u202C\nمبلغ:845,000 -\nخريد کالا و خدمات\nمانده:19,760',
        receivedAtEpoch: 1677478869677,
      );
      const ayandehWithDate = SmsMessageEntity(
        id: 111,
        sender: 'AyandehBank',
        body: 'بانک آينده\nخريد از پايانه فروش\n-1,200,000\nمانده:26,145,162\nکارت5880\n040802-13:17',
        receivedAtEpoch: 1761299265271,
      );
      const pasargadDigital = SmsMessageEntity(
        id: 112,
        sender: '+985000114',
        body: '*بانکداري ديجيتالي پاسارگاد*\n777.888.16049496.1\n+6,000,000\n09/26_17:58\nمانده حساب دیجیتال: 11,890,218 ریال',
        receivedAtEpoch: 1734359295095,
      );
      const saderat5Digit = SmsMessageEntity(
        id: 113,
        sender: '9830009419',
        body: 'بانک صادرات\nانتقال+کارمزد:19,510,000-\nحساب:82007\nمانده:70,722',
        receivedAtEpoch: 1700923895774,
      );

      final parsedEnNew = parser.parseMessage(enNew)!;
      final parsedEnPos = parser.parseMessage(enPosWithPsp)!;
      expect(parsedEnNew.bankKey, 'EGHTESAD_NOVIN');
      expect(parsedEnNew.accountIdentifier, '6236');
      expect(parsedEnNew.balanceToman, 7917404);
      expect(parsedEnPos.bankKey, 'EGHTESAD_NOVIN');
      expect(parsedEnPos.accountIdentifier, '6236');

      final parsedSina = parser.parseMessage(sina)!;
      expect(parsedSina.bankKey, 'SINA');
      expect(parsedSina.accountIdentifier, '9453');
      expect(parsedSina.balanceToman, 14299014);

      final parsedResalatNew = parser.parseMessage(resalatNew)!;
      final parsedResalatOld = parser.parseMessage(resalatOld)!;
      expect(parsedResalatNew.bankKey, 'RESALAT');
      expect(parsedResalatNew.accountIdentifier, '0770');
      expect(parsedResalatNew.accountGroupKey, parsedResalatOld.accountGroupKey);

      final parsedMelli98 = parser.parseMessage(melliDouble98)!;
      final parsedMelliTashdid = parser.parseMessage(melliTashdidMarkdown)!;
      expect(parsedMelli98.bankKey, 'MELLI');
      expect(parsedMelli98.accountIdentifier, '7005');
      expect(parsedMelliTashdid.bankKey, 'MELLI');
      expect(parsedMelliTashdid.accountIdentifier, '7005');
      expect(parsedMelliTashdid.balanceToman, 5876142);

      final parsedBlu1 = parser.parseMessage(bluTransfer)!;
      final parsedBlu2 = parser.parseMessage(bluTopupCharge)!;
      expect(parsedBlu1.bankKey, 'BLU');
      expect(parsedBlu1.balanceToman, 380179);
      expect(parsedBlu2.bankKey, 'BLU');
      expect(parsedBlu2.balanceToman, 358179);

      final parsedMehr = parser.parseMessage(mehrIranNoSpace)!;
      expect(parsedMehr.bankKey, 'MEHR_IRAN');
      expect(parsedMehr.accountIdentifier, '0148');

      final parsedAyandeh = parser.parseMessage(ayandehWithDate)!;
      expect(parsedAyandeh.bankKey, 'AYANDEH');
      expect(parsedAyandeh.cardLast4, '5880');
      expect(parsedAyandeh.accountIdentifier, '5880');
      expect(parsedAyandeh.hasExplicitAccountNumber, isFalse);

      final parsedPasargad = parser.parseMessage(pasargadDigital)!;
      expect(parsedPasargad.bankKey, 'PASARGAD');
      expect(parsedPasargad.accountIdentifier, '9496');
      expect(parsedPasargad.balanceToman, 1189021);

      final parsedSaderat = parser.parseMessage(saderat5Digit)!;
      expect(parsedSaderat.bankKey, 'SADERAT');
      expect(parsedSaderat.accountIdentifier, '2007');
    });

    test('rejects telecom top-ups, parking tolls, loyalty scores, brokerage, and account-number notices', () {
      const eCharge = SmsMessageEntity(
        id: 201,
        sender: 'E-Charge',
        body: 'مشترک گرامی 989350000000،\nشارژ شگفت انگیز شما با موفقیت انجام شد.\nمبلغ پرداختی با احتساب مالیات بر ارزش افزوده : 220,000 ریال\nمبلغ شارژ دریافتی : 200,000 ریال\nموجودی فعلی : 1',
        receivedAtEpoch: 1793206006439,
      );
      const parkingToll1 = SmsMessageEntity(
        id: 202,
        sender: '983000653002',
        body: '92ج762-42\n1405/07/08 12:47- 12:59\nمبلغ:46,808ریال\nمانده:33,157ریال',
        receivedAtEpoch: 1790760598854,
      );
      const parkingToll2 = SmsMessageEntity(
        id: 203,
        sender: '98300006006100',
        body: 'پلاک:76 ج 918 ایران 42\nکسر پارکینگ:59,950ریال\nمانده: 41,146 ریال',
        receivedAtEpoch: 1710343749426,
      );
      const sepahSubscriptionNotice = SmsMessageEntity(
        id: 204,
        sender: '986715002',
        body: 'مشتری گرامی، با توجه به تکمیل نبودن موجودی حساب 3101004353840 شما برای برداشت آبونمان سالیانه ارسال پیامک، خدمت مذکور قطع گردید.',
        receivedAtEpoch: 1720366201795,
      );
      const podInstallmentsZero = SmsMessageEntity(
        id: 205,
        sender: '5000114',
        body: '*سرزمین هوشمند پاد*\nاقساط قرارداد 621 - حساب پشتوانه به مبلغ 8,236,982 ریال از حساب دیجیتال با موفقیت پرداخت گردید.\nتعداد اقساط باقی مانده:0\nتعداد اقساط معوق: 0',
        receivedAtEpoch: 1682916835342,
      );
      const loyaltyScore = SmsMessageEntity(
        id: 206,
        sender: '9820008080',
        body: 'ايران كارت:636214xxxxxx0207\n* امتياز ارتقا: 653,349\n* امتياز موجودي: 552,469',
        receivedAtEpoch: 1691130598360,
      );
      const walletPromo = SmsMessageEntity(
        id: 207,
        sender: '985000392000048',
        body: 'کافیه زمان خرید به صندوقدار بگی: من اوزون دارم تا بتونی دوباره از موجودی ۱ میلیون تومانت استفاده کنی.',
        receivedAtEpoch: 1717751209335,
      );
      const brokerageSms = SmsMessageEntity(
        id: 208,
        sender: '+98100042649',
        body: 'کارگزاری دنیای نوین\nخرید 3786 میراث1 @ 13190\nمانده: 62،690\nلغو11',
        receivedAtEpoch: 1777881790385,
      );
      const bluWordTrap = SmsMessageEntity(
        id: 209,
        sender: '9830001234',
        body: 'فروشگاه بلوار\nمبلغ: 500,000 ریال\nمانده: 1,000,000 ریال',
        receivedAtEpoch: 1777881790399,
      );

      expect(parser.parseMessage(eCharge), isNull);
      expect(parser.parseMessage(parkingToll1), isNull);
      expect(parser.parseMessage(parkingToll2), isNull);
      expect(parser.parseMessage(sepahSubscriptionNotice), isNull);
      expect(parser.parseMessage(podInstallmentsZero), isNull);
      expect(parser.parseMessage(loyaltyScore), isNull);
      expect(parser.parseMessage(walletPromo), isNull);
      expect(parser.parseMessage(brokerageSms), isNull);
      expect(parser.parseMessage(bluWordTrap), isNull);
    });

    test('consolidates older null-identifier duplicates and stale >90d replaced cards', () {
      const nowEpoch = 1761299265271;
      const twoDaysMs = 2 * 24 * 60 * 60 * 1000;
      const stale125DaysMs = 125 * 24 * 60 * 60 * 1000;

      final batch = parser.extractLatestAccountSnapshots(const [
        // Pasargad: newer has explicit 9496, older has null
        SmsMessageEntity(
          id: 1,
          sender: '+985000114',
          body: '*بانکداري ديجيتالي پاسارگاد*\n777.888.16049496.1\n+6,000,000\nمانده: 6,075,818',
          receivedAtEpoch: nowEpoch,
        ),
        SmsMessageEntity(
          id: 2,
          sender: '5000114',
          body: '*بانکداري ديجيتالي پاسارگاد*\nبرداشت از حساب\nمبلغ : 1,807,200 ریال\nموجودی : 75,818 ریال',
          receivedAtEpoch: nowEpoch - stale125DaysMs,
        ),
        // Ayandeh: two recent active cards + one stale >90d card + one explicit account
        SmsMessageEntity(
          id: 3,
          sender: 'AyandehBank',
          body: 'بانک آينده\nخريد از پايانه فروش\nمانده:26,145,162\nکارت5880\n040802-13:17',
          receivedAtEpoch: nowEpoch,
        ),
        SmsMessageEntity(
          id: 4,
          sender: 'AyandehBank',
          body: 'بانک آينده\nانتقال ازكارت\nمانده:41,544,162\nکارت9522\n040730-21:01',
          receivedAtEpoch: nowEpoch - twoDaysMs,
        ),
        SmsMessageEntity(
          id: 5,
          sender: 'AyandehBank',
          body: 'بانک آينده\nخريداينترنتي\nمانده:105,262,723\nکارت7013\n040331-09:22',
          receivedAtEpoch: nowEpoch - stale125DaysMs,
        ),
        SmsMessageEntity(
          id: 6,
          sender: 'AyandehBank',
          body: 'بانک آينده\nبرداشت از حساب\nحساب:0303713634009\nمانده:2,899,915',
          receivedAtEpoch: nowEpoch - stale125DaysMs,
        ),
      ]);

      final keys = batch.latestAccountBalances
          .map((e) => e.accountGroupKey)
          .toSet();
      expect(keys, {
        'PASARGAD:9496',
        'AYANDEH:5880',
        'AYANDEH:9522',
        'AYANDEH:4009',
      });
    });

    test('ignores counterparty cards, links cards to explicit accounts via balance continuity, and merges Ayandeh->Melli', () {
      const nowEpoch = 1798357000000;
      const oneHourMs = 60 * 60 * 1000;
      const twoHundredDaysMs = 200 * 24 * 60 * 60 * 1000;

      // 1) Counterparty card in deposit must NOT override standalone own card
      const depositFromCounterpartyCard = SmsMessageEntity(
        id: 401,
        sender: '+989830009417',
        body: 'بانک ملي\nواريز از کارت3681\n+10,000,000\nمانده:12,852,146\nکارت9522\n041015-13:37',
        receivedAtEpoch: nowEpoch - (4 * oneHourMs),
      );
      final parsedDeposit = parser.parseMessage(depositFromCounterpartyCard)!;
      expect(parsedDeposit.cardLast4, '9522');
      expect(parsedDeposit.accountIdentifier, '9522');

      // 2) Balance-continuity merges Melli card 9522 & 5880 into explicit account 6004 (0101494616004),
      //    Ayandeh 6004 merges into Melli 6004, while two distinct Sepah explicit accounts stay separate,
      //    and >180d inactive account (BLU) is kept (not filtered out) for bottom-list badge display.
      final batch = parser.extractLatestAccountSnapshots(const [
        // Ayandeh old snapshot for same full account 0101494616004
        SmsMessageEntity(
          id: 402,
          sender: 'AyandehBank',
          body: 'بانک آينده\nانتقالي\n+6,000,000\nمانده:216,340,802\nحساب0101494616004',
          receivedAtEpoch: nowEpoch - (10 * oneHourMs),
        ),
        // Melli explicit account 0101494616004: bal = 975,900 T
        SmsMessageEntity(
          id: 403,
          sender: '+989830009417',
          body: 'بانک ملي\nانتقالي آبانک\n+6,000,000\nمانده:9,759,006\nحساب0101494616004',
          receivedAtEpoch: nowEpoch - (3 * oneHourMs),
        ),
        // Card 9522 on same account: -400,000 T -> 575,900 T (diff=0!)
        SmsMessageEntity(
          id: 404,
          sender: '+989830009417',
          body: 'بانک ملي\nانتقال از کارت\n-4,000,000\nمانده:5,759,006\nکارت9522',
          receivedAtEpoch: nowEpoch - (2 * oneHourMs),
        ),
        // Card 5880 on same account: -100,000 T -> 475,900 T (diff=0!)
        SmsMessageEntity(
          id: 405,
          sender: '+989830009417',
          body: 'بانک ملي\nخريد از پايانه فروش\n-1,000,000\nمانده:4,759,006\nکارت5880',
          receivedAtEpoch: nowEpoch - oneHourMs,
        ),
        // Two distinct Sepah explicit accounts with close balances must NOT merge
        SmsMessageEntity(
          id: 406,
          sender: '986715000',
          body: 'بانک سپه\nواريز سود به: 26780500813792\nمبلغ: 9,607ريال\nمانده: 1,150,263ريال',
          receivedAtEpoch: nowEpoch - oneHourMs,
        ),
        SmsMessageEntity(
          id: 407,
          sender: '986715000',
          body: 'بانک سپه\nواريز سود به: 3130056474623\nمبلغ: 8ريال\nمانده: 997,342ريال',
          receivedAtEpoch: nowEpoch,
        ),
        // Older > 180 days account should NOT be dropped (displayed with inactive badge)
        SmsMessageEntity(
          id: 408,
          sender: '+989999987641',
          body: 'بلو\nسود شما\n3,073 ریال بابت سود ماهانه به حساب نشست.\nموجودی: 754,049 ریال',
          receivedAtEpoch: nowEpoch - twoHundredDaysMs,
        ),
      ]);

      final byKey = {
        for (final acc in batch.latestAccountBalances) acc.accountGroupKey: acc,
      };
      expect(byKey.keys.toSet(), {
        'MELLI:6004',
        'SEPAH:3792',
        'SEPAH:4623',
        'BLU:DEFAULT',
      });
      expect(byKey['MELLI:6004']!.balanceToman, 475900);
      expect(byKey['MELLI:6004']!.cardLast4, anyOf('5880', '9522'));
      expect(byKey['MELLI:6004']!.hasExplicitAccountNumber, isTrue);
      expect(byKey['BLU:DEFAULT']!.balanceToman, 75404);
    });

    test('parseTransactionActivity supports Melli انتقالی, قسط, حواله پل, and اصلاحیه', () {
      const melliInteghali = SmsMessageEntity(
        id: 410,
        sender: '9830009417',
        body: 'بانك ملي ايران\nانتقالي:12,500,000-\nحساب:37005\nمانده:257,321',
        receivedAtEpoch: 1797873681387,
      );
      const melliGhest = SmsMessageEntity(
        id: 411,
        sender: '9830009417',
        body: 'بانك ملي ايران\nقسط:10,000,000-\nحساب:37005\nمانده:111,031,277',
        receivedAtEpoch: 1797873681388,
      );
      const melliPol = SmsMessageEntity(
        id: 412,
        sender: '9830009417',
        body: 'بانك ملي ايران\nحواله پل:120,000,000+\nحساب:37005\nمانده:129,020,403',
        receivedAtEpoch: 1797873681389,
      );
      const melliEslahieh = SmsMessageEntity(
        id: 413,
        sender: '9830009417',
        body: 'بانك ملي ايران\nاصلاحیه:7,500,000+\nحساب:37005\nمانده:7,931,277',
        receivedAtEpoch: 1797873681390,
      );

      final t1 = parser.parseTransactionActivity(melliInteghali)!;
      expect(t1.isDeposit, isFalse);
      expect(t1.amountToman, 1250000);

      final t2 = parser.parseTransactionActivity(melliGhest)!;
      expect(t2.isDeposit, isFalse);
      expect(t2.amountToman, 1000000);

      final t3 = parser.parseTransactionActivity(melliPol)!;
      expect(t3.isDeposit, isTrue);
      expect(t3.amountToman, 12000000);

      final t4 = parser.parseTransactionActivity(melliEslahieh)!;
      expect(t4.isDeposit, isTrue);
      expect(t4.amountToman, 750000);
    });

    test('parseTransactionActivity extracts deposit/withdrawal amounts and direction', () {
      const enDeposit = SmsMessageEntity(
        id: 301,
        sender: 'ENBank',
        body: 'واريز:\u202A1808-444-6286236-1\u202C\n+4,500,000ريال\nمانده:79,174,047ريال\n10/6-11:07',
        receivedAtEpoch: 1798357078826,
      );
      const sinaWithdraw = SmsMessageEntity(
        id: 302,
        sender: 'Sina Bank',
        body: 'بانک سينا\nبرداشت از \u202A226-12-4549453-1\u202C\nمبلغ  40,000,000 ريال\nمانده 142,990,140 ريال',
        receivedAtEpoch: 1798281065648,
      );
      const melliYaraneh = SmsMessageEntity(
        id: 303,
        sender: '+989830009417',
        body: 'بانك ملي ايران\nيارانه:4,000,000+\nحساب:37005\nمانده:4,257,321',
        receivedAtEpoch: 1797873681387,
      );
      const bluSpend = SmsMessageEntity(
        id: 304,
        sender: '+989999987641',
        body: 'بلو\nخرید\nکاربر عزیز، 2,500,000 ریال از حساب شما پرید.\nموجودی: 3,581,796 ریال',
        receivedAtEpoch: 1729489495814,
      );

      final parsedEn = parser.parseTransactionActivity(enDeposit);
      expect(parsedEn, isNotNull);
      expect(parsedEn!.isDeposit, isTrue);
      expect(parsedEn.amountToman, 450000);
      expect(parsedEn.parsedSms.balanceToman, 7917404);

      final parsedSina = parser.parseTransactionActivity(sinaWithdraw);
      expect(parsedSina, isNotNull);
      expect(parsedSina!.isDeposit, isFalse);
      expect(parsedSina.amountToman, 4000000);

      final parsedMelli = parser.parseTransactionActivity(melliYaraneh);
      expect(parsedMelli, isNotNull);
      expect(parsedMelli!.isDeposit, isTrue);
      expect(parsedMelli.amountToman, 400000);

      final parsedBlu = parser.parseTransactionActivity(bluSpend);
      expect(parsedBlu, isNotNull);
      expect(parsedBlu!.isDeposit, isFalse);
      expect(parsedBlu.amountToman, 250000);
    });

    test('suppresses >90d replaced cards across linked explicit accounts and merged bank families', () {
      final nowEpoch = DateTime(2026, 2, 1).millisecondsSinceEpoch;
      const oneDayMs = 24 * 60 * 60 * 1000;

      final batch = parser.extractLatestAccountSnapshots([
        // Successor bank explicit account + linked active card (new)
        SmsMessageEntity(
          id: 501,
          sender: '9830009417',
          body: 'بانک ملی\nواریز به حساب 0101494616004\nمانده: 8,852,140 ریال',
          receivedAtEpoch: nowEpoch,
        ),
        SmsMessageEntity(
          id: 502,
          sender: '9830009417',
          body: 'بانک ملی\nخرید\n-1,000,000\nمانده: 7,852,140\nکارت 9522',
          receivedAtEpoch: nowEpoch + 60000,
        ),
        // Short-form predecessor account (same 16004 suffix) must merge into MELLI:6004
        SmsMessageEntity(
          id: 503,
          sender: 'AyandehBank',
          body: 'بانک آينده\nانتقالي کيليد\n+1,000,000\nمانده: 12,000,000\nحساب16004',
          receivedAtEpoch: nowEpoch - (200 * oneDayMs),
        ),
        // Stale >90d replaced card-only message under predecessor bank must be pruned
        SmsMessageEntity(
          id: 504,
          sender: 'AyandehBank',
          body: 'بانک آينده\nانتقال از کارت\n-3,000,000\nمانده: 51,417,794\nکارت7013',
          receivedAtEpoch: nowEpoch - (140 * oneDayMs),
        ),
      ]);

      final byKey = {
        for (final acc in batch.latestAccountBalances) acc.accountGroupKey: acc,
      };
      expect(byKey.keys.toSet(), {'MELLI:6004'});
      expect(byKey['MELLI:6004']!.cardLast4, '9522');
      expect(byKey['MELLI:6004']!.balanceToman, 785214);
    });
  });

  group('Paged SMS Sync & Incremental Watermark', () {
    test('discovers all 10 bank accounts across 300+ paged messages and emits 0-100% progress', () async {
      final dao = _InMemorySmsSyncDao();
      final banks = [
        ('BankMellat', 'بانک ملت'),
        ('MELI', 'بانک ملی ایران'),
        ('BLU', 'بلوبانک'),
        ('SAMAN', 'بانک سامان'),
        ('PASARGAD', 'بانک پاسارگاد'),
        ('SADERAT', 'بانک صادرات'),
        ('TEJARAT', 'بانک تجارت'),
        ('SEPAH', 'بانک سپه'),
        ('RESALAT', 'بانک رسالت'),
        ('MEHRIRAN', 'بانک مهر ایران'),
      ];

      final messages = <SmsMessageEntity>[];
      var idCounter = 1;
      // Create 450 candidate messages across 10 banks (45 each, spread across batches)
      for (var round = 0; round < 45; round++) {
        for (var b = 0; b < banks.length; b++) {
          final (sender, bankTitle) = banks[b];
          final epoch = 1766000000000 + (idCounter * 10000);
          final balanceRial = (b + 1) * 10000000 + (round * 100000);
          messages.add(
            SmsMessageEntity(
              id: idCounter,
              sender: sender,
              body: '$bankTitle\nبرداشت از کارت 6037****100$b\nمانده: $balanceRial ریال',
              receivedAtEpoch: epoch,
            ),
          );
          idCounter++;
        }
      }

      final inbox = _FakeSmsInboxDataSource(granted: true, messages: messages);
      final useCase = SyncBankBalancesFromSmsUseCase(
        SmsSyncRepositoryImpl(
          smsInboxDataSource: inbox,
          localDataSource: SmsSyncLocalDataSource(dao),
        ),
      );

      final progressEvents = <SmsSyncProgressEntity>[];
      final result = await useCase(
        batchSize: 80,
        onProgress: progressEvents.add,
      );

      expect(result, isA<Success<SmsBalanceSyncSummaryEntity>>());
      final summary = (result as Success<SmsBalanceSyncSummaryEntity>).data;

      expect(summary.createdAccountsCount, 10);
      expect(summary.scannedSmsCount, 450);
      // Max 40 transactions inspected per account * 10 accounts = 400 matched
      expect(summary.matchedBankSmsCount, 400);
      expect((await dao.getActiveAccounts()).length, 10);
      expect(dao.syncState?.lastScannedSmsEpoch, 1766000000000 + (450 * 10000));

      expect(progressEvents.first.stage, SmsSyncStage.checkingPermission);
      expect(progressEvents.last.stage, SmsSyncStage.completed);
      expect(progressEvents.last.percentage, 100);
      expect(
        progressEvents.any(
          (e) => e.stage == SmsSyncStage.scanningMessages && e.percentage > 15 && e.percentage < 95,
        ),
        isTrue,
      );

      // Second launch: incremental watermark queries only messages newer than lastScannedSmsEpoch
      final secondResult = await useCase(batchSize: 80);
      final secondSummary =
          (secondResult as Success<SmsBalanceSyncSummaryEntity>).data;
      expect(inbox.lastCountSinceEpoch, dao.syncState!.lastScannedSmsEpoch);
      expect(secondSummary.scannedSmsCount, 0);
      expect(secondSummary.hasAccountChanges, isFalse);
    });

    test('matches existing manual account, separates cards in same bank, and returns permissionDenied stage', () async {
      final dao = _InMemorySmsSyncDao();
      dao.seedAccount(
        const Account(
          id: 1,
          name: 'بانک ملت شخصی',
          cardNumber: '6104337812345678',
          initialBalance: 1000000,
          currentBalance: 1000000,
          colorHex: '#C62828',
          syncFromSms: true,
        ),
      );

      final inbox = _FakeSmsInboxDataSource(
        granted: true,
        messages: const [
          SmsMessageEntity(
            id: 1,
            sender: '9830007777',
            body: 'بانک ملت\nبرداشت از کارت 6104****5678\nمبلغ: 5,000,000 ریال\nمانده: 42,000,000 ریال',
            receivedAtEpoch: 1766800100000,
          ),
          SmsMessageEntity(
            id: 2,
            sender: '9830007777',
            body: 'بانک ملت\nواریز به کارت 6104****9999\nمبلغ: 10,000,000 ریال\nمانده: 90,000,000 ریال',
            receivedAtEpoch: 1766800200000,
          ),
        ],
      );

      final useCase = SyncBankBalancesFromSmsUseCase(
        SmsSyncRepositoryImpl(
          smsInboxDataSource: inbox,
          localDataSource: SmsSyncLocalDataSource(dao),
        ),
      );

      final res = await useCase();
      final summary = (res as Success<SmsBalanceSyncSummaryEntity>).data;
      expect(summary.updatedAccountsCount, 1);
      expect(summary.createdAccountsCount, 1);

      final active = await dao.getActiveAccounts();
      expect(active.firstWhere((a) => a.id == 1).currentBalance, 4200000);
      expect(
        active.firstWhere((a) => a.accountIdentifier == '9999').currentBalance,
        9000000,
      );

      // Permission denied test
      final deniedInbox = _FakeSmsInboxDataSource(
        granted: false,
        grantOnRequest: false,
      );
      final deniedUseCase = SyncBankBalancesFromSmsUseCase(
        SmsSyncRepositoryImpl(
          smsInboxDataSource: deniedInbox,
          localDataSource: SmsSyncLocalDataSource(_InMemorySmsSyncDao()),
        ),
      );
      SmsSyncProgressEntity? lastProgress;
      await deniedUseCase(
        requestPermissionIfNeeded: true,
        onProgress: (p) => lastProgress = p,
      );
      expect(lastProgress?.stage, SmsSyncStage.permissionDenied);
    });

    test('upgrades single unidentified account of same bank instead of creating duplicate', () async {
      final dao = _InMemorySmsSyncDao();
      dao.seedAccount(
        const Account(
          id: 1,
          name: 'بانک ملی',
          initialBalance: 100000,
          currentBalance: 100000,
          colorHex: '#1565C0',
          syncFromSms: true,
          bankKey: 'MELLI',
          accountIdentifier: null,
        ),
      );

      final inbox = _FakeSmsInboxDataSource(
        granted: true,
        messages: const [
          SmsMessageEntity(
            id: 1,
            sender: '9830009417',
            body: 'بانك ملي ايران\nيارانه:4,000,000+\nحساب:37005\nمانده:4,257,321',
            receivedAtEpoch: 1797873681387,
          ),
        ],
      );

      final useCase = SyncBankBalancesFromSmsUseCase(
        SmsSyncRepositoryImpl(
          smsInboxDataSource: inbox,
          localDataSource: SmsSyncLocalDataSource(dao),
        ),
      );

      final res = await useCase();
      final summary = (res as Success<SmsBalanceSyncSummaryEntity>).data;
      expect(summary.updatedAccountsCount, 1);
      expect(summary.createdAccountsCount, 0);

      final active = await dao.getActiveAccounts();
      expect(active.length, 1);
      expect(active.single.accountIdentifier, '7005');
      expect(active.single.currentBalance, 425732);
    });

    test('updateAccountsFromSms keeps renamed accounts & sortOrder, updates them, and adds outside accounts only if active within 7 days; resetAndResyncFromSms clears non-manual accounts and rebuilds all', () async {
      final nowEpoch = DateTime.now().millisecondsSinceEpoch;
      const dayMs = 24 * 60 * 60 * 1000;
      final dao = _InMemorySmsSyncDao();
      dao.syncState = SmsSyncState(
        id: 1,
        lastScannedSmsEpoch: nowEpoch,
        lastSyncCompletedAt: nowEpoch,
      );
      dao.seedAccount(
        Account(
          id: 10,
          name: 'حساب قدیمی نگهداری‌شده',
          initialBalance: 100000,
          currentBalance: 100000,
          colorHex: '#1E88E5',
          isManual: false,
          syncFromSms: true,
          sortOrder: 3,
          bankKey: 'STALE',
          accountIdentifier: '0000',
          lastSmsSyncEpoch: nowEpoch,
        ),
      );
      dao.seedAccount(
        const Account(
          id: 15,
          name: 'کیف پول دستی بدون تراکنش',
          initialBalance: 2500000,
          currentBalance: 2500000,
          colorHex: '#2E7D32',
          isManual: true,
          sortOrder: 1,
        ),
      );
      dao.seedAccount(
        Account(
          id: 20,
          name: 'کارت حقوقی ملت (نام دلخواه)',
          cardNumber: '6104****5678',
          initialBalance: 500000,
          currentBalance: 500000,
          colorHex: '#C62828',
          includeInTotal: false,
          isManual: false,
          syncFromSms: true,
          sortOrder: 2,
          bankKey: 'MELLAT',
          accountIdentifier: '5678',
          lastSmsSyncEpoch: nowEpoch - (30 * dayMs),
        ),
      );
      dao.accountIdsWithTransactions.add(20);

      final inbox = _FakeSmsInboxDataSource(
        granted: true,
        messages: [
          SmsMessageEntity(
            id: 1,
            sender: '9830007777',
            body: 'بانک ملت\nواریز به کارت 6104****5678\nمبلغ: 5,000,000 ریال\nمانده: 45,000,000 ریال',
            receivedAtEpoch: nowEpoch - (10 * dayMs),
          ),
          SmsMessageEntity(
            id: 2,
            sender: 'BLU',
            body: 'بلوبانک\nواریز 2,000,000 تومان\nموجودی: 18,000,000 تومان',
            receivedAtEpoch: nowEpoch - (2 * dayMs),
          ),
          SmsMessageEntity(
            id: 3,
            sender: 'Sina Bank',
            body: 'بانک سینا\nواریز به حساب 9453\nمبلغ: 1,000,000 ریال\nمانده: 15,000,000 ریال',
            receivedAtEpoch: nowEpoch - (15 * dayMs),
          ),
        ],
      );

      final useCase = SyncBankBalancesFromSmsUseCase(
        SmsSyncRepositoryImpl(
          smsInboxDataSource: inbox,
          localDataSource: SmsSyncLocalDataSource(dao),
        ),
      );
      final service = SmsBalanceSyncService(syncUseCase: useCase);

      // 1) Update mode: preserves kept accounts & names/sortOrder, updates Mellat, adds <=7d BLU, skips >7d Sina
      final updateSummary = await service.updateAccountsFromSms();
      expect(updateSummary, isNotNull);
      expect(inbox.lastCountSinceEpoch, 0);

      final afterUpdate = await dao.getActiveAccounts();
      expect(afterUpdate.any((a) => a.id == 10), isTrue);
      expect(afterUpdate.firstWhere((a) => a.id == 10).sortOrder, 3);
      expect(afterUpdate.firstWhere((a) => a.id == 15).currentBalance, 2500000);
      expect(afterUpdate.firstWhere((a) => a.id == 15).isManual, isTrue);

      final updatedMellat = afterUpdate.firstWhere((a) => a.id == 20);
      expect(updatedMellat.name, 'کارت حقوقی ملت (نام دلخواه)');
      expect(updatedMellat.includeInTotal, isFalse);
      expect(updatedMellat.sortOrder, 2);
      expect(updatedMellat.currentBalance, 4500000);

      expect(
        afterUpdate.firstWhere((a) => a.bankKey == 'BLU').currentBalance,
        18000000,
      );
      expect(afterUpdate.any((a) => a.bankKey == 'SINA'), isFalse);

      // 2) Add/Rebuild from SMS mode: clears non-manual accounts without transactions & rebuilds all (including >7d Sina!)
      final rebuildSummary = await service.resetAndResyncFromSms();
      expect(rebuildSummary, isNotNull);
      final afterRebuild = await dao.getActiveAccounts();
      // Stale non-manual account without transactions was cleared
      expect(afterRebuild.any((a) => a.id == 10), isFalse);
      // Manual account preserved untouched
      expect(afterRebuild.firstWhere((a) => a.id == 15).currentBalance, 2500000);
      // Account with local transactions preserved & updated
      expect(afterRebuild.firstWhere((a) => a.id == 20).currentBalance, 4500000);
      // Both BLU and older Sina are rebuilt from SMS
      expect(afterRebuild.any((a) => a.bankKey == 'BLU'), isTrue);
      expect(afterRebuild.any((a) => a.bankKey == 'SINA'), isTrue);
    });

    test('syncRegisteredAccountsFromSms updates ONLY user-registered SMS accounts and never creates unsolicited accounts', () async {
      final nowEpoch = DateTime.now().millisecondsSinceEpoch;
      const dayMs = 24 * 60 * 60 * 1000;
      final dao = _InMemorySmsSyncDao();

      // User registered Mellat card (no bankKey specified, just last4) and Sina account number
      dao.seedAccount(
        const Account(
          id: 1,
          name: 'کارت ملت خودم',
          cardNumber: '****5678',
          initialBalance: 0,
          currentBalance: 0,
          colorHex: '#C62828',
          isManual: true,
          syncFromSms: true,
        ),
      );
      dao.seedAccount(
        const Account(
          id: 2,
          name: 'حساب سینا خودم',
          initialBalance: 0,
          currentBalance: 0,
          colorHex: '#00695C',
          isManual: true,
          syncFromSms: true,
          bankKey: 'SINA',
          accountIdentifier: '9453',
        ),
      );
      // Pure manual cash wallet (syncFromSms: false)
      dao.seedAccount(
        const Account(
          id: 3,
          name: 'کیف پول نقد',
          initialBalance: 300000,
          currentBalance: 300000,
          colorHex: '#2E7D32',
          isManual: true,
          syncFromSms: false,
        ),
      );

      final inbox = _FakeSmsInboxDataSource(
        granted: true,
        messages: [
          SmsMessageEntity(
            id: 1,
            sender: '9830007777',
            body: 'بانک ملت\nواریز به کارت 6104****5678\nمبلغ: 5,000,000 ریال\nمانده: 45,000,000 ریال',
            receivedAtEpoch: nowEpoch - (2 * dayMs),
          ),
          SmsMessageEntity(
            id: 2,
            sender: 'Sina Bank',
            body: 'بانک سینا\nواریز به 226-12-4549453-1\nمبلغ: 2,000,000 ریال\nمانده: 18,000,000 ریال',
            receivedAtEpoch: nowEpoch - (15 * dayMs),
          ),
          // Unsolicited bank SMSs (BLU and another Mellat card 9999)
          SmsMessageEntity(
            id: 3,
            sender: 'BLU',
            body: 'بلوبانک\nواریز 1,000,000 تومان\nموجودی: 12,000,000 تومان',
            receivedAtEpoch: nowEpoch - dayMs,
          ),
          SmsMessageEntity(
            id: 4,
            sender: '9830007777',
            body: 'بانک ملت\nبرداشت از کارت 6104****9999\nمبلغ: 1,000,000 ریال\nمانده: 8,000,000 ریال',
            receivedAtEpoch: nowEpoch - dayMs,
          ),
        ],
      );

      final service = SmsBalanceSyncService(
        syncUseCase: SyncBankBalancesFromSmsUseCase(
          SmsSyncRepositoryImpl(
            smsInboxDataSource: inbox,
            localDataSource: SmsSyncLocalDataSource(dao),
          ),
        ),
      );

      final summary = await service.syncRegisteredAccountsFromSms();
      expect(summary, isNotNull);
      expect(summary!.createdAccountsCount, 0);
      expect(summary.updatedAccountsCount, 2);

      final active = await dao.getActiveAccounts();
      expect(active.length, 3);
      final mellat = active.firstWhere((a) => a.id == 1);
      expect(mellat.currentBalance, 4500000);
      expect(mellat.bankKey, 'MELLAT');
      expect(active.firstWhere((a) => a.id == 2).currentBalance, 1800000);
      expect(active.firstWhere((a) => a.id == 3).currentBalance, 300000);
      expect(active.any((a) => a.bankKey == 'BLU'), isFalse);
      expect(active.any((a) => a.accountIdentifier == '9999'), isFalse);
    });
  });

  group('SmsStartupSyncScreen & Dashboard Integration', () {
    setUp(() async {
      Get.testMode = true;
      await AppTheme.init();
    });

    tearDown(() {
      Get.reset();
    });

    testWidgets('shows startup progress percentage and navigates after recovery completes', (tester) async {
      final dao = _InMemorySmsSyncDao();
      final inbox = _FakeSmsInboxDataSource(
        granted: true,
        messages: const [
          SmsMessageEntity(
            id: 1,
            sender: 'SAMAN',
            body: 'بانک سامان\nواریز به حساب ...1122\nمانده: 60,000,000 ریال',
            receivedAtEpoch: 1766800500000,
          ),
        ],
      );

      final useCase = SyncBankBalancesFromSmsUseCase(
        SmsSyncRepositoryImpl(
          smsInboxDataSource: inbox,
          localDataSource: SmsSyncLocalDataSource(dao),
        ),
      );
      final syncService = SmsBalanceSyncService(syncUseCase: useCase);
      final themeService = ThemeService();
      var navigatedToDashboard = false;

      final startupController = SmsStartupSyncController(
        syncUseCase: useCase,
        syncService: syncService,
        completionDelay: Duration.zero,
        onNavigateToDashboard: () => navigatedToDashboard = true,
      );

      Get.put<ThemeService>(themeService);
      Get.put<SmsBalanceSyncService>(syncService);
      Get.put<SmsStartupSyncController>(startupController);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: SmsStartupSyncScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text(AppStrings.smsSyncTitle), findsOneWidget);
      expect(find.text('۱۰۰٪'), findsOneWidget);
      expect(navigatedToDashboard, isTrue);
      expect((await dao.getActiveAccounts()).single.currentBalance, 6000000);
    });

    testWidgets('shows retry and enter-without-sms buttons when permission is denied', (tester) async {
      final inbox = _FakeSmsInboxDataSource(
        granted: false,
        grantOnRequest: false,
      );
      final useCase = SyncBankBalancesFromSmsUseCase(
        SmsSyncRepositoryImpl(
          smsInboxDataSource: inbox,
          localDataSource: SmsSyncLocalDataSource(_InMemorySmsSyncDao()),
        ),
      );

      var enteredDashboard = false;
      final themeService = ThemeService();
      final startupController = SmsStartupSyncController(
        syncUseCase: useCase,
        completionDelay: Duration.zero,
        onNavigateToDashboard: () => enteredDashboard = true,
      );

      Get.put<ThemeService>(themeService);
      Get.put<SmsStartupSyncController>(startupController);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: SmsStartupSyncScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text(AppStrings.smsSyncPermissionDeniedTitle), findsOneWidget);
      expect(find.text(AppStrings.smsSyncRetryPermission), findsOneWidget);
      expect(find.text(AppStrings.smsSyncContinueWithoutSms), findsOneWidget);

      await tester.tap(find.text(AppStrings.smsSyncContinueWithoutSms));
      await tester.pump();
      expect(enteredDashboard, isTrue);
    });

    test('DashboardController refreshes automatically when syncService triggers revision', () async {
      final dao = _InMemorySmsSyncDao();
      final inbox = _FakeSmsInboxDataSource(
        granted: true,
        messages: [
          SmsMessageEntity(
            id: 1,
            sender: 'BLU',
            body: 'بلوبانک\nواریز ۵,۰۰۰,۰۰۰ تومان\nموجودی: ۱۲,۰۰۰,۰۰۰ تومان',
            receivedAtEpoch: DateTime.now().millisecondsSinceEpoch,
          ),
        ],
      );
      final useCase = SyncBankBalancesFromSmsUseCase(
        SmsSyncRepositoryImpl(
          smsInboxDataSource: inbox,
          localDataSource: SmsSyncLocalDataSource(dao),
        ),
      );
      final syncService = SmsBalanceSyncService(syncUseCase: useCase);
      final themeService = ThemeService();
      final dashboardController = DashboardController(
        getDashboardSummaryUseCase: GetDashboardSummaryUseCase(
          _DynamicFakeDashboardRepository(dao),
        ),
        themeService: themeService,
        smsBalanceSyncService: syncService,
      );

      Get.put<ThemeService>(themeService);
      Get.put<SmsBalanceSyncService>(syncService);
      Get.put<DashboardController>(dashboardController);

      await syncService.syncSilently(force: true);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(dashboardController.summary.value.totalBalance, 12000000);
      expect(dashboardController.summary.value.safeToSpend, 12000000);
    });

    test('skips SMS sync cleanly on unsupported platforms', () async {
      final inbox = _FakeSmsInboxDataSource(isSupported: false);
      final useCase = SyncBankBalancesFromSmsUseCase(
        SmsSyncRepositoryImpl(
          smsInboxDataSource: inbox,
          localDataSource: SmsSyncLocalDataSource(_InMemorySmsSyncDao()),
        ),
      );
      SmsSyncProgressEntity? lastProgress;
      final res = await useCase(
        requestPermissionIfNeeded: true,
        onProgress: (p) => lastProgress = p,
      );
      expect(res, isA<Success<SmsBalanceSyncSummaryEntity>>());
      expect(lastProgress?.stage, SmsSyncStage.completed);
      expect(lastProgress?.percentage, 100);
    });
  });
}
