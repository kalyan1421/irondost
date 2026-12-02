import { render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it, vi } from "vitest";
import { en } from "@/i18n/en";
import { I18nProvider } from "@/i18n/i18n-provider";
import { ApiError } from "@/lib/api/client";
import type { DeliverRequest } from "@/lib/api/types";
import { DeliverSheet } from "./deliver-sheet";

const wrong = (attemptsLeft?: number) =>
  ApiError.from(422, {
    statusCode: 422,
    code: "DELIVERY_CODE_WRONG",
    message: "That code is not right.",
    ...(attemptsLeft === undefined ? {} : { details: { attemptsLeft } }),
  });
const lockedError = () =>
  ApiError.from(423, { statusCode: 423, code: "DELIVERY_CODE_LOCKED", message: "Too many wrong codes." });

function setup({ amountDuePaise = 0, submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>().mockResolvedValue({}) } = {}) {
  const onClose = vi.fn();
  render(
    <I18nProvider>
      <DeliverSheet
        open
        orderNumber="ID001042"
        amountDuePaise={amountDuePaise}
        supportPhone="79934 34932"
        submit={submit}
        onClose={onClose}
      />
    </I18nProvider>,
  );
  const input = () => screen.getByLabelText(en.deliver.codeLabel);
  return { submit, onClose, input, user: userEvent.setup() };
}

describe("DeliverSheet: the customer's 4-digit code", () => {
  it("only accepts digits, at most four, and waits for all four", async () => {
    const { input, user } = setup();
    const submitButton = screen.getByRole("button", { name: en.deliver.submit });
    expect(submitButton).toBeDisabled();

    await user.type(input(), "4a8-2");
    expect(input()).toHaveValue("482");
    expect(submitButton).toBeDisabled();

    await user.type(input(), "19");
    expect(input()).toHaveValue("4821");
    expect(submitButton).toBeEnabled();
  });

  it("keeps a leading zero", async () => {
    const { input, user, submit } = setup();
    await user.type(input(), "0071{Enter}");
    await waitFor(() => expect(submit).toHaveBeenCalledWith({ code: "0071" }));
  });

  it("the right code completes the delivery and closes the sheet", async () => {
    const { input, user, submit, onClose } = setup();
    await user.type(input(), "4821");
    await user.click(screen.getByRole("button", { name: en.deliver.submit }));

    await waitFor(() => expect(onClose).toHaveBeenCalledTimes(1));
    expect(submit).toHaveBeenCalledTimes(1);
    expect(submit).toHaveBeenCalledWith({ code: "4821" });
    expect(screen.queryByRole("alert")).not.toBeInTheDocument();
  });

  it("a wrong code shows the tries left, clears the box and does not complete", async () => {
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>().mockRejectedValue(wrong(3));
    const { input, user, onClose } = setup({ submit });
    await user.type(input(), "1111{Enter}");

    expect(await screen.findByRole("alert")).toHaveTextContent("Wrong code. 3 tries left.");
    expect(input()).toHaveValue("");
    expect(input()).toHaveAttribute("aria-invalid", "true");
    expect(input()).toBeEnabled();
    expect(onClose).not.toHaveBeenCalled();
  });

  it("after a wrong code, the right one still goes through", async () => {
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>().mockRejectedValueOnce(wrong(4)).mockResolvedValueOnce({});
    const { input, user, onClose } = setup({ submit });
    await user.type(input(), "1111{Enter}");
    await screen.findByRole("alert");

    await user.type(input(), "4821{Enter}");
    await waitFor(() => expect(onClose).toHaveBeenCalled());
    expect(submit).toHaveBeenLastCalledWith({ code: "4821" });
  });

  it("a double tap on Mark delivered sends the code once", async () => {
    let finish!: () => void;
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>(() => new Promise((r) => (finish = () => r({}))));
    const { input, user, onClose } = setup({ submit });
    await user.type(input(), "4821");
    const button = screen.getByRole("button", { name: en.deliver.submit });

    await user.dblClick(button);
    await user.type(input(), "{Enter}");
    expect(button).toBeDisabled();
    expect(input()).toBeDisabled();
    expect(submit).toHaveBeenCalledTimes(1);

    finish();
    await waitFor(() => expect(onClose).toHaveBeenCalledTimes(1));
  });

  it("cannot be closed while the code is being sent", async () => {
    let finish!: () => void;
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>(() => new Promise((r) => (finish = () => r({}))));
    const { input, user, onClose } = setup({ submit });
    await user.type(input(), "4821{Enter}");

    expect(screen.getByRole("button", { name: en.common.cancel })).toBeDisabled();
    await user.keyboard("{Escape}");
    expect(onClose).not.toHaveBeenCalled();

    finish();
    await waitFor(() => expect(onClose).toHaveBeenCalledTimes(1));
  });

  it("five wrong codes lock it: the shop's number shows and no more codes can be typed", async () => {
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>().mockRejectedValue(lockedError());
    const { input, user } = setup({ submit });
    await user.type(input(), "1111{Enter}");

    const alert = await screen.findByRole("alert");
    expect(alert).toHaveTextContent(en.errors.DELIVERY_CODE_LOCKED);
    expect(screen.getByRole("link", { name: /Call the shop · 79934 34932/ })).toHaveAttribute("href", expect.stringMatching(/^tel:/));
    expect(input()).toBeDisabled();
    expect(screen.queryByRole("button", { name: en.deliver.submit })).not.toBeInTheDocument();
    expect(screen.getByRole("button", { name: en.common.close })).toBeEnabled();
  });

  it("the last wrong try (no tries left) locks it straight away instead of asking for another code", async () => {
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>().mockRejectedValue(wrong(0));
    const { input, user } = setup({ submit });
    await user.type(input(), "1111{Enter}");

    const alert = await screen.findByRole("alert");
    expect(alert).toHaveTextContent(en.errors.DELIVERY_CODE_LOCKED);
    expect(screen.getByRole("link", { name: /Call the shop/ })).toBeInTheDocument();
    expect(input()).toBeDisabled();
    expect(screen.queryByRole("button", { name: en.deliver.submit })).not.toBeInTheDocument();
  });

  it("Cancel closes and forgets the typed code", async () => {
    const { input, user, onClose, submit } = setup();
    await user.type(input(), "48");
    await user.click(screen.getByRole("button", { name: en.common.cancel }));
    expect(onClose).toHaveBeenCalledTimes(1);
    expect(input()).toHaveValue("");
    expect(submit).not.toHaveBeenCalled();
  });
});

