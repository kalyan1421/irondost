import 'package:flutter/foundation.dart';

import '../../l10n/l10n.dart';

const int duesPageSize = 20;

/// Immutable filter state for the Dues screen (`/more/dues`).
@immutable
class DuesFilter {
  const DuesFilter({
    this.customer = '',
    this.minDaysOverdue,
    this.includeWaived = false,
  });

  final String customer;
  final int? minDaysOverdue;
  final bool includeWaived;

  bool get isFiltered =>
      customer.trim().isNotEmpty || minDaysOverdue != null || includeWaived;

  DuesFilter withCustomer(String nextCustomer) {
    return DuesFilter(
      customer: nextCustomer.trim(),
      minDaysOverdue: minDaysOverdue,
      includeWaived: includeWaived,
    );
  }

  DuesFilter withMinDaysOverdue(int? nextMinDays) {
    return DuesFilter(
      customer: customer,
      minDaysOverdue: nextMinDays,
      includeWaived: includeWaived,
    );
  }

  DuesFilter toggleIncludeWaived() {
    return DuesFilter(
      customer: customer,
      minDaysOverdue: minDaysOverdue,
      includeWaived: !includeWaived,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is DuesFilter &&
            other.customer == customer &&
            other.minDaysOverdue == minDaysOverdue &&
            other.includeWaived == includeWaived);
  }

  @override
  int get hashCode => Object.hash(customer, minDaysOverdue, includeWaived);
}

String formatDuesDays(int days, AppLocalizations l10n) {
  return days == 1
      ? l10n.duesDaysSingular('1')
      : l10n.duesDaysPlural('$days');
}
