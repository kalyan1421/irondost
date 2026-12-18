import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/phone.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/cart_bar.dart';
import '../../design/widgets/footer_inset.dart';
import '../../design/widgets/id_button.dart';
import '../../l10n/l10n.dart';
import '../basket/basket.dart';
import '../support/support.dart';
import 'catalogue.dart';
import 'catalogue_states.dart';
import 'item_row.dart';
import 'review_basket.dart';

/// Search across every service. A garment listed under two services shows both, labelled.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final prices = ref.watch(servicesProvider);
    final services = prices.value ?? const <CatalogCategoryDto>[];
    final query = _controller.text.trim().toLowerCase();
    final hits = [
      for (final category in services)
        for (final item in category.items)
          if (query.isEmpty || item.name.toLowerCase().contains(query))
            (category, item),
    ];
    final count = ref.watch(basketCountProvider);
    final estimate = ref.watch(basketEstimateProvider);

    return Scaffold(
      // Lists run on behind the floating cart button.
      extendBody: true,
      backgroundColor: context.plainPage,
      appBar: AppBar(
        backgroundColor: appBarFill(context.plainPage),
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.book),
        ),
        // Input height includes scaled line height, padding and its focus border.
        toolbarHeight:
            MediaQuery.textScalerOf(context).scale(IdType.bodyLg.lineHeight) +
            32,
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: IdSpace.s4),
          child: TextField( // token-ignore: the search bar, a bare field in the app bar
            controller: _controller,
            style: t.bodyLg,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: context.l10n.searchScreenHint,
              prefixIcon: Icon(
                LucideIcons.search,
                size: IdSize.iconMd,
                color: c.textMuted,
              ),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(LucideIcons.x, size: IdSize.iconMd),
                      tooltip: context.l10n.searchScreenClear,
                      onPressed: () => setState(_controller.clear),
                    ),
            ),
          ),
        ),
      ),
      body: prices.isLoading && !prices.hasValue
          ? const CatalogueLoading(showTabs: false)
          : prices.hasError && !prices.hasValue
          ? CatalogueFailure(
              failure: ApiFailure.from(prices.error!),
              onRetry: () => ref.invalidate(catalogProvider),
            )
          : prices.hasValue && services.isEmpty
          ? CatalogueEmpty(onRetry: () => ref.invalidate(catalogProvider))
          : hits.isEmpty && query.isNotEmpty
          ? _NoResults(
              query: _controller.text.trim(),
              services: services,
              onClear: () => setState(_controller.clear),
              onPick: (name) => setState(() => _controller.text = name),
            )
          : hits.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(IdSpace.s6),
              child: Text(
                context.l10n.searchScreenLoading,
                style: t.body.copyWith(color: c.textMuted),
                textAlign: TextAlign.center,
              ),
            )
          // Plain rows on the page, so the list simply grows with the results and scrolls under the header and
          // above the cart bar, instead of one card cut off mid-row.
          : Builder(builder: (bodyContext) => ListView.separated(
              key: const Key('search-results'),
              padding: FooterInset.padding(bodyContext, top: 0),
              itemCount: hits.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final (category, item) = hits[i];
                return ItemRow(
                  key: ValueKey('${category.id}/${item.id}'),
                  item: item,
                  categoryName: category.name,
                );
              },
            )),
      bottomNavigationBar: CartBar(
        quantityLabel: ref.watch(basketQuantityLabelProvider),
        count: count,
        totalPaise: estimate,
        onReview: () => reviewBasket(context, ref),
      ),
    );
  }
}

class _NoResults extends ConsumerWidget {
  const _NoResults({
    required this.query,
    required this.services,
    required this.onPick,
    required this.onClear,
  });

  final String query;
  final List<CatalogCategoryDto> services;
  final ValueChanged<String> onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final popular = <String>{
      for (final category in services)
        for (final item in category.items.take(2)) item.name,
    }.take(4).toList();
    final phone = Support.of(ref).phone;

    return ListView(
      padding: const EdgeInsets.all(IdSpace.s5),
      children: [
        Semantics(
          liveRegion: true,
          child: Column(
            children: [
              const SizedBox(height: IdSpace.s6),
              ExcludeSemantics(
                child: Icon(
                  LucideIcons.search,
                  size: IdSpace.s8,
                  color: c.textMuted,
                ),
              ),
              const SizedBox(height: IdSpace.s4),
              Text(
                context.l10n.searchScreenNoMatch(query),
                style: t.titleLg,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: IdSpace.s2),
              Text(
                context.l10n.searchScreenTryDifferent,
                style: t.bodyLg.copyWith(color: c.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: IdSpace.s4),
              IdButton.tonal(
                label: context.l10n.searchScreenClear,
                onPressed: onClear,
              ),
              const SizedBox(height: IdSpace.s2),
              IdButton.outline(
                label: context.l10n.searchScreenCall(IndianPhone.display(phone)),
                icon: LucideIcons.phone,
                onPressed: () => Support.dial(phone, context: context),
              ),
            ],
          ),
        ),
        if (popular.isNotEmpty) ...[
          const SizedBox(height: IdSpace.s8),
          Semantics(
            header: true,
            child: Text(
              context.l10n.searchScreenPopular,
              style: t.labelSm.copyWith(color: c.textMuted),
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          Wrap(
            spacing: IdSpace.s2,
            runSpacing: IdSpace.s2,
            children: [
              for (final name in popular)
                ActionChip(label: Text(name), onPressed: () => onPick(name)),
            ],
          ),
        ],
      ],
    );
  }
}
