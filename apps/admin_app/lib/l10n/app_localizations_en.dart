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
      'Orders placed in the app or by phone appear here.';

  @override
  String get ordersFilteredEmptyTitle => 'No orders match these filters';

  @override
  String get ordersFilteredEmptyBody =>
      'Try a different search or clear the filters.';

  @override
  String get ordersSearchHint => 'Order number, phone or name';

  @override
  String get ordersSearchClearTooltip => 'Clear search';

  @override
  String get ordersTabActive => 'Active';

  @override
  String get ordersTabPickups => 'Pickups';

  @override
  String get ordersTabWorkshop => 'At workshop';

  @override
  String get ordersTabDeliveries => 'Deliveries';

  @override
  String get ordersTabDelivered => 'Delivered';

  @override
  String get ordersTabCancelled => 'Cancelled';

  @override
  String get ordersTabAll => 'All';

  @override
  String get ordersFilterRefundDue => 'Refund due';

  @override
  String get ordersFilterApprovalPending => 'Price approval pending';

  @override
  String get ordersFilterBalanceDue => 'Balance due';

  @override
  String get ordersFilterLateOrders => 'Late orders';

  @override
  String get ordersFilterLateAll => 'All timings';

  @override
  String get ordersFilterPickupOverdue => 'Pickup overdue';

  @override
  String get ordersFilterReturnOverdue => 'Return overdue';

  @override
  String get ordersFilterStatus => 'Status';

  @override
  String get ordersFilterAllStatuses => 'Any status';

  @override
  String get ordersFilterDates => 'Dates';

  @override
  String get ordersDateTypeLabel => 'Date type';

  @override
  String get ordersDateTypePickup => 'Pickup date';

  @override
  String get ordersDateTypeDelivery => 'Delivery date';

  @override
  String get ordersDateTypeCreated => 'Order placed';

  @override
  String get ordersDateFromLabel => 'From';

  @override
  String get ordersDateToLabel => 'To';

  @override
  String get ordersDateNotSet => 'Any date';

  @override
  String get ordersDateClearButton => 'Clear dates';

  @override
  String get ordersDateApplyButton => 'Apply';

  @override
  String get ordersClearFiltersButton => 'Clear filters';

  @override
  String get ordersLoadMoreButton => 'Load more orders';

  @override
  String ordersRowPickupSchedule(String date, String slot) {
    return 'Pickup $date · $slot';
  }

  @override
  String ordersRowDeliverySchedule(String date, String slot) {
    return 'Delivery $date · $slot';
  }

  @override
  String ordersRowAmountDue(String amount) {
    return '$amount due';
  }

  @override
  String ordersDateChipRange(String type, String range) {
    return '$type: $range';
  }

  @override
  String get newOrderEmptyTitle => 'Find or add a customer';

  @override
  String get newOrderEmptyBody =>
      'Search by phone or name, or create a new customer to start a phone order.';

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

  @override
  String get orderMoreActionsTooltip => 'More actions';

  @override
  String get orderMoreActionsTitle => 'More actions';

  @override
  String get orderMoreActionsNone =>
      'No other actions are available for this order.';

  @override
  String orderActionMoveToStatus(String status) {
    return 'Set status: $status';
  }

  @override
  String orderActionSetStatusTitle(String orderNumber, String status) {
    return 'Move order $orderNumber to $status?';
  }

  @override
  String get orderActionSetStatusConfirm => 'Update status';

  @override
  String orderActionStatusUpdatedSnack(String orderNumber) {
    return 'Order $orderNumber updated';
  }

  @override
  String get orderActionDeliverWithDues => 'Deliver with dues';

  @override
  String get orderActionRecordCash => 'Record cash';

  @override
  String get orderActionRecordUpi => 'Record UPI';

  @override
  String get orderActionRefund => 'Refund';

  @override
  String get orderActionWaiveDues => 'Waive dues';

  @override
  String get orderActionCancelOrder => 'Cancel order';

  @override
  String orderCancelDialogTitle(String orderNumber) {
    return 'Cancel order $orderNumber?';
  }

  @override
  String get orderCancelDialogBody =>
      'The customer is notified. This cannot be undone.';

  @override
  String get orderCancelReasonFieldLabel => 'Reason';

  @override
  String get orderCancelReasonFieldHint => 'e.g. Customer called to cancel';

  @override
  String get orderCancelKeepOrderButton => 'Keep order';

  @override
  String orderCancelKeepTravelTitle(String amount) {
    return 'Keep travel charge ($amount)';
  }

  @override
  String orderCancelKeepTravelOnHint(String amount) {
    return '$amount stays with us and is left out of the refund.';
  }

  @override
  String orderCancelKeepTravelOffHint(String amount) {
    return 'Leave off to refund everything paid, including the $amount travel charge.';
  }

  @override
  String orderCancelledSnack(String orderNumber) {
    return 'Order $orderNumber cancelled';
  }

  @override
  String orderRefundDialogTitle(String orderNumber) {
    return 'Refund $orderNumber';
  }

  @override
  String orderRefundDialogSubtitle(String paid, String refundable) {
    return '$paid paid · up to $refundable can be refunded';
  }

  @override
  String get orderRefundAmountLabel => 'Amount (₹)';

  @override
  String orderRefundAmountLimitError(String max) {
    return 'Enter an amount up to $max.';
  }

  @override
  String orderRefundOnlineLimitError(String online) {
    return 'Only $online was paid online. Refund the rest by cash or bank transfer.';
  }

  @override
  String get orderRefundMethodHeading => 'Refund by';

  @override
  String get orderRefundMethodRazorpayTitle => 'Razorpay (back to card or UPI)';

  @override
  String get orderRefundMethodRazorpayHint =>
      'Reaches the customer in 7–14 business days.';

  @override
  String get orderRefundMethodCashTitle => 'Cash returned';

  @override
  String get orderRefundMethodCashHint =>
      'You have already handed the cash back. This records it.';

  @override
  String get orderRefundMethodBankTitle => 'Bank transfer / UPI sent manually';

  @override
  String get orderRefundMethodBankHint =>
      'You have already sent the money. This records it.';

  @override
  String get orderRefundNoteLabel => 'Note to the customer';

  @override
  String get orderRefundNoteHint =>
      'e.g. Sorry we couldn\'t pick up your clothes. Your payment is on its way back.';

  @override
  String get orderRefundNoteHelper =>
      '3 to 500 characters. Shown to the customer in the app and notification.';

  @override
  String orderRefundSubmitButton(String amount) {
    return 'Refund $amount';
  }

  @override
  String orderRefundSuccessSnack(String amount) {
    return 'Refund of $amount recorded';
  }

  @override
  String get orderCashDialogTitle => 'Record cash payment';

  @override
  String orderCashDialogSubtitle(String orderNumber, String due) {
    return '$orderNumber · $due due';
  }

  @override
  String get orderCashAmountLabel => 'Amount received (₹)';

  @override
  String orderCashAmountError(String due) {
    return 'Enter an amount up to $due.';
  }

  @override
  String get orderCashSubmitButton => 'Record cash';

  @override
  String get orderCashRecordedSnack => 'Cash payment recorded';

  @override
  String get orderUpiDialogTitle => 'Record UPI payment';

  @override
  String orderUpiDialogSubtitle(String due, String orderNumber) {
    return 'Records $due received by UPI for $orderNumber.';
  }

  @override
  String orderUpiSubmitButton(String due) {
    return 'Record $due UPI';
  }

  @override
  String get orderUpiRecordedSnack => 'UPI payment recorded';

  @override
  String orderWaiveDialogTitle(String due, String orderNumber) {
    return 'Waive $due on $orderNumber?';
  }

  @override
  String get orderWaiveDialogBody =>
      'The customer no longer owes this money and can book again. You cannot undo it.';

  @override
  String get orderWaiveReasonLabel => 'Reason for waiving';

  @override
  String get orderWaiveReasonHint =>
      'e.g. Paid the shop by phone transfer, confirmed on call';

  @override
  String get orderWaiveSubmitButton => 'Waive dues';

  @override
  String orderWaiveSuccessSnack(String due, String orderNumber) {
    return 'Waived $due on $orderNumber';
  }

  @override
  String get newOrderStepCustomer => 'Customer';

  @override
  String get newOrderStepAddress => 'Address';

  @override
  String get newOrderStepItems => 'Items';

  @override
  String get newOrderStepSlots => 'Slots';

  @override
  String get newOrderStepReview => 'Review';

  @override
  String get newOrderBackButton => 'Back';

  @override
  String get newOrderNextButton => 'Next';

  @override
  String get newOrderPlaceButton => 'Place order';

  @override
  String get newOrderResetTooltip => 'Start over';

  @override
  String get newOrderCustomerSearchHint => 'Search by 10-digit phone or name';

  @override
  String get newOrderAddCustomerButton => 'New customer';

  @override
  String get newOrderCustomerNoMatches => 'No customers matched this search.';

  @override
  String get newOrderCustomerSelectedLabel => 'Selected customer';

  @override
  String get newOrderCustomerChangeButton => 'Change';

  @override
  String get newOrderCustomerInactiveBadge => 'Inactive';

  @override
  String get newOrderCustomerInactiveWarning =>
      'This customer account is suspended. Reactivate it before placing an order.';

  @override
  String get newCustomerDialogTitle => 'New customer';

  @override
  String get newCustomerPhoneLabel => 'Mobile number (+91)';

  @override
  String get newCustomerPhoneHint => '98765 43210';

  @override
  String get newCustomerPhoneInvalid =>
      'Enter a valid 10-digit Indian mobile number.';

  @override
  String get newCustomerNameLabel => 'Full name';

  @override
  String get newCustomerNameHint => 'e.g. Ramesh Rao';

  @override
  String get newCustomerEmailLabel => 'Email (optional)';

  @override
  String get newCustomerEmailHint => 'e.g. ramesh@example.com';

  @override
  String get newCustomerSaveButton => 'Create customer';

  @override
  String get newOrderAddressHeading => 'Pickup and delivery address';

  @override
  String get newOrderAddAddressButton => 'Add address';

  @override
  String get newOrderNoAddressesTitle => 'No saved addresses yet';

  @override
  String get newOrderNoAddressesBody =>
      'Add an address to check the service area and continue.';

  @override
  String get newOrderPrimaryBadge => 'Primary';

  @override
  String get newOrderAreaChecking => 'Checking service area…';

  @override
  String get newOrderAreaInside => 'Inside the service area';

  @override
  String newOrderAreaInsideWithKm(String km) {
    return 'Inside the service area ($km km)';
  }

  @override
  String get newOrderAreaNeedsLocation =>
      'This address needs map coordinates or a served PIN code before booking.';

  @override
  String get newOrderAreaOutsidePincode =>
      'PIN code is outside the regular service area.';

  @override
  String newOrderAreaOutsideRadius(String km) {
    return 'Outside the service radius ($km km away).';
  }

  @override
  String get newOrderOutsideReasonLabel => 'Outside-area override reason';

  @override
  String get newOrderOutsideReasonHint =>
      'e.g. Regular customer near the boundary, approved by manager';

  @override
  String get newOrderOverrideReasonHelper =>
      'At least 5 characters. Saved on the order and audit log.';

  @override
  String get newAddressDialogTitle => 'Add address';

  @override
  String get newAddressLabelHeading => 'Label';

  @override
  String get newAddressLabelHome => 'Home';

  @override
  String get newAddressLabelWork => 'Work';

  @override
  String get newAddressLabelOther => 'Other';

  @override
  String get newAddressHouseLabel => 'House / flat number';

  @override
  String get newAddressBuildingLabel => 'Building / apartment (optional)';

  @override
  String get newAddressStreetLabel => 'Street / road';

  @override
  String get newAddressAreaLabel => 'Area / locality (optional)';

  @override
  String get newAddressLandmarkLabel => 'Landmark (optional)';

  @override
  String get newAddressCityLabel => 'City';

  @override
  String get newAddressStateLabel => 'State';

  @override
  String get newAddressPincodeLabel => '6-digit PIN code';

  @override
  String get newAddressPincodeInvalid => 'Enter a valid 6-digit PIN code.';

  @override
  String get newAddressCoordsLabel => 'Map coordinates lat, lng (optional)';

  @override
  String get newAddressCoordsHint => 'e.g. 17.4126, 78.4482';

  @override
  String get newAddressCoordsInvalid =>
      'Enter latitude and longitude separated by a comma.';

  @override
  String get newAddressSaveButton => 'Save address';

  @override
  String get newOrderCatalogEmpty => 'No active catalogue items available.';

  @override
  String get newOrderExpressTitle => 'Express turnaround';

  @override
  String get newOrderExpressSubtitle =>
      'Faster delivery with an Express surcharge';

  @override
  String get newOrderExpressUnavailableHint =>
      'Express is unavailable for one or more selected categories.';

  @override
  String get newOrderPromoLabel => 'Promo code (optional)';

  @override
  String get newOrderPromoHint => 'e.g. FIRST50';

  @override
  String get newOrderPromoNotFound => 'Promo code was not found.';

  @override
  String get newOrderPromoExpired => 'This promo code has expired.';

  @override
  String get newOrderPromoLimitReached =>
      'This promo code has reached its usage limit.';

  @override
  String newOrderPromoMinOrder(String amount) {
    return 'Add $amount more to use this promo code.';
  }

  @override
  String get newOrderQuoteHeading => 'Quote summary';

  @override
  String get newOrderQuoteUpdating => 'Updating quote…';

  @override
  String get newOrderSubtotalLabel => 'Items subtotal';

  @override
  String get newOrderDiscountLabel => 'Discount';

  @override
  String get newOrderTravelChargeLabel => 'Travel charge';

  @override
  String newOrderFreeTravelHint(String amount) {
    return 'Add $amount more in items for free travel.';
  }

  @override
  String get newOrderExpressChargeLabel => 'Express charge';

  @override
  String get newOrderTotalLabel => 'Total';

  @override
  String newOrderMinOrderHint(String amount) {
    return 'Add $amount more to reach the minimum order.';
  }

  @override
  String get newOrderPickupSlotHeading => 'Pickup window';

  @override
  String get newOrderDeliverySlotHeading => 'Delivery window';

  @override
  String get newOrderPickPickupFirst =>
      'Choose a pickup window to see available delivery windows.';

  @override
  String get newOrderNoSlotsAvailable =>
      'No windows available in the next 7 days.';

  @override
  String get newOrderSlotFullBadge => 'Full';

  @override
  String get newOrderAllowFullSlotTitle => 'Allow full pickup window';

  @override
  String get newOrderAllowFullSlotSubtitle =>
      'Book a full pickup window with an audit reason';

  @override
  String get newOrderCapacityReasonLabel => 'Full-window override reason';

  @override
  String get newOrderCapacityReasonHint =>
      'e.g. Urgent request approved by workshop lead';

  @override
  String get newOrderReviewCustomerHeading => 'Customer & address';

  @override
  String get newOrderReviewScheduleHeading => 'Schedule';

  @override
  String get newOrderPaymentHeading => 'Payment method';

  @override
  String get newOrderPaymentCodTitle => 'Pay on delivery (cash or UPI)';

  @override
  String get newOrderPaymentCodHint =>
      'Collect cash or UPI when clothes are returned';

  @override
  String get newOrderPaymentOnlineTitle => 'Pay online in customer app';

  @override
  String get newOrderPaymentOnlineHint =>
      'Customer pays from their IronDost app';

  @override
  String get newOrderInstructionsLabel => 'Pickup instructions (optional)';

  @override
  String get newOrderInstructionsHint =>
      'Gate code, floor, landmark notes for pickup';

  @override
  String get newOrderCareNoteLabel => 'Workshop care note (optional)';

  @override
  String get newOrderCareNoteHint =>
      'Stains, delicate fabric, starch preference';

  @override
  String get newOrderDuesWarningTitle => 'Unpaid dues on a delivered order';

  @override
  String get newOrderDuesOverrideToggle => 'Book anyway with an override';

  @override
  String get newOrderDuesReasonLabel => 'Reason for overriding dues';

  @override
  String get newOrderDuesReasonHint =>
      'e.g. Customer promised to clear both bills at pickup';

  @override
  String newOrderPlacedSnack(String orderNumber) {
    return 'Order $orderNumber placed';
  }

  @override
  String get paymentsMixButton => 'Payment mix';

  @override
  String get paymentsSearchHint => 'Order number or phone';

  @override
  String get paymentsFilterNeedsAttention => 'Needs attention';

  @override
  String get paymentsFilterType => 'Type';

  @override
  String get paymentsFilterAllTypes => 'All types';

  @override
  String get paymentsKindPayments => 'Payments';

  @override
  String get paymentsKindRefunds => 'Refunds';

  @override
  String get paymentsKindPaymentRow => 'Payment';

  @override
  String get paymentsKindRefundRow => 'Refund';

  @override
  String get paymentsFilterStatus => 'Status';

  @override
  String get paymentsFilterAllStatuses => 'All statuses';

  @override
  String get paymentsStatusPendingRefunds => 'Pending refunds';

  @override
  String get paymentsStatusFailed => 'Failed';

  @override
  String get paymentsStatusPaid => 'Paid';

  @override
  String get paymentsStatusRefunded => 'Refunded';

  @override
  String get paymentsStatusCheckoutStarted => 'Checkout started';

  @override
  String get paymentsBadgeStarted => 'Started';

  @override
  String get paymentsFilterMethod => 'Method';

  @override
  String get paymentsFilterAllMethods => 'All methods';

  @override
  String get paymentsFilterDates => 'Dates';

  @override
  String paymentsDateRangeChip(String range) {
    return 'Dates: $range';
  }

  @override
  String paymentsPresetLastDays(String days) {
    return 'Last $days days';
  }

  @override
  String get paymentsTotalCollected => 'Collected';

  @override
  String get paymentsTotalRefunded => 'Refunded';

  @override
  String get paymentsTotalRefundPending => 'Refund pending';

  @override
  String get paymentsTotalFailed => 'Failed';

  @override
  String paymentsCountPaymentSingular(String count) {
    return '$count payment';
  }

  @override
  String paymentsCountPaymentPlural(String count) {
    return '$count payments';
  }

  @override
  String paymentsCountRefundSingular(String count) {
    return '$count refund';
  }

  @override
  String paymentsCountRefundPlural(String count) {
    return '$count refunds';
  }

  @override
  String paymentsCountEntrySingular(String count) {
    return '$count entry';
  }

  @override
  String paymentsCountEntryPlural(String count) {
    return '$count entries';
  }

  @override
  String paymentsTotalsCaption(String entries) {
    return 'Totals cover all $entries that match, not only this page.';
  }

  @override
  String get paymentsEmptyAttentionTitle => 'Nothing needs attention';

  @override
  String get paymentsEmptyAttentionBody =>
      'No payment or refund is pending or failed for these filters.';

  @override
  String get paymentsEmptyFilteredTitle =>
      'No payments or refunds match these filters';

  @override
  String get paymentsEmptyFilteredBody =>
      'Try a different search, or clear the filters.';

  @override
  String get paymentsEmptyTitle => 'No payments yet';

  @override
  String get paymentsEmptyBody =>
      'Payments and refunds appear here as customers pay and staff refund.';

  @override
  String get paymentsLoadMoreButton => 'Load more entries';

  @override
  String get paymentMixTitle => 'Payment mix';

  @override
  String get paymentMixSubtitle =>
      'How orders got paid over IST calendar days.';

  @override
  String paymentMixRangeSummary(String from, String to) {
    return '$from to $to';
  }

  @override
  String get paymentMixMoneyReceived => 'Money received';

  @override
  String paymentMixPaymentsCountSub(String payments) {
    return '$payments, waived left out';
  }

  @override
  String get paymentMixAvgDaysLabel => 'Average days to collect';

  @override
  String get paymentMixAvgDaysNoneSub =>
      'No order was paid after delivery in this range';

  @override
  String get paymentMixAvgDaysSub =>
      'From delivery to the payment that completed the order';

  @override
  String get paymentMixHowPaidTitle => 'How orders were paid';

  @override
  String get paymentMixHowPaidSubtitle =>
      'Payments are counted on the day they were confirmed.';

  @override
  String paymentMixOrdersCountSingular(String count) {
    return '$count order';
  }

  @override
  String paymentMixOrdersCountPlural(String count) {
    return '$count orders';
  }

  @override
  String get paymentMixBucketOnlineLabel => 'Online before arrival';

  @override
  String get paymentMixBucketOnlineHint => 'Paid in the app before pickup';

  @override
  String get paymentMixBucketUpiDoorLabel => 'UPI at the door';

  @override
  String get paymentMixBucketUpiDoorHint =>
      'Paid in the app after pickup, usually at the door';

  @override
  String get paymentMixBucketUpiShopLabel => 'UPI to the shop QR';

  @override
  String get paymentMixBucketUpiShopHint =>
      'Paid via the shop UPI QR, confirmed by staff';

  @override
  String get paymentMixBucketCashLabel => 'Cash';

  @override
  String get paymentMixBucketCashHint =>
      'Cash collected at delivery or at the shop';

  @override
  String get paymentMixBucketWaivedLabel => 'Waived';

  @override
  String get paymentMixBucketWaivedHint =>
      'Money staff let go, at the amount still due';

  @override
  String get paymentMixRangeTooLongError => 'Choose at most 180 days.';

  @override
  String get paymentMixRangeOrderError =>
      'The start date is after the end date.';

  @override
  String get upiPendingBadge => 'Waiting for you to confirm';

  @override
  String get upiRejectedBadge => 'Rejected';

  @override
  String upiRefPrefix(String reference) {
    return 'Ref $reference';
  }

  @override
  String upiRejectedReasonLine(String reason) {
    return 'Rejected: $reason';
  }

  @override
  String get upiPendingHint => 'Check the shop UPI account before confirming.';

  @override
  String get upiConfirmButton => 'Confirm UPI';

  @override
  String get upiRejectButton => 'Reject UPI';

  @override
  String upiConfirmDialogTitle(String amount, String orderNumber) {
    return 'Confirm $amount UPI on $orderNumber?';
  }

  @override
  String get upiConfirmDialogBody =>
      'Only confirm after checking that the money arrived in the shop UPI account. A receipt will be sent to the customer.';

  @override
  String get upiConfirmSubmitButton => 'Confirm payment';

  @override
  String upiConfirmedSnack(String amount, String orderNumber) {
    return 'Confirmed $amount UPI on $orderNumber';
  }

  @override
  String upiRejectDialogTitle(String orderNumber) {
    return 'Reject the UPI payment on $orderNumber?';
  }

  @override
  String get upiRejectDialogBody =>
      'Use this when the money did not arrive in the shop account. The order stays in dues.';

  @override
  String get upiRejectReasonLabel => 'Reason for rejecting';

  @override
  String get upiRejectReasonHint => 'e.g. Nothing arrived in the shop account';

  @override
  String get upiRejectSubmitButton => 'Reject payment';

  @override
  String upiRejectedSnack(String orderNumber) {
    return 'UPI payment on $orderNumber rejected';
  }

  @override
  String get duesSearchHint => 'Customer name or phone';

  @override
  String get duesTotalDueLabel => 'Total due';

  @override
  String get duesTotalDueSub => 'Waived orders left out';

  @override
  String get duesOrdersCountLabel => 'Orders in dues';

  @override
  String get duesOldestLabel => 'Oldest';

  @override
  String get duesOldestSub => 'Since delivery';

  @override
  String duesDaysSingular(String days) {
    return '$days day';
  }

  @override
  String duesDaysPlural(String days) {
    return '$days days';
  }

  @override
  String get duesFilterOverdueAny => 'Overdue: any';

  @override
  String duesFilterOverdueAtLeast(String days) {
    return 'Overdue ≥ ${days}d';
  }

  @override
  String get duesOverdueSheetTitle => 'Overdue at least (days)';

  @override
  String get duesOverdueAnyOption => 'Any';

  @override
  String get duesFilterIncludeWaived => 'Include waived';

  @override
  String duesViewSummary(String orders, String amount) {
    return '$orders · $amount due';
  }

  @override
  String get duesUpiWaitingBadge => 'UPI waiting for you';

  @override
  String get duesWaivedBadge => 'Waived';

  @override
  String duesDeliveredLine(String date, String days) {
    return 'Delivered $date · $days overdue';
  }

  @override
  String duesRemindersLine(String r24, String r72) {
    return '24 h: $r24 · 72 h: $r72';
  }

  @override
  String get duesReminderSent => 'sent';

  @override
  String get duesReminderNotYet => 'not yet';

  @override
  String duesOpenOrderButton(String orderNumber) {
    return 'Open order $orderNumber';
  }

  @override
  String get duesEmptyTitle => 'Nothing is due';

  @override
  String get duesEmptyBody =>
      'Every delivered order is paid. Orders delivered with money still owed show here.';

  @override
  String get duesEmptyFilteredTitle => 'No dues match';

  @override
  String get duesEmptyFilteredBody =>
      'Try a different search or clear the filters.';

  @override
  String get duesLoadMoreButton => 'Load more dues';

  @override
  String get issuesSearchHint => 'Search order number';

  @override
  String get issuesStatusNew => 'New';

  @override
  String get issuesStatusInProgress => 'In progress';

  @override
  String get issuesStatusResolved => 'Resolved';

  @override
  String get issuesStatusRejected => 'Closed with an explanation';

  @override
  String get issuesStatusAll => 'All';

  @override
  String get issuesFilterOverdue => 'Response overdue';

  @override
  String get issuesFilterMine => 'Assigned to me';

  @override
  String get issuesCategoryLate => 'Late';

  @override
  String get issuesCategoryMissedPickup => 'Missed pickup';

  @override
  String get issuesCategoryDamaged => 'Damaged';

  @override
  String get issuesCategoryMissingItem => 'Missing item';

  @override
  String get issuesCategoryQuality => 'Quality';

  @override
  String get issuesCategoryBilling => 'Billing';

  @override
  String get issuesCategoryRider => 'Delivery visit';

  @override
  String get issuesCategoryOther => 'Other';

  @override
  String get issuesEmptyTitle => 'No reports match these filters';

  @override
  String get issuesEmptyBody =>
      'Try another status or clear the assignment and overdue filters.';

  @override
  String get issuesLoadMoreButton => 'Load more issues';

  @override
  String issuesSeenAt(String when) {
    return 'Seen $when';
  }

  @override
  String issuesTargetDueAt(String when) {
    return 'Target $when';
  }

  @override
  String get issuesNoPublicDeadline => 'No public deadline';

  @override
  String get issueDetailTitle => 'Issue';

  @override
  String issueDetailOrderTitle(String orderNumber) {
    return 'Issue · $orderNumber';
  }

  @override
  String get issueNotFoundTitle => 'Issue not found';

  @override
  String get issueNotFoundBody => 'This customer report could not be found.';

  @override
  String get issueOpenOrderButton => 'Open order';

  @override
  String issueReceivedAt(String when) {
    return 'Received $when';
  }

  @override
  String get issueAssignedToYou => 'Assigned to you';

  @override
  String get issueAssignedToOther => 'Assigned to another staff member';

  @override
  String get issueUnassigned => 'Unassigned';

  @override
  String get issueAssignToMeButton => 'Assign to me';

  @override
  String get issueAssignedSnack => 'Assigned to you';

  @override
  String get issueConversationSection => 'Conversation';

  @override
  String get issueNoRepliesYet => 'No replies yet.';

  @override
  String get issueAuthorStaff => 'IronDost team';

  @override
  String get issueAuthorCustomer => 'Customer';

  @override
  String get issueReplyLabel => 'Reply to the customer';

  @override
  String get issueReplyHint => 'Write a reply…';

  @override
  String get issueReplySendButton => 'Send reply';

  @override
  String get issueReplySentSnack => 'Reply sent';

  @override
  String get issueConversationClosedNotice =>
      'Conversation closed. Reopen the report below to continue.';

  @override
  String get issueStatusSection => 'Status and resolution';

  @override
  String issueRecordedResolution(String note) {
    return 'Recorded resolution: $note';
  }

  @override
  String issueAgreedRemedySummary(String amount) {
    return 'Agreed remedy: $amount';
  }

  @override
  String get issueAgreedRemedyNone => 'no payout';

  @override
  String get issueResolutionLabelRequired =>
      'Resolution shown to the customer (required)';

  @override
  String get issueResolutionLabelOptional =>
      'Resolution shown to the customer (when closing)';

  @override
  String get issueResolutionHint =>
      'Explain what was checked and the agreed remedy.';

  @override
  String get issueRemedyLabel => 'Agreed remedy in rupees (optional)';

  @override
  String get issueRemedyHint => 'e.g. 50';

  @override
  String get issueRemedyRangeError => 'Enter an amount from 0 to 1,00,000.';

  @override
  String get issueRefundLinkLabel => 'Refund that pays it';

  @override
  String get issueRefundLinkNone => 'No refund linked';

  @override
  String issueRemedyTooSmallError(String refundAmount) {
    return 'The linked refund ($refundAmount) is larger than the agreed remedy.';
  }

  @override
  String get issueSaveStatusButton => 'Save status';

  @override
  String get issueUpdatedSnack => 'Issue updated';

  @override
  String get customersSearchHint => 'Phone number or name';

  @override
  String get customersAddButton => 'Add customer';

  @override
  String get customersEmptyTitle => 'No customers yet';

  @override
  String get customersEmptyBody =>
      'Customers who sign up in the app or are added here for phone orders appear in this list.';

  @override
  String get customersEmptySearchTitle => 'No customers match this search';

  @override
  String get customersEmptySearchBody =>
      'Check the number or name. If they are new, add them as a customer.';

  @override
  String get customersNoOrdersYet => 'No orders yet';

  @override
  String customersJoinedOn(String date) {
    return 'Joined $date';
  }

  @override
  String customersLastOrderOn(String date) {
    return 'Last order $date';
  }

  @override
  String get customersActiveBadge => 'Active';

  @override
  String get customersTestBadge => 'Test account';

  @override
  String get customersLoadMoreButton => 'Load more customers';

  @override
  String get customerDetailTitle => 'Customer';

  @override
  String get customerNotFoundTitle => 'Customer not found';

  @override
  String get customerNotFoundBody =>
      'This customer account could not be found.';

  @override
  String get customerProfileSection => 'Profile';

  @override
  String get customerEditProfileButton => 'Edit profile';

  @override
  String get customerDeleteAccountButton => 'Delete account';

  @override
  String get customerFieldName => 'Name';

  @override
  String get customerFieldMobile => 'Mobile';

  @override
  String get customerFieldEmail => 'Email';

  @override
  String get customerFieldSince => 'Customer since';

  @override
  String get customerFieldStatus => 'Status';

  @override
  String get customerFieldReferredBy => 'Referred by';

  @override
  String get customerNotGiven => 'Not given';

  @override
  String get customerReferredNobody => 'Nobody';

  @override
  String get customerReferralPending => 'first order not delivered yet';

  @override
  String get customerReferralQualified => 'first order delivered';

  @override
  String get customerReferralRewarded => 'referrer rewarded';

  @override
  String get customerReferralVoid => 'voided';

  @override
  String get customerStatusActiveDetail => 'Active';

  @override
  String get customerStatusInactiveDetail =>
      'Inactive: cannot sign in or get new orders';

  @override
  String get customerTestAccountTitle => 'Test account';

  @override
  String get customerTestAccountSubtitle =>
      'Staff and test accounts are left out of Insights. Their orders still work as normal.';

  @override
  String get customerEditDialogTitle => 'Edit profile';

  @override
  String get customerEditPhoneChangedWarning =>
      'Changing the number signs this customer out of the app. They sign in again with an OTP sent to the new number.';

  @override
  String get customerEditEmailInvalid => 'Enter a valid email address.';

  @override
  String get customerEditActiveTitle => 'Active';

  @override
  String get customerEditActiveSubtitle =>
      'Inactive customers cannot sign in to the app, and new orders cannot be placed for them.';

  @override
  String get customerEditSaveButton => 'Save profile';

  @override
  String get customerProfileUpdatedSnack => 'Profile updated';

  @override
  String get customerDeleteConfirmTitle => 'Delete this customer\'s account?';

  @override
  String get customerDeleteConfirmBody =>
      'Use this when the customer has asked us to delete their account and cannot do it in the app. Their name, number, email, addresses and notifications are erased and they are signed out. Past orders stay in the records without their details. This cannot be undone.';

  @override
  String get customerDeletedSnack => 'Customer account deleted';

  @override
  String get customerDuesSection => 'Dues';

  @override
  String get customerDuesNoneBody =>
      'Nothing due — all delivered orders are paid.';

  @override
  String get customerAddressesSection => 'Addresses';

  @override
  String get customerAddressesMaxHint =>
      'A customer can have up to 10 addresses. Delete one to add another.';

  @override
  String get customerAddressesEmptyBody => 'No saved addresses yet.';

  @override
  String get customerOutsideAreaBadge => 'Outside service area';

  @override
  String get customerEditAddressTitle => 'Edit address';

  @override
  String customerEditAddressTooltip(String label) {
    return 'Edit $label address';
  }

  @override
  String customerDeleteAddressTooltip(String label) {
    return 'Delete $label address';
  }

  @override
  String get customerAddressMakePrimaryLabel => 'Make this the primary address';

  @override
  String customerDeleteAddressTitle(String label) {
    return 'Delete the $label address?';
  }

  @override
  String get customerDeleteAddressBody =>
      'Orders already placed keep their copy of this address.';

  @override
  String get customerDeleteAddressConfirm => 'Delete address';

  @override
  String get customerAddressSavedSnack => 'Address saved';

  @override
  String get customerAddressDeletedSnack => 'Address deleted';

  @override
  String get customerOrdersSection => 'Orders';

  @override
  String get customerOrdersEmptyBody => 'No orders yet.';

  @override
  String get storefrontImageChooseButton => 'Choose image';

  @override
  String get storefrontImageCameraButton => 'Take photo';

  @override
  String get storefrontImageReplaceButton => 'Replace';

  @override
  String get storefrontImageRemoveButton => 'Remove';

  @override
  String get storefrontImagePasteLinkToggle => 'Paste a link instead';

  @override
  String get storefrontImageHideLinkToggle => 'Hide link field';

  @override
  String get storefrontImageLinkLabel => 'Image link (https://)';

  @override
  String get storefrontImageLinkHint => 'https://…';

  @override
  String get storefrontImageUploading => 'Uploading image…';

  @override
  String get storefrontImageHint => 'JPEG, PNG, WebP, GIF or AVIF, up to 8 MB.';

  @override
  String get storefrontImageInvalidTypeError =>
      'Choose a JPEG, PNG, WebP, GIF or AVIF image.';

  @override
  String get storefrontImageTooLargeError =>
      'That image is over 8 MB. Resize it and try again.';

  @override
  String get storefrontImageInvalidUrlError =>
      'Upload an image, or paste a link that starts with https://';

  @override
  String get storefrontImageRequiredError => 'Upload an image first.';

  @override
  String get catalogueSubtitle =>
      'Services and garment prices shown in the customer app.';

  @override
  String get catalogueAddCategoryButton => 'Add category';

  @override
  String get catalogueAddItemButton => 'Add item';

  @override
  String get catalogueEmptyTitle => 'No catalogue categories yet';

  @override
  String get catalogueEmptyBody =>
      'Add a category first, then add items and prices under it.';

  @override
  String get catalogueCategoryEmptyItems => 'No items in this category yet.';

  @override
  String get catalogueExpressAllowedBadge => 'Express';

  @override
  String get catalogueStandardOnlyBadge => 'Standard only';

  @override
  String get catalogueHiddenBadge => 'Hidden';

  @override
  String catalogueTurnaroundChip(String hours) {
    return '${hours}h turnaround';
  }

  @override
  String catalogueSortChip(String order) {
    return 'Order $order';
  }

  @override
  String get catalogueUnitPerPiece => 'per piece';

  @override
  String get catalogueUnitPerPair => 'per pair';

  @override
  String get catalogueUnitPerSet => 'per set';

  @override
  String get catalogueUnitPerKg => 'per kg';

  @override
  String get catalogueUnitPieceLabel => 'Piece';

  @override
  String get catalogueUnitPairLabel => 'Pair';

  @override
  String get catalogueUnitSetLabel => 'Set';

  @override
  String get catalogueUnitKgLabel => 'Kilogram (kg)';

  @override
  String catalogueEditCategoryTooltip(String name) {
    return 'Edit $name';
  }

  @override
  String catalogueDeleteCategoryTooltip(String name) {
    return 'Delete $name';
  }

  @override
  String catalogueEditItemTooltip(String name) {
    return 'Edit $name';
  }

  @override
  String catalogueDeleteItemTooltip(String name) {
    return 'Delete $name';
  }

  @override
  String catalogueToggleItemActiveTitle(String name) {
    return 'Update $name visibility?';
  }

  @override
  String catalogueToggleItemShowBody(String name) {
    return 'Customers will immediately see $name in the booking catalogue.';
  }

  @override
  String catalogueToggleItemHideBody(String name) {
    return 'Customers will no longer see $name for new bookings. Existing orders keep their price.';
  }

  @override
  String get catalogueConfirmSaveCategoryTitle => 'Save category changes?';

  @override
  String get catalogueConfirmSaveCategoryBody =>
      'Customers will see updated category names, turnaround, and visibility right away.';

  @override
  String get catalogueConfirmSaveItemTitle => 'Save item and price?';

  @override
  String catalogueConfirmSaveItemBody(String name, String price) {
    return 'Customers will see $name at $price in the app right away.';
  }

  @override
  String get catalogueConfirmUpdateButton => 'Save changes';

  @override
  String catalogueDeleteCategoryTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get catalogueDeleteCategoryBody =>
      'Empty categories are permanently removed. Categories with items must have their items moved or removed first.';

  @override
  String catalogueDeleteCategoryHasItemsNotice(String name) {
    return 'Move or delete the items inside $name before deleting this category.';
  }

  @override
  String catalogueDeleteItemTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String catalogueDeleteItemBody(String name) {
    return 'If past orders reference $name, it is hidden from new orders instead of erased. This affects the live catalogue immediately.';
  }

  @override
  String get catalogueDeleteConfirmButton => 'Delete';

  @override
  String get catalogueCategoryNewTitle => 'New category';

  @override
  String get catalogueCategoryEditTitle => 'Edit category';

  @override
  String get catalogueCategoryNameLabel => 'Category name';

  @override
  String get catalogueCategoryNameHint => 'e.g. Steam Ironing';

  @override
  String get catalogueCategoryNameError =>
      'Enter a category name of 2 to 60 characters.';

  @override
  String get catalogueCategorySlugLabel => 'URL slug';

  @override
  String get catalogueCategorySlugHint => 'e.g. steam-ironing';

  @override
  String get catalogueCategorySlugHelper =>
      'Lowercase letters, numbers, and hyphens.';

  @override
  String get catalogueCategorySlugError =>
      'Use 2 to 60 lowercase letters, digits, or single hyphens.';

  @override
  String get catalogueCategoryImageLabel => 'Category image (optional)';

  @override
  String get catalogueCategoryTurnaroundLabel => 'Turnaround hours (optional)';

  @override
  String catalogueCategoryTurnaroundDefaultHelper(String hours) {
    return 'Leave empty to use the business default ($hours hours).';
  }

  @override
  String get catalogueCategoryTurnaroundFallbackHelper =>
      'Leave empty to use the business default turnaround.';

  @override
  String get catalogueCategoryTurnaroundError =>
      'Enter hours between 1 and 720, or leave empty.';

  @override
  String get catalogueCategorySortLabel => 'Sort order';

  @override
  String get catalogueCategorySortHelper => 'Lower numbers appear first.';

  @override
  String get catalogueCategorySortError => 'Enter a whole number, 0 or more.';

  @override
  String get catalogueCategoryExpressTitle => 'Allow Express bookings';

  @override
  String get catalogueCategoryExpressSubtitle =>
      'Customers can pick Express turnaround when every category in the basket allows it.';

  @override
  String get catalogueCategoryActiveTitle => 'Visible to customers';

  @override
  String get catalogueCategoryActiveSubtitle =>
      'Hidden categories and their items do not appear in the customer app.';

  @override
  String get catalogueCategorySaveButton => 'Save category';

  @override
  String get catalogueCategorySavedSnack => 'Category saved';

  @override
  String get catalogueCategoryDeletedSnack => 'Category deleted';

  @override
  String get catalogueItemNewTitle => 'New item';

  @override
  String get catalogueItemEditTitle => 'Edit item';

  @override
  String get catalogueItemCategoryLabel => 'Category';

  @override
  String get catalogueItemCategoryError => 'Choose a category.';

  @override
  String get catalogueItemNameLabel => 'Item name';

  @override
  String get catalogueItemNameHint => 'e.g. Cotton Shirt';

  @override
  String get catalogueItemNameError =>
      'Enter an item name of 2 to 80 characters.';

  @override
  String get catalogueItemDescriptionLabel => 'Description (optional)';

  @override
  String get catalogueItemDescriptionHint =>
      'e.g. Crisp steam press on hanger or folded';

  @override
  String get catalogueItemDescriptionError =>
      'Keep the description to 300 characters or fewer.';

  @override
  String get catalogueItemUnitHeading => 'Pricing unit';

  @override
  String get catalogueItemPriceLabel => 'Regular price (₹)';

  @override
  String get catalogueItemPriceHint => 'e.g. 25 or 25.50';

  @override
  String get catalogueItemPriceError => 'Enter a price in rupees above ₹0.';

  @override
  String get catalogueItemOfferPriceLabel => 'Offer price in ₹ (optional)';

  @override
  String get catalogueItemOfferPriceHint => 'Leave empty for no offer';

  @override
  String get catalogueItemOfferPriceHelper =>
      'Shown with the regular price crossed out. Must be lower than the regular price.';

  @override
  String get catalogueItemOfferPriceError =>
      'Enter an offer price above ₹0 and lower than the regular price, or leave empty.';

  @override
  String get catalogueItemImageLabel => 'Item photo (optional)';

  @override
  String get catalogueItemActiveTitle => 'Visible to customers';

  @override
  String get catalogueItemActiveSubtitle =>
      'Turn off to hide this item without losing past order history.';

  @override
  String get catalogueItemSaveButton => 'Save item';

  @override
  String get catalogueItemSavedSnack => 'Item saved';

  @override
  String get catalogueItemDeletedSnack => 'Item deleted';

  @override
  String get catalogueItemDeactivatedSnack =>
      'Item is on past orders, so it was hidden instead of deleted';

  @override
  String get promoSubtitle =>
      'Discount codes and referral rules shown in the customer app.';

  @override
  String get promoAddButton => 'New promotion';

  @override
  String get promoIncludeRewardsFilter => 'Include referral reward codes';

  @override
  String get promoEmptyTitle => 'No promotions yet';

  @override
  String get promoEmptyBody =>
      'Create a public coupon code for seasonal offers or first-order discounts.';

  @override
  String get promoKindSystemBadge => 'System rule';

  @override
  String get promoKindPersonalBadge => 'Personal reward';

  @override
  String get promoStateLive => 'Live';

  @override
  String get promoStateScheduled => 'Scheduled';

  @override
  String get promoStateExpired => 'Expired';

  @override
  String get promoStateDepleted => 'Limit reached';

  @override
  String get promoStateOff => 'Off';

  @override
  String promoDiscountPercentSummary(String percent) {
    return '$percent% off';
  }

  @override
  String promoDiscountPercentCappedSummary(String percent, String cap) {
    return '$percent% off up to $cap';
  }

  @override
  String promoDiscountFlatSummary(String amount) {
    return '$amount off';
  }

  @override
  String promoMinOrderSummary(String amount) {
    return 'Min order $amount';
  }

  @override
  String get promoNoMinOrderSummary => 'No minimum order';

  @override
  String promoRedemptionsUnlimited(String used) {
    return '$used used';
  }

  @override
  String promoRedemptionsCapped(String used, String max) {
    return '$used / $max used';
  }

  @override
  String promoPerCustomerSummary(String limit) {
    return '$limit per customer';
  }

  @override
  String promoValidityWindow(String from, String to) {
    return '$from → $to IST';
  }

  @override
  String get promoSystemLockedHint =>
      'System referral promotion — switch on or off here.';

  @override
  String get promoNewTitle => 'New promotion';

  @override
  String get promoEditTitle => 'Edit promotion';

  @override
  String get promoEditButton => 'Edit';

  @override
  String get promoCodeLabel => 'Promo code';

  @override
  String get promoCodeHint => 'e.g. WELCOME20';

  @override
  String get promoCodeHelper => '3 to 20 uppercase letters or digits.';

  @override
  String get promoTitleLabel => 'Title';

  @override
  String get promoTitleHint => 'e.g. 20% off your first wash';

  @override
  String get promoDescriptionLabel => 'Description (optional)';

  @override
  String get promoDescriptionHint =>
      'Shown on the Offers screen in the customer app';

  @override
  String get promoTypeHeading => 'Discount type';

  @override
  String get promoTypePercentLabel => 'Percentage (%)';

  @override
  String get promoTypeFlatLabel => 'Flat amount (₹)';

  @override
  String get promoValuePercentLabel => 'Discount percentage (%)';

  @override
  String get promoValuePercentHint => '1 to 100';

  @override
  String get promoValueFlatLabel => 'Flat discount (₹)';

  @override
  String get promoValueFlatHint => 'e.g. 50';

  @override
  String get promoMinOrderLabel => 'Minimum order in ₹ (optional)';

  @override
  String get promoMinOrderHint => 'Leave empty for no minimum';

  @override
  String get promoMaxDiscountLabel => 'Maximum discount cap in ₹ (optional)';

  @override
  String get promoMaxDiscountHint => 'Leave empty for no cap';

  @override
  String get promoPerCustomerLabel => 'Uses per customer (optional)';

  @override
  String get promoPerCustomerHint => 'e.g. 1 (leave empty for unlimited)';

  @override
  String get promoMaxRedemptionsLabel => 'Total redemptions cap (optional)';

  @override
  String get promoMaxRedemptionsHint => 'e.g. 200 (leave empty for unlimited)';

  @override
  String get promoValidFromLabel => 'Starts (IST, YYYY-MM-DD HH:mm)';

  @override
  String get promoValidToLabel => 'Ends (IST, YYYY-MM-DD HH:mm)';

  @override
  String get promoPickDateTimeTooltip => 'Pick date and time';

  @override
  String get promoImageLabel => 'Offer banner image (optional)';

  @override
  String get promoActiveTitle => 'Active';

  @override
  String get promoActiveSubtitle =>
      'Customers can apply this promotion during its valid dates.';

  @override
  String get promoSaveButton => 'Save promotion';

  @override
  String get promoErrorCode => 'Use 3 to 20 letters or digits, with no spaces.';

  @override
  String get promoErrorTitle => 'Enter a title of 3 to 80 characters.';

  @override
  String get promoErrorDescription =>
      'Keep the description to 500 characters or fewer.';

  @override
  String get promoErrorPercentValue => 'Enter a whole number from 1 to 100.';

  @override
  String get promoErrorFlatValue => 'Enter the discount in rupees, such as 50.';

  @override
  String get promoErrorMinOrder =>
      'Enter an amount in rupees, or leave it empty for no minimum.';

  @override
  String get promoErrorMaxDiscount =>
      'Enter an amount in rupees, or leave it empty for no cap.';

  @override
  String get promoErrorPerCustomer =>
      'Enter a whole number, 1 or more, or leave it empty for no limit.';

  @override
  String get promoErrorMaxRedemptions =>
      'Enter a whole number, 1 or more, or leave it empty for no cap.';

  @override
  String get promoErrorValidFrom => 'Choose the start date and time.';

  @override
  String get promoErrorValidTo => 'Choose the end date and time.';

  @override
  String get promoErrorEndBeforeStart => 'The end must be after the start.';

  @override
  String get promoConfirmSaveTitle => 'Save promotion?';

  @override
  String promoConfirmSaveBody(String code) {
    return 'Customers will immediately see updated terms for code $code.';
  }

  @override
  String promoConfirmToggleTitle(String code, String state) {
    return 'Switch $code $state?';
  }

  @override
  String get promoConfirmToggleOnWord => 'on';

  @override
  String get promoConfirmToggleOffWord => 'off';

  @override
  String get promoConfirmToggleBody =>
      'This takes effect immediately for customers at checkout.';

  @override
  String get promoConfirmActionButton => 'Confirm';

  @override
  String promoDeleteTitle(String code) {
    return 'Delete $code?';
  }

  @override
  String get promoDeleteBody =>
      'Unused promotions are deleted permanently. Promotions already redeemed on orders are switched off instead.';

  @override
  String get promoDeleteConfirmButton => 'Delete promotion';

  @override
  String get promoSavedSnack => 'Promotion saved';

  @override
  String get promoDeletedSnack => 'Promotion deleted';

  @override
  String get promoDeactivatedSnack =>
      'Promotion was used before, so it was switched off instead';

  @override
  String get bannerSubtitle =>
      'Home carousel banners shown at the top of the customer app.';

  @override
  String get bannerAddButton => 'Add banner';

  @override
  String get bannerEmptyTitle => 'No banners yet';

  @override
  String get bannerEmptyBody =>
      'Upload a wide 16:9 banner to highlight seasonal offers or pickup reminders.';

  @override
  String get bannerUntitled => 'Untitled banner';

  @override
  String bannerSortOrderBadge(String order) {
    return 'Sort order $order';
  }

  @override
  String get bannerActiveBadge => 'Active';

  @override
  String get bannerHiddenBadge => 'Hidden';

  @override
  String bannerLinkLine(String link) {
    return 'Opens $link';
  }

  @override
  String get bannerNoLinkLine => 'No tap link';

  @override
  String get bannerNewTitle => 'New banner';

  @override
  String get bannerEditTitle => 'Edit banner';

  @override
  String get bannerImageLabel => 'Banner image (16:9 recommended)';

  @override
  String get bannerTitleLabel => 'Caption / title (optional)';

  @override
  String get bannerTitleHint => 'e.g. Free pickup above ₹300';

  @override
  String get bannerTitleError => 'Keep the title to 120 characters or fewer.';

  @override
  String get bannerLinkLabel => 'Tap target (optional)';

  @override
  String get bannerLinkHint => 'e.g. /offers or https://irondost.in';

  @override
  String get bannerLinkHelper =>
      'App screen starting with / or web link starting with https://';

  @override
  String get bannerLinkError =>
      'Enter an app path like /offers or an https:// link, or leave empty.';

  @override
  String get bannerSortLabel => 'Sort order';

  @override
  String get bannerSortHelper => '0 shows first, then ascending.';

  @override
  String get bannerSortError => 'Enter a whole number, 0 or more.';

  @override
  String get bannerActiveTitle => 'Show on customer Home';

  @override
  String get bannerActiveSubtitle =>
      'Inactive banners stay saved here without showing to customers.';

  @override
  String get bannerSaveButton => 'Save banner';

  @override
  String get bannerConfirmSaveTitle => 'Save banner?';

  @override
  String get bannerConfirmSaveBody =>
      'Active banners update on the customer app Home screen right away.';

  @override
  String get bannerConfirmToggleTitle => 'Update banner visibility?';

  @override
  String get bannerConfirmToggleBody =>
      'This immediately changes what customers see on their Home carousel.';

  @override
  String get bannerConfirmActionButton => 'Confirm';

  @override
  String get bannerDeleteTitle => 'Delete this banner?';

  @override
  String get bannerDeleteBody =>
      'This removes the banner from the list and the customer Home screen. This cannot be undone.';

  @override
  String get bannerDeleteConfirmButton => 'Delete banner';

  @override
  String get bannerSavedSnack => 'Banner saved';

  @override
  String get bannerDeletedSnack => 'Banner deleted';

  @override
  String get campaignComposeHeading => 'New notification';

  @override
  String get campaignComposeSubtitle =>
      'Goes to customers’ phones as a push and into the Notifications inbox in the app.';

  @override
  String get campaignPreviewHeading => 'Lock-screen preview';

  @override
  String get campaignPreviewClock => '9:41';

  @override
  String get campaignPreviewAppLine => 'IronDost · now';

  @override
  String get campaignPreviewPlaceholderTitle => 'Notification title';

  @override
  String get campaignPreviewPlaceholderBody => 'Your message appears here.';

  @override
  String get campaignTitleLabel => 'Title';

  @override
  String get campaignTitleHint => 'e.g. Free pickup & delivery this week';

  @override
  String campaignTitleCounter(String count) {
    return '$count/65. Short and specific works best.';
  }

  @override
  String get campaignTitleRequiredError => 'Add a short title.';

  @override
  String get campaignTitleTooLongError =>
      'Keep it to 65 characters so it isn’t cut off.';

  @override
  String get campaignBodyLabel => 'Message';

  @override
  String get campaignBodyHint =>
      'e.g. Book in 2 taps for next-day steam press.';

  @override
  String campaignBodyCounter(String count) {
    return '$count/240';
  }

  @override
  String get campaignBodyRequiredError => 'Write the message.';

  @override
  String get campaignBodyTooLongError => 'Keep it to 240 characters.';

  @override
  String get campaignImageLabel => 'Image (optional)';

  @override
  String get campaignImageHelper =>
      'Shown large on Android and as an attachment on iPhone. Wide 2:1 images look best.';

  @override
  String get campaignLinkHeading => 'When tapped, open';

  @override
  String get campaignLinkPresetNone => 'Nothing (just open app)';

  @override
  String get campaignLinkPresetCatalogue => 'Book a pickup';

  @override
  String get campaignLinkPresetOffers => 'Offers';

  @override
  String get campaignLinkPresetBasket => 'Basket';

  @override
  String get campaignLinkPresetOrders => 'My orders';

  @override
  String get campaignLinkPresetCustom => 'Custom link…';

  @override
  String get campaignCustomLinkLabel => 'App screen or https:// link';

  @override
  String get campaignCustomLinkHint =>
      'e.g. /offers or https://irondost.in/get';

  @override
  String get campaignCustomLinkError =>
      'Enter an app screen such as /offers, or a link starting with https://';

  @override
  String get campaignAudienceHeading => 'Send to';

  @override
  String get campaignAudienceAllLabel => 'All customers';

  @override
  String get campaignAudienceAllHint => 'Everyone who has the app.';

  @override
  String get campaignAudienceAreaLabel => 'By area (PIN code)';

  @override
  String get campaignAudienceAreaHint =>
      'Customers with a saved address in these PIN codes.';

  @override
  String get campaignAudienceInactiveLabel => 'Haven’t ordered lately';

  @override
  String get campaignAudienceInactiveHint =>
      'Ordered before, but not in the last N days.';

  @override
  String get campaignAudienceNeverLabel => 'Never ordered';

  @override
  String get campaignAudienceNeverHint =>
      'Signed up, but never placed an order.';

  @override
  String get campaignPincodesLabel => '6-digit PIN codes';

  @override
  String get campaignPincodesHint => 'e.g. 500074, 500070, 500035';

  @override
  String get campaignPincodesError =>
      'Enter one or more 6-digit PIN codes, separated by commas.';

  @override
  String get campaignInactiveDaysLabel => 'No order in the last … days';

  @override
  String get campaignInactiveDaysError => 'Enter a number of days, 1 or more.';

  @override
  String get campaignAudienceIncomplete =>
      'Finish the audience details to see who it reaches.';

  @override
  String get campaignAudienceCounting => 'Counting audience…';

  @override
  String get campaignAudienceCountError => 'Couldn’t count the audience.';

  @override
  String campaignAudienceCountSummary(String reachable, String customers) {
    return '$reachable of $customers matching customers will get the push.';
  }

  @override
  String get campaignAudienceInboxRestNote =>
      'The rest see it in their app inbox when they open IronDost.';

  @override
  String get campaignWhenHeading => 'When';

  @override
  String get campaignWhenNow => 'Send now';

  @override
  String get campaignWhenLater => 'Schedule';

  @override
  String get campaignScheduleLabel => 'Send at (IST, YYYY-MM-DD HH:mm)';

  @override
  String get campaignScheduleHelper =>
      'Customers respond best between 7–9 AM and 6–8 PM IST.';

  @override
  String get campaignScheduleInvalidError => 'Pick a date and time.';

  @override
  String get campaignScheduleTooEarlyError =>
      'Pick a time at least a minute from now.';

  @override
  String get campaignTestHeading => 'Send a test first (recommended)';

  @override
  String get campaignTestPhoneLabel => 'Customer mobile number';

  @override
  String get campaignTestPhoneHint => '+91 98765 43210';

  @override
  String get campaignTestSendButton => 'Send test';

  @override
  String get campaignTestHelper =>
      'Must belong to a customer account with the IronDost app. Only that phone gets it.';

  @override
  String get campaignTestDeliveredSnack => 'Test sent. Check that phone.';

  @override
  String get campaignTestNoDevicesSnack =>
      'Saved to their inbox, but that phone hasn’t turned on notifications.';

  @override
  String get campaignTestRefusedSnack =>
      'Saved to their inbox, but the push was refused by their phone.';

  @override
  String get campaignMaybeSentWarning =>
      'The connection dropped before the server answered, so this notification may already be going out. Check Sent and scheduled below. Sending again unchanged will not send twice.';

  @override
  String get campaignSubmitSendButton => 'Send notification';

  @override
  String get campaignSubmitScheduleButton => 'Schedule notification';

  @override
  String get campaignFixFieldsHint => 'Fix the highlighted fields first.';

  @override
  String get campaignConfirmSendNowTitle => 'Send this notification now?';

  @override
  String get campaignConfirmScheduleTitle => 'Schedule this notification?';

  @override
  String campaignConfirmSendBodyWithReach(
    String title,
    String audience,
    String reachable,
    String customers,
  ) {
    return '“$title” goes to $audience ($reachable with notifications on, $customers total). A sent notification cannot be taken back.';
  }

  @override
  String campaignConfirmSendBodyNoReach(String title, String audience) {
    return '“$title” goes to $audience. A sent notification cannot be taken back.';
  }

  @override
  String campaignConfirmScheduleBodyWithReach(
    String title,
    String audience,
    String reachable,
    String when,
  ) {
    return '“$title” will go to $audience (~$reachable with notifications on) at $when IST.';
  }

  @override
  String campaignConfirmScheduleBodyNoReach(
    String title,
    String audience,
    String when,
  ) {
    return '“$title” will go to $audience at $when IST.';
  }

  @override
  String campaignConfirmSendButtonWithCount(String reachable) {
    return 'Send to $reachable';
  }

  @override
  String get campaignConfirmSendButtonPlain => 'Send now';

  @override
  String get campaignConfirmScheduleButton => 'Schedule';

  @override
  String get campaignSentNowSnack => 'Sending now. Progress shows below.';

  @override
  String get campaignScheduledSnack =>
      'Scheduled. You can cancel it below until it goes out.';

  @override
  String get campaignHistoryHeading => 'Sent and scheduled';

  @override
  String get campaignHistoryEmptyTitle => 'Nothing sent yet';

  @override
  String get campaignHistoryEmptyBody =>
      'Notifications you send or schedule appear here with delivery counts.';

  @override
  String get campaignStatusScheduled => 'Scheduled';

  @override
  String get campaignStatusSending => 'Sending…';

  @override
  String get campaignStatusSent => 'Sent';

  @override
  String get campaignStatusFailed => 'Stopped';

  @override
  String get campaignStatusCancelled => 'Cancelled';

  @override
  String campaignAudiencePinSummary(String pins) {
    return 'PIN $pins';
  }

  @override
  String campaignAudienceInactiveSummary(String days) {
    return 'No order in $days days';
  }

  @override
  String campaignCreatedByLine(String name) {
    return 'by $name';
  }

  @override
  String campaignDeliveryStatsLine(
    String delivered,
    String recipients,
    String noDevice,
    String failed,
  ) {
    return '$delivered pushed · $recipients matched · $noDevice no app · $failed failed';
  }

  @override
  String get campaignCancelButton => 'Cancel';

  @override
  String get campaignCancelDialogTitle => 'Cancel this scheduled notification?';

  @override
  String campaignCancelDialogBody(String title) {
    return '“$title” won’t be sent. You can create it again later.';
  }

  @override
  String get campaignCancelKeepButton => 'Keep it';

  @override
  String get campaignCancelConfirmButton => 'Cancel notification';

  @override
  String get campaignCancelledSnack => 'Cancelled. It won’t be sent.';

  @override
  String get referralsSubtitle =>
      'Friends get ₹50 off their first order; referrers get a ₹50 code once delivered.';

  @override
  String get referralsFilterAll => 'All';

  @override
  String get referralsStatusPending => 'Pending';

  @override
  String get referralsStatusQualified => 'Qualified';

  @override
  String get referralsStatusRewarded => 'Rewarded';

  @override
  String get referralsStatusVoid => 'Void';

  @override
  String get referralsEmptyAllTitle => 'No referrals yet';

  @override
  String get referralsEmptyFilteredTitle => 'No referrals with this status';

  @override
  String get referralsEmptyBody =>
      'When a friend joins or places their first order with a customer’s code, it appears here.';

  @override
  String get referralsReferrerLabel => 'Referrer';

  @override
  String get referralsFriendLabel => 'Friend';

  @override
  String referralsCodeLine(String code) {
    return 'Code $code';
  }

  @override
  String get referralsFirstOrderLabel => 'First order';

  @override
  String get referralsNoOrderYet => 'No order placed yet';

  @override
  String referralsRewardCodeLine(String code) {
    return 'Reward code: $code';
  }

  @override
  String referralsJoinedLine(String when) {
    return 'Joined $when';
  }

  @override
  String referralsRewardedLine(String when) {
    return 'Rewarded $when';
  }

  @override
  String get referralsVoidButton => 'Void';

  @override
  String get referralsVoidDialogTitle => 'Void this referral?';

  @override
  String referralsVoidDialogBodyWithReward(String name, String rewardCode) {
    return '$name’s reward code $rewardCode is switched off if unused. The friend’s first-order discount stays. This cannot be undone.';
  }

  @override
  String referralsVoidDialogBodyPending(String name) {
    return '$name will not receive a reward when the friend’s first order is delivered. The friend’s discount stays. This cannot be undone.';
  }

  @override
  String get referralsVoidReasonLabel => 'Reason for voiding';

  @override
  String get referralsVoidReasonHint =>
      'e.g. Self-referral from duplicate account';

  @override
  String get referralsVoidReasonHelper =>
      '3 to 300 characters. Sent with the request for audit review.';

  @override
  String get referralsVoidReasonError =>
      'Enter a reason of at least 3 characters.';

  @override
  String get referralsVoidKeepButton => 'Keep referral';

  @override
  String get referralsVoidConfirmButton => 'Void referral';

  @override
  String get referralsVoidedSnack => 'Referral voided';

  @override
  String get referralsLoadMoreButton => 'Load more referrals';
}
