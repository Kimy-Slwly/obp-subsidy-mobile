import 'package:flutter_test/flutter_test.dart';
import 'package:obp_subsidy_mobile/main.dart';

void main() {
  testWidgets('OBP Driver Hub smoke test renders Login screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ObpSubsidyApp());
    expect(find.text('OBP Driver Hub'), findsOneWidget);
  });
}
