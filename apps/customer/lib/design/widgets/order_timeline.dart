import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/order_timeline.dart';
import '../theme.dart';
import 'service_art.dart';
import '../../l10n/l10n.dart';

/// The vertical progress list on an order: done steps filled with a tick, the current one ringed,
/// later ones hollow, joined by a line that fills as steps complete. With [art], reached steps carry their picture: small
/// for done steps, large for the current one; steps still to come have none. [now] (what is happening and what to do)
/// sits under the current step.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.steps, this.art, this.now});

  final List<TimelineStep> steps;

  /// One picture per step, in order.
  final List<ServiceArt>? art;

  final Widget? now;

  /// The pictures for Booked, Picked up, Cleaning, Out for delivery, Delivered.
  static const stageArt = [ServiceArt.pickupBag, ServiceArt.laundry, ServiceArt.ironing, ServiceArt.washFold, ServiceArt.shirt];

  /// Picture sizes: a done step's is a small reminder, the current step's carries the stage.
  static const doneArtSize = 32.0;
  static const currentArtSize = IdSize.thumb;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final current = steps.indexWhere((s) => s.state == ProgressState.current);
    return Semantics(
      container: true,
      label: current < 0
          ? context.l10n.orderTimelineProgressComplete
          : context.l10n.orderTimelineProgressStep(current + 1, steps.length, steps[current].title),
      child: Column(
        children: [
          for (final (i, step) in steps.indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 28,
                    child: Column(
                      children: [
                        _Dot(step.state),
                        if (i < steps.length - 1)
                          Expanded(child: Container(width: 2, color: step.state == ProgressState.done ? c.primary : c.border)),
                      ],
                    ),
                  ),
                  const SizedBox(width: IdSpace.s3),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: 3, bottom: i < steps.length - 1 ? 20 : 0),
                      child: MergeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              step.title,
                              style: t.label.copyWith(
                                fontWeight: step.state == ProgressState.future ? FontWeight.w500 : FontWeight.w600,
                                color: step.state == ProgressState.future ? c.textMuted : c.text,
                              ),
                            ),
                            if (step.meta != null) Text(step.state == ProgressState.future ? context.l10n.orderTimelineEstimated(step.meta!) : step.meta!, style: t.caption.copyWith(color: c.textMuted)),
                            if (now != null && i == current) ...[
                              const SizedBox(height: IdSpace.s3),
                              now!,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (art != null && i < art!.length) ...[
                    const SizedBox(width: IdSpace.s2),
                    // Every row keeps the picture column, so the step text has one right edge whether or not a picture
                    // shows. Steps still to come have no picture: a faded preview read as noise.
                    SizedBox(
                      width: currentArtSize,
                      child: step.state == ProgressState.future
                          ? null
                          : Align(
                              alignment: Alignment.topCenter,
                              child: ServiceArtImage(
                                art![i],
                                key: ValueKey('stage-art-$i-${step.state.name}'),
                                size: step.state == ProgressState.current ? currentArtSize : doneArtSize,
                              ),
                            ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.state);
  final ProgressState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return switch (state) {
      ProgressState.done => Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
          child: Icon(LucideIcons.check, size: IdSize.iconSm, color: c.onPrimary),
        ),
      ProgressState.current => Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c.surface,
            border: Border.all(color: c.primary, width: 2),
            boxShadow: [BoxShadow(color: c.primarySoft, spreadRadius: 4)],
          ),
          child: Center(child: Container(width: 10, height: 10, decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle))),
        ),
      ProgressState.future => Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(shape: BoxShape.circle, color: c.surface, border: Border.all(color: c.borderStrong, width: 2)),
        ),
    };
  }
}
