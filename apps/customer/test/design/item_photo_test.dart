import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/design/widgets/item_photo.dart';
import 'package:irondost_customer/design/widgets/service_art.dart';

import '../helpers.dart';

void main() {
  testWidgets('without a photo it shows the item drawing', (tester) async {
    await tester.pumpWidget(themed(const ItemPhoto(name: 'Shirt / T-shirt')));
    expect(find.byType(ServiceArtImage), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('with a photo it loads the image, sized to the box', (
    tester,
  ) async {
    await tester.pumpWidget(
      themed(
        const Center(
          child: ItemPhoto(
            name: 'Shirt / T-shirt',
            url: 'https://example.test/shirt.webp',
            size: 52,
          ),
        ),
      ),
    );
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<ResizeImage>());
    expect(tester.getSize(find.byType(ItemPhoto)), const Size(52, 52));
  });
}
