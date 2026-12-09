import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/main.dart';

void main() {
  testWidgets('KopiKuyApp can be created', (WidgetTester tester) async {
    const app = KopiKuyApp();

    expect(app, isA<Widget>());
  });
}
