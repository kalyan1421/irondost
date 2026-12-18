import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/issues/issues.dart';
import 'package:irondost_customer/features/orders/order_detail_screen.dart';
import 'package:irondost_customer/features/orders/order_milestones.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/orders/rating_card.dart';
import 'package:irondost_customer/features/support/support.dart';

import '../helpers.dart';
import 'review_prompt_test.dart' show FakeIssues, FakeStoreReview;

class FakeRatings implements OrderRatingRepository {
  final saved = <(String, int, String?)>[];
  final savedTags = <List<RatingTag>>[];
  ApiFailure? failure;

  @override
  Future<OrderRatingDto> rate(String orderId, {required int stars, String? comment, List<RatingTag> tags = const []}) async {
    if (failure != null) throw failure!;
    saved.add((orderId, stars, comment));
    savedTags.add(tags);
    return OrderRatingDto(stars: stars, comment: comment, tags: tags, createdAt: DateTime.utc(2026, 10, 5), updatedAt: DateTime.utc(2026, 10, 5));
  }
}

void main() {
  final rateable = testOrder(status: OrderStatus.delivered, deliveredAt: DateTime.utc(2026, 10, 4, 13), canRate: true);

  test('the card shows for a delivered, unrated order the API still takes a rating for', () {
    expect(showRatingCard(rateable), isTrue);
    expect(showRatingCard(testOrder(status: OrderStatus.delivered, canRate: false)), isFalse);
    expect(showRatingCard(testOrder(status: OrderStatus.processing, canRate: true)), isFalse);
    final rated = OrderRatingDto(stars: 5, comment: null, tags: const [], createdAt: DateTime.utc(2026), updatedAt: DateTime.utc(2026));
    expect(showRatingCard(testOrder(status: OrderStatus.delivered, canRate: true, rating: rated)), isFalse);
  });

  test('a low rating prefills Report a problem as a quality complaint', () {
    expect(ratingReportText(2, '  Collar still creased '), 'Rated 2★: Collar still creased');
    expect(ratingReportText(3, null), 'Rated 3★');
    expect(
      ratingReportText(2, 'Collar', tags: [RatingTag.stainLeft, RatingTag.valueLate]),
      'Rated 2★: Stain left, Late. Collar',
    );
    final link = Uri.parse(reportAfterRating('o-1', 'Rated 2★: Collar & cuffs'));
    expect(link.path, Routes.report('o-1'));
    expect(link.queryParameters, {'category': 'QUALITY', 'text': 'Rated 2★: Collar & cuffs'});
  });

  group('on the order page', () {
    late FakeRatings ratings;
    late FakeStoreReview review;
    late FakeIssues issues;
    late GoRouter router;

    Future<void> pump(WidgetTester tester, {String query = ''}) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 1400 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      ratings = FakeRatings();
      review = FakeStoreReview();
      issues = FakeIssues();
      final repo = FakeOrderRepository()..orders[rateable.id] = rateable;
      router = GoRouter(
        initialLocation: '${Routes.order(rateable.id)}$query',
        routes: [
          GoRoute(path: Routes.orderDetail, builder: (_, s) => OrderDetailScreen(orderId: s.pathParameters['id']!)),
          GoRoute(path: Routes.reportProblem, builder: (_, s) => Text('REPORT ${s.uri.queryParameters['category']} ${s.uri.queryParameters['text']}')),
        ],
      );
      await tester.pumpWidget(themedRouter(router, overrides: [
        orderRepositoryProvider.overrideWithValue(repo),
        orderRatingRepositoryProvider.overrideWithValue(ratings),
        storeReviewProvider.overrideWithValue(review),
        issueRepositoryProvider.overrideWithValue(issues),
        ...await basketOverrides(),
      ]));
      await tester.pumpAndSettle();
    }

    testWidgets('5★ saves and asks the store for its rating sheet', (tester) async {
      await pump(tester);
      expect(find.text('How did we do?'), findsOneWidget);
      expect(find.text('Submit rating'), findsNothing);

      await tester.tap(find.byTooltip('Rate 5 stars'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'Crisp shirts');
      await tester.tap(find.text('Submit rating'));
      await tester.pumpAndSettle();

      expect(ratings.saved, [('o-1', 5, 'Crisp shirts')]);
      expect(find.text('Thanks for rating this order.'), findsOneWidget);
      expect(review.requested, 1);
      expect(find.textContaining('REPORT'), findsNothing);
    });

    testWidgets('2★ saves, then opens Report a problem prefilled, and does not ask for a store rating', (tester) async {
      await pump(tester);
      await tester.tap(find.byTooltip('Rate 2 stars'));
      await tester.pump();
      expect(find.text('What went wrong? (optional)'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Collar still creased');
      await tester.tap(find.text('Submit rating'));
      await tester.pumpAndSettle();

      expect(ratings.saved, [('o-1', 2, 'Collar still creased')]);
      expect(find.text('REPORT QUALITY Rated 2★: Collar still creased'), findsOneWidget);
      expect(review.requested, 0);
    });

    testWidgets('chips follow the stars, and only the ones for the final stars are sent', (tester) async {
      await pump(tester);
      await tester.tap(find.byTooltip('Rate 5 stars'));
      await tester.pump();
      expect(find.text('On time'), findsOneWidget);
      expect(find.text('Stain left'), findsNothing);
      await tester.tap(find.text('On time'));
      await tester.pump();

      await tester.tap(find.byTooltip('Rate 2 stars'));
      await tester.pump();
      expect(find.text('On time'), findsNothing);
      await tester.tap(find.text('Stain left'));
      await tester.pump();
      await tester.tap(find.text('Submit rating'));
      await tester.pumpAndSettle();

      expect(ratings.savedTags, [
        [RatingTag.stainLeft],
      ]);
      expect(find.text('REPORT QUALITY Rated 2★: Stain left'), findsOneWidget);
    });

    testWidgets('a closed rating window says so and stays on the page', (tester) async {
      await pump(tester);
      ratings.failure = const ApiFailure(ApiFailureKind.rejected, statusCode: 409, code: 'RATING_CLOSED');
      await tester.tap(find.byTooltip('Rate 4 stars'));
      await tester.pump();
      await tester.tap(find.text('Submit rating'));
      await tester.pumpAndSettle();
      expect(find.text('Ratings close 14 days after delivery.'), findsOneWidget);
      expect(review.requested, 0);
    });

    testWidgets('?rate=1 opens with the rating card in view', (tester) async {
      await pump(tester, query: '?rate=1');
      expect(find.text('How did we do?').hitTestable(), findsOneWidget);
    });
  });

  testWidgets('a rated order shows its stars instead of the card', (tester) async {
    final rated = testOrder(
      status: OrderStatus.delivered,
      deliveredAt: DateTime.utc(2026, 10, 4, 13),
      canRate: true,
      rating: OrderRatingDto(stars: 4, comment: null, tags: const [], createdAt: DateTime.utc(2026, 10, 5), updatedAt: DateTime.utc(2026, 10, 5)),
    );
    final repo = FakeOrderRepository()..orders[rated.id] = rated;
    final router = testRouter({Routes.orderDetail: () => const _Detail()}, initial: Routes.order(rated.id));
    await tester.pumpWidget(themedRouter(router, overrides: [orderRepositoryProvider.overrideWithValue(repo), ...await basketOverrides()]));
    await tester.pumpAndSettle();
    expect(find.text('How did we do?'), findsNothing);
    expect(find.byType(RatedLine), findsOneWidget);
    expect(find.descendant(of: find.byType(RatedLine), matching: find.byIcon(Icons.star_rounded)), findsNWidgets(4));
    // 4★ is not a complaint: no WhatsApp offer.
    expect(find.text('Tell us on WhatsApp'), findsNothing);
  });

  testWidgets('a low rating offers WhatsApp with the order, the stars and the tags typed in', (tester) async {
    final rated = testOrder(
      status: OrderStatus.delivered,
      deliveredAt: DateTime.utc(2026, 10, 4, 13),
      canRate: true,
      rating: OrderRatingDto(stars: 2, comment: null, tags: const [RatingTag.stainLeft, RatingTag.valueLate], createdAt: DateTime.utc(2026, 10, 5), updatedAt: DateTime.utc(2026, 10, 5)),
    );
    final repo = FakeOrderRepository()..orders[rated.id] = rated;
    final opened = <Uri>[];
    final router = testRouter({Routes.orderDetail: () => const _Detail()}, initial: Routes.order(rated.id));
    await tester.pumpWidget(themedRouter(router, overrides: [
      orderRepositoryProvider.overrideWithValue(repo),
      supportLauncherProvider.overrideWithValue((uri) async {
        opened.add(uri);
        return true;
      }),
      ...await basketOverrides(),
    ]));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tell us on WhatsApp'));
    await tester.tap(find.text('Tell us on WhatsApp'));
    await tester.pump();
    expect(opened.single.host, 'wa.me');
    expect(opened.single.queryParameters['text'], 'Order ${rated.orderNumber}: I rated it 2★ (stain left, late). ');
  });
}

class _Detail extends StatelessWidget {
  const _Detail();

  @override
  Widget build(BuildContext context) => OrderDetailScreen(orderId: GoRouterState.of(context).pathParameters['id']!);
}
