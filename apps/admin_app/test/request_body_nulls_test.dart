import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/data/api/models/change_status_dto.dart';
import 'package:irondost_admin/data/api/models/order_status.dart';

void main() {
  test('status change body leaves out unset optional fields', () {
    // The API rejects `code`/`reason` when they are present, even as null.
    final json = const ChangeStatusDto(status: OrderStatus.readyForDelivery)
        .toJson();

    expect(json.keys, <String>['status']);
  });
}
