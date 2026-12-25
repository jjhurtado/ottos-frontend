import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ottos_core/ottos_core.dart';
import 'package:ottos_ops/app/ops_texts.dart';
import 'package:ottos_ops/features/cash/view/movement_tile.dart';

/// REQ-028 AC-2.3: the panel's cash pages name the movements by the beneficiary.
void main() {
  setUpAll(OttosLocalization.initialize);

  final movement = CashMovement.fromJson(const {
    'id': 'm1',
    'type': 'REMITTANCE_VOID_REVERSAL',
    'amount': 100,
    'signedAmount': 100,
    'currency': 'USD',
    'toType': 'COURIER',
    'toOwnerId': 'k1',
    'occurredAt': '2026-10-29T18:20:00Z',
    'actorName': 'Ventas',
    'remittanceId': 'r1',
    'remittanceCode': 'OT-1',
    'beneficiaryName': 'Rosa Prueba',
    'note': 'Void of OT-1',
  });
  late String date;
  setUp(() => date = Formatters.dateTime(movement.occurredAt));

  Future<void> pump(WidgetTester tester, {bool named = true}) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MovementTile(movement: movement, courierNames: const {'k1': 'Luis'}, named: named),
      ),
    ),
  );

  testWidgets('AC-2.3: the title is the name; below, what it was, the courier, the author and the code once', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Rosa Prueba'), findsOneWidget);
    expect(find.text('Anulación · Luis · $date · Ventas · OT-1'), findsOneWidget);
  });

  testWidgets('BR-3: in the remittance\'s own page the title still says what the movement was', (tester) async {
    await pump(tester, named: false);
    expect(find.text('${OpsTexts.movementTitle(movement.type)} · Luis'), findsOneWidget);
    expect(find.text('Rosa Prueba'), findsNothing);
  });
}
