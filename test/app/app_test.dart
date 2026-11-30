import 'package:flutter_test/flutter_test.dart';
import 'package:remini/app/app.dart';
import 'package:remini/features/home/view/home_page.dart';

void main() {
  testWidgets('ReminiApp starts on the home screen', (tester) async {
    await tester.pumpWidget(const ReminiApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
  });
}
