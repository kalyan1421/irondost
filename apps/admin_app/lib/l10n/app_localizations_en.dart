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
  String get photoTakeCamera => 'Take photo';

  @override
  String get photoChooseLibrary => 'Choose from library';

  @override
  String get photoUploading => 'Uploading…';

  @override
  String get photoUploadFailed => 'Couldn\'t upload';

  @override
  String photoRetryTooltip(String number) {
    return 'Retry photo $number';
  }

  @override
  String photoRemoveTooltip(String number) {
    return 'Remove photo $number';
  }

  @override
  String photoCountOfMax(String count, String max) {
    return '$count of $max';
  }

  @override
  String photoMaxCountNotice(String max) {
    return 'Maximum $max photos.';
  }

  @override
  String get photoTooLargeError => 'Photo must be 8 MB or smaller.';

  @override
  String get photoPickFailedError =>
      'Could not open camera or library. Check permissions and try again.';

  @override
  String pickupScreenTitle(String orderNumber) {
    return 'Pickup · $orderNumber';
  }

  @override
  String get pickupPhotosTitle => 'Photos of the clothes';

  @override
  String get pickupPhotosHint =>
      'Take or choose 1 to 5 photos at the door. Each photo uploads right away.';

  @override
  String get pickupPiecesTitle => 'Pieces counted';

  @override
  String pickupPiecesBookedHint(String count) {
    return 'Booked: $count';
  }

  @override
  String get pickupPiecesDecreaseTooltip => 'One piece fewer';

  @override
  String get pickupPiecesIncreaseTooltip => 'One piece more';

  @override
  String get pickupNoteLabel => 'Note (optional)';

  @override
  String get pickupNoteHint => 'e.g. 1 shirt has a torn pocket';

  @override
  String get pickupItemsTitle => 'Items';

  @override
  String get pickupItemsHint =>
      'Change quantities or add items if they differ from the booking.';

  @override
  String get pickupItemsFixedHint => 'These items cannot be changed here.';

  @override
  String pickupItemDecreaseTooltip(String name) {
    return 'One less $name';
  }

  @override
  String pickupItemIncreaseTooltip(String name) {
    return 'One more $name';
  }

  @override
  String pickupItemRemoveTooltip(String name) {
    return 'Remove $name';
  }

  @override
  String get pickupAddItemButton => 'Add item';

  @override
  String get pickupAddItemSheetTitle => 'Add an item';

  @override
  String get pickupCatalogEmpty => 'No active catalogue items available.';

  @override
  String get pickupCheckingTotal => 'Checking new total…';

  @override
  String pickupNewTotalLine(String newTotal, String oldTotal) {
    return 'New total: $newTotal (was $oldTotal)';
  }

  @override
  String pickupHigherTotalApproval(String oldTotal, String newTotal) {
    return 'The total goes up from $oldTotal to $newTotal. The customer must approve it in the app before pickup.';
  }

  @override
  String get pickupRequestApprovalButton => 'Send for customer\'s OK';

  @override
  String get pickupUndoChangesButton => 'Undo changes';

  @override
  String get pickupWaitingApprovalTitle => 'Waiting for the customer\'s OK';

  @override
  String pickupWaitingApprovalBody(String newTotal, String oldTotal) {
    return 'Proposed total $newTotal (was $oldTotal). Updates automatically once the customer decides.';
  }

  @override
  String get pickupApprovalApprovedNotice =>
      'The customer approved the new total.';

  @override
  String get pickupApprovalDeclinedNotice =>
      'The customer kept the original items.';

  @override
  String get pickupBlockedUploading => 'Wait for photos to finish uploading';

  @override
  String get pickupBlockedNoPhoto => 'Add a photo of the clothes first';

  @override
  String get pickupBlockedPiecesZero => 'Count at least 1 piece';

  @override
  String get pickupBlockedApproval => 'Waiting for the customer\'s OK';

  @override
  String get pickupBlockedCheckingQuote => 'Checking the new total…';

  @override
  String get pickupBlockedQuoteError =>
      'Check the new total or undo item changes first';

  @override
  String get pickupBlockedSendApprovalFirst =>
      'Send the higher total for the customer\'s OK, or undo item changes first';

  @override
  String get pickupConfirmButton => 'Picked up';

  @override
  String pickupStepFailedItems(String message) {
    return 'Could not save items: $message';
  }

  @override
  String pickupStepFailedIntake(String message) {
    return 'Could not save pickup count and photos: $message';
  }

  @override
  String pickupStepFailedStatus(String message) {
    return 'Pickup count and photos saved, but could not mark picked up: $message';
  }

  @override
  String pickupSuccessSnack(String orderNumber) {
    return 'Order $orderNumber marked picked up';
  }

  @override
  String deliveryScreenTitle(String orderNumber) {
    return 'Deliver · $orderNumber';
  }

  @override
  String get deliveryCodeSectionTitle => 'Customer\'s delivery code';

  @override
  String get deliveryCodeHelp =>
      'Ask the customer for the 4-digit code in their IronDost app or SMS.';

  @override
  String get deliveryCodeLabel => '4-digit delivery code';

  @override
  String get deliveryNoCodeToggle => 'Customer has no code';

  @override
  String get deliveryNoCodeReasonLabel => 'Deliver without code: reason';

  @override
  String get deliveryNoCodeReasonHint =>
      'e.g. Customer could not find the code; confirmed by phone';

  @override
  String get deliveryReasonHelper =>
      '3 to 300 characters. It stays on the order and in the audit log.';

  @override
  String get deliveryCodeLockedTitle => 'Locked';

  @override
  String get deliveryCodeLockedBody =>
      '5 wrong codes were entered, so code entry is locked. Confirm with the customer and give a reason below to finish this delivery.';

  @override
  String get deliveryPhotosTitle => 'Proof photo';

  @override
  String get deliveryPhotosHint =>
      'Optional (up to 3). Taking a handover photo is encouraged — the customer sees it in their app.';

  @override
  String get deliveryPhotosNotSavedWithDuesHint =>
      'Handover photos are not attached when delivering with unpaid dues.';

  @override
  String get deliveryPaymentSectionTitle => 'Payment';

  @override
  String get deliveryAmountDueLabel => 'Amount due';

  @override
  String get deliveryNothingDueBody =>
      'Paid in full — nothing to collect at the door.';

  @override
  String get deliveryPayCashOption => 'Collected in cash';

  @override
  String deliveryPayCashSubtitle(String amount) {
    return 'Record $amount received in cash';
  }

  @override
  String get deliveryPayUpiOption => 'Paid by UPI';

  @override
  String deliveryPayUpiSubtitle(String amount) {
    return 'Record $amount paid by UPI';
  }

  @override
  String get deliveryPayUnpaidOption => 'Not paid yet';

  @override
  String deliveryPayUnpaidSubtitle(String amount) {
    return 'Deliver with $amount still owed';
  }

  @override
  String get deliveryUpiReferenceLabel => 'UPI reference (optional)';

  @override
  String get deliveryUpiReferenceHint => 'e.g. 432198765012';

  @override
  String get deliveryUpiReferenceHelper => '4 to 40 letters, digits, - or _.';

  @override
  String get deliveryUpiReferenceInvalid =>
      'Use 4 to 40 letters, digits, - or _.';

  @override
  String deliveryDuesWarningTitle(String amount) {
    return 'Deliver with $amount due?';
  }

  @override
  String get deliveryDuesWarningBody =>
      'The order is marked delivered and the money stays owed. The customer is reminded to pay and cannot book again until it is paid or waived.';

  @override
  String get deliveryDuesReasonLabel => 'Why is money still due?';

  @override
  String get deliveryDuesReasonHint =>
      'e.g. Customer will pay at the shop on Friday';

  @override
  String get deliveryBlockedUploading => 'Wait for photos to finish uploading';

  @override
  String get deliveryBlockedNeedCode => 'Enter the 4-digit delivery code';

  @override
  String get deliveryBlockedNeedNoCodeReason =>
      'Enter a reason for delivering without the code (at least 3 characters)';

  @override
  String get deliveryBlockedNeedPaymentChoice =>
      'Choose how payment was handled at the door';

  @override
  String get deliveryBlockedNeedDuesReason =>
      'Enter why money is still due (at least 3 characters)';

  @override
  String get deliveryConfirmButton => 'Mark delivered';

  @override
  String get deliveryConfirmWithDuesButton => 'Deliver with dues';

  @override
  String deliverySuccessSnack(String orderNumber) {
    return 'Order $orderNumber marked delivered';
  }

  @override
  String deliverySuccessWithDuesSnack(String orderNumber, String amount) {
    return 'Order $orderNumber delivered with $amount due';
  }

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
