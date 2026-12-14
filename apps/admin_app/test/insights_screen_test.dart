import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Map<String, Object?> _sampleInsightsJson({
  required String from,
  required String to,
}) {
  return <String, Object?>{
    'from': from,
    'to': to,
    'generatedAt': '2026-12-10T05:30:00.000Z',
    'customers': <String, Object?>{
      'newCustomers': 20,
      'activeCustomers': 35,
      'repeatCustomers': 14,
      'repeatRate': 0.4,
      'medianDaysBetweenOrders': 9,
      'lapsed': <String, Object?>{
        'days30': 8,
        'days60': 5,
        'days90': 3,
      },
    },
    'onTime': <String, Object?>{
      'pickup': <String, Object?>{'total': 20, 'onTime': 18, 'rate': 0.9},
      'delivery': <String, Object?>{'total': 16, 'onTime': 12, 'rate': 0.75},
      // Included in sample payload to prove partner rows/text are strictly omitted in UI.
      'partners': <Map<String, Object?>>[
        <String, Object?>{
          'driverId': 'drv-1',
          'name': 'Partner Ravi',
          'pickup': <String, Object?>{'total': 20, 'onTime': 18, 'rate': 0.9},
          'delivery': <String, Object?>{
            'total': 16,
            'onTime': 12,
            'rate': 0.75,
          },
        },
      ],
    },
    'localities': <Map<String, Object?>>[
      <String, Object?>{
        'pincode': '500034',
        'area': 'Banjara Hills',
        'orders': 18,
        'revenuePaise': 540000,
        'averageBasketPaise': 30000,
      },
    ],
    'funnel': <String, Object?>{
      'signedUp': 20,
      'savedAddress': 16,
      'placedOrder': 12,
      'delivered': 10,
      'secondOrder': 6,
    },
    'ratings': <String, Object?>{
      'count': 10,
      'averageStars': 4.6,
      'distribution': <int>[0, 1, 1, 3, 5],
      'partners': <Map<String, Object?>>[
        <String, Object?>{
          'driverId': 'drv-1',
          'name': 'Partner Ravi',
          'count': 10,
          'averageStars': 4.6,
        },
      ],
      'low': <Map<String, Object?>>[
        <String, Object?>{
          'orderId': 'ord-low-1',
          'orderNumber': 'ID00901',
          'stars': 2,
          'comment': 'Collar crease missed',
          'customerName': 'Meera Iyer',
          'createdAt': '2026-12-08T10:00:00.000Z',
        },
      ],
    },
  };
}

