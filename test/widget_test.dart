import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reglam/main.dart';
import 'package:reglam/screens/scan_look_screen.dart';
import 'package:reglam/screens/saved_glams_screen.dart';
import 'package:reglam/screens/explore_screen.dart';

void main() {
  testWidgets('ReGlam initial UI smoke test and navigation verification', (WidgetTester tester) async {
    await tester.pumpWidget(const ReGlamApp());
    await tester.pumpAndSettle();

    // Verify Home screen action cards are present
    expect(find.byType(Image), findsWidgets);
    expect(find.text('Saved Glams'), findsOneWidget);
    expect(find.text('Scan Look'), findsOneWidget);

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
    expect(find.text('Saved Glams'), findsOneWidget);

    // Verify tapping "Scan Look" action card opens ScanLookScreen with smooth transition
    await tester.tap(find.text('Scan Look'));
    await tester.pumpAndSettle();
    expect(find.byType(ScanLookScreen), findsOneWidget);
    expect(find.text('Upload Any Makeup Look'), findsOneWidget);

    // Pop back to Home
    final backBtn = find.byWidgetPredicate(
      (widget) => widget is GestureDetector && widget.child is Container,
    ).first;
    await tester.tap(backBtn);
    await tester.pumpAndSettle();
    expect(find.text('Saved Glams'), findsOneWidget);

    // Verify tapping "Saved Glams" action card navigates to SavedGlamsScreen (empty state by default)
    await tester.tap(find.text('Saved Glams'));
    await tester.pumpAndSettle();
    expect(find.byType(SavedGlamsScreen), findsOneWidget);
    expect(find.text('No Saved Glams Yet'), findsOneWidget);
    expect(find.text('Explore Makeup Looks'), findsOneWidget);

    // Pop back to Home
    final glamsBackBtn = find.byWidgetPredicate(
      (widget) => widget is GestureDetector && widget.child is Container,
    ).first;
    await tester.tap(glamsBackBtn);
    await tester.pumpAndSettle();
    expect(find.text('Saved Glams'), findsOneWidget);

    // Verify tapping "Explore Makeup Looks" inside SavedGlamsScreen transitions forward to ExploreScreen
    await tester.tap(find.text('Saved Glams'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explore Makeup Looks'));
    await tester.pumpAndSettle();
    expect(find.byType(ExploreScreen), findsOneWidget);

    // Pop back from ExploreScreen to SavedGlamsScreen
    final exploreBack = find.byWidgetPredicate(
      (widget) => widget is GestureDetector && widget.child is Container,
    ).first;
    await tester.tap(exploreBack);
    await tester.pumpAndSettle();
    expect(find.byType(SavedGlamsScreen), findsOneWidget);

    // Pop back from SavedGlamsScreen to Home
    final glamsBackBtn2 = find.byWidgetPredicate(
      (widget) => widget is GestureDetector && widget.child is Container,
    ).first;
    await tester.tap(glamsBackBtn2);
    await tester.pumpAndSettle();
    expect(find.text('Saved Glams'), findsOneWidget);
  });
}
