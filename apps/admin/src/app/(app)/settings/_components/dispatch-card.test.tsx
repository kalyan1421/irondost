import { screen, waitFor } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { apiError, held, onApi, sent, type SentRequest } from "@/test/api";
import { makeDriver, makeSettings } from "@/test/fixtures";
import { renderWithApi } from "@/test/render";
import { DispatchCard } from "./dispatch-card";

const SETTINGS = "/v1/admin/settings";
const settings = makeSettings({ dispatchMode: "OFFERS" });

function renderCard(s = settings) {
  onApi("GET /v1/admin/drivers", {
    body: [makeDriver({ id: "drv_ravi", name: "Ravi" }), makeDriver({ id: "drv_off", name: "Old Partner", isActive: false })],
  });
  return renderWithApi(<DispatchCard settings={s} canEdit />);
}

describe("dispatch card", () => {
  it("shows the saved mode and nothing to save yet", () => {
    renderCard();
    expect(screen.getByRole("radio", { name: "Offers" })).toBeChecked();
    expect(screen.getByRole("button", { name: "Save dispatch" })).toBeDisabled();
  });

  it("switches to staff assign", async () => {
    onApi("PATCH /v1/admin/settings", (req: SentRequest) => ({ body: { ...settings, ...(req.body as object) } }));
    const { user } = renderCard();
    await user.click(screen.getByRole("radio", { name: "Staff assign" }));
    await user.click(screen.getByRole("button", { name: "Save dispatch" }));

    await waitFor(() => expect(sent("PATCH", SETTINGS)).toHaveLength(1));
    expect(sent("PATCH", SETTINGS)[0].body).toEqual({ dispatchMode: "MANUAL" });
    expect(await screen.findByText("Dispatch saved")).toBeInTheDocument();
  });

  it("needs an active partner for One partner, then sends it", async () => {
    onApi("PATCH /v1/admin/settings", (req: SentRequest) => ({ body: { ...settings, ...(req.body as object) } }));
    const { user } = renderCard();
    await user.click(screen.getByRole("radio", { name: "One partner" }));
    expect(screen.getByRole("button", { name: "Save dispatch" })).toBeDisabled();

    await user.click(screen.getByRole("combobox", { name: "Partner" }));
    expect(screen.queryByRole("option", { name: /Old Partner/ })).not.toBeInTheDocument();
    await user.click(await screen.findByRole("option", { name: /Ravi/ }));
    await user.click(screen.getByRole("button", { name: "Save dispatch" }));

    await waitFor(() => expect(sent("PATCH", SETTINGS)).toHaveLength(1));
    expect(sent("PATCH", SETTINGS)[0].body).toEqual({ dispatchMode: "SINGLE_PARTNER", singlePartnerId: "drv_ravi" });
  });

  it("warns when the saved single partner has been turned off", async () => {
    renderCard(makeSettings({ dispatchMode: "SINGLE_PARTNER", singlePartnerId: "drv_off" }));
    expect(await screen.findByText(/This partner is turned off/)).toBeInTheDocument();
  });

  it("shows the API's refusal", async () => {
    onApi("PATCH /v1/admin/settings", apiError(400, "PARTNER_INACTIVE", "Choose an active partner."));
    const { user } = renderCard();
    await user.click(screen.getByRole("radio", { name: "Staff assign" }));
    await user.click(screen.getByRole("button", { name: "Save dispatch" }));
    expect(await screen.findByText("Choose an active partner.")).toBeInTheDocument();
    expect(screen.getByRole("radio", { name: "Staff assign" })).toBeChecked();
  });

  it("saves once when Save is pressed twice", async () => {
    const reply = held({ body: { ...settings, dispatchMode: "MANUAL" } });
    onApi("PATCH /v1/admin/settings", reply.handler);
    const { user } = renderCard();
    await user.click(screen.getByRole("radio", { name: "Staff assign" }));
    const save = screen.getByRole("button", { name: "Save dispatch" });
    await user.click(save);
    await user.click(save);
    expect(screen.getByRole("button", { name: "Saving…" })).toBeDisabled();
    reply.release();
    await screen.findByText("Dispatch saved");
    expect(sent("PATCH", SETTINGS)).toHaveLength(1);
  });
});
