import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitops_mobile/app.dart';

void main() {
  testWidgets('FitOps app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: FitOpsApp()));
    expect(find.text('FitOps'), findsOneWidget);
  });
}
