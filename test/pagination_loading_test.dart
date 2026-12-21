import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/presentation/widgets/gallery_skeleton.dart';
import 'package:nh_reader/presentation/widgets/pagination_bar.dart';

void main() {
  testWidgets('PaginationBar shows progress bar & loading label when loading',
      (tester) async {
    int selected = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: const GallerySkeletonGrid(itemCount: 4),
          bottomNavigationBar: PaginationBar(
            page: 2,
            numPages: 10,
            isLoading: true,
            onPageSelected: (p) => selected = p,
          ),
        ),
      ),
    );

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Loading p.2...'), findsOneWidget);

    await tester.tap(find.byTooltip('Next Page'));
    await tester.pump();
    expect(selected, 0);
  });

  testWidgets('PaginationBar triggers onPageSelected when idle', (tester) async {
    int selected = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: PaginationBar(
            page: 2,
            numPages: 10,
            isLoading: false,
            onPageSelected: (p) => selected = p,
          ),
        ),
      ),
    );

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('Page 2 / 10'), findsOneWidget);

    await tester.tap(find.byTooltip('Next Page'));
    await tester.pump();
    expect(selected, 3);
  });
}
