import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/env.dart';
import '../../app/routes.dart';
import '../../core/phone.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_notice.dart';
import '../../design/widgets/id_button.dart';
import '../../l10n/l10n.dart';
import '../area_interest/area_interest.dart';
import '../auth/session.dart';
import 'address_args.dart';
import 'location_service.dart';
import 'map_pin_controller.dart';
import 'pin_map.dart';
import 'place.dart';

/// Adding an address: put the pin on the pickup spot, then fill in the details.
///
/// With a Maps key the customer moves a map under a fixed pin. Without one (or with location off)
/// they search for the address or use their current location; the rest of the flow is the same.
class MapPinScreen extends ConsumerStatefulWidget {
  const MapPinScreen({super.key, this.args = const PinArgs()});

  final PinArgs args;

  @override
  ConsumerState<MapPinScreen> createState() => _MapPinScreenState();
}

class _MapPinScreenState extends ConsumerState<MapPinScreen> {
  final _map = PinMapController();

  /// Back from the phone's settings, where the customer went to turn location on, or from Google's "Location Accuracy" pop-up
  /// after we stopped waiting: try again without another tap. After the pop-up it is quiet, so it cannot bring it back.
  late final _lifecycle = AppLifecycleListener(
    onResume: () {
      final state = ref.read(mapPinProvider);
      if (_wentToSettings) {
        _wentToSettings = false;
        unawaited(_useMyLocation());
      } else if (state.place == null && state.locateFailed && state.access == LocationAccess.unknown) {
        unawaited(_useMyLocation(quiet: true));
      }
    },
  );
  var _wentToSettings = false;

