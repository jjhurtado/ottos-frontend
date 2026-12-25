import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ottos_core/ottos_core.dart';

class _MockCash extends Mock implements CashRepository {}

CashMovement _movement([Map<String, dynamic> json = const {}]) => CashMovement.fromJson({
  'id': 'm1',
  'type': 'DELIVERY_PAYOUT',
  'amount': 100,
  'signedAmount': -100,
  'currency': 'USD',
  'occurredAt': '2026-10-29T18:20:00Z',
  ...json,
});

/// REQ-028: how a movement reads, the pages of the business cash and its operations.
void main() {
  setUpAll(() async {
    registerFallbackValue(const CashInput(amount: 0, currency: 'USD'));
    await OttosLocalization.initialize();
  });

  late String date;
  setUp(() => date = Formatters.dateTime(_movement().occurredAt));

  group('US-2 names', () {
    test('AC-2.1 BR-3: the name is the title; what it was, the date and the code go below, the code once', () {
      for (final (type, kind, note) in [
        ('DELIVERY_PAYOUT', 'Entrega', 'OT-1'),
        ('PICKUP_COLLECTION', 'Recogida', 'OT-1'),
        ('REMITTANCE_VOID_REVERSAL', 'Anulación', 'Void of OT-1'),
      ]) {
        final text = movementText(
          _movement({'type': type, 'beneficiaryName': ' Rosa Prueba ', 'remittanceCode': 'OT-1', 'note': note}),
          title: 'Movimiento',
        );
        expect(text.title, 'Rosa Prueba');
        expect(text.details, '$kind · $date · OT-1');
      }
    });

    test('AC-2.1: another note is kept', () {
      final text = movementText(
        _movement({'beneficiaryName': 'Rosa', 'remittanceCode': 'OT-1', 'note': 'Duplicada'}),
        title: '',
      );
      expect(text.details, 'Entrega · $date · OT-1 · Duplicada');
    });

    test('BR-3: from an older server, without the name, it reads as before', () {
      final text = movementText(_movement({'note': 'OT-1'}), title: 'Entrega de remesa');
      expect(text.title, 'Entrega de remesa');
      expect(text.details, '$date · OT-1');
    });
  });

  group('US-1 «Ver más»', () {
    test('AC-1.4: adds the next page, without repeating one pushed down meanwhile', () async {
      const filter = MovementFilter(type: CashMovementType.businessDeposit);
      final asked = <(MovementFilter, int)>[];
      final cubit = MovementLedgerCubit((filter, {page = 0, size = 50}) async {
        asked.add((filter, page));
        return page == 0 ? _page0 : _page1;
      });
      addTearDown(cubit.close);
      await cubit.filter(filter);
      await cubit.loadMore();
      expect(asked, [(filter, 0), (filter, 1)]);
      expect(cubit.state.result!.items.map((m) => m.id), ['a', 'b', 'c']);
      expect(cubit.state.status, MovementLedgerStatus.success);
    });

    test('AC-1.4: a failed next page keeps the ones shown and can be tried again', () async {
      var fails = true;
      final cubit = MovementLedgerCubit((_, {page = 0, size = 50}) async {
        if (page == 1 && fails) throw const ApiException(CoreTexts.networkError);
        return page == 0 ? _page0 : _page1;
      });
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.loadMore();
      expect(cubit.state.status, MovementLedgerStatus.failure);
      expect(cubit.state.more, isTrue);
      expect(cubit.state.result!.items, hasLength(2));
      fails = false;
      await cubit.loadMore();
      expect(cubit.state.result!.items, hasLength(3));
    });

    test('AC-1.4: the next page of an older filter is dropped', () async {
      final late = Completer<PageResult<CashMovement>>();
      const deposits = MovementFilter(type: CashMovementType.businessDeposit);
      final cubit = MovementLedgerCubit((filter, {page = 0, size = 50}) async {
        if (page == 1) return late.future;
        return filter == deposits ? _pageOf(['z']) : _page0;
      });
      addTearDown(cubit.close);
      await cubit.load();
      final more = cubit.loadMore();
      await cubit.filter(deposits);
      late.complete(_page1);
      await more;
      expect(cubit.state.result!.items.map((m) => m.id), ['z']);
    });
  });

  group('CR-4: the balances of the business cash', () {
    late List<Completer<List<Balance>>> answers;
    late CashOverviewCubit cubit;

    setUp(() {
      answers = [];
      final cash = _MockCash();
      when(cash.couriers).thenAnswer((_) async => const []);
      when(cash.businessBalances).thenAnswer((_) => (answers..add(Completer())).last.future);
      cubit = CashOverviewCubit(cash: cash);
    });

    test('AC-1.2: an older answer does not overwrite a newer one', () async {
      final loads = [cubit.load(), cubit.load()];
      answers[1].complete(const [Balance(currency: 'USD', amount: 2)]);
      await loads[1];
      answers[0].complete(const [Balance(currency: 'USD', amount: 1)]);
      await loads[0];
      expect(cubit.state.balances.single.amount, 2);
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

  testWidgets('AC-1.2: two quick taps on the confirmation register one deposit; the note is required', (tester) async {
    final cash = _MockCash();
    final answer = Completer<CashMovement>();
    when(() => cash.deposit(any())).thenAnswer((_) => answer.future);
    var done = 0;
    await tester.pumpWidget(
      RepositoryProvider<CashRepository>.value(
        value: cash,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => runBusinessCashOperation(
                  context,
                  deposit: true,
                  balances: const [
                    Balance(currency: 'CUP', amount: 5),
                    Balance(currency: 'USD', amount: 1),
                  ],
                  onDone: () => done++,
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    final confirm = find.widgetWithText(FilledButton, CoreTexts.deposit);
    await tester.enterText(find.byType(TextFormField).first, '20');
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text(CoreTexts.requiredField), findsOneWidget);
    verifyNever(() => cash.deposit(any()));

    await tester.enterText(find.byType(TextFormField).last, 'Capital');
    await tester.tap(confirm);
    await tester.tap(confirm);
    await tester.pump();
    answer.complete(_movement({'type': 'BUSINESS_DEPOSIT'}));
    await tester.pumpAndSettle();
    final input = verify(() => cash.deposit(captureAny())).captured.single as CashInput;
    expect([input.amount, input.currency, input.note], [20, 'USD', 'Capital']);
    expect(done, 1);
  });

  group('CR-1: an operation whose answer is late or lost', () {
    late Completer<CashMovement> answer;
    late int done;

    /// Opens the shared dialog, as a courier's funding does, and sends 20 USD.
    Future<void> send(WidgetTester tester) async {
      answer = Completer();
      done = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => runCashOperation(
                  context,
                  title: 'Fondos',
                  confirmLabel: 'Entregar',
                  currencies: const ['USD'],
                  submit: (_) => answer.future,
                  onDone: () => done++,
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '20');
      await tester.tap(find.text('Entregar'));
      await tester.pump();
    }

    testWidgets('AC-1.2: the back button does not close the dialog while it is being sent', (tester) async {
      await send(tester);
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(AlertDialog), findsOneWidget);

      answer.complete(_movement());
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(done, 1);
    });

    for (final (name, error) in <(String, Object)>[
      ('a lost answer', const ApiException(CoreTexts.networkError)),
      ('CR-9 a proxy error', const ApiException('Bad gateway', statusCode: 502)),
      ('CR-8 an unreadable answer', TypeError()),
    ]) {
      testWidgets('AC-1.2: $name warns that it may be registered, and closing reloads', (tester) async {
        await send(tester);
        answer.completeError(error);
        await tester.pumpAndSettle();
        expect(find.textContaining('puede haberse registrado'), findsOneWidget);
        expect(done, 0);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        expect(done, 1);
      });
    }

    testWidgets('AC-1.2: a refusal from the server keeps its own text and reloads nothing', (tester) async {
      await send(tester);
      answer.completeError(const ApiException('Sin saldo', statusCode: 422));
      await tester.pumpAndSettle();
      expect(find.text('Sin saldo'), findsOneWidget);
      await tester.tap(find.text(CoreTexts.cancel));
      await tester.pumpAndSettle();
      expect(done, 0);
    });
  });
}

PageResult<CashMovement> _pageOf(List<String> ids, {int page = 0, int total = 4}) => PageResult(
  items: [
    for (final id in ids) _movement({'id': id}),
  ],
  page: page,
  size: 2,
  totalItems: total,
);
final _page0 = _pageOf(['a', 'b']);
final _page1 = _pageOf(['b', 'c'], page: 1);
