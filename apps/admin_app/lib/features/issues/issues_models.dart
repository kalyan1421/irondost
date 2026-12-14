import 'package:flutter/foundation.dart';

import '../../data/api/export.dart';
import '../../design/widgets/status_chip.dart';
import '../../l10n/l10n.dart';

const int issuesPageSize = 25;
const int issueResolutionMinLength = 3;
const int issueResolutionMaxLength = 1000;
const int issueReplyMaxLength = 2000;
const int maxIssueRemedyRupees = 100000;

/// Immutable filter state for the Issues list (`/more/issues`).
@immutable
class IssuesFilter {
  const IssuesFilter({
    this.status = IssueStatus.open,
    this.search = '',
    this.overdue = false,
    this.handledById,
  });

  /// `null` means All statuses; defaults to `IssueStatus.open` ("New").
  final IssueStatus? status;
  final String search;
  final bool overdue;
  final String? handledById;

  bool get isAssignedToMe => handledById != null && handledById!.isNotEmpty;

  bool get isFiltered =>
      status != IssueStatus.open ||
      search.trim().isNotEmpty ||
      overdue ||
      isAssignedToMe;

  IssuesFilter selectStatus(IssueStatus? nextStatus) {
    return IssuesFilter(
      status: nextStatus,
      search: search,
      overdue: overdue,
      handledById: handledById,
    );
  }

  IssuesFilter withSearch(String nextSearch) {
    return IssuesFilter(
      status: status,
      search: nextSearch.trim(),
      overdue: overdue,
      handledById: handledById,
    );
  }

  IssuesFilter toggleOverdue() {
    return IssuesFilter(
      status: status,
      search: search,
      overdue: !overdue,
      handledById: handledById,
    );
  }

  IssuesFilter toggleAssignedToMe(String? currentUserId) {
    final nextHandledBy = isAssignedToMe ? null : currentUserId;
    return IssuesFilter(
      status: status,
      search: search,
      overdue: overdue,
      handledById: nextHandledBy,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is IssuesFilter &&
            other.status == status &&
            other.search == search &&
            other.overdue == overdue &&
            other.handledById == handledById);
  }

  @override
  int get hashCode => Object.hash(status, search, overdue, handledById);
}

bool isIssueClosed(IssueStatus status) {
  return status == IssueStatus.resolved || status == IssueStatus.rejected;
}

bool isIssueOverdue(IssueDto issue, DateTime nowUtc) {
  return issue.status == IssueStatus.open &&
      issue.acknowledgedAt == null &&
      issue.firstResponseDueAt != null &&
      issue.firstResponseDueAt!.isBefore(nowUtc);
}

String issueCategoryLabel(IssueCategory category, AppLocalizations l10n) {
  return switch (category) {
    IssueCategory.valueLate => l10n.issuesCategoryLate,
    IssueCategory.missedPickup => l10n.issuesCategoryMissedPickup,
    IssueCategory.damaged => l10n.issuesCategoryDamaged,
    IssueCategory.missingItem => l10n.issuesCategoryMissingItem,
    IssueCategory.quality => l10n.issuesCategoryQuality,
    IssueCategory.billing => l10n.issuesCategoryBilling,
    IssueCategory.rider => l10n.issuesCategoryRider,
    IssueCategory.other || IssueCategory.$unknown => l10n.issuesCategoryOther,
  };
}

(String label, StatusTone tone) issueStatusChip(
  IssueStatus status,
  AppLocalizations l10n,
) {
  return switch (status) {
    IssueStatus.open => (l10n.issuesStatusNew, StatusTone.danger),
    IssueStatus.acknowledged => (
      l10n.issuesStatusInProgress,
      StatusTone.warning,
    ),
    IssueStatus.resolved => (l10n.issuesStatusResolved, StatusTone.success),
    IssueStatus.rejected ||
    IssueStatus.$unknown => (l10n.issuesStatusRejected, StatusTone.neutral),
  };
}

/// Parses an optional rupee input (`0` to `100,000`, up to 2 decimal places) into paise.
({bool valid, int? paise}) parseOptionalRemedyPaise(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return (valid: true, paise: null);
  }
  final parsed = double.tryParse(trimmed);
  if (parsed == null ||
      !parsed.isFinite ||
      parsed < 0 ||
      parsed > maxIssueRemedyRupees) {
    return (valid: false, paise: null);
  }
  final scaled = parsed * 100;
  final rounded = scaled.round();
  if ((scaled - rounded).abs() > 1e-6) {
    return (valid: false, paise: null);
  }
  return (valid: true, paise: rounded);
}