describe("DeliverSheet: cash due", () => {
  it("asks about the cash after the code, then sends both", async () => {
    const { input, user, submit, onClose } = setup({ amountDuePaise: 45_000 });
    await user.type(input(), "4821");
    await user.click(screen.getByRole("button", { name: en.deliver.next }));

    expect(screen.getByRole("dialog", { name: "Cash collected ₹450?" })).toBeInTheDocument();
    expect(submit).not.toHaveBeenCalled();
    await user.click(screen.getByRole("button", { name: en.deliver.cashYes }));

    await waitFor(() => expect(onClose).toHaveBeenCalled());
    expect(submit).toHaveBeenCalledWith({ code: "4821", collectedCash: true });
  });

  it("Not collected is sent as such, and the API's refusal is shown", async () => {
    const submit = vi
      .fn<(b: DeliverRequest) => Promise<unknown>>()
      .mockRejectedValue(
        ApiError.from(400, { statusCode: 400, code: "PAYMENT_DUE", message: "x", details: { amountDuePaise: 45_000 } }),
      );
    const { input, user, onClose } = setup({ amountDuePaise: 45_000, submit });
    await user.type(input(), "4821{Enter}");
    await user.click(screen.getByRole("button", { name: en.deliver.cashNo }));

    expect(await screen.findByRole("alert")).toHaveTextContent("₹450 is still due");
    expect(submit).toHaveBeenCalledWith({ code: "4821", collectedCash: false });
    expect(onClose).not.toHaveBeenCalled();
  });

  it("a wrong code found at the cash step goes back to the code with the error", async () => {
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>().mockRejectedValue(wrong(2));
    const { input, user } = setup({ amountDuePaise: 45_000, submit });
    await user.type(input(), "1111{Enter}");
    await user.click(screen.getByRole("button", { name: en.deliver.cashYes }));

    expect(await screen.findByRole("alert")).toHaveTextContent("Wrong code. 2 tries left.");
    expect(screen.getByRole("dialog", { name: en.deliver.codeTitle })).toBeInTheDocument();
    expect(input()).toHaveValue("");
  });

  it("a double tap on Yes, collected records the cash once", async () => {
    let finish!: () => void;
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>(() => new Promise((r) => (finish = () => r({}))));
    const { input, user, onClose } = setup({ amountDuePaise: 45_000, submit });
    await user.type(input(), "4821{Enter}");
    const yes = screen.getByRole("button", { name: en.deliver.cashYes });

    await user.dblClick(yes);
    expect(screen.getByRole("button", { name: en.deliver.cashNo })).toBeDisabled();
    expect(submit).toHaveBeenCalledTimes(1);

    finish();
    await waitFor(() => expect(onClose).toHaveBeenCalledTimes(1));
  });
});
