import { screen, waitFor } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { apiError, held, onApi, sent, type SentRequest } from "@/test/api";
import { makeSettings } from "@/test/fixtures";
import { renderWithApi } from "@/test/render";
import { OrderEmailsCard, parseRecipients } from "./order-emails-card";

const SETTINGS = "/v1/admin/settings";
const settings = makeSettings({ orderEmailEnabled: false, orderEmailRecipients: [], orderEmailConfigured: true });

function renderCard(s = settings, canEdit = true) {
  return renderWithApi(<OrderEmailsCard settings={s} canEdit={canEdit} />);
}

describe("parseRecipients", () => {
  it("reads one address per line, trimmed, lower-cased and once each", () => {
    expect(parseRecipients(" Ops@Example.com \n\nowner@example.com, ops@example.com\n")).toEqual(["ops@example.com", "owner@example.com"]);
  });
});

describe("order emails card", () => {
  it("shows the saved values, the placeholders and nothing to save yet", () => {
    renderCard(makeSettings({ orderEmailEnabled: true, orderEmailRecipients: ["ops@example.com"], orderEmailSubject: "New {orderNumber}" }));
    expect(screen.getByRole("switch", { name: "Send order emails" })).toBeChecked();
    expect(screen.getByRole("textbox", { name: "Recipients" })).toHaveValue("ops@example.com");
    expect(screen.getByRole("textbox", { name: "Subject" })).toHaveValue("New {orderNumber}");
    for (const p of ["{orderNumber}", "{total}", "{customerName}", "{area}", "{pickupSlot}"]) expect(screen.getByText(p)).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Save order emails" })).toBeDisabled();
    expect(screen.queryByText(/Emails won't send/)).not.toBeInTheDocument();
  });

  it("turns emails on for the recipients typed", async () => {
    onApi("PATCH /v1/admin/settings", (req: SentRequest) => ({ body: { ...settings, ...(req.body as object) } }));
    const { user } = renderCard();
    await user.click(screen.getByRole("switch", { name: "Send order emails" }));
    expect(screen.getByRole("button", { name: "Save order emails" })).toBeDisabled();
    expect(screen.getByText(/Add at least one address/)).toBeInTheDocument();

    await user.type(screen.getByRole("textbox", { name: "Recipients" }), "Ops@Example.com{enter}owner@example.com");
    await user.click(screen.getByRole("button", { name: "Save order emails" }));

    await waitFor(() => expect(sent("PATCH", SETTINGS)).toHaveLength(1));
    expect(sent("PATCH", SETTINGS)[0].body).toEqual({
      orderEmailEnabled: true,
      orderEmailRecipients: ["ops@example.com", "owner@example.com"],
      orderEmailSubject: "New order {orderNumber} · {total}",
    });
    expect(await screen.findByText("Order emails saved")).toBeInTheDocument();
  });

  it("refuses more than 10 recipients before sending", async () => {
    const { user } = renderCard();
    const many = Array.from({ length: 11 }, (_, i) => `team${i}@example.com`).join(",");
    await user.click(screen.getByRole("textbox", { name: "Recipients" }));
    await user.paste(many);
    expect(screen.getByText(/Up to 10 addresses \(11 now\)/)).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Save order emails" })).toBeDisabled();
  });

  it("shows the API's validation message", async () => {
    onApi("PATCH /v1/admin/settings", apiError(400, "HTTP_400", "Each order email recipient must be a valid email address"));
    const { user } = renderCard();
    await user.type(screen.getByRole("textbox", { name: "Recipients" }), "not-an-email");
    await user.click(screen.getByRole("button", { name: "Save order emails" }));
    expect(await screen.findByRole("alert")).toHaveTextContent("Each order email recipient must be a valid email address");
  });

  it("warns when the server has no Resend key or sender", () => {
    renderCard(makeSettings({ orderEmailConfigured: false }));
    expect(screen.getByText("Emails won't send until the Resend key and sender are set on the server.")).toBeInTheDocument();
  });

  it("is read-only for admins who are not super admins", () => {
    renderCard(settings, false);
    expect(screen.getByRole("switch", { name: "Send order emails" })).toBeDisabled();
    expect(screen.queryByRole("button", { name: "Save order emails" })).not.toBeInTheDocument();
  });

  it("saves once when Save is pressed twice", async () => {
    const reply = held({ body: { ...settings, orderEmailSubject: "Order {orderNumber}" } });
    onApi("PATCH /v1/admin/settings", reply.handler);
    const { user } = renderCard();
    const subject = screen.getByRole("textbox", { name: "Subject" });
    await user.clear(subject);
    await user.type(subject, "Order {{orderNumber}");
    const save = screen.getByRole("button", { name: "Save order emails" });
    await user.click(save);
    await user.click(save);
    expect(screen.getByRole("button", { name: "Saving…" })).toBeDisabled();
    reply.release();
    await screen.findByText("Order emails saved");
    expect(sent("PATCH", SETTINGS)).toHaveLength(1);
    expect(sent("PATCH", SETTINGS)[0].body).toMatchObject({ orderEmailSubject: "Order {orderNumber}" });
  });
});
