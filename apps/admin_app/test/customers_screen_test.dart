import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Map<String, Object?> _customerListItemJson({
  String id = 'cust-1',
  String? phone = '+919876501234',
  String? name = 'Priya Nair',
  String? email = 'priya@example.com',
  bool isActive = true,
  bool isTest = false,
  int orderCount = 3,
  String? lastOrderAt = '2026-12-08T05:00:00.000Z',
}) {
  return <String, Object?>{
    'id': id,
    'phone': phone,
    'phoneVerified': phone != null,
    'name': name,
    'email': email,
    'role': 'CUSTOMER',
    'isActive': isActive,
    'isProfileComplete': name != null,
    'offersPush': true,
    'isTest': isTest,
    'createdAt': '2026-03-10T04:00:00.000Z',
    'orderCount': orderCount,
    'lastOrderAt': lastOrderAt,
  };
}

Map<String, Object?> _customerDetailJson({
  String id = 'cust-1',
  String? phone = '+919876501234',
  String? name = 'Priya Nair',
  String? email = 'priya@example.com',
  bool isActive = true,
  bool isTest = false,
}) {
  return <String, Object?>{
    'id': id,
    'phone': phone,
    'phoneVerified': phone != null,
    'name': name,
    'email': email,
    'role': 'CUSTOMER',
    'isActive': isActive,
    'isProfileComplete': name != null,
    'offersPush': true,
    'isTest': isTest,
    'createdAt': '2026-03-10T04:00:00.000Z',
    'referredBy': null,
  };
}

Map<String, Object?> _savedAddressJson({
  String id = 'addr-1',
  String label = 'Home',
  String houseNo = 'Flat 302',
  String? building = 'Palm Residency',
  String street = 'Road No 12',
  String? area = 'Banjara Hills',
  String? landmark = 'Near City Center',
  String city = 'Hyderabad',
  String state = 'Telangana',
  String pincode = '500034',
  double? latitude = 17.4126,
  double? longitude = 78.4482,
  bool isPrimary = true,
  bool serviceable = true,
}) {
  return <String, Object?>{
    'id': id,
    'label': label,
    'houseNo': houseNo,
    'building': building,
    'street': street,
    'area': area,
    'landmark': landmark,
    'city': city,
    'state': state,
    'pincode': pincode,
    'latitude': latitude,
    'longitude': longitude,
    'isPrimary': isPrimary,
    'formatted': '$houseNo, $street, $city $pincode',
    'serviceable': serviceable,
    'notServiceableReason': serviceable ? null : 'PINCODE_NOT_SERVED',
  };
}

