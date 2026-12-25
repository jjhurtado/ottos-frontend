import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ottos_core/ottos_core.dart';

class _MockCustomers extends Mock implements CustomerRepository {}

class _MockZones extends Mock implements ZoneRepository {}

class _MockReports extends Mock implements ReportRepository {}

/// 15 municipalities: enough to be searched.
const _towns = [
  'Arroyo Naranjo', 'Boyeros', 'Centro Habana', 'Cerro', 'Cotorro', 'Diez de Octubre', 'Guanabacoa', //
  'La Habana del Este', 'La Habana Vieja', 'La Lisa', 'Marianao', 'Playa', 'Plaza de la Revolución', 'Regla',
  'San Miguel del Padrón',
];

/// REQ-027: the keyboard closes on leaving a field, and the dropdowns.
void main() {
  setUpAll(OttosLocalization.initialize);

  Future<void> pump(
    WidgetTester tester,
    Widget body, {
    Size size = const Size(390, 844),
    double textScale = 1,
    OttosMenuTheme menus = const OttosMenuTheme(),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      MaterialApp(
        theme: OttosTheme.light(menus: menus),
        localizationsDelegates: OttosLocalization.delegates,
        supportedLocales: OttosLocalization.supportedLocales,
        navigatorObservers: [KeyboardDismissObserver()],
        builder: (_, child) => KeyboardDismisser(child: child!),
        home: Scaffold(body: body),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder dropdown(String label) => find.byWidgetPredicate((w) => w is OttosDropdown && w.label == label);
  final menu = find.byType(OttosMenuSurface);
  Finder option(String text) => find.descendant(of: menu, matching: find.text(text));

  Widget field<T>(
    List<(T, String)> options, {
    T? value,
    ValueChanged<T>? onChanged,
    bool enabled = true,
    FormFieldValidator<T>? validator,
  }) => OttosDropdown<T>(
    label: 'Municipio *',
    value: value,
    options: options,
    onChanged: enabled ? onChanged ?? (_) {} : null,
    validator: validator,
  );
  final towns = [for (final town in _towns) (town, town)];
  const few = [('USD', 'USD'), ('CUP', 'CUP')];

  /// The menu hangs from the field, as wide as it, on the screen and out of the keyboard.
  void expectPlaced(WidgetTester tester, Finder anchor, {double keyboard = 0}) {
    final box = tester.getRect(anchor);
    final rect = tester.getRect(menu);
    final screen = tester.view.physicalSize;
    expect(rect.left, moreOrLessEquals(box.left));
    expect(rect.width, moreOrLessEquals(box.width));
    expect(rect.overlaps(box), isFalse, reason: 'it does not cover the field');
    expect(
      (rect.top - box.bottom - 4).abs() < 0.01 || (box.top - rect.bottom - 4).abs() < 0.01,
      isTrue,
      reason: 'it is 4 px from the field: $rect $box',
    );
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(screen.height - keyboard));
  }

  group('US-1 the keyboard', () {
    Widget page({List<Widget> children = const []}) => ListView(
      children: [
        const TextField(key: Key('one')),
        const TextField(key: Key('two')),
        ...children,
        const SizedBox(height: 1500),
      ],
    );
    final one = find.byKey(const Key('one'));

    testWidgets('AC-1.1: a tap outside closes it, and what was tapped reacts to that same tap', (tester) async {
      var taps = 0;
      await pump(
        tester,
        page(
          children: [TextButton(onPressed: () => taps++, child: const Text('Botón'))],
        ),
      );
      await tester.tap(one);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);

      await tester.tap(find.text('Botón'));
      await tester.pumpAndSettle();

      expect(tester.testTextInput.isVisible, isFalse);
      expect(taps, 1);
    });

    testWidgets('AC-1.2: scrolling closes it, also when the drag starts on the field', (tester) async {
      await pump(tester, page());
      for (final from in [const Offset(200, 600), tester.getCenter(one)]) {
        await tester.tap(one);
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isTrue);

        await tester.dragFrom(from, const Offset(0, -60));
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isFalse, reason: 'drag from $from');
        await tester.drag(find.byType(ListView), const Offset(0, 300));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('AC-1.2: scrolling the text inside a field keeps it', (tester) async {
      final text = TextEditingController(text: List.filled(30, 'línea').join('\n'));
      addTearDown(text.dispose);
      await pump(tester, TextField(controller: text, maxLines: 3));
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(TextField), const Offset(0, 40));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
    });

    testWidgets('AC-1.3: it does not come back after a dialog, a date picker, a menu or a page', (tester) async {
      await pump(tester, page());
      final context = tester.element(one);
      final navigator = Navigator.of(context);
      final openers = <String, void Function()>{
        'dialog': () => showDialog<void>(
          context: context,
          builder: (_) => const AlertDialog(title: Text('Hola')),
        ),
        'date picker': () => showDatePicker(context: context, firstDate: DateTime(2026), lastDate: DateTime(2027)),
        'menu': () => showMenu<void>(
          context: context,
          position: RelativeRect.fill,
          items: const [PopupMenuItem(child: Text('Opción'))],
        ),
        'page': () => navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold())),
      };
      for (final MapEntry(key: name, value: open) in openers.entries) {
        await tester.tap(one);
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isTrue);

        open();
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isFalse, reason: '$name open');
        navigator.pop();
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isFalse, reason: '$name closed');
      }
    });

    testWidgets('AC-1.3: nor after a dropdown', (tester) async {
      await pump(tester, page(children: [field(few)]));
      await tester.tap(one);
      await tester.pumpAndSettle();
      await tester.tap(dropdown('Municipio *'));
      await tester.pumpAndSettle();
      expect(menu, findsOneWidget, reason: 'the same tap opens it');
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.tap(option('CUP'));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('AC-1.3: with a desktop keyboard the focus still returns to the field after a dialog', (tester) async {
      await pump(tester, page());
      await tester.tap(one);
      await tester.pumpAndSettle();
      final context = tester.element(one);
      showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(title: Text('Hola')),
      );
      await tester.pumpAndSettle();
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
      expect(
        FocusScope.of(context).focusedChild?.context?.findAncestorWidgetOfExactType<TextField>()?.key,
        const Key('one'),
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

    testWidgets('AC-1.4: going to another field keeps it open for the new one', (tester) async {
      await pump(tester, page());
      await tester.tap(one);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('two')));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
    });

    testWidgets('AC-1.4: a suggestion can be scrolled to and chosen', (tester) async {
      Customer? chosen;
      final customers = [
        for (var i = 0; i < 12; i++) Customer.fromJson({'id': 'c$i', 'fullName': 'Persona $i', 'phone': '5550$i'}),
      ];
      await pump(
        tester,
        Autocomplete<Customer>(
          displayStringForOption: (customer) => customer.fullName,
          optionsBuilder: (_) => customers,
          onSelected: (customer) => chosen = customer,
          optionsViewBuilder: (_, onSelected, options) => CustomerOptions(options: options, onSelected: onSelected),
        ),
      );
      await tester.enterText(find.byType(TextFormField), 'Per');
      await tester.pumpAndSettle();
      await tester.drag(find.text('Persona 2'), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerOptions), findsOneWidget);
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.tap(find.text('Persona 5'));
      await tester.pumpAndSettle();
      expect(chosen?.id, 'c5');
    });
  });

  group('US-2 the dropdown', () {
    testWidgets('AC-2.1: under the field, as wide as it, rounded', (tester) async {
      await pump(tester, Padding(padding: const EdgeInsets.all(30), child: field(few)));
      await tester.tap(dropdown('Municipio *'));
      await tester.pumpAndSettle();
      expectPlaced(tester, dropdown('Municipio *'));
      expect(tester.getTopLeft(menu).dy, greaterThan(tester.getBottomLeft(dropdown('Municipio *')).dy));
      final material = tester.widget<Material>(find.descendant(of: menu, matching: find.byType(Material)).first);
      expect((material.shape! as RoundedRectangleBorder).borderRadius, BorderRadius.circular(12));
      expect(tester.getSize(find.descendant(of: menu, matching: find.byType(InkWell)).first).height, 48);
    });

    testWidgets('AC-2.1: above when it does not fit below', (tester) async {
      await pump(tester, Align(alignment: Alignment.bottomCenter, child: field(few)));
      await tester.tap(dropdown('Municipio *'));
      await tester.pumpAndSettle();
      expectPlaced(tester, dropdown('Municipio *'));
      expect(tester.getBottomLeft(menu).dy, lessThan(tester.getTopLeft(dropdown('Municipio *')).dy));
    });

    testWidgets('AC-2.1: long texts are cut, at a big text size too', (tester) async {
      await pump(
        tester,
        SizedBox(width: 200, child: field([('a', List.filled(20, 'largo').join(' ')), ('b', 'Corto')], value: 'a')),
        textScale: 2,
      );
      await tester.tap(find.byType(OttosDropdown<String>));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expectPlaced(tester, find.byType(OttosDropdown<String>));
    });

    testWidgets('AC-2.2: the chosen option is tinted and checked; with nothing chosen, none is', (tester) async {
      await pump(
        tester,
        Column(
          children: [
            field(few, value: 'CUP'),
            OttosDropdown<String>(label: 'Vacío', value: null, options: few, onChanged: (_) {}),
            OttosDropdown<String?>(
              label: 'Todos',
              value: null,
              options: const [(null, 'Todos'), ('a', 'Uno')],
              onChanged: (_) {},
            ),
          ],
        ),
      );
      Color? tint(String text) =>
          (tester.widget<Ink>(find.ancestor(of: option(text), matching: find.byType(Ink))).decoration as BoxDecoration?)
              ?.color;
      final check = find.descendant(of: menu, matching: find.byIcon(Icons.check));

      await tester.tap(dropdown('Municipio *'));
      await tester.pumpAndSettle();
      expect(tint('CUP'), OttosColors.menuSelected);
      expect(tint('USD'), isNull);
      expect(check, findsOneWidget);
      await tester.tap(option('CUP'));
      await tester.pumpAndSettle();

      await tester.tap(dropdown('Vacío'));
      await tester.pumpAndSettle();
      expect(check, findsNothing);
      await tester.tap(option('USD'));
      await tester.pumpAndSettle();

      await tester.tap(dropdown('Todos'));
      await tester.pumpAndSettle();
      expect(tint('Todos'), OttosColors.menuSelected, reason: 'null is an option here');
    });

    testWidgets('AC-2.3 BR-1: up to 7 options there is no search', (tester) async {
      await pump(tester, field(towns.take(7).toList()));
      await tester.tap(dropdown('Municipio *'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('AC-2.3 (app): from 8 the field is the search box, ignoring case and accents', (tester) async {
      String? chosen;
      await pump(tester, field(towns.take(13).toList(), onChanged: (town) => chosen = town));
      final height = tester.getSize(dropdown('Municipio *')).height;
      await tester.tap(dropdown('Municipio *'));
      await tester.pumpAndSettle();
      expect(find.descendant(of: menu, matching: find.byType(TextField)), findsNothing);
      expect(find.text('Buscar municipio'), findsOneWidget);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(tester.getSize(dropdown('Municipio *')).height, height, reason: 'the field does not jump');

      await tester.drag(option('Cerro'), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(option('Plaza de la Revolución'), findsOneWidget, reason: 'the list scrolls in the menu');
      expect(tester.testTextInput.isVisible, isTrue);

      await tester.enterText(find.byType(TextField), 'REVOLUCION');
      await tester.pumpAndSettle();
      expect(find.descendant(of: menu, matching: find.byType(InkWell)), findsOneWidget);
      await tester.tap(option('Plaza de la Revolución'));
      await tester.pumpAndSettle();
      expect(chosen, 'Plaza de la Revolución');
      expect(menu, findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(find.text('Plaza de la Revolución'), findsOneWidget, reason: 'the field shows it');
    });

    testWidgets('AC-2.3 (panel): the search box is the first row, and options are 44 px', (tester) async {
      await pump(tester, field(towns), size: const Size(1200, 900), menus: const OttosMenuTheme.panel());
      await tester.tap(dropdown('Municipio *'));
      await tester.pumpAndSettle();
      final search = find.descendant(of: menu, matching: find.byType(TextField));
      expect(search, findsOneWidget);
      expect(tester.getTopLeft(search).dy, lessThan(tester.getTopLeft(option('Boyeros')).dy));
      expect(tester.getSize(find.ancestor(of: option('Boyeros'), matching: find.byType(InkWell))).height, 44);
      await tester.enterText(search, 'padron');
      await tester.pumpAndSettle();
      expect(option('San Miguel del Padrón'), findsOneWidget);
      expect(option('Boyeros'), findsNothing);
    });

    testWidgets('AC-2.4: nothing found says so', (tester) async {
      await pump(tester, field(towns));
      await tester.tap(dropdown('Municipio *'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(option('Sin resultados'), findsOneWidget);
    });

    testWidgets('AC-2.6: the validator, the disabled state and the back button', (tester) async {
      final form = GlobalKey<FormState>();
      Widget body({bool enabled = true}) => Form(
        key: form,
        child: field(few, enabled: enabled, validator: (value) => value == null ? CoreTexts.requiredField : null),
      );
      await pump(tester, body());
      expect(form.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text(CoreTexts.requiredField), findsOneWidget);

      await tester.tap(dropdown('Municipio *'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(menu, findsNothing);
      expect(dropdown('Municipio *'), findsOneWidget, reason: 'back closed the menu, not the page');

      await tester.tap(dropdown('Municipio *'));
      await tester.pumpAndSettle();
      await tester.tap(option('USD'));
      await tester.pumpAndSettle();
      expect(form.currentState!.validate(), isTrue);

      await pump(tester, body(enabled: false));
      await tester.tap(dropdown('Municipio *'));
      await tester.pumpAndSettle();
      expect(menu, findsNothing);
    });

    testWidgets('AC-2.6: a tap outside only closes the menu', (tester) async {
      var taps = 0;
      await pump(
        tester,
        Column(
          children: [
            field(few),
            const SizedBox(height: 300),
            TextButton(onPressed: () => taps++, child: const Text('Botón')),
          ],
        ),
      );
      await tester.tap(dropdown('Municipio *'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Botón'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(menu, findsNothing);
      expect(taps, 0);
    });

    testWidgets('AC-2.6: the screen reader hears the label, the value and the chosen option', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, field(few, value: 'CUP'));
      expect(
        tester.getSemantics(find.byType(InputDecorator)),
        isSemantics(label: 'Municipio *\nCUP', isButton: true, hasExpandedState: true, isExpanded: false),
      );
      await tester.tap(dropdown('Municipio *'));
      await tester.pumpAndSettle();
      expect(tester.getSemantics(option('CUP')), isSemantics(label: 'CUP', isSelected: true, isButton: true));
      semantics.dispose();
    });

    testWidgets('AC-2.6 (panel): it works with the keyboard alone', (tester) async {
      String? chosen;
      await pump(
        tester,
        StatefulBuilder(
          builder: (_, setState) => Column(
            children: [
              field(few, value: chosen, onChanged: (value) => setState(() => chosen = value)),
              OttosDropdown<String>(
                label: 'Largo',
                value: null,
                options: towns,
                onChanged: (value) => setState(() => chosen = value),
              ),
            ],
          ),
        ),
        size: const Size(1200, 900),
        menus: const OttosMenuTheme.panel(),
      );
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      await press(LogicalKeyboardKey.tab);
      await press(LogicalKeyboardKey.enter);
      expect(menu, findsOneWidget);
      await press(LogicalKeyboardKey.arrowDown);
      await press(LogicalKeyboardKey.enter);
      expect(chosen, 'CUP');
      expect(menu, findsNothing);

      await press(LogicalKeyboardKey.enter);
      expect(menu, findsOneWidget, reason: 'the focus went back to the field');
      await press(LogicalKeyboardKey.escape);
      expect(menu, findsNothing);

      await press(LogicalKeyboardKey.tab);
      await press(LogicalKeyboardKey.enter);
      await press(LogicalKeyboardKey.arrowDown);
      await press(LogicalKeyboardKey.arrowDown);
      await press(LogicalKeyboardKey.enter);
      expect(chosen, 'Boyeros');
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  });

  group('in the dialogs', () {
    Future<void> openForm(WidgetTester tester, {required Size size, double textScale = 1}) async {
      final zones = _MockZones();
      when(zones.provinces).thenAnswer((_) async => const [Province(code: 'HAB', name: 'La Habana')]);
      when(
        zones.municipalities,
      ).thenAnswer((_) async => [for (final town in _towns) Municipality(code: town, name: town, provinceCode: 'HAB')]);
      await pump(
        tester,
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<CustomerRepository>.value(value: _MockCustomers()),
            RepositoryProvider<ZoneRepository>.value(value: zones),
          ],
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => showBeneficiaryFormDialog(context, customerId: 'c1'),
              child: const Text('Abrir'),
            ),
          ),
        ),
        size: size,
        textScale: textScale,
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
    }

    for (final (size, scale) in [
      (const Size(390, 844), 1.0),
      (const Size(360, 640), 1.0),
      (const Size(360, 640), 1.3),
    ]) {
      testWidgets('AC-2.5 ($size, text x$scale): the menu opens in place and is usable with the keyboard', (
        tester,
      ) async {
        const keyboard = 300.0;
        await openForm(tester, size: size, textScale: scale);
        final province = dropdown('${CoreTexts.province} *');
        final town = dropdown('${CoreTexts.municipality} *');
        await tester.ensureVisible(province);
        await tester.pumpAndSettle();
        await tester.tap(province);
        await tester.pumpAndSettle();
        expectPlaced(tester, province);
        await tester.tap(option('La Habana'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(town);
        await tester.pumpAndSettle();
        await tester.tap(town);
        await tester.pump(const Duration(milliseconds: 50));
        tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget, reason: 'BR-2: no dialog on top');
        expect(menu, findsOneWidget, reason: 'the dialog scrolling by itself does not close it');
        expectPlaced(tester, town, keyboard: keyboard);
        expect(tester.getSize(menu).height, greaterThan(100), reason: 'at least two options in sight');

        await tester.enterText(find.descendant(of: town, matching: find.byType(TextField)), 'boy');
        await tester.pumpAndSettle();
        await tester.tap(option('Boyeros'));
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
        expect(find.descendant(of: town, matching: find.text('Boyeros')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    /// The label's box is inside what the scroll view (or the tile) shows.
    void expectWholeLabel(WidgetTester tester, Finder label, Finder clip) =>
        expect(tester.getRect(label).top, greaterThanOrEqualTo(tester.getRect(clip).top));

    testWidgets('AC-3.1: the first label of a dialog is not cut', (tester) async {
      await openForm(tester, size: const Size(390, 844));
      expectWholeLabel(
        tester,
        find.text('${CoreTexts.fullName} *'),
        find.descendant(of: find.byType(Dialog), matching: find.byType(SingleChildScrollView)),
      );
    });

    testWidgets('AC-3.1: nor the first one of the report filters', (tester) async {
      final reports = _MockReports();
      when(() => reports.monthlyRemittances(any(), any())).thenAnswer(
        (_) async => MonthlyReportDetail.fromJson(const {
          'items': <Object>[],
          'remittances': <Object>[],
          'from': '2026-10-01',
          'to': '2026-10-31',
          'currency': 'USD',
        }),
      );
      final cubit = ReportRemittancesCubit(reports: reports, month: DateTime(2026, 10));
      addTearDown(cubit.close);
      await cubit.load();
      await pump(
        tester,
        ListView(
          children: [BlocProvider.value(value: cubit, child: const ReportRemittancesSection(compact: true))],
        ),
      );
      await tester.tap(find.text(ReportTexts.filters));
      await tester.pumpAndSettle();
      final first = dropdown(ReportTexts.type);
      expectWholeLabel(
        tester,
        find.descendant(of: first, matching: find.text(ReportTexts.type)),
        find.ancestor(of: first, matching: find.byType(ClipRect)).first,
      );
    });
  });
}
