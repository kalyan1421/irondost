import { screen, waitFor, within } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { apiError, onApi, requests, sent } from "@/test/api";
import { makeDue } from "@/test/fixtures";
import { renderWithApi } from "@/test/render";
import DuesPage from "./page";

let search = "";
const replace = vi.fn();
vi.mock("next/navigation", () => ({
  useRouter: () => ({ replace }),
  usePathname: () => "/dues",
  useSearchParams: () => new URLSearchParams(search),
}));

vi.mock("@/components/ui/sidebar", () => ({ SidebarTrigger: () => null }));

const WAIVE = "/v1/admin/orders/ord_1/dues/waive";

function stubDues(items = [makeDue(), makeDue({ orderId: "ord_2", orderNumber: "ID001043", customer: { id: "c2", name: "Bala", phone: "+919000000002" }, duePaise: 10_000, daysOverdue: 1, pendingUpi: true, pendingUpiPaymentId: "pay_upi" })]) {
  onApi("GET /v1/admin/dues/summary", { body: { totalDuePaise: 34_800, count: 2, oldestDays: 3 } });
  onApi("GET /v1/admin/dues", { body: { items, page: 1, pageSize: 20, total: items.length, totalDuePaise: 34_800 } });
}

beforeEach(() => {
  search = "";
  replace.mockReset();
});

