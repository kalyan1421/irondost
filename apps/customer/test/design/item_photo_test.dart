import 'dart:async';
import 'dart:io' as io;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/design/theme.dart';
import 'package:irondost_customer/design/widgets/item_photo.dart';
import 'package:irondost_customer/design/widgets/service_art.dart';

import '../flutter_test_config.dart';
import '../helpers.dart';

/// Hands out a stream that never answers, so the photo stays "loading" for the whole test.
class _NeverLoadsCacheManager implements BaseCacheManager {
  final _pending = StreamController<FileResponse>.broadcast();

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) => _pending.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  });

  testWidgets(
    'shows a neutral block, not the fallback illustration, while the photo is loading from a disk-cached image',
    (tester) async {
      const url = 'https://cdn.example/kurta.png';
      CachedNetworkImageProvider.defaultCacheManager =
          _NeverLoadsCacheManager();
      addTearDown(
        () => CachedNetworkImageProvider.defaultCacheManager =
            const OfflineTestCacheManager(),
      );

      await tester.pumpWidget(
        themed(
          const Scaffold(
            body: Center(
              child: ItemPhoto(name: 'Kurta', url: url, size: 52),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final cachedImage = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(cachedImage.imageUrl, url);
      expect(cachedImage.fadeInDuration, const Duration(milliseconds: 150));
      expect(
        cachedImage.memCacheWidth,
        (52 * tester.view.devicePixelRatio).round(),
      );
      // No drawing while the photo is on its way: a guessed drawing (Shorts showing trousers art) would flash and
      // then swap. A neutral surface-soft block holds the place instead.
      expect(find.byType(ServiceArtImage), findsNothing);
      expect(find.byKey(const Key('item-photo-loading')), findsOneWidget);
      final block = tester.widget<ColoredBox>(
        find.byKey(const Key('item-photo-loading')),
      );
      expect(block.color, IdColors.light.surfaceSoft);
    },
  );

  testWidgets(
    'keeps the fallback illustration visible when loading fails or url is blank',
    (tester) async {
      // The default test cache manager fails every download, like a broken link.
      await tester.pumpWidget(
        themed(
          const Scaffold(
            body: Column(
              children: [
                ItemPhoto(
                  name: 'Dupatta',
                  url: 'https://cdn.example/missing.png',
                ),
                ItemPhoto(name: 'Quilt / Comforter (double)', url: '   '),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final arts = tester
          .widgetList<ServiceArtImage>(find.byType(ServiceArtImage))
          .map((w) => w.art)
          .toList();
      expect(arts, [ServiceArt.saree, ServiceArt.washFold]);
      expect(tester.takeException(), isNull);
    },
  );

  test('ServiceArt.match maps rate-card items to distinct illustrations and shirt.svg has a visible outline', () {
    expect(ServiceArt.match('Shirt / T-shirt'), ServiceArt.shirt);
    expect(ServiceArt.match('Kurta / Kurti'), ServiceArt.shirt);
    expect(ServiceArt.match('Pyjama / Salwar / Leggings'), ServiceArt.trousers);
    expect(ServiceArt.match('Shorts / Nightwear'), ServiceArt.trousers);
    expect(ServiceArt.match('Saree, silk / pattu'), ServiceArt.saree);
    expect(ServiceArt.match('Lehenga, heavy work'), ServiceArt.saree);
    expect(ServiceArt.match('Dupatta'), ServiceArt.saree);
    expect(ServiceArt.match('Sherwani'), ServiceArt.dryClean);
    expect(ServiceArt.match('Jacket (not leather)'), ServiceArt.dryClean);
    expect(ServiceArt.match('Dress / Gown'), ServiceArt.dryClean);
    expect(ServiceArt.match('Quilt / Comforter (double)'), ServiceArt.washFold);
    expect(ServiceArt.match('Pillow cover'), ServiceArt.washFold);
    expect(ServiceArt.match('Sofa cover (per seat)'), ServiceArt.washFold);
    expect(ServiceArt.match('Carpet'), ServiceArt.carpets);
    expect(ServiceArt.match('wash-and-fold'), ServiceArt.washFold);
    expect(ServiceArt.match('wash-and-iron'), ServiceArt.ironing);
    expect(ServiceArt.match('dry-cleaning'), ServiceArt.dryClean);
    expect(ServiceArt.match('home-and-bulky'), ServiceArt.washFold);

    final shirtSvg = io.File('assets/illustrations/shirt.svg')
        .readAsStringSync();
    expect(shirtSvg, contains('stroke="#1F4FD1"'));
  });
}
