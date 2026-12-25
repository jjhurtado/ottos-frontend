import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ottos_core/ottos_core.dart';
import 'package:ottos_courier/app/app.dart';

/// REQ-027: the app installs the shared keyboard fix and its menus.
void main() {
  testWidgets('AC-1.1, AC-1.3: in the whole app, leaving a field closes the keyboard for good', (tester) async {
    await OttosLocalization.initialize();
    // No session on the device: it starts at the login page.
    const storage = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(storage, (_) async => null);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(storage, null));
    await tester.pumpWidget(const CourierApp(config: AppConfig(apiUrl: 'http://localhost')));
    await tester.pumpAndSettle();
    final email = find.widgetWithText(TextFormField, CoreTexts.email);

    await tester.tap(email);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.tap(email);
    await tester.pumpAndSettle();
    final context = tester.element(email);
    showDialog<void>(context: context, builder: (_) => const AlertDialog());
    await tester.pumpAndSettle();
    Navigator.of(context, rootNavigator: true).pop();
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(OttosMenuTheme.of(context).searchInField, isTrue);
  });
}
