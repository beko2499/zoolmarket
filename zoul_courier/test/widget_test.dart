import 'package:flutter_test/flutter_test.dart';
import 'package:zoul_courier/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ZoulCourierApp());
  });
}
