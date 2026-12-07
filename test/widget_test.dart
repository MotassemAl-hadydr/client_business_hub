import 'package:client_business_hub/widgets/calculator_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('calculator evaluates and displays an expression', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final amountController = TextEditingController();
    addTearDown(amountController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CalculatorDialog(amountController: amountController),
        ),
      ),
    );

    await tester.tap(find.text('2'));
    await tester.tap(find.text('+'));
    await tester.tap(find.text('3'));
    await tester.tap(find.text('='));
    await tester.pump();

    expect(find.text('5'), findsNWidgets(2));
  });
}
