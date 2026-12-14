import { render, screen, within } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import type { LedgerEntry } from "@/lib/api/types";
import { LedgerCards } from "./ledger-entries";

function entry(overrides: Partial<LedgerEntry> = {}): LedgerEntry {
  return {
    id: "pay_1",
    kind: "PAYMENT",
    status: "CAPTURED",
    method: "RAZORPAY",
    amountPaise: 6000,
    orderId: "ord_1",
    orderNumber: "ID-1001",
    customerId: "cus_1",
    customerName: "Asha",
    customerPhone: "+919876543210",
    reference: "pay_rzp_1",
    note: null,
    failureReason: null,
    occurredAt: "2026-11-30T10:05:00.000Z",
    ...overrides,
  };
}

describe("ledger cards", () => {
  it("shows the type, order, customer, amount, method and status, and opens the order on tap", () => {
    render(
      <LedgerCards
        items={[
          entry(),
          entry({ id: "ref_1", kind: "REFUND", status: "PENDING", method: "CASH", amountPaise: 2000, orderId: "ord_2", orderNumber: "ID-1002" }),
          entry({ id: "pay_2", status: "FAILED", failureReason: "Card declined", orderId: "ord_3", orderNumber: "ID-1003" }),
        ]}
      />,
    );
    const cards = within(screen.getByRole("list", { name: "Payments and refunds" })).getAllByRole("link");
    expect(cards).toHaveLength(3);
    expect(cards[0]).toHaveAttribute("href", "/orders/ord_1");
    expect(cards[0]).toHaveTextContent(/Payment.*ID-1001.*Paid/);
    expect(cards[0]).toHaveTextContent("Asha");
    expect(cards[0]).toHaveTextContent("Razorpay");
    expect(cards[1]).toHaveTextContent(/Refund.*ID-1002.*Pending/);
    expect(cards[1]).toHaveTextContent("−₹20");
    expect(cards[1]).toHaveTextContent("Cash");
    expect(cards[2]).toHaveTextContent("Failed");
    expect(cards[2]).toHaveTextContent("Card declined");
  });

  it("labels a payment to the shop QR", () => {
    render(<LedgerCards items={[entry({ method: "UPI_SHOP", reference: "UTR12345678" })]} />);
    expect(screen.getByRole("link")).toHaveTextContent("UPI to the shop QR");
  });
});
