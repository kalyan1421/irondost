import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/routes.dart';
import '../../core/money.dart';
import '../../core/slots.dart';
import '../../core/text_wrap.dart';
import '../../core/uuid.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/id_select_field.dart';
import '../../design/widgets/id_text_field.dart';
import '../../design/widgets/state_view.dart';
import '../../design/widgets/surfaces.dart';
import '../basket/basket.dart';
import '../orders/order_repository.dart';
import 'issues.dart';
import '../../l10n/l10n.dart';

class ReportProblemScreen extends ConsumerStatefulWidget {
  const ReportProblemScreen({super.key, required this.orderId, this.initialCategory, this.initialText});
  final String orderId;

  /// Fills a form with no draft (from `?category=QUALITY&text=…`, as after a low rating). An `IssueCategory` JSON value.
  final String? initialCategory;
  final String? initialText;
  @override
  ConsumerState<ReportProblemScreen> createState() => _ReportProblemState();
}
class _ReportProblemState extends ConsumerState<ReportProblemScreen> {
  final description = TextEditingController();
  IssueCategory? category;
  String? categoryError, descriptionError;
  final urls = <String>[];
  final pending = <XFile>[];
  bool sending = false, uploading = false;
  String? error;
  String progress = '';
  CancelToken? upload;
  String requestKey = newUuid();
  CreateIssueDto? submitted;
  late final prefs = ref.read(sharedPreferencesProvider);
  String get draftKey => 'issue.draft.${widget.orderId}'; // l10n-ignore: prefs key
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => restore()); }
  Future<void> restore() async {
    final l10n = context.l10n;
    try {
      final data = jsonDecode(prefs.getString(draftKey) ?? '{}') as Map<String, dynamic>;
      description.text = data['description'] as String? ?? '';
      category = issueCategories.keys.where((c) => c.toJson() == data['category']).firstOrNull;
      urls.addAll((data['photos'] as List? ?? []).cast<String>().take(5));
      pending.addAll((data['pending'] as List? ?? []).cast<String>().take(5 - urls.length).map(XFile.new));
      requestKey = data['requestKey'] as String? ?? newUuid();
      final savedRequest = data['submitted'];
      if (savedRequest is Map) {
        submitted = CreateIssueDto.fromJson(savedRequest.cast<String, Object?>());
        error = l10n.issueScreensMaybeSent;
      }
      if (prefs.getString('issue.recoveryOrder') == widget.orderId) {
        final recovered = prefs.getStringList('issue.recoveredPhotos') ?? [];
        for (final path in recovered) { if (urls.length + pending.length < 5 && !pending.any((f) => f.path == path)) pending.add(XFile(path)); }
        await prefs.remove('issue.recoveredPhotos');
      }
    } catch (_) { /* A damaged optional local draft must not block reporting. */ }
    // A draft the customer already started wins over the prefill.
    if (submitted == null && category == null && description.text.isEmpty) {
      category = issueCategories.keys.where((c) => c.toJson() == widget.initialCategory).firstOrNull;
      final text = widget.initialText?.trim() ?? '';
      if (text.isNotEmpty) description.text = text.length > 2000 ? text.substring(0, 2000) : text;
    }
    if (mounted) setState(() {});
  }
  Future<void> persist() => prefs.setString(draftKey, jsonEncode({'description': description.text, 'category': category?.toJson(),
    'photos': urls, 'pending': pending.map((f) => f.path).toList(), 'requestKey': requestKey, 'submitted': submitted?.toJson()}));
  @override
  void dispose() { upload?.cancel(); description.dispose(); super.dispose(); }
  Future<void> choosePhotos() async {
    if (submitted != null) return;
    final l10n = context.l10n;
    try {
      await prefs.setString('issue.recoveryOrder', widget.orderId);
      final files = await ref.read(issuePhotoPickerProvider).pick(5 - urls.length - pending.length);
      if (!mounted) return;
      setState(() => pending.addAll(files.take(5 - urls.length - pending.length)));
      await persist();
      await uploadPending();
    } catch (_) { if (mounted) setState(() => error = l10n.issueScreensCouldNotOpenPhotos); }
  }
  Future<void> uploadPending() async {
    if (uploading) return;
    final l10n = context.l10n;
    setState(() { uploading = true; error = null; });
    try {
      for (final file in [...pending]) {
        final bytes = await file.readAsBytes();
        if (bytes.length > 8 * 1024 * 1024) throw StateError(l10n.issueScreensPhotoTooBig);
        upload = CancelToken();
        final url = await ref.read(issueRepositoryProvider).upload(bytes, file.name, cancelToken: upload, onProgress: (sent, total) {
          if (mounted) setState(() => progress = total > 0 ? l10n.issueScreensUploadingPercent((100 * sent / total).round()) : l10n.issueScreensUploading);
        });
        if (!mounted) return;
        setState(() { urls.add(url); pending.remove(file); });
        await persist();
      }
    } catch (e) {
      if (mounted) setState(() => error = e is StateError ? e.message.toString() : l10n.issueScreensUploadStopped);
    } finally { if (mounted) setState(() { uploading = false; progress = ''; }); }
  }
  /// A report that was already sent (a retry) keeps what was sent; a new one needs a category and a description.
  bool validate() {
    setState(() {
      categoryError = category == null ? context.l10n.issueScreensChooseType : null;
      descriptionError = description.text.trim().isEmpty ? context.l10n.issueScreensDescribe : null;
    });
    return categoryError == null && descriptionError == null;
  }
  Future<void> send() async {
    if (sending || uploading || pending.isNotEmpty || (submitted == null && !validate())) return;
    final l10n = context.l10n;
    // The screen can close while this runs; the container outlives it.
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() { sending = true; error = null; });
    try {
      submitted ??= CreateIssueDto(category: category!, description: description.text.trim(), photoUrls: [...urls]);
      await persist();
      final issue = await container.read(issueRepositoryProvider).create(widget.orderId, submitted!, requestKey);
      await prefs.remove(draftKey);
      container.invalidate(issuesProvider);
      if (mounted) context.pushReplacement(Routes.issue(issue.id));
    } catch (e) {
      if (!mounted) return;
      final failure = ApiFailure.from(e);
      final rejected = failure.kind == ApiFailureKind.rejected && failure.code != 'IDEMPOTENCY_KEY_REUSED';
      setState(() {
        sending = false;
        if (rejected) {
          submitted = null;
          requestKey = newUuid();
          error = failure.message ?? l10n.issueScreensNeedsCorrection;
        } else {
          error = l10n.issueScreensCouldNotConfirm;
        }
      });
      if (rejected) await persist();
    }
  }
  @override
  Widget build(BuildContext context) {
    final order = ref.watch(orderProvider(widget.orderId));
    final t = context.text;
    final l10n = context.l10n;
    if (order.value == null) { return Scaffold(appBar: AppBar(title: Text(l10n.issueScreensReportTitle)), body: order.hasError
      ? StateView(icon: LucideIcons.circleAlert, title: l10n.issueScreensOrderLoadTitle, body: l10n.issueScreensOrderLoadBody,
        primary: IdButton(label: l10n.commonTryAgain, onPressed: () => ref.invalidate(orderProvider(widget.orderId)))) : const IdLoading()); }
    return PopScope(canPop: !sending, child: Scaffold(appBar: AppBar(title: Text(l10n.issueScreensReportTitle)),
      body: ListView(padding: const EdgeInsets.all(IdSpace.s5), children: [
        Text(order.value!.orderNumber, style: t.orderId),
        const SizedBox(height: IdSpace.s3),
        Text(l10n.issueScreensTellUs, style: t.titleLg),
        const SizedBox(height: IdSpace.s4),
        IdSelectField<IssueCategory>(label: l10n.issueScreensProblemType, sheetTitle: l10n.issueScreensWhatWentWrong, options: issueCategories, value: category,
          error: categoryError, enabled: !sending && submitted == null,
          onChanged: (v) { setState(() { category = v; categoryError = null; }); persist(); }),
        const SizedBox(height: IdSpace.s4),
        IdTextField(label: l10n.issueScreensWhatHappened, controller: description, enabled: !sending && submitted == null, minLines: 4, maxLines: 8, maxLength: 2000,
          textCapitalization: TextCapitalization.sentences, help: l10n.issueScreensWhatHappenedHelp, error: descriptionError,
          onChanged: (_) { if (descriptionError != null) setState(() => descriptionError = null); persist(); }),
        const SizedBox(height: IdSpace.s4),
        Text(l10n.issueScreensPhotosLabel, style: t.labelSm),
        const SizedBox(height: IdSpace.s2),
        for (final url in urls) ListTile(leading: SizedBox(width: 48, height: 48, child: Image.network(url, fit: BoxFit.cover, cacheWidth: (48 * MediaQuery.devicePixelRatioOf(context)).round(), semanticLabel: l10n.issueScreensSelectedPhoto, errorBuilder: (_, _, _) => const Icon(LucideIcons.image))), title: Text(l10n.issueScreensUploadedPhoto(urls.indexOf(url) + 1)),
          trailing: IconButton(tooltip: l10n.issueScreensRemoveUploadedPhoto(urls.indexOf(url) + 1), onPressed: sending || uploading || submitted != null ? null : () { setState(() => urls.remove(url)); persist(); }, icon: const Icon(LucideIcons.x))),
        for (final file in [...pending]) ListTile(leading: const Icon(LucideIcons.image), title: Text(l10n.issueScreensPendingPhoto(file.name)),
          trailing: IconButton(tooltip: l10n.issueScreensRemovePendingPhoto, onPressed: sending || uploading ? null : () { setState(() => pending.remove(file)); persist(); }, icon: const Icon(LucideIcons.x))),
        if (urls.length + pending.length < 5 && submitted == null) IdButton.outline(label: l10n.issueScreensAddPhotos, icon: LucideIcons.imagePlus, onPressed: sending || uploading ? null : choosePhotos, expand: true),
        if (uploading) ...[Text(progress.isEmpty ? l10n.issueScreensUploading : progress, style: t.body), IdButton.text(label: l10n.issueScreensStopUpload, onPressed: () => upload?.cancel())],
        if (!uploading && pending.isNotEmpty) IdButton.outline(label: l10n.issueScreensRetryUpload, onPressed: uploadPending),
        if (error != null) Text(error!, style: t.body.copyWith(color: context.colors.danger)),
        const SizedBox(height: IdSpace.s4),
        Text(keepLastWordsTogether(l10n.issueScreensFollowReplies), style: t.body),
        if (pending.isNotEmpty) Text(l10n.issueScreensPendingBlocksSend, style: t.body),
        const SizedBox(height: IdSpace.s4),
        IdButton(label: submitted == null ? l10n.issueScreensSendReport : l10n.issueScreensRetrySameReport, loading: sending, onPressed: uploading || pending.isNotEmpty ? null : send, expand: true),
      ]),
    ));
  }
}

