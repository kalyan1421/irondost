import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../auth/auth_repository.dart';
import 'app_versions_models.dart';
import 'app_versions_providers.dart';

String _appLabel(ClientApp app, AppLocalizations l10n) {
  return switch (app) {
    ClientApp.customer => l10n.appVersionsAppCustomer,
    ClientApp.admin => l10n.appVersionsAppAdmin,
    ClientApp.partner || ClientApp.$unknown => l10n.notifLogAppOther,
  };
}

String _platformLabel(DevicePlatform platform, AppLocalizations l10n) {
  return switch (platform) {
    DevicePlatform.ios => l10n.appVersionsPlatformIos,
    DevicePlatform.android => l10n.appVersionsPlatformAndroid,
    DevicePlatform.web || DevicePlatform.$unknown => platform.toString(),
  };
}

/// App versions screen (`/more/app-versions`).
///
/// Only `SUPER_ADMIN` can view or edit minimum and latest versions. Excludes `ClientApp.partner`
/// and requires a strong acknowledgement confirmation before sending `PUT /v1/app-versions`.
class AppVersionsScreen extends ConsumerStatefulWidget {
  const AppVersionsScreen({super.key});

  @override
  ConsumerState<AppVersionsScreen> createState() => _AppVersionsScreenState();
}

class _AppVersionsScreenState extends ConsumerState<AppVersionsScreen> {
  ClientApp _selectedApp = ClientApp.customer;

