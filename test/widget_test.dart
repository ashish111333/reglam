import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reglam/main.dart';
import 'package:reglam/screens/scan_look_screen.dart';

void main() {
  testWidgets('ReGlam initial UI smoke test and navigation verification', (WidgetTester tester) async {
    await tester.pumpWidget(const ReGlamApp());
    await tester.pumpAndSettle();

    // Verify Home screen header text and action cards are present
    expect(find.text('Your Beauty Studio'), findsOneWidget);
    expect(find.text('Save, scan, and discover makeup looks'), findsOneWidget);
    expect(find.text('Saved Looks'), findsOneWidget);
    expect(find.text('Scan a Look'), findsOneWidget);
    expect(find.text('Your personal collection'), findsOneWidget);
    expect(find.text('Trending Looks'), findsOneWidget);
    expect(find.text('See All'), findsOneWidget);
    expect(find.text('Clean Girl'), findsOneWidget);

    // Verify navigating to Face Scanner via bottom nav bar
    final faceScannerNavIcon = find.byWidgetPredicate(
      (widget) => widget is GestureDetector && widget.child is SizedBox,
    ).at(1);
    await tester.tap(faceScannerNavIcon);
    await tester.pumpAndSettle();
    expect(find.text('Take Photo'), findsOneWidget);
    expect(find.text('Choose from Gallery'), findsOneWidget);

    // Verify tapping "Take Photo" transitions to showing "Scan" and "Retake" buttons
    await tester.tap(find.text('Take Photo'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Scan'), findsOneWidget);
    expect(find.text('Retake'), findsOneWidget);

    // Verify tapping "Retake" resets back to "Take Photo" and "Choose from Gallery"
    await tester.tap(find.text('Retake'));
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

    // Verify tapping "Scan a Look" action card opens ScanLookScreen with smooth transition
    await tester.tap(find.text('Scan a Look'));
    await tester.pumpAndSettle();
    expect(find.byType(ScanLookScreen), findsOneWidget);
    expect(find.text('Upload a Photo'), findsOneWidget);

    // Pop back to Home
    final backBtn = find.byWidgetPredicate(
      (widget) => widget is GestureDetector && widget.child is Container,
    ).first;
    await tester.tap(backBtn);
    await tester.pumpAndSettle();
    expect(find.text('Your Beauty Studio'), findsOneWidget);

    // Verify tapping "Saved Looks" action card navigates to ExploreScreen
    await tester.tap(find.text('Saved Looks'));
    await tester.pumpAndSettle();
    expect(find.text('Search makeup looks...'), findsOneWidget);

    // Pop back to Home
    final exploreBackBtn = find.byWidgetPredicate(
      (widget) => widget is GestureDetector && widget.child is Container,
    ).first;
    await tester.tap(exploreBackBtn);
    await tester.pumpAndSettle();
    expect(find.text('Your Beauty Studio'), findsOneWidget);
  });
}
