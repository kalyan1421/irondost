import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/format.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../auth/auth_repository.dart';
import '../order_detail/order_detail_screen.dart';
import 'issues_models.dart';
import 'issues_providers.dart';

/// Issue detail screen (`/more/issues/:id`): report, assign-to-me, order link, message thread + reply, and status/resolution form.
class IssueDetailScreen extends ConsumerWidget {
  const IssueDetailScreen({super.key, required this.issueId});

  final String issueId;

  Widget _buildBackButton(BuildContext context) {
    return BackButton(
      onPressed: () {
        final router = GoRouter.maybeOf(context);
        if (router != null && router.canPop()) {
          router.pop();
        } else if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          router?.go(MoreSection.issues.path);
        }
      },
    );
  }

  void _openOrder(BuildContext context, String orderId) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.push(AdminRoutes.orderDetail(orderId)));
    } else {
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => OrderDetailScreen(orderId: orderId),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final asyncIssue = ref.watch(issueDetailProvider(issueId));

    return switch (asyncIssue) {
      AsyncData<IssueDto>(:final value) => Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          leading: _buildBackButton(context),
          title: Text(l10n.issueDetailOrderTitle(value.orderNumber)),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: IdSpace.s2),
              child: TextButton.icon(
                key: const ValueKey<String>('issue-open-order-button'),
                onPressed: () => _openOrder(context, value.orderId),
                icon: const Icon(
                  Icons.receipt_long_outlined,
                  size: IdSize.iconSm,
                ),
                label: Text(l10n.issueOpenOrderButton),
              ),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () =>
              ref.read(issueDetailProvider(issueId).notifier).refresh(),
          child: _IssueDetailBody(issue: value),
        ),
      ),
      AsyncError<IssueDto>(:final error) => _buildErrorScaffold(
        context,
        ref,
        ApiFailure.from(error),
      ),
      _ => Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          leading: _buildBackButton(context),
          title: Text(l10n.issueDetailTitle),
        ),
        body: Semantics(
          key: const ValueKey<String>('issue-detail-loading'),
          label: l10n.commonLoading,
          child: Center(
            child: Text(
              l10n.commonLoading,
              style: context.text.body.copyWith(
                color: context.colors.textMuted,
              ),
            ),
          ),
        ),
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
        title: Text(l10n.issueDetailTitle),
      ),
      body: isNotFound
          ? EmptyState(
              icon: Icons.search_off_outlined,
              title: l10n.issueNotFoundTitle,
              body: l10n.issueNotFoundBody,
            )
          : ErrorState(
              body: failure.userMessage(l10n),
              onRetry: () => unawaited(
                ref.read(issueDetailProvider(issueId).notifier).retry(),
              ),
            ),
    );
  }
}

class _IssueDetailBody extends ConsumerWidget {
  const _IssueDetailBody({required this.issue});

  final IssueDto issue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = ref.watch(authRepositoryProvider).currentUser?.id;
    final nowUtc = ref.watch(istClockProvider)();
    final asyncRefunds = ref.watch(issueOrderRefundsProvider(issue.orderId));
    final refunds = switch (asyncRefunds) {
      AsyncData<List<RefundDto>>(:final value) => value,
      _ => const <RefundDto>[],
    };

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        IdSpace.s4,
        IdSpace.s3,
        IdSpace.s4,
        IdSpace.s8,
      ),
      children: [
        _IssueReportCard(
          issue: issue,
          currentUserId: currentUserId,
          nowUtc: nowUtc,
        ),
        const SizedBox(height: IdSpace.s3),
        _IssueConversationCard(issue: issue),
        const SizedBox(height: IdSpace.s3),
        _IssueStatusCard(issue: issue, orderRefunds: refunds),
      ],
    );
  }
}

class _IssueReportCard extends ConsumerStatefulWidget {
  const _IssueReportCard({
    required this.issue,
    required this.currentUserId,
    required this.nowUtc,
  });

