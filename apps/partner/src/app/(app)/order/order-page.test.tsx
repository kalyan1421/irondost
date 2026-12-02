import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it, vi } from "vitest";
import { en } from "@/i18n/en";
import type { DriverOrder } from "@/lib/api/types";
import { ME, order } from "@/lib/test-fixtures";
import { apiError, mockApi, renderWithProviders, spyInvalidations } from "@/test/harness";
import OrderPage from "./page";

vi.mock("next/navigation", () => ({
  useSearchParams: () => new URLSearchParams("id=o1"),
  useRouter: () => ({ push: vi.fn(), replace: vi.fn() }),
}));
vi.mock("@/lib/auth/auth-provider", () => ({ useAuth: () => ({ user: { id: ME } }) }));

const outForDelivery = (over: Partial<DriverOrder> = {}) =>
  order({ status: "OUT_FOR_DELIVERY", deliveryDriver: { id: ME, name: "Ravi", phone: null }, ...over });

/** After a step the order, the active and history lists and the day's totals must all refresh. */
const STEP_REFRESHES = [["tasks", "active"], ["tasks", "history"], ["summary"]].map((k) => JSON.stringify(k));

describe("Order page steps", () => {
  it("Picked up: confirms, sends the call, refreshes the lists and says it is done", async () => {
    const api = mockApi({
      "GET /driver/orders/o1": () => order(),
      "GET /config": () => ({ supportPhone: "" }),
      "POST /driver/orders/o1/picked-up": () => order({ status: "PICKED_UP" }),
    });
    const { queryClient } = renderWithProviders(<OrderPage />);
    const invalidated = spyInvalidations(queryClient);
    const user = userEvent.setup();

    await user.click(await screen.findByRole("button", { name: en.steps["picked-up"] }));
    expect(screen.getByRole("dialog", { name: en.steps["picked-up"] })).toHaveTextContent("Picked up order ID001042 from the customer?");
    await user.click(screen.getByRole("button", { name: en.steps.confirmYes }));

    expect(await screen.findByText(en.steps.done["picked-up"])).toBeInTheDocument();
    expect(api.sent("POST", "/driver/orders/o1/picked-up")).toHaveLength(1);
    expect(invalidated).toEqual(expect.arrayContaining(STEP_REFRESHES));
    // The page now offers the next step from the order the API returned.
    expect(screen.getByRole("button", { name: en.steps["at-workshop"] })).toBeInTheDocument();
  });

  it("a refused step shows why and re-reads the order", async () => {
    const api = mockApi({
      "GET /driver/orders/o1": () => order(),
      "POST /driver/orders/o1/picked-up": () => apiError(409, "INVALID_TRANSITION", "Cannot move"),
    });
    renderWithProviders(<OrderPage />);
    const user = userEvent.setup();

    await user.click(await screen.findByRole("button", { name: en.steps["picked-up"] }));
    await user.click(screen.getByRole("button", { name: en.steps.confirmYes }));

    expect(await screen.findByRole("alert")).toHaveTextContent(en.errors.INVALID_TRANSITION);
    await waitFor(() => expect(api.sent("GET", "/driver/orders/o1").length).toBeGreaterThanOrEqual(2));
  });

  it("Delivered: the right code goes to the API and the delivery completes", async () => {
    const api = mockApi({
      "GET /driver/orders/o1": () => outForDelivery(),
      "POST /driver/orders/o1/delivered": () => outForDelivery({ status: "DELIVERED" }),
    });
    const { queryClient } = renderWithProviders(<OrderPage />);
    const invalidated = spyInvalidations(queryClient);
    const user = userEvent.setup();

    await user.click(await screen.findByRole("button", { name: en.steps.delivered }));
    await user.type(screen.getByLabelText(en.deliver.codeLabel), "4821{Enter}");

    expect(await screen.findByText(en.steps.done.delivered)).toBeInTheDocument();
    expect(api.sent("POST", "/driver/orders/o1/delivered").map((r) => r.body)).toEqual([{ code: "4821" }]);
    expect(invalidated).toEqual(expect.arrayContaining(STEP_REFRESHES));
    expect(screen.queryByRole("dialog")).not.toBeInTheDocument();
  });

  it("Delivered with a wrong code: the error shows, nothing completes, and the order is re-read", async () => {
    const api = mockApi({
      "GET /driver/orders/o1": () => outForDelivery(),
      "POST /driver/orders/o1/delivered": () =>
        apiError(422, "DELIVERY_CODE_WRONG", "That code is not right.", { attemptsLeft: 4 }),
    });
    renderWithProviders(<OrderPage />);
    const user = userEvent.setup();

    await user.click(await screen.findByRole("button", { name: en.steps.delivered }));
    await user.type(screen.getByLabelText(en.deliver.codeLabel), "1111{Enter}");

    expect(await screen.findByRole("alert")).toHaveTextContent("Wrong code. 4 tries left.");
    expect(screen.queryByText(en.steps.done.delivered)).not.toBeInTheDocument();
    expect(screen.getByRole("dialog", { name: en.deliver.codeTitle })).toBeInTheDocument();
    await waitFor(() => expect(api.sent("GET", "/driver/orders/o1").length).toBeGreaterThanOrEqual(2));
  });

  it("a locked code hides the Delivered button and shows the shop's number from settings", async () => {
    mockApi({
      "GET /driver/orders/o1": () => outForDelivery({ deliveryCodeLocked: true }),
      "GET /config": () => ({ supportPhone: "90000 11111" }),
    });
    renderWithProviders(<OrderPage />);

    expect(await screen.findByRole("alert")).toHaveTextContent(en.deliver.locked);
    expect(screen.queryByRole("button", { name: en.steps.delivered })).not.toBeInTheDocument();
    expect(await screen.findByRole("link", { name: /Call the shop · 90000 11111/ })).toBeInTheDocument();
  });

  it("falls back to the shop's own number when settings have none", async () => {
    mockApi({
      "GET /driver/orders/o1": () => outForDelivery({ deliveryCodeLocked: true }),
      "GET /config": () => ({ supportPhone: "" }),
    });
    renderWithProviders(<OrderPage />);
    expect(await screen.findByRole("link", { name: /Call the shop · 79934 34932/ })).toBeInTheDocument();
  });
});
