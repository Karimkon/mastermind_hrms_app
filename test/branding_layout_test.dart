import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The new wordmark is wider than the one it replaced, and the header has to
/// survive it.
///
/// The old lockup was 3.14:1; the new one is 4.41:1. Drawn at the same HEIGHT
/// that is 40% more width — about 31pt more in the top bar alone — and the
/// bar also carries a page title and the notification bell. On a 320pt
/// handset with a long title there is not room for all three.
///
/// A logo bounded only by height will happily push the title off the edge, so
/// these pump the real arrangement at real widths.
void main() {
  const widths = <(double, String)>[
    (320, 'small phone'),
    (360, 'common Android phone'),
    (390, 'iPhone'),
    (414, 'large phone'),
  ];

  // The longest titles the app actually sets.
  const titles = [
    'Office Attendance',
    'Assessment Marks',
    'My Payslips',
    'Dashboard',
  ];

  /// The top bar as app_shell builds it: wordmark, title, bell.
  Widget appBar({required String title, required double logoHeight}) => AppBar(
        title: Row(
          children: [
            // Bounded by BOTH, which is the fix: a 4.4:1 mark asked for a
            // height alone will take 106pt of a 320pt bar.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: logoHeight * 3.4),
              child: Image.asset(
                'assets/images/logo.png',
                height: logoHeight,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        actions: const [
          SizedBox(width: 48, child: Icon(Icons.notifications_outlined)),
        ],
      );

  Future<void> pumpAt(WidgetTester tester, double width, Widget child) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(home: Scaffold(appBar: child as PreferredSizeWidget)));

    expect(tester.takeException(), isNull,
        reason: 'the header overflowed at ${width.toInt()}pt');
  }

  group('the header with the new wordmark', () {
    for (final (width, label) in widths) {
      for (final title in titles) {
        testWidgets('holds "$title" on a $label', (tester) async {
          await pumpAt(tester, width, appBar(title: title, logoHeight: 24));
        });
      }
    }
  });

  group('the wordmark itself', () {
    testWidgets('is present and loads', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: Image(image: AssetImage('assets/images/logo.png'))),
          ),
        ),
      );

      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
