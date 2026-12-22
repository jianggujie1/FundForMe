import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fund_for_me/main.dart';

void main() {
  testWidgets('App shell renders title', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: FundForMeApp()));
    expect(find.text('FundForMe'), findsOneWidget);
  });
}