  @override
  void initState() {
    super.initState();
    _lifecycle; // starts listening
    unawaited(
      Future.microtask(() async {
        final controller = ref.read(mapPinProvider.notifier);
        final initial = widget.args.initial;
        if (initial != null) {
          await controller.start(initial);
        } else {
          await _useMyLocation();
        }
      }),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _openSettings() {
    _wentToSettings = true;
    unawaited(ref.read(locationServiceProvider).openSettings(ref.read(mapPinProvider).access));
  }

  Future<void> _useMyLocation({bool quiet = false}) async {
    final place = await ref.read(mapPinProvider.notifier).useCurrentLocation(quiet: quiet);
    if (place != null && mounted) {
      await _map.moveTo(place.latitude, place.longitude);
    }
  }

  Future<void> _search() async {
    final place = await context.push<Place>(Routes.addressSearch);
    if (place == null || !mounted) return;
    await ref.read(mapPinProvider.notifier).choose(place);
    await _map.moveTo(place.latitude, place.longitude);
  }

  Future<void> _confirm(Place place, {bool tellMe = false}) async {
    if (widget.args.mode == PinMode.changeLocation) {
      context.pop(place);
      return;
    }
    final args = FormArgs(
      draft: AddressDraft.fromPlace(place),
      returnTo: widget.args.returnTo,
      tellMe: tellMe,
    );
    // Saved: this screen is done too, and the customer is back where they were (Home, or checkout with their basket).
    final saved = await context.push<AddressDto>(Routes.addressDetails, extra: args);
    if (saved != null && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mapPinProvider);
    final c = context.colors;
    final initial = widget.args.initial;
    final session = ref.watch(sessionProvider).value;
    final phone = session is SignedIn && session.profile.phone != null ? IndianPhone.display(session.profile.phone!) : null;

    if (!AppEnv.mapsEnabled) {
      return Scaffold(
        backgroundColor: context.plainPage,
        appBar: AppBar(
          backgroundColor: appBarFill(context.plainPage),
          title: Text(context.l10n.mapPinTitle),
        ),
        body: ListView(
          padding: const EdgeInsets.only(top: IdSpace.s4),
          children: [
            _Sheet(
              state: state,
              onUseLocation: _useMyLocation,
              onSearch: _search,
              onConfirm: _confirm,
              signedInPhone: phone,
              onOpenSettings: _openSettings,
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: c.bg,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: PinMap(
                    controller: _map,
                    initialLatitude: initial?.latitude,
                    initialLongitude: initial?.longitude,
                    onMoved: (lat, lng) =>
                        ref.read(mapPinProvider.notifier).pinMoved(lat, lng),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      IdSpace.s2,
                      IdSpace.s1,
                      IdSpace.s4,
                      0,
                    ),
                    child: Row(
                      children: [
                        Material(
                          color: c.surface,
                          shape: const CircleBorder(),
                          elevation: 3,
                          child: BackButton(onPressed: context.pop),
                        ),
                        const SizedBox(width: IdSpace.s2),
                        Expanded(child: _SearchField(onTap: _search)),
                      ],
                    ),
                  ),
                ),
                if (AppEnv.mapsEnabled)
                  Positioned(
                    right: IdSpace.s4,
                    bottom: IdSpace.s4,
                    child: Material(
                      color: c.surface,
                      shape: const CircleBorder(),
                      elevation: 3,
                      child: IconButton(
                        icon: state.locating
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(LucideIcons.locate, color: c.primary),
                        tooltip: context.l10n.mapPinUseLocation,
                        onPressed: state.locating ? null : _useMyLocation,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.6,
            ),
            child: SingleChildScrollView(
              child: _Sheet(
                state: state,
                onUseLocation: _useMyLocation,
                onSearch: _search,
                onConfirm: _confirm,
                signedInPhone: phone,
                onOpenSettings: _openSettings,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: context.l10n.mapPinSearchPlace,
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        elevation: 3,
        borderRadius: BorderRadius.circular(IdRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(IdRadius.md),
          onTap: onTap,
          child: SizedBox(
            height: IdSize.inputHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.search,
                    size: IdSize.iconMd,
                    color: c.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.l10n.mapPinSearchHint,
                      style: context.text.bodyLg.copyWith(color: c.textMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({
    required this.state,
    required this.onUseLocation,
    required this.onSearch,
    required this.onConfirm,
    required this.onOpenSettings,
    this.signedInPhone,
  });

  final MapPinState state;
  final VoidCallback onUseLocation;
  final VoidCallback onSearch;
  final void Function(Place, {bool tellMe}) onConfirm;
  final VoidCallback onOpenSettings;

  /// "+91 98765 43210": the number the customer signed in with, named in the "Tell me when you're here" consent line.
  final String? signedInPhone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(IdRadius.xl),
        ),
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s5,
            IdSpace.s3,
            IdSpace.s5,
            IdSpace.s4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedSize(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 160),
                alignment: Alignment.topCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // The phone's location could not be used: say why, so the tap is not silently ignored.
                    if (state.place != null && state.locateFailed) ...[
                      _locateNotice(context),
                      const SizedBox(height: IdSpace.s3),
                    ],
                    _content(context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Why the phone's location could not be used, and the one thing to do about it. What to do instead is said below it.
  Widget _locateNotice(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    final needsSettings = state.access == LocationAccess.serviceOff || state.access == LocationAccess.deniedForever;
    return _Notice(
      icon: LucideIcons.mapPinOff,
      tone: c.warningSoft,
      iconColor: c.warning,
      text: switch (state.access) {
        LocationAccess.serviceOff => l.mapPinServiceOff,
        LocationAccess.deniedForever => l.mapPinBlocked,
        LocationAccess.denied => l.mapPinDenied,
        _ => l.mapPinNotFound,
      },
      action: needsSettings ? l.mapPinTurnOn : l.commonTryAgain,
      onAction: needsSettings ? onOpenSettings : onUseLocation,
    );
  }

  Widget _content(BuildContext context) {
    final t = context.text;
    final c = context.colors;
    final place = state.place;

    if (place == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              state.resolving || state.locating
                  ? context.l10n.mapPinFinding
                  : context.l10n.mapPinWhere,
              style: t.titleLg,
            ),
          ),
          const SizedBox(height: IdSpace.s2),
          if (state.locateFailed) ...[
            _locateNotice(context),
            const SizedBox(height: IdSpace.s3),
          ],
          // The map works on its own, with no location and no search: say so, or people wait for something to happen.
          Text(
            AppEnv.mapsEnabled ? context.l10n.mapPinIntroMap : context.l10n.mapPinIntro,
            style: t.body.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s4),
          IdButton(
            label: context.l10n.mapPinSearchAddress,
            icon: LucideIcons.search,
            expand: true,
            onPressed: onSearch,
          ),
          // After a failure the notice above holds "Try again" or "Turn on".
          if (!state.locateFailed) ...[
            const SizedBox(height: IdSpace.s2),
            IdButton.outline(
              label: context.l10n.mapPinUseLocation,
              icon: LucideIcons.locate,
              expand: true,
              loading: state.locating,
              onPressed: onUseLocation,
            ),
          ],
        ],
      );
    }

    if (state.outsideArea) {
      final where = place.area ?? place.city ?? context.l10n.addressFormThisArea;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: c.warningSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(LucideIcons.mapPinOff, color: c.warning),
              ),
              const SizedBox(width: IdSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(context.l10n.mapPinNotHereTitle(where), style: t.titleLg),
                    ),
                    const SizedBox(height: IdSpace.s1),
                    Text(
                      [
                        place.title,
                        place.subtitle,
                      ].where((s) => s.isNotEmpty).join(' · '),
                      style: t.body.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: IdSpace.s3),
          Text(
            context.l10n.mapPinNotHereBody,
            style: t.bodyLg,
          ),
          const SizedBox(height: IdSpace.s4),
          IdButton(label: context.l10n.mapPinChangeLocation, expand: true, onPressed: onSearch),
          const SizedBox(height: IdSpace.s2),
          IdButton.outline(
            label: context.l10n.mapPinTellMe,
            icon: LucideIcons.bellRing,
            expand: true,
            onPressed: () => onConfirm(place, tellMe: true),
          ),
          const SizedBox(height: IdSpace.s2),
          Text(
            tellMeConsent(place: where, phone: signedInPhone),
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s1),
          IdButton.text(
            label: context.l10n.mapPinSaveForLater,
            expand: true,
            onPressed: () => onConfirm(place),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(place.title, style: t.titleLg)),
        if (place.subtitle.isNotEmpty)
          Text(place.subtitle, style: t.body.copyWith(color: c.textMuted)),
        const SizedBox(height: IdSpace.s3),
        _Notice(
          icon: LucideIcons.mapPin,
          tone: c.primarySoft,
          iconColor: c.onPrimarySoft,
          text: AppEnv.mapsEnabled
              ? context.l10n.mapPinMoveMap
              : context.l10n.mapPinSearchAgain,
        ),
        const SizedBox(height: IdSpace.s4),
        IdButton(
          label: context.l10n.mapPinConfirm,
          expand: true,
          loading: state.resolving,
          onPressed: () => onConfirm(place),
        ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.tone,
    required this.iconColor,
    required this.text,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final Color tone;
  final Color iconColor;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => IdNotice(
        icon: icon,
        iconColor: iconColor,
        text: text,
        background: tone,
        actionLabel: action,
        onAction: onAction,
      );
}
