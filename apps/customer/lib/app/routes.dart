abstract final class Routes {
  /// One path segment: an id from a push or a link can never add segments or a query.
  static String _seg(String id) => Uri.encodeComponent(id);

  static final _uuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
  static final _orderNumber = RegExp(r'^[A-Za-z]{1,8}[0-9]{3,12}$');

  /// Whether an id that came from outside the app (a push, a link) looks like one the API hands out: a UUID or an
  /// order number such as `ID001046`. Anything else is ignored rather than put into a path.
  static bool isEntityId(String? id) => id != null && (_uuid.hasMatch(id) || _orderNumber.hasMatch(id));

  static const issues = '/reports';
  static const issueDetail = '/reports/:issueId';
  static String issue(String id) => '/reports/${_seg(id)}';
  static const reportProblem = '/order/:id/report';

  /// Reporting a problem with an order. [category] (an `IssueCategory` JSON value such as `QUALITY`) and [text] fill
  /// the form when it has no draft, as after a low rating.
  static String report(String id, {String? category, String? text}) {
    final query = {
      if (category != null && category.isNotEmpty) 'category': category,
      if (text != null && text.isNotEmpty) 'text': text,
    };
    return Uri(path: '/order/${_seg(id)}/report', queryParameters: query.isEmpty ? null : query).toString();
  }
  static const launch = '/launch';
  static const unavailable = '/unavailable';
  static const update = '/update';
  static const paused = '/paused';

  static const welcome = '/welcome';
  static const login = '/login';
  static const loginCode = '/login/code';

  /// Typing the mobile number the pickup partner calls, at checkout or from the account (pops `true` when saved).
  static const addPhone = '/phone/add';
  static const setupName = '/setup/name';

  /// Right after the first sign-in, for a customer whose account came without a number (Google, Apple). Can be skipped.
  static const setupPhone = '/setup/phone';

  /// Adding or editing an address: from Home, checkout or the saved addresses, never a condition for opening Home.
  static const addressPin = '/address/pin';
  static const addressDetails = '/address/details';
  static const addressSearch = '/address/search';
  /// Saved addresses: full screen above the tabs, like the other Profile pages.
  static const addresses = '/addresses';

  /// Booking: choose items (`?service=<category slug>` picks the tab), search, then the basket.
  static const book = '/book';
  static const bookSearch = '/book/search';
  static const basket = '/basket';

  /// Retired: the times are chosen on the basket now. Old links to this path land on the basket.
  static const schedule = '/basket/schedule';

  /// Step 2 of booking, full screen over the tabs; the basket (step 1) holds the address and the times.
  static const checkout = '/basket/checkout';

  /// An order just placed (and paid, if online): the confirmation.
  static const orderConfirmed = '/order/:id/confirmed';
  static String confirmed(String orderId) => '/order/${_seg(orderId)}/confirmed';

  /// Paying an order online (just placed, or one with an amount still due).
  static const orderPay = '/order/:id/pay';
  static String pay(String orderId, {bool due = false, bool resume = false}) {
    final query = [
      if (due) 'due=1',
      if (resume) 'resume=1',
    ];
    return '/order/${_seg(orderId)}/pay${query.isEmpty ? '' : '?${query.join('&')}'}';
  }

  /// The receipt after paying what was due on an existing order.
  static const orderPaid = '/order/:id/paid';
  static String paid(String orderId) => '/order/${_seg(orderId)}/paid';

  /// One order: status, timeline, bill. `extra` may carry the order as the list had it.
  static const orderDetail = '/order/:id';
  static String order(String orderId) => '/order/${_seg(orderId)}';

  /// Changing an order's pickup (and delivery) time before pickup. `extra` may carry the order.
  static const orderReschedule = '/order/:id/reschedule';
  static String reschedule(String orderId) => '/order/${_seg(orderId)}/reschedule';

  /// An order's items and bill.
  static const orderBill = '/order/:id/bill';
  static String bill(String orderId) => '/order/${_seg(orderId)}/bill';

  /// The reason to allow notifications, offered after the first address and again after the first booking. `extra` may
  /// carry which of the two (a `PushMoment`).
  static const notificationPermission = '/notifications/allow';

  /// The inbox, opened from the bell on Home.
  static const notifications = '/notifications';

  /// Invite friends: the customer's referral code, Share and Copy.
  static const invite = '/account/invite';

  /// Which pushes the customer gets: offers can be turned off, order updates can't.
  static const notificationSettings = '/account/notifications';

  /// English or Telugu.
  static const language = '/account/language';

  /// Account: edit profile, help, policies.
  static const editProfile = '/profile/edit';
  static const help = '/help';
  static const legalDoc = '/legal/:doc';
  static String legal(String doc) => '/legal/$doc';

  static const home = '/home';
  static const orders = '/orders';
  static const offers = '/offers';
  static const account = '/account';

  /// Paths that only arrive from links (the website, campaign pushes); the router turns each into a screen above.
  static const linkRoutes = ['/get', '/r/:code', '/o/:id', '/orders/:id', '/catalogue'];

  static const publicLegalRoutes = {
    '/legal/terms',
    '/legal/privacy',
    '/legal/cancellation',
  };

  static const signedOutRoutes = {welcome, login, loginCode};

  /// Screens anyone can open without an account: the price list and its search (App Review guideline 5.1.1(v)).
  /// Booking (basket, schedule, checkout) still needs one.
  static const guestRoutes = {book, bookSearch};
  static const gateRoutes = {launch, unavailable, update, paused, setupName, setupPhone};
}