/// Widget tests for Customers list (`/more/customers`) and Customer detail (`/more/customers/:id`).
///
/// Uses only pre-G36 imports so it compiles and executes RED on the pre-G36 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

  group('CustomersScreen and CustomerDetailScreen', () {
    testWidgets(
      'debounces search and validates +91 phone when adding a customer',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final searchQueries = <String?>[];
        Map<String, Object?>? createdCustomerBody;

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/customers' && options.method == 'GET') {
            searchQueries.add(options.uri.queryParameters['search']);
            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': <Map<String, Object?>>[_customerListItemJson()],
              'page': 1,
              'pageSize': 25,
              'total': 1,
            });
          }
          if (path == '/v1/admin/customers' && options.method == 'POST') {
            createdCustomerBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            return FakeHttpClientAdapter.json(<String, Object?>{
              'id': 'cust-created-1',
              'phone': createdCustomerBody!['phone'],
              'phoneVerified': false,
              'name': createdCustomerBody!['name'],
              'email': createdCustomerBody!['email'],
              'role': 'CUSTOMER',
              'isActive': true,
              'isProfileComplete': true,
              'offersPush': true,
              'createdAt': '2026-12-10T06:00:00.000Z',
            }, statusCode: 201);
          }
          if (path == '/v1/admin/customers/cust-created-1' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              _customerDetailJson(
                id: 'cust-created-1',
                phone: '+919876543219',
                name: 'Rohit Verma',
                email: null,
              ),
            );
          }
          if (path == '/v1/admin/customers/cust-created-1/addresses' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(const <Object?>[]);
          }
          if (path == '/v1/admin/orders' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderPageJson(const <Map<String, Object?>>[]),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.customers.path,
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

        // Initial load has no search parameter.
        expect(searchQueries, <String?>[null]);
        expect(find.text('Priya Nair'), findsOneWidget);

        // Typing is debounced (no request at 150 ms; fires after 300 ms).
        searchQueries.clear();
        final searchField = find.byKey(
          const ValueKey<String>('customers-search-input'),
        );
        await tester.enterText(searchField, 'Pr');
        await tester.pump(const Duration(milliseconds: 100));
        await tester.enterText(searchField, 'Priya');
        await tester.pump(const Duration(milliseconds: 150));
        expect(searchQueries, isEmpty);

        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
        expect(searchQueries, <String?>['Priya']);

        // Open shared Add customer dialog -> validates +91 phone.
        await tester.tap(
          find.byKey(const ValueKey<String>('customers-add-button')),
        );
        await tester.pumpAndSettle();

        final phoneInput = find.byKey(
          const ValueKey<String>('new-customer-phone-input'),
        );
        final nameInput = find.byKey(
          const ValueKey<String>('new-customer-name-input'),
        );
        final saveBtn = find.byKey(
          const ValueKey<String>('new-customer-save-button'),
        );

        await tester.enterText(nameInput, 'Rohit Verma');
        // Invalid non-Indian mobile (starts with 5 / too short) keeps save disabled.
        await tester.enterText(phoneInput, '5123456789');
        await tester.pump();
        expect(tester.widget<FilledButton>(saveBtn).onPressed, isNull);
        expect(
          find.text('Enter a valid 10-digit Indian mobile number.'),
          findsOneWidget,
        );

        // Valid 10-digit Indian mobile normalizes to +91XXXXXXXXXX.
        await tester.enterText(phoneInput, '98765 43219');
        await tester.pump();
        expect(tester.widget<FilledButton>(saveBtn).onPressed, isNotNull);

        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(createdCustomerBody, <String, Object?>{
          'phone': '+919876543219',
          'name': 'Rohit Verma',
        });
        expect(router.state.uri.path, '/more/customers/cust-created-1');
      },
    );

    testWidgets(
      'customer detail shows orders and dues, edit sends only changed fields, address add/edit/delete send right bodies, and delete requires confirm',
      (tester) async {
        tester.view
          ..physicalSize = const Size(430 * 3, 932 * 3)
          ..devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);

        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        var currentName = 'Priya Nair';
        var currentActive = true;
        final patchCustomerBodies = <Map<String, Object?>>[];
        Map<String, Object?>? addedAddressBody;
        Map<String, Object?>? updatedAddressBody;
        final deletedAddressIds = <String>[];
        var deleteCustomerCalls = 0;

        final addresses = <Map<String, Object?>>[
          _savedAddressJson(
            id: 'addr-1',
            label: 'Home',
            houseNo: 'Flat 302',
            building: 'Palm Residency',
            street: 'Road No 12',
            area: 'Banjara Hills',
            landmark: 'Near City Center',
            city: 'Hyderabad',
            state: 'Telangana',
            pincode: '500034',
            latitude: 17.4126,
            longitude: 78.4482,
            isPrimary: true,
          ),
        ];

        final dueOrder = testOrderJson(
          id: 'ord-cust-due',
          orderNumber: 'ID00810',
          status: 'DELIVERED',
          totalPaise: 24000,
          paidPaise: 10000,
          amountDuePaise: 14000,
          dueState: 'DUE_AFTER_DELIVERY',
          paymentStatus: 'PARTIALLY_PAID',
          allowedNextStatuses: const <String>[],
        );

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/customers' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': const <Object?>[],
              'page': 1,
              'pageSize': 25,
              'total': 0,
            });
          }
          if (path == '/v1/admin/customers/cust-1' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              _customerDetailJson(
                id: 'cust-1',
                name: currentName,
                phone: '+919876501234',
                email: 'priya@example.com',
                isActive: currentActive,
              ),
            );
          }
          if (path == '/v1/admin/customers/cust-1' &&
              options.method == 'PATCH') {
            final body =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            patchCustomerBodies.add(body);
            if (body.containsKey('name')) {
              currentName = body['name'] as String;
            }
            if (body.containsKey('isActive')) {
              currentActive = body['isActive'] as bool;
            }
            return FakeHttpClientAdapter.json(<String, Object?>{
              'id': 'cust-1',
              'phone': '+919876501234',
              'phoneVerified': true,
              'name': currentName,
              'email': 'priya@example.com',
              'role': 'CUSTOMER',
              'isActive': currentActive,
              'isProfileComplete': true,
              'offersPush': true,
              'createdAt': '2026-03-10T04:00:00.000Z',
            });
          }
          if (path == '/v1/admin/customers/cust-1' &&
              options.method == 'DELETE') {
            deleteCustomerCalls++;
            return FakeHttpClientAdapter.json(null, statusCode: 204);
          }
          if (path == '/v1/admin/customers/cust-1/addresses' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              List<Map<String, Object?>>.of(addresses),
            );
          }
          if (path == '/v1/admin/customers/cust-1/addresses' &&
              options.method == 'POST') {
            addedAddressBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            final created = _savedAddressJson(
              id: 'addr-2',
              label: (addedAddressBody!['label'] as String?) ?? 'Work',
              houseNo: addedAddressBody!['houseNo'] as String,
              building: addedAddressBody!['building'] as String?,
              street: addedAddressBody!['street'] as String,
              area: addedAddressBody!['area'] as String?,
              landmark: addedAddressBody!['landmark'] as String?,
              city: addedAddressBody!['city'] as String,
              state: addedAddressBody!['state'] as String,
              pincode: addedAddressBody!['pincode'] as String,
              latitude: (addedAddressBody!['latitude'] as num?)?.toDouble(),
              longitude: (addedAddressBody!['longitude'] as num?)?.toDouble(),
              isPrimary: addedAddressBody!['isPrimary'] == true,
            );
            addresses.add(created);
            return FakeHttpClientAdapter.json(created, statusCode: 201);
          }
          if (path == '/v1/admin/customers/cust-1/addresses/addr-2' &&
              options.method == 'PATCH') {
            updatedAddressBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            final idx = addresses.indexWhere((a) => a['id'] == 'addr-2');
            final updated = _savedAddressJson(
              id: 'addr-2',
              label: updatedAddressBody!['label'] as String,
              houseNo: updatedAddressBody!['houseNo'] as String,
              building:
                  (updatedAddressBody!['building'] as String?)?.isEmpty ?? true
                  ? null
                  : updatedAddressBody!['building'] as String?,
              street: updatedAddressBody!['street'] as String,
              city: updatedAddressBody!['city'] as String,
              state: updatedAddressBody!['state'] as String,
              pincode: updatedAddressBody!['pincode'] as String,
              isPrimary: updatedAddressBody!['isPrimary'] == true,
            );
            if (idx >= 0) addresses[idx] = updated;
            return FakeHttpClientAdapter.json(updated);
          }
          if (path == '/v1/admin/customers/cust-1/addresses/addr-2' &&
              options.method == 'DELETE') {
            deletedAddressIds.add('addr-2');
            addresses.removeWhere((a) => a['id'] == 'addr-2');
            return FakeHttpClientAdapter.json(null, statusCode: 204);
          }
          if (path == '/v1/admin/orders' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': <Map<String, Object?>>[dueOrder],
              'page': 1,
              'pageSize': 10,
              'total': 1,
            });
          }
          if (path == '/v1/admin/orders/ord-cust-due' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(dueOrder);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: '/more/customers/cust-1',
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

        // Shows profile, dues (₹140 due on ID00810), addresses, and orders.
        expect(find.text('Priya Nair'), findsWidgets);
        expect(find.text('priya@example.com'), findsOneWidget);
        expect(find.text('ID00810'), findsWidgets);
        expect(find.textContaining('₹140'), findsWidgets);

        // 1. Edit profile -> change ONLY name -> PATCH sends ONLY {"name": "Priya Sharma"}.
        await tester.tap(
          find.byKey(const ValueKey<String>('customer-edit-profile-button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('edit-customer-name-input')),
          'Priya Sharma',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('edit-customer-save-button')),
        );
        await tester.pumpAndSettle();

        expect(patchCustomerBodies.last, <String, Object?>{
          'name': 'Priya Sharma',
        });
        expect(find.text('Priya Sharma'), findsWidgets);

        // 2. Edit profile -> toggle ONLY Active off (suspend) -> PATCH sends ONLY {"isActive": false}.
        await tester.tap(
          find.byKey(const ValueKey<String>('customer-edit-profile-button')),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('edit-customer-active-switch')),
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('edit-customer-save-button')),
        );
        await tester.pumpAndSettle();

        expect(patchCustomerBodies.last, <String, Object?>{'isActive': false});

        // 3. Add address -> sends CreateAddressDto.
        final addAddrBtn = find.byKey(
          const ValueKey<String>('customer-add-address-button'),
        );
        // The "customer updated" snack bar sits over the bottom of the list; dismiss it like a user would wait it out.
        ScaffoldMessenger.of(tester.element(addAddrBtn)).clearSnackBars();
        await tester.pumpAndSettle();
        await tester.ensureVisible(addAddrBtn);
        await tester.tap(addAddrBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Work'));
        await tester.pump();
        await tester.enterText(
          find.byKey(const ValueKey<String>('new-address-house-input')),
          'Suite 401',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('new-address-street-input')),
          'Hitech City Main Rd',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('new-address-pincode-input')),
          '500081',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('new-address-save-button')),
        );
        await tester.pumpAndSettle();

        expect(addedAddressBody, <String, Object?>{
          'label': 'Work',
          'houseNo': 'Suite 401',
          'street': 'Hitech City Main Rd',
          'city': 'Hyderabad',
          'state': 'Telangana',
          'pincode': '500081',
          'isPrimary': false,
        });

        // 4. Edit address -> sends UpdateAddressDto.
        final editAddrBtn = find.byKey(
          const ValueKey<String>('customer-address-edit-addr-2'),
        );
        await tester.ensureVisible(editAddrBtn);
        await tester.tap(editAddrBtn);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('new-address-house-input')),
          'Suite 502',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('new-address-save-button')),
        );
        await tester.pumpAndSettle();

        expect(updatedAddressBody!['label'], 'Work');
        expect(updatedAddressBody!['houseNo'], 'Suite 502');
        expect(updatedAddressBody!['street'], 'Hitech City Main Rd');
        expect(updatedAddressBody!['pincode'], '500081');

        // 5. Delete address -> requires confirmation and calls DELETE.
        final delAddrBtn = find.byKey(
          const ValueKey<String>('customer-address-delete-addr-2'),
        );
        await tester.ensureVisible(delAddrBtn);
        await tester.tap(delAddrBtn);
        await tester.pumpAndSettle();

        expect(deletedAddressIds, isEmpty);
        await tester.tap(
          find.byKey(const ValueKey<String>('customer-address-delete-confirm')),
        );
        await tester.pumpAndSettle();
        expect(deletedAddressIds, <String>['addr-2']);

        // 6. Tapping an order row on Customer detail opens OrderDetailScreen.
        final orderRow = find.byKey(
          const ValueKey<String>('customer-order-ord-cust-due'),
        );
        await tester.ensureVisible(orderRow);
        await tester.tap(orderRow);
        await tester.pumpAndSettle();
        expect(find.byType(OrderDetailScreen), findsOneWidget);

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // 7. Delete customer account -> requires confirm (Cancel sends no DELETE; Confirm sends DELETE).
        final deleteCustBtn = find.byKey(
          const ValueKey<String>('customer-delete-button'),
        );
        await tester.ensureVisible(deleteCustBtn);
        await tester.tap(deleteCustBtn);
        await tester.pumpAndSettle();

        expect(deleteCustomerCalls, 0);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(deleteCustomerCalls, 0);

        await tester.tap(deleteCustBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('customer-delete-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(deleteCustomerCalls, 1);
        expect(router.state.uri.path, '/more/customers');
      },
    );
  });
}
