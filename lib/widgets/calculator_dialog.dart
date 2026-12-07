import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:math_expressions/math_expressions.dart';

class CalculatorDialog extends StatefulWidget {
  final TextEditingController amountController;

  const CalculatorDialog({super.key, required this.amountController});

  @override
  State<CalculatorDialog> createState() => _CalculatorDialogState();
}

class _CalculatorDialogState extends State<CalculatorDialog> {
  String userInput = "";
  String result = "0";

  final List<String> buttonList = [
    'C',
    'DEL',
    '%',
    '/',
    '7',
    '8',
    '9',
    '*',
    '4',
    '5',
    '6',
    '-',
    '1',
    '2',
    '3',
    '+',
    '0',
    '.',
    '=',
    'إدراج',
  ];

  void _buttonPressed(String text) {
    setState(() {
      if (text == 'C') {
        userInput = "";
        result = "0";
      } else if (text == 'DEL') {
        if (userInput.isNotEmpty) {
          userInput = userInput.substring(0, userInput.length - 1);
        }
      } else if (text == '=') {
        _calculate();
      } else if (text == 'إدراج') {
        if (result != "0" && result != "خطأ") {
          widget.amountController.text = result;
        } else if (userInput.isNotEmpty) {
          _calculate();
          if (result != "خطأ") widget.amountController.text = result;
        }
        Get.back(); // إغلاق الحاسبة بعد إدراج الرقم
      } else {
        userInput += text;
      }
    });
  }

  void _calculate() {
    try {
      Parser p = Parser();
      Expression exp = p.parse(userInput);
      ContextModel cm = ContextModel();
      double eval = exp.evaluate(EvaluationType.REAL, cm);

      result = eval.toString();
      if (result.endsWith('.0')) {
        result = result.substring(
          0,
          result.length - 2,
        ); // إزالة الأصفار الزائدة
      }
    } catch (e) {
      result = "خطأ";
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.blueGrey[900],
      title: const Text('الآلة الحاسبة', style: TextStyle(color: Colors.white)),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // شاشة العرض للحاسبة
            Container(
              padding: const EdgeInsets.all(12),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userInput,
                    style: const TextStyle(fontSize: 18, color: Colors.black54),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    result,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // أزرار الحاسبة
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: 1.1,
                crossAxisSpacing: 5,
                mainAxisSpacing: 5,
              ),
              itemCount: buttonList.length,
              itemBuilder: (context, index) {
                String btnText = buttonList[index];
                Color btnColor =
                    (btnText == 'إدراج' || btnText == '=')
                        ? Colors.green
                        : Colors.blueGrey[700]!;
                Color textColor = Colors.white;

                if (btnText == 'C' || btnText == 'DEL')
                  btnColor = Colors.redAccent;

                return InkWell(
                  onTap: () => _buttonPressed(btnText),
                  child: Container(
                    decoration: BoxDecoration(
                      color: btnColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        btnText,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
