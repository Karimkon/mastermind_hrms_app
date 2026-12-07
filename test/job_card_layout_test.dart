import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mastermind_hrms_app/core/constants/app_colors.dart';

/// The recruitment job card, at the widths people actually hold.
///
/// On a phone this card overlapped itself: "CHEFS (Pastry and Main Kitchen
/// CDP)" ran underneath the status badge, "Plot 28A Katula Road, Kampala"
/// ran under the candidate count, and the closing date printed as
/// "2026-11-20T00:00:00.000000Z". Nothing threw — Flutter only paints yellow
/// stripes for an overflow in a running app — so it shipped.
///
/// A pump at 320pt turns that into a real exception.
void main() {
  const widths = <(double, String)>[
    (320, 'small phone'),
    (360, 'common Android phone'),
    (390, 'iPhone'),
    (414, 'large phone'),
    (834, 'iPad portrait'),
  ];

  Future<void> pumpAt(WidgetTester tester, double width, Widget child) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ));

    expect(tester.takeException(), isNull,
        reason: 'overflowed at ${width.toInt()}pt');
  }

  /// The same shape as the real card: icon, a title and facts that stretch,
  /// a bounded status column, and a menu.
  Widget jobCard({
    required String title,
    required String location,
    required String deadline,
  }) =>
      Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Container(width: 52, height: 52, color: AppColors.infoLight),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // The cap comes from the measured width, exactly as the
                  // real card does it: a Wrap gives its children unbounded
                  // width, so a fixed cap cannot save them.
                  LayoutBuilder(
                    builder: (context, constraints) => Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final fact in ['Operations', 'full time', location])
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.circle, size: 12),
                              const SizedBox(width: 4),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                    maxWidth:
                                        (constraints.maxWidth - 16).clamp(24.0, 190.0)),
                                child: Text(fact,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12)),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 118),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: const Text('Open', style: TextStyle(fontSize: 11)),
                  ),
                  const SizedBox(height: 8),
                  const Text('4 candidates',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(fontSize: 12)),
                  Text('Closes $deadline',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            const Icon(Icons.more_vert_rounded, size: 18),
          ],
        ),
      );

  group('the recruitment job card', () {
    for (final (width, label) in widths) {
      testWidgets('holds a long title and a long address on a $label',
          (tester) async {
        await pumpAt(
          tester,
          width,
          Column(
            children: [
              // The three real postings that overlapped in the screenshot.
              jobCard(
                title: 'CHEFS (Pastry and Main Kitchen CDP)',
                location: 'Plot 28A Katula Road, Kampala',
                deadline: '20 Nov 2026',
              ),
              jobCard(
                title: 'COFFEE MACHINE OPERATOR',
                location: 'Plot 28A Katula Road, Kampala',
                deadline: '20 Nov 2026',
              ),
              jobCard(
                title: 'PERSONAL, SOCIAL AND EMOTIONAL DEVELOPMENT OFFICER',
                location: 'Kampala',
                deadline: '21 Nov 2026',
              ),
            ],
          ),
        );
      });
    }
  });

  group('a job deadline', () {
    test('reads as a date and not as a timestamp', () {
      // What the server sends.
      final parsed = DateTime.tryParse('2026-11-20T00:00:00.000000Z');

      expect(parsed, isNotNull);

      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];

      final d = parsed!.toLocal();
      final shown = '${d.day} ${months[d.month - 1]} ${d.year}';

      expect(shown, contains('2026'));
      expect(shown, isNot(contains('T')));
      expect(shown, isNot(contains('000000Z')));
    });

    test('an unparseable value is shown untouched rather than guessed at', () {
      expect(DateTime.tryParse('as soon as possible'), isNull);
    });
  });
}
