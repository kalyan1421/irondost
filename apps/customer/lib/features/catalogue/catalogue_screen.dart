import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/cart_bar.dart';
import '../../design/widgets/care_note.dart';
import '../../design/widgets/footer_inset.dart';
import '../../design/widgets/surfaces.dart';
import '../../design/widgets/service_visual.dart';
import '../../l10n/l10n.dart';
import '../basket/basket.dart';
import 'catalogue.dart';
import 'catalogue_states.dart';
import 'item_row.dart';
import 'review_basket.dart';

/// "Choose items": one tab per service (Ironing, Wash & iron, Dry cleaning), prices and the
/// add/stepper control, and the cart bar once something is in the basket.
///
/// [service] is a category slug from Home; it picks the first tab.
class CatalogueScreen extends ConsumerStatefulWidget {
  const CatalogueScreen({super.key, this.service});

  final String? service;

  @override
  ConsumerState<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends ConsumerState<CatalogueScreen> {
  String? _selectedSlug;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final services = ref.watch(servicesProvider);
    final count = ref.watch(basketCountProvider);
    final estimate = ref.watch(basketEstimateProvider);

    final list = services.value;
    final selected = list == null || list.isEmpty
        ? null
        : list.firstWhere(
            (c) => c.slug == (_selectedSlug ?? widget.service),
            orElse: () => list.first,
          );

    return Scaffold(
      // Lists run on behind the floating cart button.
      extendBody: true,
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.home),
        ),
        title: Text(context.l10n.catalogueScreenTitle, style: t.titleLg),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.search),
            tooltip: context.l10n.catalogueScreenSearch,
            onPressed: () => context.push(Routes.bookSearch),
          ),
        ],
        // The service chips are part of the pinned header, so the price list scrolls cleanly beneath both.
        bottom: selected == null
            ? null
            : _ServiceTabs(
                services: list!,
                selected: selected,
                onSelect: (c) => setState(() => _selectedSlug = c.slug),
              ),
      ),
      body: services.when(
        loading: () => const CatalogueLoading(),
        error: (e, _) => CatalogueFailure(
          failure: ApiFailure.from(e),
          onRetry: () => ref.invalidate(catalogProvider),
        ),
        data: (_) => selected == null
            ? CatalogueEmpty(onRetry: () => ref.invalidate(catalogProvider))
            // Keyed by service: each service's list starts at its top, not where the last one was scrolled to.
            : _Items(key: ValueKey(selected.id), category: selected),
      ),
      bottomNavigationBar: CartBar(
        quantityLabel: ref.watch(basketQuantityLabelProvider),
        count: count,
        totalPaise: estimate,
        onReview: () => reviewBasket(context, ref),
      ),
    );
  }
}

class _ServiceTabs extends StatelessWidget implements PreferredSizeWidget {
  const _ServiceTabs({
    required this.services,
    required this.selected,
    required this.onSelect,
  });

  final List<CatalogCategoryDto> services;
  final CatalogCategoryDto selected;
  final ValueChanged<CatalogCategoryDto> onSelect;

  static const double _height = 64;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    // The last chip fades out at the right edge, so a cut-off chip reads as "scroll for more".
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        colors: [c.text, c.text, c.text.withValues(alpha: 0)],
        stops: [0, (1 - IdSpace.s8 / bounds.width).clamp(0, 1), 1],
      ).createShader(bounds),
      child: SizedBox(
        height: _height,
        child: ListView.separated(
          key: const Key('service-tabs'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s5,
            IdSpace.s2,
            IdSpace.s8,
            IdSpace.s2,
          ),
          itemCount: services.length,
          separatorBuilder: (_, _) => const SizedBox(width: IdSpace.s2),
          itemBuilder: (_, i) {
            final category = services[i];
            final on = category.id == selected.id;
            return Semantics(
              button: true,
              selected: on,
              label: category.name,
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(IdRadius.full),
                onTap: () => onSelect(category),
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: IdSize.touchTarget,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: IdSpace.s3),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on ? c.primary : c.surface,
                      borderRadius: BorderRadius.circular(IdRadius.full),
                      border: Border.all(
                        color: on ? c.primary : c.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ServiceVisual(
                          category: category,
                          size: 28,
                          color: on ? c.primary : c.textMuted,
                        ),
                        const SizedBox(width: IdSpace.s2),
                        Text(
                          category.name,
                          style: t.labelSm.copyWith(
                            color: on ? c.onPrimary : c.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Items extends StatelessWidget {
  const _Items({super.key, required this.category});
  final CatalogCategoryDto category;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: FooterInset.padding(context),
      children: [
        CareNote(
          title: context.l10n.catalogueScreenRoughCount,
          body: context.l10n.catalogueScreenPartnerConfirms,
        ),
        const SizedBox(height: IdSpace.s4),
        Padding(
          padding: const EdgeInsets.only(bottom: IdSpace.s2),
          child: Row(
            children: [
              ExcludeSemantics(child: Icon(LucideIcons.clock, size: IdSize.iconSm, color: context.colors.textMuted)),
              const SizedBox(width: IdSpace.s1),
              Expanded(child: Text(backInLabel(category), style: context.text.caption.copyWith(color: context.colors.textMuted))),
            ],
          ),
        ),
        IdCard(
          padding: const EdgeInsets.symmetric(horizontal: IdSpace.s4),
          child: Column(
            children: [
              for (final (i, item) in category.items.indexed) ...[
                if (i > 0) const Divider(height: 1),
                ItemRow(key: ValueKey(item.id), item: item),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