  Future<void> _refreshAll() async {
    try {
      await Future.wait(<Future<void>>[
        for (final platform in editablePlatforms)
          ref
              .read(
                appVersionProvider((
                  app: _selectedApp,
                  platform: platform,
                )).notifier,
              )
              .refresh(),
      ]);
    } on Object catch (error) {
      if (!mounted) return;
      final message = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final user = ref.watch(currentAdminUserProvider);
    final isSuperAdmin = user?.role == Role.superAdmin;

    if (!isSuperAdmin) {
      return Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Text(MoreSection.appVersions.label(l10n)),
        ),
        body: EmptyState(
          icon: Icons.smartphone_outlined,
          title: l10n.appVersionsSuperAdminOnlyTitle,
          body: l10n.appVersionsSuperAdminOnlyBody,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(MoreSection.appVersions.label(l10n)),
        actions: [
          IconButton(
            key: const ValueKey<String>('app-versions-refresh-button'),
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh),
            onPressed: () => unawaited(_refreshAll()),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s4,
            IdSpace.s3,
            IdSpace.s4,
            IdSpace.s8,
          ),
          children: [
            Text(
              l10n.appVersionsSubtitle,
              style: t.body.copyWith(color: c.textMuted),
            ),
            const SizedBox(height: IdSpace.s3),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: IdSpace.s2,
                runSpacing: IdSpace.s2,
                children: [
                  for (final app in editableClientApps)
                    ChoiceChip(
                      key: ValueKey<String>(
                        'app-versions-app-${app.toJson()}',
                      ),
                      label: Text(_appLabel(app, l10n)),
                      selected: _selectedApp == app,
                      onSelected: (selected) {
                        if (selected && _selectedApp != app) {
                          setState(() => _selectedApp = app);
                        }
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: IdSpace.s4),
            for (var i = 0; i < editablePlatforms.length; i++) ...[
              if (i > 0) const SizedBox(height: IdSpace.s4),
              _PlatformVersionCard(
                key: ValueKey<String>(
                  '${_selectedApp.toJson()}:${editablePlatforms[i].toJson()}',
                ),
                app: _selectedApp,
                platform: editablePlatforms[i],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlatformVersionCard extends ConsumerStatefulWidget {
  const _PlatformVersionCard({
    super.key,
    required this.app,
    required this.platform,
  });

  final ClientApp app;
  final DevicePlatform platform;

  @override
  ConsumerState<_PlatformVersionCard> createState() =>
      _PlatformVersionCardState();
}

class _PlatformVersionCardState extends ConsumerState<_PlatformVersionCard> {
  final TextEditingController _minCtrl = TextEditingController();
  final TextEditingController _latestCtrl = TextEditingController();
  final TextEditingController _urlCtrl = TextEditingController();
  final TextEditingController _messageCtrl = TextEditingController();

  bool _hydrated = false;
  AppVersionDto? _hydratedValue;
  bool _dirty = false;
  bool _saving = false;
  String? _validationError;

  AppVersionQuery get _query => (app: widget.app, platform: widget.platform);

  @override
  void dispose() {
    _minCtrl.dispose();
    _latestCtrl.dispose();
    _urlCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  void _hydrate(AppVersionDto? dto, {bool force = false}) {
    if (!force && _hydrated && _dirty) return;
    if (!force && _hydrated && identical(_hydratedValue, dto)) return;
    _minCtrl.text = dto?.minVersion ?? '';
    _latestCtrl.text = dto?.latestVersion ?? '';
    _urlCtrl.text = dto?.storeUrl ?? '';
    _messageCtrl.text = dto?.message ?? '';
    _hydrated = true;
    _hydratedValue = dto;
    _dirty = false;
    _validationError = null;
  }

  void _onEdited() {
    if (!_dirty || _validationError != null) {
      setState(() {
        _dirty = true;
        _validationError = null;
      });
    }
  }

  Future<void> _submit() async {
    if (_saving) return;
    final l10n = context.l10n;
    final validation = validateAppVersionInput(
      app: widget.app,
      platform: widget.platform,
      minVersion: _minCtrl.text,
      latestVersion: _latestCtrl.text,
      storeUrl: _urlCtrl.text,
      message: _messageCtrl.text,
      l10n: l10n,
    );
    if (validation.dto == null) {
      setState(() => _validationError = validation.error);
      return;
    }

    final dto = validation.dto!;
    final confirmed = await _showStrongConfirmDialog(dto);
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      final saved = await ref
          .read(appVersionProvider(_query).notifier)
          .save(dto);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _hydrate(saved, force: true);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.appVersionsSavedSnack)),
      );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      final message = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<bool?> _showStrongConfirmDialog(UpsertAppVersionDto dto) {
    final l10n = context.l10n;
    final appLabel = _appLabel(widget.app, l10n);
    final platformLabel = _platformLabel(widget.platform, l10n);
    var acknowledged = false;

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final c = dialogContext.colors;
        final t = dialogContext.text;
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              scrollable: true,
              title: Text(l10n.appVersionsConfirmTitle(appLabel, platformLabel)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(IdSpace.s3),
                    decoration: BoxDecoration(
                      color: c.warningSoft,
                      borderRadius: BorderRadius.circular(IdRadius.md),
                    ),
                    child: Text(
                      l10n.appVersionsConfirmWarning(
                        appLabel,
                        platformLabel,
                        dto.minVersion,
                      ),
                      style: t.caption.copyWith(color: c.warning),
                    ),
                  ),
                  const SizedBox(height: IdSpace.s3),
                  Text(
                    l10n.appVersionsConfirmSummary(
                      dto.minVersion,
                      dto.latestVersion,
                    ),
                    style: t.label,
                  ),
                  if (dto.storeUrl != null) ...[
                    const SizedBox(height: IdSpace.s1),
                    Text(
                      dto.storeUrl!,
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                  if (dto.message != null) ...[
                    const SizedBox(height: IdSpace.s1),
                    Text(
                      dto.message!,
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                  const SizedBox(height: IdSpace.s2),
                  const Divider(),
                  CheckboxListTile(
                    key: const ValueKey<String>('app-versions-confirm-ack'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: acknowledged,
                    onChanged: (next) =>
                        setDialogState(() => acknowledged = next ?? false),
                    title: Text(
                      l10n.appVersionsConfirmAckLabel(dto.minVersion),
                      style: t.caption,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(l10n.commonCancel),
                ),
                FilledButton(
                  key: const ValueKey<String>('app-versions-confirm-save'),
                  onPressed: () {
                    if (!acknowledged) return;
                    Navigator.of(dialogContext).pop(true);
                  },
                  child: Text(l10n.appVersionsConfirmSaveButton),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final platformCode = widget.platform.toJson();
    final versionAsync = ref.watch(appVersionProvider(_query));

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_platformLabel(widget.platform, l10n), style: t.title),
          const SizedBox(height: IdSpace.s3),
          versionAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: IdSpace.s4),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => ErrorState(
              title: l10n.errorDefaultTitle,
              body: ApiFailure.from(error).userMessage(l10n),
              onRetry: () => ref.invalidate(appVersionProvider(_query)),
            ),
            data: (current) {
              _hydrate(current);
              final storeHint = widget.platform == DevicePlatform.ios
                  ? l10n.appVersionsStoreUrlHintIos
                  : l10n.appVersionsStoreUrlHintAndroid;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (current == null) ...[
                    Text(
                      l10n.appVersionsNotSetNotice,
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                    const SizedBox(height: IdSpace.s3),
                  ],
                  TextField(
                    key: ValueKey<String>('app-versions-min-$platformCode'),
                    controller: _minCtrl,
                    enabled: !_saving,
                    onChanged: (_) => _onEdited(),
                    decoration: InputDecoration(
                      labelText: l10n.appVersionsMinLabel,
                      hintText: l10n.appVersionsVersionHint,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s3),
                  TextField(
                    key: ValueKey<String>('app-versions-latest-$platformCode'),
                    controller: _latestCtrl,
                    enabled: !_saving,
                    onChanged: (_) => _onEdited(),
                    decoration: InputDecoration(
                      labelText: l10n.appVersionsLatestLabel,
                      hintText: l10n.appVersionsVersionHint,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s3),
                  TextField(
                    key: ValueKey<String>('app-versions-url-$platformCode'),
                    controller: _urlCtrl,
                    enabled: !_saving,
                    keyboardType: TextInputType.url,
                    onChanged: (_) => _onEdited(),
                    decoration: InputDecoration(
                      labelText: l10n.appVersionsStoreUrlLabel,
                      hintText: storeHint,
                    ),
                  ),
                  const SizedBox(height: IdSpace.s3),
                  TextField(
                    key: ValueKey<String>('app-versions-message-$platformCode'),
                    controller: _messageCtrl,
                    enabled: !_saving,
                    maxLength: maxAppVersionMessageLength,
                    onChanged: (_) => _onEdited(),
                    decoration: InputDecoration(
                      labelText: l10n.appVersionsMessageLabel,
                      hintText: l10n.appVersionsMessageHint,
                    ),
                  ),
                  if (_validationError != null) ...[
                    const SizedBox(height: IdSpace.s2),
                    Text(
                      _validationError!,
                      style: t.caption.copyWith(color: c.danger),
                    ),
                  ],
                  const SizedBox(height: IdSpace.s3),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: IdSpace.s2,
                      runSpacing: IdSpace.s2,
                      alignment: WrapAlignment.end,
                      children: [
                        FilledButton(
                          key: ValueKey<String>(
                            'app-versions-save-$platformCode',
                          ),
                          onPressed: _saving ? null : () => unawaited(_submit()),
                          child: Text(l10n.commonSave),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
