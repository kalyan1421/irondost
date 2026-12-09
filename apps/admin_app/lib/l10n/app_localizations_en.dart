// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'IronDost Admin';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonLoading => 'Loading';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonClose => 'Close';

  @override
  String get commonFree => 'Free';

  @override
  String get commonUnnamedCustomer => 'Unnamed customer';

  @override
  String get commonNoNumberYet => 'No number yet';

  @override
  String get commonExpress => 'Express';

  @override
  String get errorDefaultTitle => 'Something went wrong';

  @override
  String get tabToday => 'Today';

  @override
  String get tabOrders => 'Orders';

  @override
  String get tabNewOrder => 'New order';

  @override
  String get tabMore => 'More';

  @override
  String get tabMe => 'Me';

  @override
  String get todayEmptyTitle => 'Nothing scheduled today';

  @override
  String get todayEmptyBody =>
      'Pickups, workshop counts and deliveries for today will show up here.';

  @override
  String get ordersEmptyTitle => 'No orders yet';

  @override
  String get ordersEmptyBody =>
      'This screen is on its way. Use the web admin for now.';

  @override
  String get newOrderEmptyTitle => 'Walk-in and phone orders';

  @override
  String get newOrderEmptyBody =>
      'This screen is on its way. Use the web admin for now.';

  @override
  String get meEmptyTitle => 'Admin account';

  @override
  String get meEmptyBody =>
      'Staff sign-in and session details will appear here once connected.';

  @override
  String get environmentSectionTitle => 'Environment';

  @override
  String get environmentFlavorLabel => 'Flavor';

  @override
  String get moreGroupOperations => 'Operations';

  @override
  String get moreGroupStorefront => 'Storefront';

  @override
  String get moreGroupMonitoring => 'Reports and logs';

  @override
  String get moreGroupAdministration => 'Administration';

  @override
  String get moreCustomers => 'Customers';

  @override
  String get morePayments => 'Payments';

  @override
  String get moreDues => 'Dues';

  @override
  String get moreIssues => 'Issues';

  @override
  String get moreCatalogue => 'Catalogue and prices';

  @override
  String get morePromotions => 'Promotions';

  @override
  String get moreBanners => 'Banners';

  @override
  String get moreCampaigns => 'Campaigns';

  @override
  String get moreReferrals => 'Referrals';

  @override
  String get moreInsights => 'Insights';

  @override
  String get moreOutsideArea => 'Outside area';

  @override
  String get moreNotificationLog => 'Notification log';

  @override
  String get moreSettings => 'Settings';

  @override
  String get moreStaff => 'Staff';

  @override
  String get moreAppVersions => 'App versions';

  @override
  String get moreAuditLog => 'Audit log';

  @override
  String get placeholderEmptyTitle => 'Coming soon';

  @override
  String get placeholderEmptyBody =>
      'This screen is on its way. Use the web admin for now.';

  @override
  String get signInTitle => 'Sign in';

  @override
  String get signInEmptyTitle => 'Staff sign-in';

  @override
  String get signInEmptyBody =>
      'Phone verification for IronDost admins arrives with authentication setup.';

  @override
  String get signInSubtitle => 'Sign in with your IronDost staff account.';

  @override
  String get signInEmailLabel => 'Email';

  @override
  String get signInEmailHint => 'name@irondost.in';

  @override
  String get signInEmailRequired => 'Enter your email address.';

  @override
  String get signInEmailInvalid => 'Enter a valid email address.';

  @override
  String get signInPasswordLabel => 'Password';

  @override
  String get signInPasswordRequired => 'Enter your password.';

  @override
  String get signInShowPassword => 'Show password';

  @override
  String get signInHidePassword => 'Hide password';

  @override
  String get signInSubmitButton => 'Sign in';

  @override
  String get signInErrorStaffOnly => 'This app is for IronDost staff only.';

  @override
  String get signInErrorFirebaseDisabled =>
      'Email sign-in needs Firebase, which is not set up in this build';

  @override
  String get signInErrorWrongPassword => 'Incorrect email or password.';

  @override
  String get signInErrorTooManyTries =>
      'Too many sign-in attempts. Wait a few minutes and try again.';

  @override
  String get signInErrorOffline =>
      'You are offline. Check your internet connection and try again.';

  @override
  String get signInErrorTimeout =>
      'The server took too long to respond. Try again.';

  @override
  String get signInErrorAccountDisabled =>
      'This admin account has been disabled.';

  @override
  String get signInErrorNotRegistered =>
      'This account is not registered. Ask a super admin to add you.';

  @override
  String get signInErrorServer =>
      'Could not reach IronDost right now. Try again shortly.';

  @override
  String get signInDevSectionTitle => 'Dev sign-in';

  @override
  String get signInDevSectionBody =>
      'Local API bypass (requires AUTH_DEV_BYPASS=true).';

  @override
  String get signInDevPhoneLabel => 'Admin phone';

  @override
  String get signInDevPhoneHint => '+91 98765 43210';

  @override
  String get signInDevPhoneRequired => 'Enter an Indian mobile number.';

  @override
  String get signInDevPhoneInvalid =>
      'Enter a valid 10-digit Indian mobile number.';

  @override
  String get signInDevSubmitButton => 'Sign in with dev token';

  @override
  String get splashRestoreFailedTitle => 'Could not verify session';

  @override
  String get apiErrorOffline =>
      'No internet connection. Check your network and try again.';

  @override
  String get apiErrorTimeout => 'The request timed out. Try again.';

  @override
  String get apiErrorUnauthorized => 'Your session expired. Sign in again.';

  @override
  String get apiErrorTooManyRequests =>
      'Too many requests. Wait a moment and try again.';

  @override
  String get apiErrorServer => 'Server error. Try again shortly.';

  @override
  String get apiErrorRejected => 'Request could not be completed.';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleSuperAdmin => 'Super admin';

  @override
  String get meUnnamedAdmin => 'IronDost Staff';

  @override
  String get meVersionLabel => 'App version';

  @override
  String meVersionFlavorValue(String version, String flavor) {
    return '$version ($flavor)';
  }

  @override
  String get meLiveUpdatesConnected => 'Live updates: connected';

  @override
  String get meLiveUpdatesConnecting => 'Live updates: connecting';

  @override
  String get meLiveUpdatesDisconnected => 'Live updates: disconnected';

  @override
  String get meSignOutButton => 'Sign out';

  @override
  String get meSignOutConfirmTitle => 'Sign out?';

  @override
  String get meSignOutConfirmBody =>
      'You will need to sign in again to manage orders.';

  @override
  String orderDetailPlaceholderTitle(String orderId) {
    return 'Order $orderId';
  }

  @override
  String orderDetailPlaceholderBody(String orderId) {
    return 'Full order details for $orderId arrive in the next update.';
  }

  @override
  String get notificationChannelOrdersName => 'Orders';

  @override
  String get notificationChannelOrdersDescription =>
      'New orders, payment alerts, and customer issues.';

  @override
  String get updateRequiredTitle => 'Update IronDost Admin';

  @override
  String updateRequiredBody(String installedVersion, String minVersion) {
    return 'This build ($installedVersion) is below the minimum supported version ($minVersion). Update to continue.';
  }

  @override
  String get updateBannerTitle => 'Update available';

  @override
  String updateBannerBody(String latestVersion) {
    return 'Version $latestVersion of IronDost Admin is available.';
  }

  @override
  String get updateActionButton => 'Update';

  @override
  String get updateDismissTooltip => 'Dismiss update notice';

  @override
  String get statusPending => 'Awaiting pickup';

  @override
  String get statusPickupAssigned => 'Pickup assigned';

  @override
  String get statusPickedUp => 'Picked up';

  @override
  String get statusProcessing => 'At workshop';

  @override
  String get statusReadyForDelivery => 'Ready for delivery';

  @override
  String get statusDeliveryAssigned => 'Delivery assigned';

  @override
  String get statusOutForDelivery => 'Out for delivery';

  @override
  String get statusDelivered => 'Delivered';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get paymentStatusUnpaid => 'Unpaid';

  @override
  String get paymentStatusPartiallyPaid => 'Part paid';

  @override
  String get paymentStatusPaid => 'Paid';

  @override
  String get paymentStatusRefunded => 'Refunded';

  @override
  String get paymentMethodCod => 'Cash on delivery';

  @override
  String get paymentMethodOnline => 'Online';

  @override
  String get paymentProviderCash => 'Cash';

  @override
  String get paymentProviderRazorpay => 'Razorpay';

  @override
  String get paymentProviderUpiShop => 'UPI to the shop QR';

  @override
  String get dueStatePayAtDelivery => 'Pay at delivery';

  @override
  String get dueStateAfterDelivery => 'Due after delivery';

  @override
  String get todayNextUpTitle => 'Next up';

  @override
  String get todayLegPickup => 'Pickup';

  @override
  String get todayLegDelivery => 'Delivery';

  @override
  String get todayNeedsAttentionTitle => 'Needs attention';

  @override
  String get todayAttentionOpenIssues => 'Open issues';

  @override
  String get todayAttentionPriceApproval => 'Waiting for price approval';

  @override
  String get todayAttentionRefundsDue => 'Refunds due';

  @override
  String get todayAttentionUndeliveredAlerts => 'Undelivered alerts';

  @override
  String get todaySectionPickups => 'Pickups today';

  @override
  String get todaySectionWorkshop => 'At the workshop';

  @override
  String get todaySectionDeliveries => 'Deliveries today';

  @override
  String get todaySectionEmpty => 'None right now';

  @override
  String get orderDetailTitle => 'Order';

  @override
  String get orderNotFoundTitle => 'Order not found';

  @override
  String get orderNotFoundBody =>
      'This order could not be found. It may have been removed.';

  @override
  String orderPlacedByPhone(String when) {
    return 'Placed $when by phone';
  }

  @override
  String orderPlacedInApp(String when) {
    return 'Placed $when in the app';
  }

  @override
  String get orderTotalLabel => 'Total';

  @override
  String get orderPaidLabel => 'Paid';

  @override
  String get orderDueLabel => 'Due';

  @override
  String get orderRefundedLabel => 'Refunded';

  @override
  String orderRefundDueBanner(String paid, String due) {
    return 'Paid $paid but cancelled. Refund due ($due).';
  }

  @override
  String orderDuesAfterDeliveryBanner(String due) {
    return '$due still due after delivery.';
  }

  @override
  String orderDuesWaivedBanner(String when) {
    return 'Dues waived on $when';
  }

  @override
  String get orderCustomerSection => 'Customer';

  @override
  String get orderCustomerDeleted => 'Customer account deleted';

  @override
  String get orderCallButton => 'Call';

  @override
  String get orderAddressSection => 'Address';

  @override
  String get orderDirectionsButton => 'Directions';

  @override
  String orderLandmarkPrefix(String landmark) {
    return 'Landmark: $landmark';
  }

  @override
  String get orderSameAddressAsPickup => 'Same address as pickup';

  @override
  String get orderScheduleSection => 'Schedule';

  @override
  String get orderTurnaroundLabel => 'Turnaround';

  @override
  String orderTurnaroundExpressValue(String hours) {
    return '$hours h · Express, due back the next day';
  }

  @override
  String orderTurnaroundStandardValue(String hours) {
    return '$hours h from pickup';
  }

  @override
  String get orderDeliveryTooSoonWarning =>
      'After item changes, the booked delivery is sooner than turnaround allows.';

  @override
  String get orderInstructionsLabel => 'Pickup instructions';

  @override
  String get orderAreaOverrideLabel => 'Booked outside the service area';

  @override
  String get orderCapacityOverrideLabel => 'Booked into a full window';

  @override
  String get orderCancelReasonLabel => 'Cancellation reason';

  @override
  String get orderItemsSection => 'Items';

  @override
  String get orderSubtotalLabel => 'Subtotal';

  @override
  String get orderDiscountLabel => 'Discount';

  @override
  String orderDiscountWithPromoLabel(String code) {
    return 'Discount ($code)';
  }

  @override
  String get orderTravelChargeLabel => 'Travel charge';

  @override
  String get orderTravelChargeKeptLabel => 'Travel charge (kept)';

  @override
  String get orderExpressChargeLabel => 'Express charge';

  @override
  String get orderPriceApprovalPending => 'Waiting for customer approval';

  @override
  String get orderPriceApprovalApproved => 'Price request: Approved';

  @override
  String get orderPriceApprovalDeclined => 'Price request: Declined';

  @override
  String get orderPriceApprovalExpired => 'Price request: Expired';

  @override
  String get orderCareNoteSection => 'Care note';

  @override
  String get orderCareNoteSubtitle => 'From the customer, for the workshop.';

  @override
  String get orderIntakeSection => 'Intake';

  @override
  String get orderIntakePiecesLabel => 'Pieces';

  @override
  String get orderIntakeRecordedLabel => 'Recorded';

  @override
  String orderIntakeRecordedBy(String when, String staff) {
    return '$when by $staff';
  }

  @override
  String get orderIntakeNoteLabel => 'Note';

  @override
  String get orderPaymentsSection => 'Payments';

  @override
  String get orderPaymentMethodLabel => 'Method';

  @override
  String get orderPaymentStatusLabel => 'Status';

  @override
  String get orderRefundsHeading => 'Refunds';

  @override
  String get orderRefundMethodBankTransfer => 'Bank transfer / UPI';

  @override
  String get orderRefundStatusPending => 'Pending';

  @override
  String get orderRefundStatusProcessed => 'Refunded';

  @override
  String get orderRefundStatusFailed => 'Failed';

  @override
  String get orderDeliveryCodeSection => 'Delivery code';

  @override
  String get orderDeliveryCodeLocked => 'Locked';

  @override
  String get orderDeliveryCodeLockedBody =>
      '5 wrong codes were typed. Confirm with the customer before marking delivered.';

  @override
  String orderDeliveredWithoutCodeReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get orderDeliveryPhotosSection => 'Delivery photos';

  @override
  String get orderTimelineSection => 'Timeline';

  @override
  String get orderTimelineEdited => 'Order edited';

  @override
  String get orderActorCustomer => 'Customer';

  @override
  String get orderActorPartner => 'Partner';

  @override
  String get orderActorAdmin => 'Admin';

  @override
  String get orderActorAutomatic => 'Automatic';

  @override
  String get orderActionMarkPickedUp => 'Mark picked up';

  @override
  String get orderActionMarkAtWorkshop => 'Mark at workshop';

  @override
  String get orderActionMarkReady => 'Mark ready';

  @override
  String get orderActionMarkOutForDelivery => 'Mark out for delivery';

  @override
  String get orderActionMarkDelivered => 'Mark delivered';

  @override
  String orderConfirmAtWorkshopTitle(String orderNumber) {
    return 'Mark order $orderNumber at workshop?';
  }

  @override
  String orderConfirmReadyTitle(String orderNumber) {
    return 'Mark order $orderNumber ready?';
  }

  @override
  String orderConfirmOutForDeliveryTitle(String orderNumber) {
    return 'Mark order $orderNumber out for delivery?';
  }

  @override
  String get orderConfirmStepBody =>
      'The customer will see the updated status immediately.';

  @override
  String get orderNextUpdateSheetTitle => 'Coming in the next update';

  @override
  String get orderPickupNextUpdateBody =>
      'Pickup with photos comes in the next update';

  @override
  String get orderDeliveryNextUpdateBody =>
      'Delivery with code and proof photo comes in the next update';

  @override
  String unitItemSingular(String count) {
    return '$count item';
  }

  @override
  String unitItemPlural(String count) {
    return '$count items';
  }

  @override
  String unitPairSingular(String count) {
    return '$count pair';
  }

  @override
  String unitPairPlural(String count) {
    return '$count pairs';
  }

  @override
  String unitSetSingular(String count) {
    return '$count set';
  }

  @override
  String unitSetPlural(String count) {
    return '$count sets';
  }

  @override
  String unitKg(String count) {
    return '$count kg';
  }
}
