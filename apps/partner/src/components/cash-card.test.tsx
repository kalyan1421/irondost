import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it } from "vitest";
import { en } from "@/i18n/en";
import type { CashHandover, DriverCash } from "@/lib/api/types";
import { apiError, mockApi, renderWithProviders } from "@/test/harness";
import { CashCard } from "./cash-card";

const collection = (n: number, amountPaise: number) => ({
  paymentId: `pay${n}`,
  orderId: `o${n}`,
  orderNumber: `ID00010${n}`,
  amountPaise,
  collectedAt: "2026-12-06T10:00:00.000Z",
});
const handover = (over: Partial<CashHandover> = {}): CashHandover => ({
  id: "h1",
  driver: { id: "me", name: "Ravi", phone: null },
  businessDate: "2026-12-06",
  amountPaise: 16_350,
  status: "PENDING",
  method: "CASH",
  receivedAmountPaise: null,
  receivedAt: null,
  note: null,
  createdAt: "2026-12-06T14:00:00.000Z",
  collections: [],
  ...over,
});
const cash = (over: Partial<DriverCash> = {}): DriverCash => ({
  cashWithYouPaise: 16_350,
  softCapPaise: 0,
  overCap: false,
  collections: [collection(1, 10_350), collection(2, 6_000)],
  pending: [],
  lastDecided: null,
  ...over,
});

describe("CashCard", () => {
  it("shows the cash with the partner and hands it over after a confirm", async () => {
    let state = cash();
    const api = mockApi({
      "GET /driver/cash": () => state,
      "POST /driver/cash/handovers": () => {
        state = cash({ cashWithYouPaise: 0, collections: [], pending: [handover()] });
        return handover();
      },
    });
    renderWithProviders(<CashCard />);
    const user = userEvent.setup();

    expect(await screen.findByText("Cash with you: ₹163.50")).toBeInTheDocument();
    expect(screen.getByText("From 2 deliveries")).toBeInTheDocument();
    await user.click(screen.getByRole("button", { name: "Hand over ₹163.50" }));
    expect(screen.getByRole("dialog", { name: "Hand over ₹163.50 to the shop?" })).toHaveTextContent("ID000101 · ₹103.50");
    expect(api.sent("POST", "/driver/cash/handovers")).toHaveLength(0);
    await user.click(screen.getByRole("button", { name: en.cash.confirmYes }));

    expect(await screen.findByText("Waiting for the shop to confirm ₹163.50")).toBeInTheDocument();
    expect(api.sent("POST", "/driver/cash/handovers").map((r) => r.body)).toEqual([{ amountPaise: 16_350, method: "CASH" }]);
    expect(screen.getByText(en.cash.sent)).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: /Hand over/ })).not.toBeInTheDocument();
  });

  it("shows the API's reason when the cash changed, and stays open", async () => {
    mockApi({
      "GET /driver/cash": () => cash(),
      "POST /driver/cash/handovers": () => apiError(409, "CASH_CHANGED", "x", { cashWithYouPaise: 20_000 }),
    });
    renderWithProviders(<CashCard />);
    const user = userEvent.setup();
    await user.click(await screen.findByRole("button", { name: "Hand over ₹163.50" }));
    await user.click(screen.getByRole("button", { name: en.cash.confirmYes }));
    expect(await screen.findAllByRole("alert")).not.toHaveLength(0);
    expect(screen.getAllByText(en.errors.CASH_CHANGED)[0]).toBeInTheDocument();
  });

  it("says what the shop decided: received, or a different count with both figures", async () => {
    mockApi({
      "GET /driver/cash": () =>
        cash({ cashWithYouPaise: 0, collections: [], lastDecided: handover({ status: "DISPUTED", receivedAmountPaise: 16_000 }) }),
    });
    renderWithProviders(<CashCard />);
    expect(await screen.findByRole("alert")).toHaveTextContent("The shop counted ₹160, not ₹163.50. Talk to the shop.");
    expect(screen.getByText(en.cash.nothing)).toBeInTheDocument();
  });

  it("warns when the partner holds more than the cap, and not otherwise", async () => {
    let state = cash({ softCapPaise: 10_000, overCap: true });
    mockApi({ "GET /driver/cash": () => state });
    const { unmount } = renderWithProviders(<CashCard />);
    expect(await screen.findByText("You hold more than ₹100. Hand over cash to the shop.")).toBeInTheDocument();
    unmount();

    state = cash({ softCapPaise: 50_000, overCap: false });
    renderWithProviders(<CashCard />);
    await screen.findByText("Cash with you: ₹163.50");
    expect(screen.queryByText(/You hold more than/)).not.toBeInTheDocument();
  });

  it("shows no warning when the cap is off (0), even if overCap were sent", async () => {
    mockApi({ "GET /driver/cash": () => cash({ softCapPaise: 0, overCap: true }) });
    renderWithProviders(<CashCard />);
    await screen.findByText("Cash with you: ₹163.50");
    expect(screen.queryByText(/You hold more than/)).not.toBeInTheDocument();
  });

  it("lets the partner hand over by UPI to the shop, and sends that method", async () => {
    const api = mockApi({
      "GET /driver/cash": () => cash(),
      "POST /driver/cash/handovers": () => handover({ method: "UPI" }),
    });
    renderWithProviders(<CashCard />);
    const user = userEvent.setup();
    await user.click(await screen.findByRole("button", { name: "Hand over ₹163.50" }));
    expect(screen.getByRole("button", { name: en.cash.methodCash })).toHaveAttribute("aria-pressed", "true");
    await user.click(screen.getByRole("button", { name: en.cash.methodUpi }));
    expect(screen.getByRole("button", { name: en.cash.methodUpi })).toHaveAttribute("aria-pressed", "true");
    expect(screen.getByRole("dialog")).toHaveTextContent(en.cash.confirmBodyUpi);
    await user.click(screen.getByRole("button", { name: en.cash.confirmYes }));
    await waitFor(() => expect(api.sent("POST", "/driver/cash/handovers")).toHaveLength(1));
    expect(api.sent("POST", "/driver/cash/handovers")[0].body).toEqual({ amountPaise: 16_350, method: "UPI" });
  });

  it("is hidden when there is no cash and nothing to report", async () => {
    const api = mockApi({ "GET /driver/cash": () => cash({ cashWithYouPaise: 0, collections: [] }) });
    const { container } = renderWithProviders(<CashCard />);
    await waitFor(() => expect(api.sent("GET", "/driver/cash")).toHaveLength(1));
    expect(container).toBeEmptyDOMElement();
  });
});
