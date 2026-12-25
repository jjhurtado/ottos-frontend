import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ottos_core/ottos_core.dart';
import 'package:ottos_courier/app/courier_texts.dart';
import 'package:ottos_courier/app/router.dart';
import 'package:ottos_courier/features/cash/cubit/cash_cubit.dart';
import 'package:ottos_courier/features/cash/view/business_cash_page.dart';
import 'package:ottos_courier/features/cash/view/cash_page.dart';
import 'package:ottos_courier/features/cash/view/courier_cash_page.dart';
import 'package:ottos_courier/offline/offline_store.dart';
import 'package:ottos_courier/offline/remittance_source.dart';
import 'package:ottos_courier/offline/sync_cubit.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MockCash extends Mock implements CashRepository {}

class _MockAuth extends Mock implements AuthRepository {}

class _MockSource extends Mock implements RemittanceSource {}

class _MockRemittances extends Mock implements RemittanceRepository {}

class _MockSync extends Mock implements SyncRepository {}

const _reader = {Permissions.remittancesRead, Permissions.cashRead};
const _sales = {..._reader, Permissions.cashAdjust};
const _courier = {Permissions.remittancesReadAssigned, Permissions.cashReadOwn};

const _luis = CourierCash(
  courierId: 'k1',
  name: 'Luis',
  balances: [Balance(currency: 'USD', amount: 10)],
  negative: false,
);

CashMovement _movement(Map<String, dynamic> json) => CashMovement.fromJson({
  'id': 'm1',
  'type': 'COURIER_FUNDING',
  'amount': 20,
  'signedAmount': -20,
  'currency': 'USD',
  'occurredAt': '2026-10-29T14:15:00Z',
  'actorName': 'Ventas Prueba',
  ...json,
});

final _date = Formatters.dateTime(DateTime.utc(2026, 10, 29, 14, 15));