describe("dues page", () => {
  it("shows the summary cards and one row per order", async () => {
    stubDues();
    renderWithApi(<DuesPage />);
    expect(await screen.findByText("ID001042")).toBeInTheDocument();
    expect(await screen.findByText("₹348")).toBeInTheDocument();
    expect(screen.getByText("Orders in dues").nextSibling).toHaveTextContent("2");
    expect(screen.getByText("3 days")).toBeInTheDocument();
    const row = screen.getByText("ID001042").closest("tr")!;
    expect(within(row).getByText("Asha")).toBeInTheDocument();
    expect(within(row).getByText("+91 90000 00001")).toBeInTheDocument();
    expect(within(row).getByText("₹248")).toBeInTheDocument();
    expect(within(row).getByText("24 h: sent")).toBeInTheDocument();
    expect(within(row).getByText("72 h: not yet")).toBeInTheDocument();
    expect(within(row).getByRole("link", { name: "Open order ID001042" })).toHaveAttribute("href", "/orders/ord_1");
    expect(within(row).queryByText("Confirm UPI")).not.toBeInTheDocument();
  });

  it("sends the filters from the address to the API", async () => {
    search = "q=Asha&min=2&waived=1&page=2";
    stubDues();
    renderWithApi(<DuesPage />);
    await screen.findByText("ID001042");
    const call = requests.find((r) => r.method === "GET" && r.path === "/v1/admin/dues");
    const query = new URLSearchParams(call?.query);
    expect(Object.fromEntries(query)).toEqual({ page: "2", pageSize: "20", customer: "Asha", minDaysOverdue: "2", includeWaived: "true" });
  });

  it("flags a pending UPI payment and lets staff confirm it", async () => {
    stubDues();
    onApi("POST /v1/admin/payments/:id/confirm-upi", { body: { id: "pay_upi", provider: "UPI_SHOP", status: "CAPTURED", amountPaise: 10_000, createdAt: "2026-12-05T10:00:00.000Z" } });
    const { user } = renderWithApi(<DuesPage />);
    const row = (await screen.findByText("ID001043")).closest("tr")!;
    expect(within(row).getByText("UPI waiting for you")).toBeInTheDocument();
    await user.click(within(row).getByRole("button", { name: "Confirm UPI" }));
    await waitFor(() => expect(sent("POST", "/v1/admin/payments/pay_upi/confirm-upi")).toHaveLength(1));
    expect(await screen.findByText("Confirmed ₹100 UPI on ID001043")).toBeInTheDocument();
  });

  it("rejects a UPI payment only with a reason", async () => {
    stubDues();
    onApi("POST /v1/admin/payments/:id/reject-upi", { body: { id: "pay_upi", provider: "UPI_SHOP", status: "FAILED", amountPaise: 10_000, createdAt: "2026-12-05T10:00:00.000Z" } });
    const { user } = renderWithApi(<DuesPage />);
    const row = (await screen.findByText("ID001043")).closest("tr")!;
    await user.click(within(row).getByRole("button", { name: "Reject UPI" }));
    const dialog = await screen.findByRole("dialog", { name: "Reject the UPI payment on ID001043?" });
    const submit = within(dialog).getByRole("button", { name: "Reject payment" });
    expect(submit).toBeDisabled();
    await user.type(within(dialog).getByLabelText("Reason for rejecting"), "No")
    expect(submit).toBeDisabled();
    await user.type(within(dialog).getByLabelText("Reason for rejecting"), "thing arrived");
    await user.click(submit);
    await waitFor(() => expect(sent("POST", "/v1/admin/payments/pay_upi/reject-upi")).toHaveLength(1));
    expect(sent("POST", "/v1/admin/payments/pay_upi/reject-upi")[0].body).toEqual({ reason: "Nothing arrived" });
  });

  it("waives with a reason and refreshes the list", async () => {
    stubDues();
    onApi("POST /v1/admin/orders/:id/dues/waive", { body: {} });
    const { user, queryClient } = renderWithApi(<DuesPage />);
    const invalidate = vi.spyOn(queryClient, "invalidateQueries");
    const row = (await screen.findByText("ID001042")).closest("tr")!;
    await user.click(within(row).getByRole("button", { name: "Waive" }));
    const dialog = await screen.findByRole("dialog", { name: "Waive ₹248 on ID001042?" });
    await user.type(within(dialog).getByLabelText("Reason for waiving"), "Paid by phone transfer");
    await user.click(within(dialog).getByRole("button", { name: "Waive dues" }));
    await waitFor(() => expect(sent("POST", WAIVE)).toHaveLength(1));
    expect(sent("POST", WAIVE)[0].body).toEqual({ reason: "Paid by phone transfer" });
    expect(await screen.findByText("Waived ₹248 on ID001042")).toBeInTheDocument();
    expect(invalidate).toHaveBeenCalledWith({ queryKey: ["dues"] });
  });

  it("shows the API's refusal when waiving", async () => {
    stubDues();
    onApi("POST /v1/admin/orders/:id/dues/waive", apiError(409, "NOT_IN_DUES", "This order has nothing due."));
    const { user } = renderWithApi(<DuesPage />);
    const row = (await screen.findByText("ID001042")).closest("tr")!;
    await user.click(within(row).getByRole("button", { name: "Waive" }));
    const dialog = await screen.findByRole("dialog");
    await user.type(within(dialog).getByLabelText("Reason for waiving"), "Settled");
    await user.click(within(dialog).getByRole("button", { name: "Waive dues" }));
    expect(await screen.findByText("This order has nothing due.")).toBeInTheDocument();
  });

  it("records cash against the order", async () => {
    stubDues();
    onApi("POST /v1/admin/orders/:id/payments/cash", { body: {} });
    const { user } = renderWithApi(<DuesPage />);
    const row = (await screen.findByText("ID001042")).closest("tr")!;
    await user.click(within(row).getByRole("button", { name: "Record cash" }));
    const dialog = await screen.findByRole("dialog", { name: "Record cash payment" });
    await user.click(within(dialog).getByRole("button", { name: "Record ₹248" }));
    await waitFor(() => expect(sent("POST", "/v1/admin/orders/ord_1/payments/cash")).toHaveLength(1));
    expect(sent("POST", "/v1/admin/orders/ord_1/payments/cash")[0].body).toEqual({ amountPaise: 24_800 });
  });

  it("shows waived rows without actions, and an empty state", async () => {
    search = "waived=1";
    stubDues([makeDue({ waived: true })]);
    renderWithApi(<DuesPage />);
    const row = (await screen.findByText("ID001042")).closest("tr")!;
    expect(within(row).getAllByText("Waived").length).toBeGreaterThan(0);
    expect(within(row).queryByRole("button", { name: "Waive" })).not.toBeInTheDocument();
  });

  it("says nothing is due when the list is empty", async () => {
    stubDues([]);
    renderWithApi(<DuesPage />);
    expect(await screen.findByText("Nothing is due")).toBeInTheDocument();
  });
});
