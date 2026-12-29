import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/theme_service.dart';
import 'package:paapp/core/theme/app_theme.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/domain/entities/installment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_payment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/repositories/reminder_scheduler.dart';
import 'package:paapp/features/installments/domain/usecases/get_all_installment_plans_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/pay_installment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/sync_installment_reminders_usecase.dart';
import 'package:paapp/features/installments/presentation/controllers/installments_controller.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/uikit.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class _FakeReminderScheduler implements ReminderScheduler {
  int syncCalls = 0;

  @override
  Future<void> syncInstallmentReminders(
    List<InstallmentPlanSummaryEntity> plans,
  ) async {
    syncCalls++;
  }
}

class _FakeInstallmentRepository implements InstallmentRepository {
  @override
  Future<Result<List<InstallmentPlanSummaryEntity>>>
      getAllPlanSummaries() async {
    final futureDue = JalaliDateUtils.epochFromJalali(
      JalaliDateUtils.addDays(JalaliDateUtils.todayJalali(), 10),
    );
    final pastDue = JalaliDateUtils.epochFromJalali(
      JalaliDateUtils.addDays(JalaliDateUtils.todayJalali(), -5),
    );

    return Success([
      InstallmentPlanSummaryEntity(
        plan: const InstallmentPlanEntity(
          id: 1,
          category: InstallmentCategory.bankLoan,
          title: 'وام مسکن',
          providerName: 'بانک مسکن',
          totalAmount: 12000000,
          totalCount: 12,
          createdAt: 1700000000000,
        ),
        installments: [
          InstallmentEntity(
            id: 101,
            planId: 1,
            installmentNumber: 1,
            amount: 1000000,
            dueDate: pastDue,
          ),
        ],
      ),
      InstallmentPlanSummaryEntity(
        plan: const InstallmentPlanEntity(
          id: 2,
          category: InstallmentCategory.storeBnpl,
          title: 'خرید لپ‌تاپ',
          providerName: 'اسنپ‌پی',
          totalAmount: 4000000,
          totalCount: 4,
          createdAt: 1700000000001,
        ),
        installments: [
          InstallmentEntity(
            id: 201,
            planId: 2,
            installmentNumber: 1,
            amount: 1000000,
            dueDate: futureDue,
          ),
        ],
      ),
    ]);
  }

  @override
  Future<Result<int>> payInstallment(PayInstallmentParams params) async {
    return const Success(1);
  }

  @override
  Future<Result<int>> createPlan(CreateInstallmentPlanParams params) =>
      Future.value(const Success(1));

  @override
  Future<Result<List<String>>> deletePlan(int planId) =>
      Future.value(const Success([]));

  @override
  Future<Result<void>> earlySettlePlan(EarlySettlePlanParams params) =>
      Future.value(const Success(null));

  @override
  Future<Result<List<InstallmentPaymentEntity>>> getPaymentsByInstallment(
    int installmentId,
  ) =>
      Future.value(const Success([]));

  @override
  Future<Result<List<InstallmentPaymentEntity>>> getPaymentsByPlan(
    int planId,
  ) =>
      Future.value(const Success([]));

  @override
  Future<Result<InstallmentPlanSummaryEntity>> getPlanDetail(int planId) {
    throw UnimplementedError();
  }

  @override
  Future<Result<String?>> rollbackPayment(int paymentId) =>
      Future.value(const Success(null));

  @override
  Future<Result<void>> undoEarlySettlement(int planId) =>
      Future.value(const Success(null));

  @override
  Future<Result<void>> updateInstallmentAmount(
    UpdateInstallmentAmountParams params,
  ) =>
      Future.value(const Success(null));

  @override
  Future<Result<void>> updatePlan(InstallmentPlanEntity plan) =>
      Future.value(const Success(null));

  @override
  Future<Result<void>> updatePlanMetadata(UpdateInstallmentPlanParams params) =>
      Future.value(const Success(null));

  @override
  Future<Result<void>> batchUpdateSayadiIds(
    int planId,
    Map<int, String?> sayadiByInstallmentId,
  ) =>
      Future.value(const Success(null));

  @override
  Future<Result<void>> setPlanCancelled(int planId, bool cancelled) =>
      Future.value(const Success(null));