/// Widget tests for Insights (`/more/insights`).
///
/// Uses only pre-G38 imports so it compiles and fails RED on the pre-G38 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

  group('InsightsScreen', () {
    testWidgets(
      'renders all sections without partner text, updates query on range preset, and pages/navigates lapsed customers',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn(
          user: testAdminUser(role: Role.admin),
        );
        addTearDown(auth.dispose);

        final insightsQueries = <Map<String, String>>[];
        final lapsedQueries = <Map<String, String>>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/insights' && options.method == 'GET') {
            final qp = Map<String, String>.of(options.uri.queryParameters);
            insightsQueries.add(qp);
            return FakeHttpClientAdapter.json(
              _sampleInsightsJson(
                from: qp['from'] ?? '2026-11-11',
                to: qp['to'] ?? '2026-12-10',
              ),
            );
          }
          if (path == '/v1/admin/insights/lapsed' && options.method == 'GET') {
            final qp = Map<String, String>.of(options.uri.queryParameters);
            lapsedQueries.add(qp);
            final page = qp['page'] ?? '1';
            final days = qp['days'] ?? '30';
            if (days == '60') {
              return FakeHttpClientAdapter.json(<String, Object?>{
                'items': <Map<String, Object?>>[
                  <String, Object?>{
                    'id': 'cust-60',
                    'name': 'Deepak Sharma',
                    'phone': '+919876511111',
                    'orderCount': 4,
                    'lastOrderAt': '2026-09-25T08:00:00.000Z',
                    'lastOrderNumber': 'ID00710',
                    'lastOrderPincode': '500033',
                  },
                ],
                'page': 1,
                'pageSize': 20,
                'total': 1,
              });
            }
            if (page == '2') {
              return FakeHttpClientAdapter.json(<String, Object?>{
                'items': <Map<String, Object?>>[
                  <String, Object?>{
                    'id': 'cust-lapsed-2',
                    'name': 'Kavitha Menon',
                    'phone': '+919876522222',
                    'orderCount': 2,
                    'lastOrderAt': '2026-10-15T09:00:00.000Z',
                    'lastOrderNumber': 'ID00802',
                    'lastOrderPincode': '500034',
                  },
                ],
                'page': 2,
                'pageSize': 20,
                'total': 21,
              });
            }
            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'cust-lapsed-1',
                  'name': 'Ramesh Gupta',
                  'phone': '+919876533333',
                  'orderCount': 5,
                  'lastOrderAt': '2026-10-20T09:00:00.000Z',
                  'lastOrderNumber': 'ID00815',
                  'lastOrderPincode': '500034',
                },
              ],
              'page': 1,
              'pageSize': 20,
              'total': 21,
            });
          }
          if (path == '/v1/admin/customers/cust-lapsed-1' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'id': 'cust-lapsed-1',
              'phone': '+919876533333',
              'phoneVerified': true,
              'name': 'Ramesh Gupta',
              'email': null,
              'role': 'CUSTOMER',
              'isActive': true,
              'isProfileComplete': true,
              'offersPush': true,
              'createdAt': '2026-05-01T00:00:00.000Z',
              'referredBy': null,
            });
          }
          if (path == '/v1/admin/customers/cust-lapsed-1/addresses' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(<Object?>[]);
          }
          if (path == '/v1/admin/orders' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderPageJson(const <Map<String, Object?>>[]),
            );
          }
          if (path == '/v1/admin/dues' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': <Object?>[],
              'totalDuePaise': 0,
              'page': 1,
              'pageSize': 20,
              'total': 0,
            });
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.insights.path,
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
              routerProvider.overrideWithValue(router),
              istClockProvider.overrideWithValue(() => fixedUtc),
            ],
          ),
        );
        await tester.pumpAndSettle();

        // 1. Default 30-day range query in IST.
        expect(insightsQueries, isNotEmpty);
        expect(insightsQueries.first['from'], '2026-11-11');
        expect(insightsQueries.first['to'], '2026-12-10');

        // 2. All sections render: customers, orders, revenue, funnel, on-time, ratings, low ratings, localities, lapsed.
        expect(find.text('New customers'), findsOneWidget);
        expect(find.text('Active customers'), findsOneWidget);
        expect(find.text('14 ordered 2 or more times'), findsOneWidget);
        expect(find.text('40%'), findsOneWidget);
        expect(find.text('Median 9 days between orders'), findsOneWidget);
        expect(find.text('Orders in range'), findsOneWidget);
        expect(find.text('Revenue in range'), findsOneWidget);
        expect(find.text('₹5,400'), findsWidgets);
        expect(find.text('Sign-up funnel'), findsOneWidget);
        expect(find.text('Saved an address'), findsOneWidget);
        expect(find.text('On-time performance'), findsOneWidget);
        expect(find.text('90%'), findsWidgets);
        expect(find.text('18 of 20'), findsWidgets);
        expect(find.text('Ratings'), findsOneWidget);
        expect(find.text('4.6 ★'), findsWidgets);
        expect(find.text('Low ratings'), findsOneWidget);
        expect(find.text('ID00901'), findsOneWidget);
        expect(find.textContaining('Meera Iyer'), findsOneWidget);
        expect(find.textContaining('Collar crease missed'), findsOneWidget);
        expect(find.text('Localities'), findsOneWidget);
        expect(find.text('Banjara Hills'), findsOneWidget);
        expect(find.textContaining('Avg ₹300'), findsOneWidget);
        expect(find.text('30–59 days'), findsOneWidget);
        expect(find.text('60–89 days'), findsOneWidget);
        expect(find.text('90+ days'), findsOneWidget);

        // 3. Strictly zero partner text anywhere on screen.
        expect(find.textContaining('Partner Ravi'), findsNothing);
        final allVisibleTexts = tester
            .widgetList<Text>(find.byType(Text))
            .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
            .toList();
        for (final value in allVisibleTexts) {
          expect(
            value.toLowerCase().contains('partner'),
            isFalse,
            reason: 'Insights screen must not show partner text: "$value"',
          );
        }

        // 4. Tapping 7-day preset updates the insights query.
        final preset7 = find.byKey(
          const ValueKey<String>('insights-preset-7'),
        );
        await tester.ensureVisible(preset7);
        await tester.pumpAndSettle();
        await tester.tap(preset7);
        await tester.pumpAndSettle();
        expect(insightsQueries.last['from'], '2026-12-04');
        expect(insightsQueries.last['to'], '2026-12-10');

        // 5. Lapsed customers paging and days tab filter.
        expect(lapsedQueries.first['days'], '30');
        expect(lapsedQueries.first['page'], '1');
        await tester.scrollUntilVisible(
          find.text('Ramesh Gupta'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Ramesh Gupta'), findsOneWidget);

        final loadMoreLapsed = find.byKey(
          const ValueKey<String>('insights-lapsed-load-more'),
        );
        await tester.ensureVisible(loadMoreLapsed);
        await tester.pumpAndSettle();
        await tester.tap(loadMoreLapsed);
        await tester.pumpAndSettle();

        expect(lapsedQueries.last['page'], '2');
        expect(find.text('Kavitha Menon'), findsOneWidget);

        // Tap customer row -> navigates to CustomerDetailScreen.
        final customerRow = find.byKey(
          const ValueKey<String>('insights-lapsed-row-cust-lapsed-1'),
        );
        await tester.ensureVisible(customerRow);
        await tester.pumpAndSettle();
        await tester.tap(customerRow);
        await tester.pumpAndSettle();
        expect(find.byType(CustomerDetailScreen), findsOneWidget);
      },
    );
  });
}
