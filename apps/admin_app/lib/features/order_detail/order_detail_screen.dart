import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/order_status_ui.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../order_actions/order_more_actions_sheet.dart';
import 'next_step_action.dart';
import 'order_detail_cards.dart';
import 'order_detail_providers.dart';

/// Order detail read screen (`/orders/:id`) with Call, Directions, and pinned Next-step bar.
class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  Widget _buildBackButton(BuildContext context) {
    return BackButton(
      key: const ValueKey<String>('order-detail-back-button'),
      onPressed: () {
        final router = GoRouter.maybeOf(context);
        if (router != null && router.canPop()) {
          router.pop();
        } else if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          router?.go(AdminRoutes.today);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final asyncOrder = ref.watch(orderDetailProvider(orderId));

    return switch (asyncOrder) {
      AsyncData<OrderDto>(:final value) => Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          leading: _buildBackButton(context),
          title: Text(value.orderNumber, style: context.text.orderIdLg),
          actions: [OrderMoreActionsButton(order: value)],
        ),
        body: RefreshIndicator(
          onRefresh: () =>
              ref.read(orderDetailProvider(orderId).notifier).refresh(),
          child: _OrderDetailBody(order: value),
        ),
        bottomNavigationBar: _PinnedNextStepBar(orderId: orderId, order: value),
      ),
      AsyncError<OrderDto>(:final error) => _buildErrorScaffold(
        context,
        ref,
        ApiFailure.from(error),
      ),
      _ => Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          leading: _buildBackButton(context),
          title: Text(l10n.orderDetailTitle),
        ),
        body: const _OrderDetailSkeleton(),
      ),
    };
  }

  Widget _buildErrorScaffold(
    BuildContext context,
    WidgetRef ref,
    ApiFailure failure,
  ) {
    final l10n = context.l10n;
    final isNotFound = failure.statusCode == 404;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        leading: _buildBackButton(context),
        title: Text(l10n.orderDetailTitle),
      ),
      body: isNotFound
          ? EmptyState(
              icon: Icons.search_off_outlined,
              title: l10n.orderNotFoundTitle,
              body: l10n.orderNotFoundBody,
            )
          : ErrorState(
              body: failure.userMessage(l10n),
              onRetry: () => unawaited(
                ref.read(orderDetailProvider(orderId).notifier).retry(),
              ),
            ),
    );
  }
}

class _OrderDetailBody extends StatelessWidget {
  const _OrderDetailBody({required this.order});

  final OrderDto order;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      OrderHeaderCard(order: order),
      OrderCustomerCard(order: order),
      OrderAddressCard(order: order),
      OrderScheduleCard(order: order),
      OrderItemsCard(order: order),
      if (hasOrderCareNote(order)) OrderCareNoteCard(order: order),
      if (order.intake != null) OrderIntakeCard(intake: order.intake!),
      if (order.delivery != null && order.delivery!.photos.isNotEmpty)
        OrderDeliveryPhotosCard(delivery: order.delivery!),
      OrderPaymentsCard(order: order),
      if (hasOrderDeliveryCode(order)) OrderDeliveryCodeCard(order: order),
      if (order.events != null && order.events!.isNotEmpty)
        OrderTimelineCard(order: order),
    ];

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        IdSpace.s4,
        IdSpace.s3,
        IdSpace.s4,
        IdSpace.s6,
      ),
      itemCount: cards.length,
      separatorBuilder: (_, _) => const SizedBox(height: IdSpace.s3),
      itemBuilder: (_, index) => cards[index],
    );
  }
}

class _PinnedNextStepBar extends ConsumerStatefulWidget {
  const _PinnedNextStepBar({required this.orderId, required this.order});

  final String orderId;
  final OrderDto order;

  @override
  ConsumerState<_PinnedNextStepBar> createState() => _PinnedNextStepBarState();
}

class _PinnedNextStepBarState extends ConsumerState<_PinnedNextStepBar> {
  bool _submitting = false;
  String? _errorMessage;

  @override
  void didUpdateWidget(covariant _PinnedNextStepBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.status != widget.order.status) {
      _errorMessage = null;
    }
  }

  Future<void> _onTap(OrderNextStepSpec step) async {
    if (_submitting) return;
    final flowKind = step.flowKind;
    if (flowKind != null) {
      final updated = await openOrderStepFlow(
        context,
        flowKind: flowKind,
        orderId: widget.orderId,
        initialOrder: widget.order,
      );
      if (updated != null && mounted) {
        await ref
            .read(orderDetailProvider(widget.orderId).notifier)
            .applyUpdatedOrder(updated);
      }
      return;
    }
    final target = step.targetStatus;
    if (target == null) return;

    final confirmed = await confirmSimpleNextStep(
      context,
      orderNumber: widget.order.orderNumber,
      step: step,
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(orderDetailProvider(widget.orderId).notifier)
          .advanceStatus(target);
    } on Object catch (error) {
      if (!mounted) return;
      final message = ApiFailure.from(error).userMessage(context.l10n);
      setState(() => _errorMessage = message);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = nextStepForOrderStatus(widget.order.status);
    if (step == null) {
      return const SizedBox.shrink();
    }

    final c = context.colors;
    final l10n = context.l10n;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s4,
            IdSpace.s3,
            IdSpace.s4,
            IdSpace.s3,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_errorMessage != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(IdSpace.s3),
                    decoration: BoxDecoration(
                      color: c.dangerSoft,
                      borderRadius: BorderRadius.circular(IdRadius.md),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: IdSize.iconMd,
                          color: c.danger,
                        ),
                        const SizedBox(width: IdSpace.s2),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: context.text.caption.copyWith(
                              color: c.danger,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: IdSpace.s2),
              ],
              FilledButton(
                key: const ValueKey<String>('order-detail-next-step-button'),
                onPressed: _submitting ? null : () => unawaited(_onTap(step)),
                child: _submitting
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: c.onPrimary,
                        ),
                      )
                    : Text(step.buttonLabel(l10n)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderDetailSkeleton extends StatelessWidget {
  const _OrderDetailSkeleton();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;

    Widget bar({required double height, double? width}) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: c.surfaceSoft,
          borderRadius: BorderRadius.circular(IdRadius.md),
        ),
      );
    }

    return Semantics(
      key: const ValueKey<String>('order-detail-loading-skeleton'),
      label: l10n.commonLoading,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(IdSpace.s4),
          children: [
            IdCard(
              padding: const EdgeInsets.all(IdSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(height: 24, width: 180),
                  const SizedBox(height: IdSpace.s2),
                  bar(height: 16, width: 140),
                  const SizedBox(height: IdSpace.s4),
                  bar(height: 56),
                ],
              ),
            ),
            const SizedBox(height: IdSpace.s3),
            IdCard(
              padding: const EdgeInsets.all(IdSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(height: 18, width: 100),
                  const SizedBox(height: IdSpace.s3),
                  bar(height: 20, width: 160),
                  const SizedBox(height: IdSpace.s2),
                  bar(height: 16, width: 130),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