/// REQ-028: the business cash in the app, and names in the cash movements.
void main() {
  late _MockCash cash;
  late AuthBloc authBloc;
  late GoRouter router;

  setUpAll(() async {
    sqfliteFfiInit();
    registerFallbackValue(<SyncAction>[]);
    registerFallbackValue(const MovementFilter());
    registerFallbackValue(const CashInput(amount: 0, currency: 'USD'));
    await OttosLocalization.initialize();
  });

  void stubMovements(PageResult<CashMovement> Function(MovementFilter filter, int page) answer) =>
      when(
        () => cash.businessMovements(
          any(),
          page: any(named: 'page'),
          size: any(named: 'size'),
        ),
      ).thenAnswer(
        (call) async => answer(call.positionalArguments.single as MovementFilter, call.namedArguments[#page] as int),
      );

  PageResult<CashMovement> page(List<CashMovement> items, {int page = 0, int? total}) =>
      PageResult(items: items, page: page, size: 50, totalItems: total ?? items.length);

  setUp(() {
    cash = _MockCash();
    when(
      () => cash.businessBalances(),
    ).thenAnswer((_) async => const [Balance(currency: 'CUP', amount: 185000), Balance(currency: 'USD', amount: 1250)]);
    when(() => cash.couriers()).thenAnswer((_) async => const [_luis]);
    stubMovements(
      (_, _) => page([
        _movement(const {'toType': 'COURIER', 'toOwnerId': 'k1'}),
      ]),
    );
  });

  /// The remittances on the phone; null for sales, who open any online.
  Set<String>? stored;
  setUp(() => stored = null);

  /// [location] of the app's own router, signed in with [permissions].
  Future<void> pump(
    WidgetTester tester,
    Set<String> permissions,
    String location, {
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final auth = _MockAuth();
    when(() => auth.sessionExpired).thenAnswer((_) => const Stream.empty());
    authBloc = AuthBloc(authRepository: auth, accessPolicy: (_) => true)
      ..add(
        AuthLoggedIn(
          CurrentUser(
            id: 'u1',
            email: 'u@ottos.test',
            name: 'Ventas Prueba',
            type: '',
            roles: const [],
            permissions: permissions,
          ),
        ),
      );
    addTearDown(authBloc.close);
    await tester.pump();
    final source = _MockSource();
    when(source.list).thenAnswer((_) async => const []);
    when(() => source.canShowCompleted).thenReturn(false);
    when(() => source.completedAreLatest).thenReturn(false);
    when(() => source.canSearch).thenReturn(false);
    when(() => source.changes).thenAnswer((_) => const Stream.empty());
    when(source.pendingIds).thenAnswer((_) async => const {});
    when(source.storedIds).thenAnswer((_) async => stored);
    when(() => source.get(any())).thenThrow(const ApiException(CoreTexts.networkError));
    router = buildRouter(authBloc)..go(location);
    addTearDown(router.dispose);
    final app = BlocProvider.value(
      value: authBloc,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: OttosTheme.light(),
        localizationsDelegates: OttosLocalization.delegates,
        supportedLocales: OttosLocalization.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AppConfig>.value(value: const AppConfig(apiUrl: '')),
          RepositoryProvider<CashRepository>.value(value: cash),
          RepositoryProvider<RemittanceRepository>.value(value: _MockRemittances()),
          RepositoryProvider<RemittanceSource>.value(value: source),
        ],
        child: app,
      ),
    );
    await tester.pumpAndSettle();
  }

  String path() => router.routerDelegate.currentConfiguration.last.matchedLocation;

  group('US-1 business cash', () {
    testWidgets('AC-1.1: «Caja» starts with the business cash and its balance per currency', (tester) async {
      await pump(tester, _reader, Routes.cash);

      expect(find.text(Formatters.money(1250, 'USD')), findsOneWidget);
      expect(find.text(Formatters.money(185000, 'CUP')), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(CoreTexts.businessCash)).dy,
        lessThan(tester.getTopLeft(find.text(CourierTexts.couriersCash)).dy),
      );
      expect(find.text('Luis'), findsOneWidget);
    });

    testWidgets('AC-1.1: a courier has no business cash, nor its page', (tester) async {
      when(() => cash.myStatement()).thenAnswer((_) async => const CourierStatement(cash: _luis, movements: []));
      await pump(tester, _courier, Routes.cash);

      expect(find.text(CoreTexts.businessCash), findsNothing);
      expect(find.text(CourierTexts.balances), findsOneWidget);
      router.go(Routes.businessCash);
      await tester.pumpAndSettle();
      expect(path(), Routes.cash);
      expect(find.byType(BusinessCashPage), findsNothing);
      verifyNever(() => cash.businessBalances());
    });

    testWidgets('AC-1.2 BR-1: without cash:adjust there are no buttons', (tester) async {
      await pump(tester, _reader, Routes.cash);
      expect(find.text(CoreTexts.deposit), findsNothing);
      await tester.tap(find.text(CoreTexts.movements));
      await tester.pumpAndSettle();
      expect(find.byType(BusinessCashPage), findsOneWidget);
      expect(find.text(CoreTexts.deposit), findsNothing);
      expect(find.text(CoreTexts.withdraw), findsNothing);
    });

    testWidgets('AC-1.2: a deposit from the card asks for a note and reloads the balance', (tester) async {
      when(() => cash.deposit(any())).thenAnswer((_) async => _movement(const {'type': 'BUSINESS_DEPOSIT'}));
      await pump(tester, _sales, Routes.cash);
      await tester.tap(find.text(CoreTexts.deposit));
      await tester.pumpAndSettle();
      final confirm = find.widgetWithText(FilledButton, CoreTexts.deposit);
      await tester.enterText(find.byType(TextFormField).first, '20');
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.text(CoreTexts.requiredField), findsOneWidget);

      when(() => cash.businessBalances()).thenAnswer((_) async => const [Balance(currency: 'USD', amount: 1270)]);
      await tester.enterText(find.byType(TextFormField).last, 'Capital');
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      verify(() => cash.deposit(const CashInput(amount: 20, currency: 'USD', note: 'Capital'))).called(1);
      expect(find.byType(CashPage), findsOneWidget, reason: 'the buttons do not open the page');
      expect(find.text(Formatters.money(1270, 'USD')), findsOneWidget);
    });

    testWidgets('AC-1.2: a withdrawal from its page reloads balances and movements', (tester) async {
      when(() => cash.withdraw(any())).thenAnswer((_) async => _movement(const {'type': 'BUSINESS_WITHDRAWAL'}));
      await pump(tester, _sales, Routes.businessCash);
      await tester.tap(find.text(CoreTexts.withdraw));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '30');
      await tester.enterText(find.byType(TextFormField).last, 'Gasolina');
      stubMovements(
        (_, _) => page([
          _movement(const {'id': 'm2', 'type': 'BUSINESS_WITHDRAWAL', 'note': 'Gasolina'}),
        ]),
      );
      clearInteractions(cash);
      await tester.tap(find.widgetWithText(FilledButton, CoreTexts.withdraw));
      await tester.pumpAndSettle();

      verify(() => cash.withdraw(const CashInput(amount: 30, currency: 'USD', note: 'Gasolina'))).called(1);
      verify(() => cash.businessBalances()).called(1);
      expect(find.text('Retiro'), findsOneWidget);
      expect(find.text('$_date · Ventas Prueba · Gasolina'), findsOneWidget);
    });

    testWidgets('AC-1.3: the card opens the page: balances and movements with the courier, date, author and note', (
      tester,
    ) async {
      stubMovements(
        (_, _) => page([
          _movement(const {'toType': 'COURIER', 'toOwnerId': 'k1'}),
          _movement(const {'id': 'm2', 'type': 'BUSINESS_DEPOSIT', 'signedAmount': 20, 'note': 'CUP comprados'}),
        ]),
      );
      await pump(tester, _reader, Routes.cash);
      await tester.tap(find.text(Formatters.money(1250, 'USD')));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, CoreTexts.businessCash), findsOneWidget);
      expect(find.text(Formatters.money(1250, 'USD')), findsOneWidget);
      expect(find.text('Fondos a repartidor · Luis'), findsOneWidget);
      expect(find.text('$_date · Ventas Prueba'), findsOneWidget);
      expect(find.text('Depósito'), findsOneWidget);
      expect(find.text('$_date · Ventas Prueba · CUP comprados'), findsOneWidget);
    });

    testWidgets('AC-1.1 CR-5: a reload that fails says so above the old balance, with «Reintentar»', (tester) async {
      await pump(tester, _reader, Routes.cash);
      await tester.tap(find.text(CoreTexts.movements));
      await tester.pumpAndSettle();
      when(() => cash.businessBalances()).thenThrow(const ApiException(CoreTexts.networkError));
      router.pop();
      await tester.pumpAndSettle();

      expect(path(), Routes.cash);
      final balance = find.text(Formatters.money(1250, 'USD'));
      expect(find.text(CoreTexts.networkError), findsOneWidget);
      expect(tester.getTopLeft(find.text(CoreTexts.retry)).dy, lessThan(tester.getTopLeft(balance).dy));

      when(() => cash.businessBalances()).thenAnswer((_) async => const [Balance(currency: 'USD', amount: 1270)]);
      await tester.tap(find.text(CoreTexts.retry));
      await tester.pumpAndSettle();
      expect(find.text(CoreTexts.networkError), findsNothing);
      expect(find.text(Formatters.money(1270, 'USD')), findsOneWidget);
    });

    testWidgets('AC-1.4: filters by type and by dates, says when nothing matches and clears them', (tester) async {
      stubMovements((filter, _) => page(filter.isEmpty ? [_movement(const {})] : const []));
      await pump(tester, _reader, Routes.businessCash, size: const Size(800, 900));
      MovementFilter asked() =>
          verify(
                () => cash.businessMovements(
                  captureAny(),
                  page: any(named: 'page'),
                  size: any(named: 'size'),
                ),
              ).captured.last
              as MovementFilter;
      expect(find.text(CoreTexts.clearFilters), findsNothing);

      await tester.tap(find.text(CoreTexts.allMovementTypes));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'deposito');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Depósito'));
      await tester.pumpAndSettle();
      expect(asked(), const MovementFilter(type: CashMovementType.businessDeposit));
      expect(find.text(CoreTexts.noMovementsFiltered), findsOneWidget);

      await tester.tap(find.text(CourierTexts.allDates));
      await tester.pumpAndSettle();
      final day = find.text('1').hitTestable().last;
      await tester.tap(day);
      await tester.pumpAndSettle();
      await tester.tap(day);
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(MaterialLocalizations.of(tester.element(find.byType(DateRangePickerDialog))).saveButtonLabel),
      );
      await tester.pumpAndSettle();
      final filter = asked();
      expect(filter.type, CashMovementType.businessDeposit);
      expect(filter.from, isNotNull);
      expect(filter.to, filter.from);
      expect(find.text(Formatters.days(filter.from!, filter.to!)), findsOneWidget);

      await tester.tap(find.text(CoreTexts.clearFilters));
      await tester.pumpAndSettle();
      expect(asked(), const MovementFilter());
      expect(find.text('Fondos a repartidor'), findsOneWidget);
    });

    testWidgets('AC-1.4: «Ver más» adds the next page', (tester) async {
      stubMovements(
        (_, index) => page(
          [
            _movement({'id': 'm$index', 'note': 'nota $index'}),
          ],
          page: index,
          total: 51,
        ),
      );
      await pump(tester, _reader, Routes.businessCash);
      await tester.tap(find.text(CourierTexts.showMore));
      await tester.pumpAndSettle();
      expect(find.textContaining('nota 0'), findsOneWidget);
      expect(find.textContaining('nota 1'), findsOneWidget);
      expect(find.text(CourierTexts.showMore), findsNothing);
    });

    testWidgets('AC-1.4: an error offers «Reintentar»', (tester) async {
      var online = false;
      stubMovements((_, _) => online ? page([_movement(const {})]) : throw const ApiException(CoreTexts.networkError));
      await pump(tester, _reader, Routes.businessCash);
      expect(find.text(CoreTexts.networkError), findsOneWidget);
      online = true;
      await tester.tap(find.text(CoreTexts.retry));
      await tester.pumpAndSettle();
      expect(find.text('Fondos a repartidor'), findsOneWidget);
    });

    for (final location in [Routes.cash, Routes.businessCash]) {
      testWidgets('AC-1.1, AC-1.3 (360x640, text x1.3): nothing overflows in $location', (tester) async {
        await pump(tester, _sales, location, size: const Size(360, 640), textScale: 1.3);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(CoreTexts.deposit));
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('CR-4: «Caja»', () {
    late List<Completer<List<Balance>>> answers;
    late CashCubit cubit;

    setUp(() {
      answers = [];
      final cash = _MockCash();
      when(cash.couriers).thenAnswer((_) async => const []);
      when(cash.businessBalances).thenAnswer((_) => (answers..add(Completer())).last.future);
      cubit = CashCubit(cash: cash, ownCash: false, couriersCash: true);
    });

    test('AC-1.2: an older answer does not overwrite a newer one', () async {
      final loads = [cubit.load(), cubit.load()];
      answers[1].complete(const [Balance(currency: 'USD', amount: 2)]);
      await loads[1];
      answers[0].complete(const [Balance(currency: 'USD', amount: 1)]);
      await loads[0];
      expect(cubit.state.business!.single.amount, 2);
      await cubit.close();
    });

    test('AC-1.2: an answer or an error after leaving the page is dropped', () async {
      final loads = [cubit.load(), cubit.load()];
      await cubit.close();
      answers[0].complete(const []);
      answers[1].completeError(const ApiException(CoreTexts.networkError));
      await Future.wait(loads);
    });
  });

  group('US-2 names', () {
    final delivery = _movement(const {
      'type': 'DELIVERY_PAYOUT',
      'remittanceId': 'r1',
      'remittanceCode': 'OT-1',
      'beneficiaryName': 'Rosa Prueba',
      'note': 'OT-1',
    });

    testWidgets('AC-2.1, AC-2.2: a courier\'s cash names the beneficiary, and tapping opens the remittance', (
      tester,
    ) async {
      when(() => cash.courierStatement('k1'))
          .thenAnswer((_) async => CourierStatement(cash: _luis, movements: [delivery]));
      await pump(tester, _reader, Routes.courierCash('k1'));
      expect(find.byType(CourierCashPage), findsOneWidget);
      expect(find.text('Entrega · $_date · OT-1'), findsOneWidget);

      await tester.tap(find.text('Rosa Prueba'));
      await tester.pump();
      expect(path(), Routes.remittance('r1'));
    });

    testWidgets('AC-2.2 CR-6: back from the remittance, a courier\'s cash is loaded again', (tester) async {
      when(() => cash.courierStatement('k1'))
          .thenAnswer((_) async => CourierStatement(cash: _luis, movements: [delivery]));
      await pump(tester, _reader, Routes.courierCash('k1'));
      await tester.tap(find.text('Rosa Prueba'));
      await tester.pumpAndSettle();
      when(() => cash.courierStatement('k1'))
          .thenAnswer((_) async => const CourierStatement(cash: _luis, movements: []));
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text(CourierTexts.courierNoMovements), findsOneWidget);
    });

    testWidgets('AC-2.2 CR-6: back from the remittance, the business cash is loaded again', (tester) async {
      stubMovements((_, _) => page([delivery]));
      await pump(tester, _reader, Routes.businessCash);
      await tester.tap(find.text('Rosa Prueba'));
      await tester.pumpAndSettle();
      stubMovements((_, _) => page(const []));
      when(() => cash.businessBalances()).thenAnswer((_) async => const [Balance(currency: 'USD', amount: 1350)]);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text(CoreTexts.noMovements), findsOneWidget);
      expect(find.text(Formatters.money(1350, 'USD')), findsOneWidget);
    });

    testWidgets('AC-2.2 CR-6: back from the remittance, «Mi caja» is loaded again', (tester) async {
      when(() => cash.myStatement()).thenAnswer((_) async => CourierStatement(cash: _luis, movements: [delivery]));
      await pump(tester, _courier, Routes.cash);
      await tester.tap(find.text('Rosa Prueba'));
      await tester.pumpAndSettle();
      when(() => cash.myStatement()).thenAnswer((_) async => const CourierStatement(cash: _luis, movements: []));
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text(CourierTexts.noMovements), findsOneWidget);
    });

    testWidgets('AC-2.2: who may not see remittances cannot open it', (tester) async {
      when(() => cash.courierStatement('k1'))
          .thenAnswer((_) async => CourierStatement(cash: _luis, movements: [delivery]));
      await pump(tester, const {Permissions.cashRead}, Routes.courierCash('k1'));
      await tester.tap(find.text('Rosa Prueba'));
      await tester.pumpAndSettle();
      expect(path(), Routes.courierCash('k1'));
    });

    testWidgets('AC-2.2 CR-3: a courier opens only the movements whose remittance is on the phone', (tester) async {
      stored = {'r1'};
      final gone = _movement(const {
        'id': 'm2',
        'type': 'DELIVERY_PAYOUT',
        'remittanceId': 'r9',
        'remittanceCode': 'OT-9',
        'beneficiaryName': 'Ana Prueba',
      });
      when(() => cash.myStatement())
          .thenAnswer((_) async => CourierStatement(cash: _luis, movements: [delivery, gone]));
      await pump(tester, _courier, Routes.cash);
      Finder tile(String name) => find.widgetWithText(ListTile, name);
      expect(find.descendant(of: tile('Rosa Prueba'), matching: find.byIcon(Icons.chevron_right)), findsOneWidget);
      expect(find.descendant(of: tile('Ana Prueba'), matching: find.byIcon(Icons.chevron_right)), findsNothing);

      await tester.tap(find.text('Ana Prueba'));
      await tester.pumpAndSettle();
      expect(path(), Routes.cash);
      await tester.tap(find.text('Rosa Prueba'));
      await tester.pump();
      expect(path(), Routes.remittance('r1'));
    });

    test('AC-2.3: every movement has its name in the courier\'s cash, the new ones included', () {
      final generic = CourierTexts.movementTitle('');
      for (final type in CashMovementType.values.where((type) => type != CashMovementType.unknown)) {
        expect(CourierTexts.movementTitle(type.code), isNot(generic), reason: type.code);
      }
    });

    testWidgets('AC-2.3: «Mi caja» offline names the synced movements and the ones not sent yet', (tester) async {
      late SyncCubit sync;
      await tester.runAsync(() async {
        final store = await OfflineStore.open(path: inMemoryDatabasePath, factory: databaseFactoryFfiNoIsolate);
        final server = _MockSync();
        when(() => server.state(since: any(named: 'since'))).thenAnswer(
          (_) async => const SyncState(
            serverTime: 't1',
            full: true,
            remittances: [
              {
                'id': 'r2',
                'code': 'OT-2',
                'type': 'DELIVERY',
                'status': 'ASSIGNED',
                'beneficiaryName': 'Ana Prueba',
                'cashAmount': 100,
                'cashCurrency': 'USD',
              },
            ],
            cash: {
              'cash': {'courierId': 'u1', 'name': 'Luis', 'balances': <Object>[]},
              'movements': [
                {
                  'id': 'm1',
                  'type': 'PICKUP_COLLECTION',
                  'amount': 20,
                  'signedAmount': 20,
                  'currency': 'USD',
                  'occurredAt': '2026-10-29T14:15:00Z',
                  'remittanceId': 'r1',
                  'remittanceCode': 'OT-1',
                  'beneficiaryName': 'Rosa Prueba',
                  'note': 'OT-1',
                },
              ],
            },
          ),
        );
        when(() => server.send(any())).thenThrow(const ApiException(CoreTexts.networkError));
        sync = SyncCubit(store: store, sync: server);
        await sync.start('u1');
        when(() => server.state(since: any(named: 'since'))).thenThrow(const ApiException(CoreTexts.networkError));
        final source = OfflineSource(sync: sync);
        await source.deliver((await source.list()).single);
      });
      final statement = (await tester.runAsync(sync.cash))!;
      when(() => cash.myStatement()).thenAnswer((_) async => statement);
      await tester.runAsync(sync.close);

      await pump(tester, _courier, Routes.cash);

      expect(find.text('Rosa Prueba'), findsOneWidget);
      expect(find.text('Recogida · $_date · OT-1'), findsOneWidget);
      expect(find.text('Ana Prueba'), findsOneWidget);
      expect(find.textContaining(RegExp('^Entrega · .* · OT-2 · ${CourierTexts.unsent}\$')), findsOneWidget);
    });
  });
}