  final IssueDto issue;
  final String? currentUserId;
  final DateTime nowUtc;

  @override
  ConsumerState<_IssueReportCard> createState() => _IssueReportCardState();
}

class _IssueReportCardState extends ConsumerState<_IssueReportCard> {
  bool _assigning = false;

  Future<void> _assignToMe() async {
    final userId = widget.currentUserId;
    if (_assigning || userId == null || userId.isEmpty) return;
    setState(() => _assigning = true);
    try {
      await ref
          .read(issueDetailProvider(widget.issue.id).notifier)
          .updateIssue(UpdateIssueDto(handledById: userId));
      if (!mounted) return;
      final l10n = context.l10n;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.issueAssignedSnack)));
    } on Object catch (error) {
      if (!mounted) return;
      final message = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _assigning = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final issue = widget.issue;
    final (statusLabel, statusTone) = issueStatusChip(issue.status, l10n);
    final overdue = isIssueOverdue(issue, widget.nowUtc);

    final slaText = issue.acknowledgedAt != null
        ? l10n.issuesSeenAt(formatIstDateTime(issue.acknowledgedAt!))
        : issue.firstResponseDueAt != null
        ? l10n.issuesTargetDueAt(formatIstDateTime(issue.firstResponseDueAt!))
        : l10n.issuesNoPublicDeadline;

    final assignmentLabel = issue.handledById == null
        ? l10n.issueUnassigned
        : (issue.handledById == widget.currentUserId
              ? l10n.issueAssignedToYou
              : l10n.issueAssignedToOther);

    final canAssignToMe =
        widget.currentUserId != null &&
        issue.handledById != widget.currentUserId;

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: IdSpace.s2,
            runSpacing: IdSpace.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                issueCategoryLabel(issue.category, l10n),
                style: t.titleLg,
              ),
              StatusChip(label: statusLabel, tone: statusTone),
              if (overdue)
                StatusChip(
                  label: l10n.issuesFilterOverdue,
                  tone: StatusTone.danger,
                ),
            ],
          ),
          const SizedBox(height: IdSpace.s2),
          Text(
            l10n.issueReceivedAt(formatIstDateTime(issue.createdAt)),
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            slaText,
            style: t.caption.copyWith(
              color: overdue ? c.danger : c.textMuted,
              fontWeight: overdue ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          Text(issue.description, style: t.body),
          if (issue.photoUrls.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s3),
            Wrap(
              spacing: IdSpace.s2,
              runSpacing: IdSpace.s2,
              children: [
                for (final url in issue.photoUrls)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(IdRadius.sm),
                    child: Container(
                      width: 72,
                      height: 72,
                      color: c.surfaceSoft,
                      child: Image.network(
                        url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.broken_image_outlined,
                          color: c.textMuted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: IdSpace.s3),
            child: Divider(),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  assignmentLabel,
                  style: t.body.copyWith(color: c.textMuted),
                ),
              ),
              if (canAssignToMe)
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: IdSize.touchTarget,
                  ),
                  child: OutlinedButton.icon(
                    key: const ValueKey<String>('issue-assign-me-button'),
                    onPressed: _assigning ? null : () => unawaited(_assignToMe()),
                    icon: const Icon(
                      Icons.person_add_alt_1_outlined,
                      size: IdSize.iconSm,
                    ),
                    label: Text(l10n.issueAssignToMeButton),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IssueConversationCard extends ConsumerStatefulWidget {
  const _IssueConversationCard({required this.issue});

  final IssueDto issue;

  @override
  ConsumerState<_IssueConversationCard> createState() =>
      _IssueConversationCardState();
}

class _IssueConversationCardState
    extends ConsumerState<_IssueConversationCard> {
  final TextEditingController _replyController = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _sendReply() async {
    final trimmed = _replyController.text.trim();
    if (_sending || trimmed.isEmpty) return;

    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      await ref
          .read(issueDetailProvider(widget.issue.id).notifier)
          .sendReply(trimmed);
      if (!mounted) return;
      _replyController.clear();
      setState(() => _sending = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.issueReplySentSnack)),
        );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = ApiFailure.from(error).userMessage(context.l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final issue = widget.issue;
    final closed = isIssueClosed(issue.status);
    final canSend = !_sending && _replyController.text.trim().isNotEmpty;

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.issueConversationSection, style: t.title),
          const SizedBox(height: IdSpace.s3),
          if (issue.messages.isEmpty)
            Text(
              l10n.issueNoRepliesYet,
              style: t.body.copyWith(color: c.textMuted),
            )
          else
            for (var i = 0; i < issue.messages.length; i++) ...[
              if (i > 0) const SizedBox(height: IdSpace.s2),
              _MessageBubble(message: issue.messages[i]),
            ],
          const SizedBox(height: IdSpace.s3),
          const Divider(),
          const SizedBox(height: IdSpace.s3),
          if (closed)
            Text(
              l10n.issueConversationClosedNotice,
              style: t.body.copyWith(color: c.textMuted),
            )
          else ...[
            Text(
              l10n.issueReplyLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('issue-reply-input'),
              controller: _replyController,
              enabled: !_sending,
              maxLines: 3,
              maxLength: issueReplyMaxLength,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(hintText: l10n.issueReplyHint),
            ),
            if (_error != null) ...[
              const SizedBox(height: IdSpace.s2),
              _InlineErrorBanner(message: _error!),
            ],
            const SizedBox(height: IdSpace.s2),
            Align(
              alignment: Alignment.centerRight,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: IdSize.touchTarget,
                ),
                child: FilledButton.icon(
                  key: const ValueKey<String>('issue-reply-send-button'),
                  onPressed: canSend ? () => unawaited(_sendReply()) : null,
                  icon: const Icon(Icons.send_outlined, size: IdSize.iconSm),
                  label: Text(l10n.issueReplySendButton),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final IssueMessageDto message;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final isStaff = message.fromStaff;

    return Container(
      padding: const EdgeInsets.all(IdSpace.s3),
      decoration: BoxDecoration(
        color: isStaff ? c.primarySoft : c.surfaceSoft,
        borderRadius: BorderRadius.circular(IdRadius.md),
        border: Border.all(color: isStaff ? c.primary : c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                isStaff ? l10n.issueAuthorStaff : l10n.issueAuthorCustomer,
                style: t.labelSm.copyWith(
                  color: isStaff ? c.primary : c.text,
                ),
              ),
              const SizedBox(width: IdSpace.s2),
              Expanded(
                child: Text(
                  formatIstDateTime(message.createdAt),
                  textAlign: TextAlign.right,
                  style: t.caption.copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: IdSpace.s1),
          Text(message.body, style: t.body),
        ],
      ),
    );
  }
}

class _IssueStatusCard extends ConsumerStatefulWidget {
  const _IssueStatusCard({
    required this.issue,
    required this.orderRefunds,
  });

  final IssueDto issue;
  final List<RefundDto> orderRefunds;

  @override
  ConsumerState<_IssueStatusCard> createState() => _IssueStatusCardState();
}

class _IssueStatusCardState extends ConsumerState<_IssueStatusCard> {
  late IssueStatus _selectedStatus;
  late final TextEditingController _resolutionController;
  late final TextEditingController _remedyController;
  String? _selectedRefundId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.issue.status;
    _resolutionController = TextEditingController(
      text: widget.issue.resolutionNote ?? '',
    );
    _remedyController = TextEditingController(
      text: _formatInitialRemedy(widget.issue.compensationPaise),
    );
    _selectedRefundId = widget.issue.refundId;
  }

  static String _formatInitialRemedy(num? compensationPaise) {
    if (compensationPaise == null) return '';
    final paise = compensationPaise.toInt();
    if (paise % 100 == 0) {
      return '${paise ~/ 100}';
    }
    return (paise / 100).toStringAsFixed(2);
  }

  @override
  void didUpdateWidget(covariant _IssueStatusCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.issue.status != widget.issue.status) {
      _selectedStatus = widget.issue.status;
    }
    if (oldWidget.issue.resolutionNote != widget.issue.resolutionNote &&
        _resolutionController.text.trim().isEmpty &&
        (widget.issue.resolutionNote?.isNotEmpty ?? false)) {
      _resolutionController.text = widget.issue.resolutionNote!;
    }
  }

  @override
  void dispose() {
    _resolutionController.dispose();
    _remedyController.dispose();
    super.dispose();
  }

  Future<void> _saveStatus({
    required int? remedyPaise,
    required String? refundId,
  }) async {
    if (_saving) return;
    final trimmedNote = _resolutionController.text.trim();
    final isResolved = _selectedStatus == IssueStatus.resolved;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref
          .read(issueDetailProvider(widget.issue.id).notifier)
          .updateIssue(
            UpdateIssueDto(
              status: _selectedStatus,
              resolutionNote: trimmedNote.isEmpty ? null : trimmedNote,
              compensationPaise: isResolved ? remedyPaise : null,
              refundId: isResolved ? refundId : null,
            ),
          );
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.issueUpdatedSnack)),
        );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = ApiFailure.from(error).userMessage(context.l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final closing = isIssueClosed(_selectedStatus);
    final trimmedNote = _resolutionController.text.trim();
    final noteOk =
        !closing ||
        (trimmedNote.length >= issueResolutionMinLength &&
            trimmedNote.length <= issueResolutionMaxLength);

    final isResolved = _selectedStatus == IssueStatus.resolved;
    final parsedRemedy = isResolved
        ? parseOptionalRemedyPaise(_remedyController.text)
        : (valid: true, paise: null);

    RefundDto? linkedRefund;
    if (isResolved && _selectedRefundId != null) {
      for (final r in widget.orderRefunds) {
        if (r.id == _selectedRefundId) {
          linkedRefund = r;
          break;
        }
      }
    }

    final refundExceedsRemedy =
        linkedRefund != null &&
        (parsedRemedy.paise == null ||
            parsedRemedy.paise! < linkedRefund.amountPaise.toInt());

    final remedyErrorText = !parsedRemedy.valid
        ? l10n.issueRemedyRangeError
        : (refundExceedsRemedy
              ? l10n.issueRemedyTooSmallError(
                  formatRupees(linkedRefund.amountPaise),
                )
              : null);

    final canSave =
        !_saving && noteOk && parsedRemedy.valid && !refundExceedsRemedy;

    final statusOptions = <({String keySuffix, IssueStatus status, String label})>[
      (keySuffix: 'OPEN', status: IssueStatus.open, label: l10n.issuesStatusNew),
      (
        keySuffix: 'ACKNOWLEDGED',
        status: IssueStatus.acknowledged,
        label: l10n.issuesStatusInProgress,
      ),
      (
        keySuffix: 'RESOLVED',
        status: IssueStatus.resolved,
        label: l10n.issuesStatusResolved,
      ),
      (
        keySuffix: 'REJECTED',
        status: IssueStatus.rejected,
        label: l10n.issuesStatusRejected,
      ),
    ];

    final existingNote = widget.issue.resolutionNote?.trim();

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.issueStatusSection, style: t.title),
          if (existingNote != null && existingNote.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s2),
            Container(
              padding: const EdgeInsets.all(IdSpace.s3),
              decoration: BoxDecoration(
                color: c.surfaceSoft,
                borderRadius: BorderRadius.circular(IdRadius.md),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.issueRecordedResolution(existingNote),
                    style: t.body,
                  ),
                  if (widget.issue.compensationPaise != null) ...[
                    const SizedBox(height: IdSpace.s1),
                    Text(
                      widget.issue.compensationPaise! > 0
                          ? l10n.issueAgreedRemedySummary(
                              formatRupees(widget.issue.compensationPaise!),
                            )
                          : l10n.issueAgreedRemedyNone,
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: IdSpace.s3),
          Wrap(
            spacing: IdSpace.s2,
            runSpacing: IdSpace.s2,
            children: [
              for (final opt in statusOptions)
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: IdSize.touchTarget,
                  ),
                  child: ChoiceChip(
                    key: ValueKey<String>('issue-next-status-${opt.keySuffix}'),
                    label: Text(opt.label),
                    selected: _selectedStatus == opt.status,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() {
                            _selectedStatus = opt.status;
                            _error = null;
                          }),
                  ),
                ),
            ],
          ),
          const SizedBox(height: IdSpace.s3),
          Text(
            closing
                ? l10n.issueResolutionLabelRequired
                : l10n.issueResolutionLabelOptional,
            style: t.labelSm.copyWith(color: c.text),
          ),
          const SizedBox(height: IdSpace.s1),
          TextField(
            key: const ValueKey<String>('issue-resolution-note-input'),
            controller: _resolutionController,
            enabled: !_saving,
            maxLines: 3,
            maxLength: issueResolutionMaxLength,
            onChanged: (_) => setState(() => _error = null),
            decoration: InputDecoration(hintText: l10n.issueResolutionHint),
          ),
          if (isResolved) ...[
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.issueRemedyLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('issue-remedy-input'),
              controller: _remedyController,
              enabled: !_saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                prefixText: '₹ ',
                hintText: l10n.issueRemedyHint,
                errorText: remedyErrorText,
              ),
            ),
            if (widget.orderRefunds.isNotEmpty) ...[
              const SizedBox(height: IdSpace.s3),
              Text(
                l10n.issueRefundLinkLabel,
                style: t.labelSm.copyWith(color: c.text),
              ),
              const SizedBox(height: IdSpace.s1),
              Wrap(
                spacing: IdSpace.s2,
                runSpacing: IdSpace.s1,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: IdSize.touchTarget,
                    ),
                    child: ChoiceChip(
                      key: const ValueKey<String>('issue-refund-link-none'),
                      label: Text(l10n.issueRefundLinkNone),
                      selected: _selectedRefundId == null,
                      onSelected: _saving
                          ? null
                          : (_) => setState(() => _selectedRefundId = null),
                    ),
                  ),
                  for (final r in widget.orderRefunds)
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: IdSize.touchTarget,
                      ),
                      child: ChoiceChip(
                        key: ValueKey<String>('issue-refund-link-${r.id}'),
                        label: Text(
                          '${formatRupees(r.amountPaise)} · ${formatIstDate(r.createdAt)}',
                        ),
                        selected: _selectedRefundId == r.id,
                        onSelected: _saving
                            ? null
                            : (_) => setState(() => _selectedRefundId = r.id),
                      ),
                    ),
                ],
              ),
            ],
          ],
          if (_error != null) ...[
            const SizedBox(height: IdSpace.s3),
            _InlineErrorBanner(message: _error!),
          ],
          const SizedBox(height: IdSpace.s3),
          Align(
            alignment: Alignment.centerRight,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
              child: FilledButton(
                key: const ValueKey<String>('issue-save-status-button'),
                onPressed: canSave
                    ? () => unawaited(
                        _saveStatus(
                          remedyPaise: parsedRemedy.paise,
                          refundId: linkedRefund?.id,
                        ),
                      )
                    : null,
                child: Text(l10n.issueSaveStatusButton),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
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
            Icon(Icons.error_outline, size: IdSize.iconMd, color: c.danger),
            const SizedBox(width: IdSpace.s2),
            Expanded(
              child: Text(
                message,
                style: context.text.caption.copyWith(
                  color: c.danger,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