  @override
  Future<Result<List<PlanAttachmentEntity>>> getPlanAttachments(int planId) =>
      Future.value(const Success([]));

  @override
  Future<Result<int>> addPlanAttachment({
    required int planId,
    required PlanAttachmentKind kind,
    String? title,
    required String filePath,
  }) =>
      Future.value(const Success(1));

  @override
  Future<Result<void>> deletePlanAttachment(int attachmentId) =>
      Future.value(const Success(null));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  test('PayInstallmentUseCase rejects invalid installmentId or non-positive amount',
      () async {
    final useCase = PayInstallmentUseCase(_FakeInstallmentRepository());
    final badId = await useCase(
      PayInstallmentParams(
        installmentId: 0,
        amount: 500000,
        paidDateEpoch: JalaliDateUtils.epochFromJalali(Jalali(1405, 1, 15)),
      ),
    );
    expect(badId, isA<Err<int>>());
    expect((badId as Err<int>).failure, isA<ValidationFailure>());

    final badAmount = await useCase(
      PayInstallmentParams(
        installmentId: 1,
        amount: 0,
        paidDateEpoch: JalaliDateUtils.epochFromJalali(Jalali(1405, 1, 15)),
      ),
    );
    expect(badAmount, isA<Err<int>>());
    expect((badAmount as Err<int>).failure, isA<ValidationFailure>());
  });

  test(
      'InstallmentsController loads plans, computes summaries, filters, and syncs reminders',
      () async {
    final repo = _FakeInstallmentRepository();
    final scheduler = _FakeReminderScheduler();
    final controller = InstallmentsController(
      getAllPlansUseCase: GetAllInstallmentPlansUseCase(repo),
      syncRemindersUseCase: SyncInstallmentRemindersUseCase(repo, scheduler),
    );
    Get.put(controller);

    await controller.loadPlans();
    expect(controller.displayedPlans.length, 2);
    expect(controller.bankPlansCount.value, 1);
    expect(controller.overduePlansCount.value, 1);
    expect(controller.totalRemainingDebt.value, 2000000);
    expect(controller.errorMessage.value, isNull);
    expect(scheduler.syncCalls, greaterThanOrEqualTo(1));

    controller.setFilter(InstallmentPlanFilter.bank);
    expect(controller.displayedPlans.length, 1);
    expect(controller.displayedPlans.first.plan.title, 'وام مسکن');

    controller.setFilter(InstallmentPlanFilter.all);
    controller.setSearchQuery('لپ‌تاپ');
    expect(controller.displayedPlans.length, 1);
    expect(controller.displayedPlans.first.plan.providerName, 'اسنپ‌پی');
  });

  testWidgets(
      'AppTheme.init loads theme.json and ThemeService switches Light/Dark UI',
      (tester) async {
    await AppTheme.init(isDarkMode: false);
    expect(UiKit.instance.jsonData, isNotEmpty);
    expect(UiKit.instance.fontFamily, AppTheme.fontFamily);
    expect(UiColor.darkMode, isFalse);

    final lightBg = BgColor.first;
    final themeService = Get.put(ThemeService());

    await tester.pumpWidget(
      Obx(
        () => GetMaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode:
              themeService.isDarkMode.value ? ThemeMode.dark : ThemeMode.light,
          home: Scaffold(
            backgroundColor: BgColor.first,
            body: UiCard.medium(
              child: UiText.t4(
                text: 'تست تم',
                color: ContentColor.first,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('تست تم'), findsOneWidget);
    expect(themeService.isDarkMode.value, isFalse);

    themeService.toggleTheme();
    await tester.pumpAndSettle();

    expect(themeService.isDarkMode.value, isTrue);
    expect(themeService.themeMode.value, ThemeMode.dark);
    expect(UiColor.darkMode, isTrue);
    expect(BgColor.first, isNot(equals(lightBg)));

    themeService.setThemeMode(ThemeMode.light);
    await tester.pumpAndSettle();

    expect(themeService.isDarkMode.value, isFalse);
    expect(UiColor.darkMode, isFalse);
    expect(BgColor.first, equals(lightBg));
  });
}
