import 'package:flutter_test/flutter_test.dart';

import 'package:tribune/main.dart';
import 'package:tribune/state/app_state.dart';

void main() {
  testWidgets('home renders', (tester) async {
    await tester.pumpWidget(TribuneApp(state: AppState()));
    expect(find.text('Tribune'), findsOneWidget);
  });
}