class IssuesScreen extends ConsumerStatefulWidget {
  const IssuesScreen({super.key, this.orderId});
  final String? orderId;
  @override
  ConsumerState<IssuesScreen> createState() => _IssuesState();
}
class _IssuesState extends ConsumerState<IssuesScreen> {
  int page = 1;
  @override
  Widget build(BuildContext context) {
    final query = (orderId: widget.orderId, page: page);
    final async = ref.watch(issuesProvider(query));
    final l10n = context.l10n;
    return Scaffold(appBar: AppBar(title: Text(l10n.issueScreensYourReports)), body: async.when(
      loading: () => const IdLoading(),
      error: (_, _) => StateView(icon: LucideIcons.circleAlert, title: l10n.issueScreensReportsLoadTitle, body: l10n.commonCheckConnection, primary: IdButton(label: l10n.commonTryAgain, onPressed: () => ref.invalidate(issuesProvider(query)))),
      data: (data) => data.items.isEmpty ? StateView(icon: LucideIcons.messageSquare, title: l10n.issueScreensNoReportsTitle, body: l10n.issueScreensNoReportsBody)
        : RefreshIndicator(onRefresh: () async { ref.invalidate(issuesProvider(query)); await ref.read(issuesProvider(query).future); }, child: ListView(padding: const EdgeInsets.all(IdSpace.s5), children: [
          for (final issue in data.items) IdListRow(icon: LucideIcons.messageSquare, label: '${issue.orderNumber} · ${issueCategories[issue.category] ?? l10n.issueScreensReport}',
            value: issueStatusLabel(issue.status), onTap: () => context.push(Routes.issue(issue.id))),
          Wrap(spacing: IdSpace.s5, children: [IdButton.text(label: l10n.issueScreensPrevious, onPressed: page > 1 ? () => setState(() => page--) : null),
            IdButton.text(label: l10n.issueScreensNext, onPressed: page * data.pageSize < data.total ? () => setState(() => page++) : null)]),
        ])),
    ));
  }
}

