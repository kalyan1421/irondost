import { render, screen, within } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { makeOrder } from "@/test/fixtures";
import { OrderCards } from "./order-cards";

describe("order cards", () => {
  it("shows each order's number, customer, amount and status, and opens the order on tap", () => {
    render(
      <OrderCards
        orders={[
          makeOrder({ id: "ord_1", orderNumber: "ID-1001", status: "PENDING", totalPaise: 6000 }),
          makeOrder({
            id: "ord_2",
            orderNumber: "ID-1002",
            status: "PICKUP_ASSIGNED",
            isExpress: true,
            customer: { id: "cus_2", name: "Kiran", phone: "+919811111111" },
            pickupDriver: { id: "drv_1", name: "Ravi", phone: "+919000000001" },
            dispatchFailedAt: "2026-11-30T11:00:00.000Z",
          }),
        ]}
      />,
    );
    const cards = within(screen.getByRole("list", { name: "Orders" })).getAllByRole("link");
    expect(cards).toHaveLength(2);
    expect(cards[0]).toHaveAttribute("href", "/orders/ord_1");
    expect(cards[0]).toHaveTextContent("ID-1001");
    expect(cards[0]).toHaveTextContent("Asha");
    expect(cards[0]).toHaveTextContent("₹60");
    expect(cards[1]).toHaveAttribute("href", "/orders/ord_2");
    expect(cards[1]).toHaveTextContent("Kiran");
    expect(cards[1]).toHaveTextContent("Express");
    // Partners are retired (G40): an old assignment or dispatch failure is not shown on the card.
    expect(cards[1]).not.toHaveTextContent("Ravi");
    expect(cards[1]).not.toHaveTextContent("No partner found");
  });

  it("hides itself from md up via the class it is given", () => {
    render(<OrderCards orders={[makeOrder()]} className="md:hidden" />);
    expect(screen.getByRole("list", { name: "Orders" })).toHaveClass("md:hidden");
  });
});
