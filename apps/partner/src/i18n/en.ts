/** English strings. te.ts must have exactly the same keys (the Dictionary type enforces it). */
export const en = {
  appName: "IronDost Partner",
  langName: "English",

  common: {
    cancel: "Cancel",
    retry: "Try again",
    loading: "Loading…",
    back: "Back",
    today: "Today",
    tomorrow: "Tomorrow",
    yesterday: "Yesterday",
    callShop: "Call the shop",
    express: "Express",
    close: "Close",
  },

  nav: { today: "Today", done: "Done", me: "Me", label: "Main" },

  signIn: {
    title: "Sign in",
    subtitle: "For IronDost delivery partners",
    mobileLabel: "Mobile number",
    mobileHint: "Use the number the shop added you with.",
    mobileInvalid: "Enter a 10-digit mobile number starting with 6, 7, 8 or 9.",
    sendCode: "Send code",
    sending: "Sending…",
    codeLabel: "Code from SMS",
    codeSentTo: (num: string) => `Enter the 6-digit code sent to ${num}.`,
    verify: "Sign in",
    verifying: "Signing in…",
    otherNumber: "Use a different number",
    codeWrong: "That code is not right or has expired. Try again.",
    sendFailed: "Could not send the code. Check the number and try again.",
    notConfigured: "Sign-in is not set up on this site yet. Tell the shop.",
    devTitle: "Development sign-in skips the SMS code. It only works against a local API.",
    devButton: "Sign in without code",
  },

  online: {
    online: "Online",
    offline: "Offline",
    onlineHint: "You can get new jobs.",
    offlineHint: "Go online to get new jobs.",
    toggleLabel: "Online for new jobs",
    locationTitle: "Share your location",
    locationBody:
      "While you are online and this page is open, your location goes to the shop every minute so they can give you nearby jobs. It stops when you go offline.",
    locationContinue: "Continue",
    locationDenied:
      "Location is off for this site. Turn it on in your browser's site settings so the shop can give you nearby jobs.",
    locationUnavailable: "Could not get your location. Check that GPS is on.",
  },

  today: {
    title: "Today",
    greeting: (name: string) => `Hello, ${name}`,
    pickups: "Pickups",
    deliveries: "Deliveries",
    newJobs: "New jobs",
    emptyTitle: "No jobs right now",
    emptyOnline: "New jobs will appear here. Keep this page open.",
    emptyOffline: "Go online to get pickups and deliveries.",
    noPickups: "No pickups.",
    noDeliveries: "No deliveries.",
    liveOff: "Live updates are off. Refreshing every 30 seconds.",
  },

  card: {
    cashToCollect: (amount: string) => `Cash to collect ${amount}`,
    open: (orderNumber: string) => `Open order ${orderNumber}`,
  },

  units: {
    PIECE: (n: number) => (n === 1 ? "1 item" : `${n} items`),
    PAIR: (n: number) => (n === 1 ? "1 pair" : `${n} pairs`),
    SET: (n: number) => (n === 1 ? "1 set" : `${n} sets`),
    KG: (n: number) => `${n} kg`,
  },

  offer: {
    newJob: "New job",
    pickup: "Pickup",
    delivery: "Delivery",
    accept: "Accept",
    reject: "Reject",
    later: "See later",
    expiresIn: (time: string) => `Ends in ${time}`,
    expired: "This job has ended",
    distance: (km: string) => `${km} km away`,
    accepted: "Job accepted",
  },

  order: {
    title: (orderNumber: string) => `Order ${orderNumber}`,
    missingId: "No order chosen.",
    notFound: "This order is not assigned to you any more.",
    pickupLeg: "Pickup",
    deliveryLeg: "Delivery",
    customer: "Customer",
    call: "Call",
    callLabel: (name: string) => `Call ${name}`,
    address: "Address",
    landmark: (text: string) => `Landmark: ${text}`,
    directions: "Directions",
    directionsLabel: "Open directions in Google Maps",
    instructions: "Instructions",
    items: "Items",
    payment: "Payment",
    paidOnline: "Paid online",
    paid: "Paid",
    cashDue: (amount: string) => `Collect ${amount} in cash`,
    payLater: (amount: string) => `${amount} still due`,
    nothingDue: "Nothing to collect",
    method: { COD: "Cash", ONLINE: "Online" },
    noNextStep: "Nothing for you to do on this order now.",
    status: {
      PENDING: "Waiting for a partner",
      PICKUP_ASSIGNED: "Pickup assigned",
      PICKED_UP: "Picked up",
      PROCESSING: "At the workshop",
      READY_FOR_DELIVERY: "Ready for delivery",
      DELIVERY_ASSIGNED: "Delivery assigned",
      OUT_FOR_DELIVERY: "Out for delivery",
      DELIVERED: "Delivered",
      CANCELLED: "Cancelled",
    },
  },

  steps: {
    "picked-up": "Picked up",
    "at-workshop": "Dropped at workshop",
    "out-for-delivery": "Out for delivery",
    delivered: "Delivered",
    confirm: {
      "picked-up": (n: string) => `Picked up order ${n} from the customer?`,
      "at-workshop": (n: string) => `Handed order ${n} in at the workshop?`,
      "out-for-delivery": (n: string) => `Leaving now to deliver order ${n}?`,
      delivered: (n: string) => `Mark order ${n} delivered?`,
    },
    confirmYes: "Yes",
    sending: "Saving…",
    done: {
      "picked-up": "Marked picked up",
      "at-workshop": "Marked dropped at workshop",
      "out-for-delivery": "Marked out for delivery",
      delivered: "Marked delivered",
    },
  },

  deliver: {
    codeTitle: "Customer's delivery code",
    codeHelp: "Ask the customer for the 4-digit code in their IronDost app or SMS.",
    codeLabel: "4-digit delivery code",
    next: "Next",
    cashTitle: (amount: string) => `Cash collected ${amount}?`,
    cashYes: "Yes, collected",
    cashNo: "Not collected",
    submit: "Mark delivered",
    wrongCode: (left: number) =>
      left === 1 ? "Wrong code. 1 try left." : `Wrong code. ${left} tries left.`,
    wrongCodePlain: "Wrong code. Check it with the customer.",
    locked: "Too many wrong codes. Call the shop to finish this delivery.",
  },

  done: {
    title: "Done",
    pickDate: "Day",
    pickups: "Pickups",
    deliveries: "Deliveries",
    cash: "Cash collected",
    handOver: (amount: string) => `Hand over ${amount} at the shop`,
    nothingToHandOver: "No cash to hand over",
    jobs: "Finished jobs",
    noJobs: "No finished jobs on this day.",
    history: "Recent orders",
    noHistory: "No past orders yet.",
    cashLine: (amount: string) => `Cash ${amount}`,
  },

  me: {
    title: "Me",
    phone: "Phone",
    language: "Language",
    support: "Shop support",
    supportHelp: "Call the shop for help with any order.",
    signOut: "Sign out",
    signOutConfirm: "Sign out of IronDost Partner on this phone?",
    install: "Add to home screen",
    installHelp: "Open the browser menu and choose “Add to Home screen” to open this like an app.",
  },

  errors: {
    NETWORK: "No internet. Check your connection and try again.",
    TIMEOUT: "Slow network, try again.",
    NOT_REGISTERED: "This number isn't registered as a partner. Ask the shop to add you.",
    WRONG_APP: "This number belongs to a customer or staff account, not a partner. Ask the shop.",
    ACCOUNT_DISABLED: "Your partner account is turned off. Call the shop.",
    UNAUTHORIZED: "Your sign-in has expired. Sign in again.",
    DELIVERY_CODE_LOCKED: "Too many wrong codes. Call the shop to finish this delivery.",
    PAYMENT_DUE: (amount: string) =>
      `${amount} is still due. Collect the cash, or ask the customer to pay online in the app, then try again.`,
    OFFER_CLOSED: "This job is no longer open.",
    OFFER_EXPIRED: "This job has ended.",
    OFFER_TAKEN: "Another partner took this job first.",
    TOO_MANY_ACTIVE: "Finish your current pickups and deliveries first.",
    INVALID_TRANSITION: "This order has already moved on. Pull down to refresh.",
    ORDER_CHANGED: "The order was just updated. Try again.",
    ORDER_CANCELLED: "This order was cancelled.",
    NOT_YOUR_ORDER: "This order is not assigned to you.",
    NOT_FOUND: "This order is not assigned to you any more.",
    APPROVAL_PENDING: "The customer has to approve a price change first. Call the shop.",
    RATE_LIMITED: "Too many tries. Wait a minute and try again.",
    SERVER: "Something went wrong at the shop's server. Try again in a minute.",
    generic: "Something went wrong. Try again.",
  },
};

type Widen<T> = T extends string
  ? string
  : T extends (...args: infer A) => string
    ? (...args: A) => string
    : { [K in keyof T]: Widen<T[K]> };

export type Dictionary = Widen<typeof en>;
