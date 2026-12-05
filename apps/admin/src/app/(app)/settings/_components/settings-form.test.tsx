import { screen, waitFor } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { apiError, held, onApi, sent, type SentRequest } from "@/test/api";
import { makeSettings } from "@/test/fixtures";
import { renderWithApi } from "@/test/render";
import { SettingsForm } from "./settings-form";

// The form only reads the signed-in admin's id (for its draft key); Firebase stays out of the tests.
vi.mock("@/lib/auth/auth-provider", () => ({ useAuth: () => ({ user: { id: "admin_1" } }) }));

const SETTINGS = "/v1/admin/settings";
const settings = makeSettings();

/** The API echoes the saved settings back. */
function stubSave() {
  onApi("PATCH /v1/admin/settings", (req: SentRequest) => ({ body: { ...settings, ...(req.body as object) } }));
}

function renderForm(canEdit = true) {
  return renderWithApi(<SettingsForm settings={settings} canEdit={canEdit} />);
}

async function replace(user: ReturnType<typeof renderForm>["user"], label: string, value: string) {
  const input = screen.getByLabelText(label);
  await user.clear(input);
  if (value) await user.type(input, value);
}

afterEach(() => sessionStorage.clear());

describe("settings form", () => {
  it("shows the saved values in rupees and leaves Express off", () => {
    renderForm();
    expect(screen.getByLabelText("Minimum order")).toHaveValue("200");
    expect(screen.getByLabelText("Travel charge")).toHaveValue("40");
    expect(screen.getByLabelText("Smallest Express charge")).toHaveValue("30");
    expect(screen.getByRole("switch", { name: "Offer Express" })).not.toBeChecked();
    expect(screen.getByRole("button", { name: "Save changes" })).toBeDisabled();
  });

  it("turns Express on by sending only that change", async () => {
    stubSave();
    const { user } = renderForm();
    await user.click(screen.getByRole("switch", { name: "Offer Express" }));
    await user.click(screen.getByRole("button", { name: "Save changes" }));

    await waitFor(() => expect(sent("PATCH", SETTINGS)).toHaveLength(1));
    expect(sent("PATCH", SETTINGS)[0].body).toEqual({ expressEnabled: true });
    expect(await screen.findByText("Saved")).toBeInTheDocument();
    expect(screen.getByText("No unsaved changes.")).toBeInTheDocument();
  });

  it("sends Express and travel-charge prices in paise, and an empty free-travel amount as null", async () => {
    stubSave();
    const { user } = renderForm();
    await replace(user, "Express charge", "40");
    await replace(user, "Smallest Express charge", "35.50");
    await replace(user, "Travel charge", "45");
    await replace(user, "Free travel from (items total before coupons)", "");
    await user.click(screen.getByRole("button", { name: "Save changes" }));

    await waitFor(() => expect(sent("PATCH", SETTINGS)).toHaveLength(1));
    expect(sent("PATCH", SETTINGS)[0].body).toEqual({
      expressSurchargePercent: 40,
      expressMinFeePaise: 3550,
      deliveryFeePaise: 4500,
      freeDeliveryAbovePaise: null,
    });
  });

  it("blocks invalid values without calling the API", async () => {
    const { user } = renderForm();
    await replace(user, "Express charge", "400");
    await replace(user, "Smallest Express charge", "30.555");
    await replace(user, "Hub latitude", "17.41");
    await user.click(screen.getByRole("button", { name: "Save changes" }));

    expect(await screen.findByText("Enter 0 to 300 percent.")).toBeInTheDocument();
    expect(screen.getByText("Enter an amount in rupees, like 40 or 49.50.")).toBeInTheDocument();
    expect(screen.getAllByText("Fill in the hub location and radius together, or leave all three empty.")).toHaveLength(2);
    expect(sent("PATCH", SETTINGS)).toHaveLength(0);
  });

  it("shows the API's refusal and keeps the edits", async () => {
    onApi("PATCH /v1/admin/settings", apiError(400, "EXPRESS_NOT_READY", "Express needs app version 2.3 in the stores first."));
    const { user } = renderForm();
    await user.click(screen.getByRole("switch", { name: "Offer Express" }));
    await user.click(screen.getByRole("button", { name: "Save changes" }));

    expect(await screen.findByText("Express needs app version 2.3 in the stores first.")).toBeInTheDocument();
    expect(screen.getByRole("switch", { name: "Offer Express" })).toBeChecked();
    expect(screen.getByRole("button", { name: "Save changes" })).toBeEnabled();
  });

  it("saves once when Save is pressed twice", async () => {
    const reply = held({ body: { ...settings, expressEnabled: true } });
    onApi("PATCH /v1/admin/settings", reply.handler);
    const { user } = renderForm();
    await user.click(screen.getByRole("switch", { name: "Offer Express" }));
    const save = screen.getByRole("button", { name: "Save changes" });
    await user.click(save);
    expect(await screen.findByRole("button", { name: "Saving…" })).toBeDisabled();
    await user.click(screen.getByRole("button", { name: "Saving…" }));
    reply.release();
    await screen.findByText("Saved");
    expect(sent("PATCH", SETTINGS)).toHaveLength(1);
  });

  it("is read-only for admins who cannot edit settings", () => {
    renderForm(false);
    expect(screen.getByLabelText("Travel charge")).toBeDisabled();
    expect(screen.queryByRole("button", { name: "Save changes" })).not.toBeInTheDocument();
  });

  it("shows the cash cap in rupees, saves a new one in paise, and 0 turns it off", async () => {
    stubSave();
    const { user } = renderForm();
    expect(screen.getByLabelText("Cash a partner may hold")).toHaveValue("5000");
    await replace(user, "Cash a partner may hold", "3000");
    await user.click(screen.getByRole("button", { name: "Save changes" }));
    await waitFor(() => expect(sent("PATCH", SETTINGS)).toHaveLength(1));
    expect(sent("PATCH", SETTINGS)[0].body).toEqual({ cashSoftCapPaise: 300_000 });
    await screen.findByText("Saved");
    await replace(user, "Cash a partner may hold", "0");
    await user.click(screen.getByRole("button", { name: "Save changes" }));
    await waitFor(() => expect(sent("PATCH", SETTINGS)).toHaveLength(2));
    expect(sent("PATCH", SETTINGS)[1].body).toEqual({ cashSoftCapPaise: 0 });
  });

  it("refuses a cash cap that is not money", async () => {
    const { user } = renderForm();
    await replace(user, "Cash a partner may hold", "lots");
    await user.click(screen.getByRole("button", { name: "Save changes" }));
    expect(await screen.findByText("Enter an amount in rupees, like 40 or 49.50.")).toBeInTheDocument();
    expect(sent("PATCH", SETTINGS)).toHaveLength(0);
  });
});