class IssueDetailScreen extends ConsumerStatefulWidget {
  const IssueDetailScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<IssueDetailScreen> createState() => _IssueDetailState();
}
class _IssueDetailState extends ConsumerState<IssueDetailScreen> {
  final reply = TextEditingController();
  bool sending = false;
  String? error;
  @override
  void dispose() { reply.dispose(); super.dispose(); }
  Future<void> send() async {
    if (sending || reply.text.trim().isEmpty) return;
    final l10n = context.l10n;
    setState(() { sending = true; error = null; });
    try { await ref.read(issueRepositoryProvider).reply(widget.id, reply.text.trim()); reply.clear(); ref.invalidate(issueProvider(widget.id)); }
    catch (_) { if (mounted) setState(() => error = l10n.issueScreensReplyFailed); }
    finally { if (mounted) setState(() => sending = false); }
  }
  @override
  Widget build(BuildContext context) {
    final async = ref.watch(issueProvider(widget.id));
    final t = context.text;
    final l10n = context.l10n;
    return Scaffold(appBar: AppBar(title: Text(l10n.issueScreensReportDetails)), body: async.when(
      loading: () => const IdLoading(),
      error: (_, _) => StateView(icon: LucideIcons.circleAlert, title: l10n.issueScreensReportLoadTitle, body: l10n.issueScreensReportLoadBody, primary: IdButton(label: l10n.commonTryAgain, onPressed: () => ref.invalidate(issueProvider(widget.id)))),
      data: (issue) => ListView(padding: const EdgeInsets.all(IdSpace.s5), children: [
        SelectableText(l10n.issueScreensReportId(issue.id), style: t.caption),
        Text(issueStatusLabel(issue.status), style: t.titleLg),
        Align(alignment: Alignment.centerLeft, child: IdButton.text(label: issue.orderNumber, icon: LucideIcons.chevronRight, iconAtEnd: true, onPressed: () => context.push(Routes.order(issue.orderId)))),
        Text(issueCategories[issue.category] ?? l10n.issueScreensReport, style: t.title),
        Text(issue.description, style: t.bodyLg),
        if (issue.firstResponseDueAt != null && issue.acknowledgedAt == null) Text(l10n.issueScreensFirstResponse(istDateTimeLabel(issue.firstResponseDueAt!)), style: t.body),
        for (final url in issue.photoUrls) Padding(padding: const EdgeInsets.symmetric(vertical: IdSpace.s2), child: Image.network(url, semanticLabel: l10n.issueScreensEvidencePhoto, height: 180, cacheHeight: (180 * MediaQuery.devicePixelRatioOf(context)).round(), fit: BoxFit.contain,
          errorBuilder: (_, _, _) => Text(l10n.issueScreensPhotoLoadFailed))),
        const SizedBox(height: IdSpace.s4),
        if (issue.messages.isEmpty) Text(l10n.issueScreensNoReplies, style: t.body),
        for (final message in issue.messages) Padding(padding: const EdgeInsets.only(bottom: IdSpace.s3), child: IdCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(message.fromStaff ? l10n.issueScreensTeam : l10n.issueScreensYou, style: t.title), Text(message.body, style: t.body), Text(istDateTimeLabel(message.createdAt), style: t.caption),
        ]))),
        if (issue.resolutionNote != null) IdCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l10n.issueScreensResolution(issue.resolutionNote!), style: t.bodyLg),
          if ((issue.compensationPaise ?? 0) > 0) Text(l10n.issueScreensRemedy(rupees(issue.compensationPaise!)), style: t.body),
        ])),
        if (issue.status == IssueStatus.open || issue.status == IssueStatus.acknowledged) ...[
          IdTextField(label: l10n.issueScreensReplyLabel, controller: reply, enabled: !sending, minLines: 2, maxLines: 6, maxLength: 2000,
            textCapitalization: TextCapitalization.sentences, error: error),
          const SizedBox(height: IdSpace.s3),
          IdButton(label: l10n.issueScreensSendReply, loading: sending, onPressed: send, expand: true),
        ],
        IdButton.text(label: l10n.issueScreensRefresh, icon: LucideIcons.refreshCw, onPressed: () => ref.invalidate(issueProvider(widget.id))),
      ]),
    ));
  }
}
