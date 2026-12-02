import { screen, waitFor, within } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { apiError, held, onApi, sent } from "@/test/api";
import { makeDriver, makeOrder } from "@/test/fixtures";
import { renderWithApi } from "@/test/render";
import { PartnersCard } from "./partners-card";

const ASSIGN = "/v1/admin/orders/ord_1/assign";
const UNASSIGN = "/v1/admin/orders/ord_1/unassign";

const drivers = [
  makeDriver({ id: "drv_busy", name: "Busy Online", isOnline: true, activeLegs: 3 }),
  makeDriver({ id: "drv_off", name: "Offline Omar", isOnline: false, activeLegs: 0 }),
  makeDriver({ id: "drv_free", name: "Free Online", isOnline: true, activeLegs: 0 }),
  makeDriver({ id: "drv_inactive", name: "Turned Off", isActive: false }),
  makeDriver({ id: "drv_current", name: "Current Ravi" }),
];

async function openAssign(order = makeOrder({ status: "PENDING" })) {
  onApi("GET /v1/admin/drivers", { body: drivers });
  const view = renderWithApi(<PartnersCard order={order} />);
  await view.user.click(screen.getByRole("button", { name: "Assign" }));
  const dialog = await screen.findByRole("dialog", { name: "Assign pickup partner" });
  await within(dialog).findByRole("radio", { name: /Free Online/ });
  return { ...view, dialog };
}

describe("partners card", () => {
  it("lists active partners other than the current one, online and least busy first", async () => {
    onApi("GET /v1/admin/drivers", { body: drivers });
    const { user } = renderWithApi(
      <PartnersCard order={makeOrder({ status: "PICKUP_ASSIGNED", pickupDriver: { id: "drv_current", name: "Current Ravi", phone: "+919000000005" } })} />,
    );
    await user.click(screen.getByRole("button", { name: "Reassign" }));
    const dialog = await screen.findByRole("dialog", { name: "Assign pickup partner" });
    await within(dialog).findByRole("radio", { name: /Free Online/ });
    const names = within(dialog)
      .getAllByRole("radio")
      .map((r) => r.closest("label")?.textContent ?? "");
    expect(names).toHaveLength(3);
    expect(names[0]).toMatch(/^Free Online/);
    expect(names[1]).toMatch(/^Busy Online.*3 active$/);
    expect(names[2]).toMatch(/^Offline Omar/);
  });

  it("assigns the chosen partner to the pickup", async () => {
    onApi("POST /v1/admin/orders/:id/assign", {
      body: makeOrder({ status: "PICKUP_ASSIGNED", pickupDriver: { id: "drv_free", name: "Free Online", phone: null } }),
    });
    const { user, dialog } = await openAssign();
    const assign = within(dialog).getByRole("button", { name: "Assign partner" });
    expect(assign).toBeDisabled();

    await user.click(within(dialog).getByRole("radio", { name: /Free Online/ }));
    await user.click(assign);

    await waitFor(() => expect(sent("POST", ASSIGN)).toHaveLength(1));
    expect(sent("POST", ASSIGN)[0].body).toEqual({ leg: "PICKUP", driverId: "drv_free" });
    expect(await screen.findByText("Assigned to Free Online")).toBeInTheDocument();
    await waitFor(() => expect(screen.queryByRole("dialog")).not.toBeInTheDocument());
  });

  it("shows a refusal from the API and stays open", async () => {
    onApi("POST /v1/admin/orders/:id/assign", apiError(409, "DRIVER_AT_CAPACITY", "Free Online already has the most tasks allowed."));
    const { user, dialog } = await openAssign();
    await user.click(within(dialog).getByRole("radio", { name: /Free Online/ }));
    await user.click(within(dialog).getByRole("button", { name: "Assign partner" }));

    expect(await screen.findByText("Free Online already has the most tasks allowed.")).toBeInTheDocument();
    expect(screen.getByRole("dialog", { name: "Assign pickup partner" })).toBeInTheDocument();
  });

  it("assigns once however often Assign partner is pressed", async () => {
    const reply = held({ body: makeOrder({ status: "PICKUP_ASSIGNED" }) });
    onApi("POST /v1/admin/orders/:id/assign", reply.handler);
    const { user, dialog } = await openAssign();
    await user.click(within(dialog).getByRole("radio", { name: /Free Online/ }));
    const assign = within(dialog).getByRole("button", { name: "Assign partner" });
    await user.click(assign);
    await user.click(assign);
    expect(assign).toBeDisabled();
    reply.release();
    await waitFor(() => expect(screen.queryByRole("dialog")).not.toBeInTheDocument());
    expect(sent("POST", ASSIGN)).toHaveLength(1);
  });

  it("unassigns the delivery partner after confirming", async () => {
    onApi("POST /v1/admin/orders/:id/unassign", { body: makeOrder({ status: "READY_FOR_DELIVERY" }) });
    const order = makeOrder({
      status: "DELIVERY_ASSIGNED",
      pickupDriver: { id: "drv_a", name: "Asha", phone: "+919000000001" },
      deliveryDriver: { id: "drv_b", name: "Bala", phone: "+919000000002" },
    });
    const { user } = renderWithApi(<PartnersCard order={order} />);
    await user.click(screen.getByRole("button", { name: "Unassign" }));
    const dialog = await screen.findByRole("alertdialog", { name: "Remove Bala from the delivery?" });
    await user.click(within(dialog).getByRole("button", { name: "Remove partner" }));

    await waitFor(() => expect(sent("POST", UNASSIGN)).toHaveLength(1));
    expect(sent("POST", UNASSIGN)[0].body).toEqual({ leg: "DELIVERY" });
  });
});
