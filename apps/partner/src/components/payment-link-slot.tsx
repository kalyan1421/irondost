/**
 * EXTENSION POINT (G25, not built yet): the per-order Cashfree payment-link QR. When G25 lands, render the QR and its
 * "waiting for payment" status here, between "Cash received" and the shop-QR backup in the collect-payment step.
 * Until then it renders nothing, so the step shows only cash and the backup.
 */
export function PaymentLinkSlot(props: { orderId: string; amountDuePaise: number }) {
  void props;
  return null;
}
