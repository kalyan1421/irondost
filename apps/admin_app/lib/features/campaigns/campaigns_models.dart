import '../../data/api_client.dart';
import '../../l10n/l10n.dart';

const int campaignTitleMax = 65;
const int campaignBodyMax = 240;

final RegExp _sixDigitPinPattern = RegExp(r'^\d{6}$');
final RegExp _appRouteLinkPattern = RegExp(r'^/[A-Za-z0-9\-._~/?=&%]*$');

/// Tap-destination presets matching web `LINK_PRESETS` (`audience.ts`).
enum CampaignLinkPreset {
  none(null),
  catalogue('/catalogue'),
  offers('/offers'),
  basket('/basket'),
  orders('/orders'),
  custom(null);

  const CampaignLinkPreset(this.fixedLink);

  final String? fixedLink;

  String label(AppLocalizations l10n) => switch (this) {
    CampaignLinkPreset.none => l10n.campaignLinkPresetNone,
    CampaignLinkPreset.catalogue => l10n.campaignLinkPresetCatalogue,
    CampaignLinkPreset.offers => l10n.campaignLinkPresetOffers,
    CampaignLinkPreset.basket => l10n.campaignLinkPresetBasket,
    CampaignLinkPreset.orders => l10n.campaignLinkPresetOrders,
    CampaignLinkPreset.custom => l10n.campaignLinkPresetCustom,
  };
}

/// Parses comma/whitespace-separated 6-digit Indian PIN codes, deduplicating while preserving order.
/// Returns `null` when empty or when any token is not a 6-digit PIN code.
List<String>? parseCampaignPincodes(String raw) {
  final parts = raw
      .split(RegExp(r'[\s,]+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty ||
      parts.any((part) => !_sixDigitPinPattern.hasMatch(part))) {
    return null;
  }
  final seen = <String>{};
  return <String>[
    for (final part in parts)
      if (seen.add(part)) part,
  ];
}

/// Validates a campaign tap target (`"/offers"` app route or `"https://..."` link).
bool isValidCampaignLink(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return false;
  if (_appRouteLinkPattern.hasMatch(trimmed)) {
    return !trimmed.startsWith('//');
  }
  final uri = Uri.tryParse(trimmed);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// Human audience summary for history rows and confirm dialogs.
String campaignAudienceLabel(CampaignAudience audience, AppLocalizations l10n) {
  return switch (audience) {
    CampaignAudience.all ||
    CampaignAudience.$unknown => l10n.campaignAudienceAllLabel,
    CampaignAudience.area => l10n.campaignAudienceAreaLabel,
    CampaignAudience.inactive => l10n.campaignAudienceInactiveLabel,
    CampaignAudience.neverOrdered => l10n.campaignAudienceNeverLabel,
  };
}

String campaignAudienceHint(CampaignAudience audience, AppLocalizations l10n) {
  return switch (audience) {
    CampaignAudience.all ||
    CampaignAudience.$unknown => l10n.campaignAudienceAllHint,
    CampaignAudience.area => l10n.campaignAudienceAreaHint,
    CampaignAudience.inactive => l10n.campaignAudienceInactiveHint,
    CampaignAudience.neverOrdered => l10n.campaignAudienceNeverHint,
  };
}

String campaignHistoryAudienceSummary(
  CampaignDto campaign,
  AppLocalizations l10n,
) {
  return switch (campaign.audience) {
    CampaignAudience.all ||
    CampaignAudience.$unknown => l10n.campaignAudienceAllLabel,
    CampaignAudience.area => l10n.campaignAudiencePinSummary(
      campaign.pincodes.join(', '),
    ),
    CampaignAudience.inactive => l10n.campaignAudienceInactiveSummary(
      '${campaign.inactiveDays?.toInt() ?? '?'}',
    ),
    CampaignAudience.neverOrdered => l10n.campaignAudienceNeverLabel,
  };
}
