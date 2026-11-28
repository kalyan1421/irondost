import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/surfaces.dart';
import 'order_milestones.dart';
import 'order_repository.dart';

/// Saving the customer's 1–5★ rating of a delivered order.
abstract class OrderRatingRepository {
  Future<OrderRatingDto> rate(String orderId, {required int stars, String? comment});
}

class ApiOrderRatingRepository implements OrderRatingRepository {
  ApiOrderRatingRepository(this._api);
  final IronDostApi _api;

  @override
  Future<OrderRatingDto> rate(String orderId, {required int stars, String? comment}) async {
    try {
      return await _api.orders.orderRatingControllerRate(id: orderId, body: RateOrderDto(stars: stars, comment: comment));
    } on DioException catch (e) {
      throw ApiFailure.from(e);
    }
  }
}

final orderRatingRepositoryProvider = Provider<OrderRatingRepository>((ref) => ApiOrderRatingRepository(ref.watch(apiProvider)));

/// Whether the order page asks for a rating: delivered, not rated yet, and the API still takes one (14 days).
bool showRatingCard(OrderDto order) => order.status == OrderStatus.delivered && order.rating == null && order.canRate;

/// A rating this low opens Report a problem afterwards.
const lowRating = 3;

/// The report text a low rating starts with: "Rated 2★: collar still creased".
String ratingReportText(int stars, String? comment) {
  final note = comment?.trim() ?? '';
  return note.isEmpty ? 'Rated $stars★' : 'Rated $stars★: $note';
}

/// Report a problem for [orderId], prefilled as a quality complaint with [text].
String reportAfterRating(String orderId, String text) =>
    '${Routes.report(orderId)}?category=QUALITY&text=${Uri.encodeQueryComponent(text)}';

String _starWord(int n) => n == 1 ? '1 star' : '$n stars';

/// "How did we do?": five stars and an optional comment for a delivered order. [focus] scrolls the card into view once
/// (the delivered push opens the order with `?rate=1`).
class RatingCard extends ConsumerStatefulWidget {
  const RatingCard({super.key, required this.order, this.focus = false});

  final OrderDto order;
  final bool focus;

  @override
  ConsumerState<RatingCard> createState() => _RatingCardState();
}

class _RatingCardState extends ConsumerState<RatingCard> {
  int _stars = 0;
  final _comment = TextEditingController();
  bool _saving = false;
  bool _saved = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.focus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Scrollable.ensureVisible(context, alignment: 0.1, duration: const Duration(milliseconds: 300));
      });
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final order = widget.order;
    final stars = _stars;
    final comment = _comment.text.trim().isEmpty ? null : _comment.text.trim();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(orderRatingRepositoryProvider).rate(order.id, stars: stars, comment: comment);
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = switch (e.code) {
          'RATING_CLOSED' => 'Ratings close 14 days after delivery.',
          _ when e.isConnectivity => "You're offline. Check your connection and try again.",
          _ => "Couldn't save your rating. Please try again.",
        };
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saved = true;
    });
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    ref.invalidate(orderProvider(order.id));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(stars <= lowRating ? 'Thanks. Tell us what went wrong.' : 'Thanks for rating us!')));
    if (stars <= lowRating) {
      unawaited(router.push(reportAfterRating(order.id, ratingReportText(stars, comment))));
    } else {
      await ref.read(orderMilestonesServiceProvider).maybeAskForReview(order);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    // Until the order comes back with its rating (and the card goes), the card says it was saved.
    if (_saved) {
      return IdCard(
        child: Semantics(
          liveRegion: true,
          child: Row(
            children: [
              Icon(LucideIcons.circleCheck, color: c.success),
              const SizedBox(width: IdSpace.s2),
              Expanded(child: Text('Thanks for rating this order.', style: t.title)),
            ],
          ),
        ),
      );
    }
    return IdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('How did we do?', style: t.title)),
          Text('Rate this order. It helps us improve.', style: t.body.copyWith(color: c.textMuted)),
          const SizedBox(height: IdSpace.s3),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var n = 1; n <= 5; n++)
                IconButton(
                  tooltip: 'Rate ${_starWord(n)}',
                  isSelected: n <= _stars,
                  iconSize: 32,
                  onPressed: _saving ? null : () => setState(() => _stars = n),
                  icon: Icon(LucideIcons.star, color: c.textMuted),
                  selectedIcon: Icon(Icons.star_rounded, color: c.warning, size: 36),
                ),
            ],
          ),
          if (_stars > 0) ...[
            const SizedBox(height: IdSpace.s2),
            TextField(
              controller: _comment,
              enabled: !_saving,
              maxLength: 500,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: _stars <= lowRating ? 'What went wrong? (optional)' : 'Anything to add? (optional)',
              ),
            ),
            const SizedBox(height: IdSpace.s2),
            IdButton(label: 'Submit rating', expand: true, loading: _saving, onPressed: _saving ? null : _save),
          ],
          if (_error != null) ...[
            const SizedBox(height: IdSpace.s2),
            Semantics(liveRegion: true, child: Text(_error!, style: t.body.copyWith(color: c.danger))),
          ],
        ],
      ),
    );
  }
}

/// "You rated this order ★★★★☆" once a rating is saved.
class RatedLine extends StatelessWidget {
  const RatedLine({super.key, required this.rating});

  final OrderRatingDto rating;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final stars = rating.stars.toInt();
    return Semantics(
      label: 'You rated this order ${_starWord(stars)}',
      excludeSemantics: true,
      child: Row(
        children: [
          Text('Your rating', style: t.bodyLg.copyWith(color: c.textMuted)),
          const Spacer(),
          for (var n = 1; n <= 5; n++)
            Icon(n <= stars ? Icons.star_rounded : Icons.star_outline_rounded, size: IdSize.iconMd, color: n <= stars ? c.warning : c.textMuted),
        ],
      ),
    );
  }
}
