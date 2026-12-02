import { render, screen, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it, vi } from "vitest";
import { makeDriver } from "@/test/fixtures";
import { PartnerCards } from "./partner-cards";

describe("partner cards", () => {
  const drivers = [
    makeDriver({ id: "drv_1", name: "Ravi", isOnline: true, activeLegs: 2, vehicleNumber: "TS09AB1234" }),
    makeDriver({ id: "drv_2", name: "Omar", isOnline: false }),
    makeDriver({ id: "drv_3", name: "Turned Off", isActive: false }),
  ];

  it("shows each partner's name, phone, status pill and load", () => {
    render(<PartnerCards drivers={drivers} problemOf={() => null} maxLegs={2} onOpen={() => {}} />);
    const cards = within(screen.getByRole("list", { name: "Delivery partners" })).getAllByRole("listitem");
    expect(cards).toHaveLength(3);
    expect(cards[0]).toHaveTextContent("Ravi");
    expect(cards[0]).toHaveTextContent("Online");
    expect(cards[0]).toHaveTextContent("2 active tasks · at limit");
    expect(cards[0]).toHaveTextContent("TS09AB1234");
    expect(cards[1]).toHaveTextContent("Offline");
    expect(cards[2]).toHaveTextContent("Inactive");
    expect(within(cards[0]).getByRole("link", { name: "Orders" })).toHaveAttribute("href", "/orders?tab=all&driver=drv_1");
  });

  it("flags a partner dispatch is skipping", () => {
    render(<PartnerCards drivers={[drivers[0]]} problemOf={() => "Stale location"} maxLegs={null} onOpen={() => {}} />);
    expect(screen.getByText(/Stale location, not offered orders/)).toBeInTheDocument();
  });

  it("opens the partner on tap", async () => {
    const onOpen = vi.fn();
    render(<PartnerCards drivers={drivers} problemOf={() => null} maxLegs={null} onOpen={onOpen} />);
    await userEvent.click(screen.getByRole("button", { name: "Open Omar" }));
    expect(onOpen).toHaveBeenCalledWith(drivers[1]);
  });
});
