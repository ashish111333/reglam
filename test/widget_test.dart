import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:reglam/main.dart';
import 'package:reglam/screens/scan_look_screen.dart';

void main() {
  testWidgets('ReGlam initial UI smoke test and navigation verification', (WidgetTester tester) async {
    await tester.pumpWidget(const ReGlamApp());
    await tester.pumpAndSettle();

    // Verify Home screen header text is present
    expect(find.text('Your Beauty Studio'), findsOneWidget);
    expect(find.text('Saved Looks'), findsOneWidget);
    expect(find.text('Scan a Look'), findsOneWidget);
    expect(find.text('Trending Looks'), findsOneWidget);
    expect(find.text('Your Personalized Routine'), findsOneWidget);
    expect(find.text('Get Your Face Blueprint'), findsOneWidget);

    // Verify tapping "Get Your Face Blueprint" navigates to Face Scanner tab
    await tester.ensureVisible(find.text('Get Your Face Blueprint'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get Your Face Blueprint'));
    await tester.pumpAndSettle();
    expect(find.text('Take Photo'), findsOneWidget);
    expect(find.text('Choose from Gallery'), findsOneWidget);

    // Navigate back to Home via bottom nav bar
    final homeNavIcon = find.byWidgetPredicate(
      (widget) => widget is GestureDetector && widget.child is SizedBox,
    ).first;
    await tester.tap(homeNavIcon);
    await tester.pumpAndSettle();
    expect(find.text('Your Beauty Studio'), findsOneWidget);

    // Verify tapping "Scan a Look" action card opens ScanLookScreen
    await tester.tap(find.text('Scan a Look'));
    await tester.pumpAndSettle();
    expect(find.byType(ScanLookScreen), findsOneWidget);
    expect(find.text('Upload a Photo'), findsOneWidget);
  });
}
