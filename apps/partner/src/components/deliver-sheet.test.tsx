import { render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it, vi } from "vitest";
import { en } from "@/i18n/en";
import { I18nProvider } from "@/i18n/i18n-provider";
import { ApiError } from "@/lib/api/client";
import type { DeliverRequest, ShopUpiPayment, ShopUpiRequest } from "@/lib/api/types";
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

const KEY = "delivery/11111111-1111-1111-1111-111111111111.webp";
const photoFile = () => new File(["jpeg"], "door.jpg", { type: "image/jpeg" });
const fileInput = () => document.querySelector<HTMLInputElement>('input[type="file"]')!;

type Upload = (file: Blob) => Promise<{ key: string; url: string }>;
type RecordUpi = (orderId: string, body: ShopUpiRequest) => Promise<ShopUpiPayment>;

/** Renders the sheet; unless `photo: false`, takes a handover photo and goes on to the code. */
async function setup({
  amountDuePaise = 0,
  submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>().mockResolvedValue({}),
  uploadPhoto = vi.fn<Upload>().mockResolvedValue({ key: KEY, url: "https://example.com/p.webp" }),
  photo = true,
  recordShopUpi = vi.fn<RecordUpi>().mockResolvedValue({ id: "p1", provider: "UPI_SHOP", status: "CREATED", amountPaise: 0, createdAt: "2026-12-06T10:00:00.000Z" }),
}: {
  amountDuePaise?: number;
  submit?: (b: DeliverRequest) => Promise<unknown>;
  uploadPhoto?: Upload;
  photo?: boolean;
  recordShopUpi?: RecordUpi;
} = {}) {
  const onClose = vi.fn();
  render(
    <I18nProvider>
      <DeliverSheet
        open
        orderId="o1"
        orderNumber="ID001042"
        amountDuePaise={amountDuePaise}
        supportPhone="79934 34932"
        submit={submit}
        onClose={onClose}
        uploadPhoto={uploadPhoto}
        recordShopUpi={recordShopUpi}
      />
    </I18nProvider>,
  );
  const input = () => screen.getByLabelText(en.deliver.codeLabel);
  const user = userEvent.setup();
  if (photo) {
    await user.upload(fileInput(), photoFile());
    await waitFor(() => expect(screen.getByRole("button", { name: en.deliver.next })).toBeEnabled());
    await user.click(screen.getByRole("button", { name: en.deliver.next }));
  }
  return { submit: submit as ReturnType<typeof vi.fn>, onClose, input, user, uploadPhoto, recordShopUpi: recordShopUpi as ReturnType<typeof vi.fn> };
}

describe("DeliverSheet: the customer's 4-digit code", () => {
  it("only accepts digits, at most four, and waits for all four", async () => {
    const { input, user } = await setup();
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
    const { input, user, submit } = await setup();
    await user.type(input(), "0071{Enter}");
    await waitFor(() => expect(submit).toHaveBeenCalledWith({ code: "0071", photoKeys: [KEY] }));
  });

  it("the right code completes the delivery and closes the sheet", async () => {
    const { input, user, submit, onClose } = await setup();
    await user.type(input(), "4821");
    await user.click(screen.getByRole("button", { name: en.deliver.submit }));

    await waitFor(() => expect(onClose).toHaveBeenCalledTimes(1));
    expect(submit).toHaveBeenCalledTimes(1);
    expect(submit).toHaveBeenCalledWith({ code: "4821", photoKeys: [KEY] });
    expect(screen.queryByRole("alert")).not.toBeInTheDocument();
  });

  it("a wrong code shows the tries left, clears the box and does not complete", async () => {
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>().mockRejectedValue(wrong(3));
    const { input, user, onClose } = await setup({ submit });
    await user.type(input(), "1111{Enter}");

    expect(await screen.findByRole("alert")).toHaveTextContent("Wrong code. 3 tries left.");
    expect(input()).toHaveValue("");
    expect(input()).toHaveAttribute("aria-invalid", "true");
    expect(input()).toBeEnabled();
    expect(onClose).not.toHaveBeenCalled();
  });

  it("after a wrong code, the right one still goes through", async () => {
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>().mockRejectedValueOnce(wrong(4)).mockResolvedValueOnce({});
    const { input, user, onClose } = await setup({ submit });
    await user.type(input(), "1111{Enter}");
    await screen.findByRole("alert");

    await user.type(input(), "4821{Enter}");
    await waitFor(() => expect(onClose).toHaveBeenCalled());
    expect(submit).toHaveBeenLastCalledWith({ code: "4821", photoKeys: [KEY] });
  });

  it("a double tap on Mark delivered sends the code once", async () => {
    let finish!: () => void;
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>(() => new Promise((r) => (finish = () => r({}))));
    const { input, user, onClose } = await setup({ submit });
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
    const { input, user, onClose } = await setup({ submit });
    await user.type(input(), "4821{Enter}");

    expect(screen.getByRole("button", { name: en.common.cancel })).toBeDisabled();
    await user.keyboard("{Escape}");
    expect(onClose).not.toHaveBeenCalled();

    finish();
    await waitFor(() => expect(onClose).toHaveBeenCalledTimes(1));
  });

  it("five wrong codes lock it: the shop's number shows and no more codes can be typed", async () => {
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>().mockRejectedValue(lockedError());
    const { input, user } = await setup({ submit });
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
    const { input, user } = await setup({ submit });
    await user.type(input(), "1111{Enter}");

    const alert = await screen.findByRole("alert");
    expect(alert).toHaveTextContent(en.errors.DELIVERY_CODE_LOCKED);
    expect(screen.getByRole("link", { name: /Call the shop/ })).toBeInTheDocument();
    expect(input()).toBeDisabled();
    expect(screen.queryByRole("button", { name: en.deliver.submit })).not.toBeInTheDocument();
  });

  it("Cancel closes and forgets the typed code, but keeps the photo taken", async () => {
    const { input, user, onClose, submit } = await setup();
    await user.type(input(), "48");
    await user.click(screen.getByRole("button", { name: en.common.cancel }));
    expect(onClose).toHaveBeenCalledTimes(1);
    expect(submit).not.toHaveBeenCalled();
    // Opened again: the photo is still there, so Next goes straight on to an empty code box.
    await user.click(screen.getByRole("button", { name: en.deliver.next }));
    expect(input()).toHaveValue("");
  });
});

describe("DeliverSheet: cash due", () => {
  it("asks about the cash after the code, then sends both", async () => {
    const { input, user, submit, onClose } = await setup({ amountDuePaise: 45_000 });
    await user.type(input(), "4821");
    await user.click(screen.getByRole("button", { name: en.deliver.next }));

    expect(screen.getByRole("dialog", { name: en.deliver.collectTitle })).toBeInTheDocument();
    expect(submit).not.toHaveBeenCalled();
    await user.click(screen.getByRole("button", { name: "Cash received ₹450" }));

    await waitFor(() => expect(onClose).toHaveBeenCalled());
    expect(submit).toHaveBeenCalledWith({ code: "4821", photoKeys: [KEY], collectedCash: true });
  });

  it("Not collected is sent as such, and the API's refusal is shown", async () => {
    const submit = vi
      .fn<(b: DeliverRequest) => Promise<unknown>>()
      .mockRejectedValue(
        ApiError.from(400, { statusCode: 400, code: "PAYMENT_DUE", message: "x", details: { amountDuePaise: 45_000 } }),
      );
    const { input, user, onClose } = await setup({ amountDuePaise: 45_000, submit });
    await user.type(input(), "4821{Enter}");
    await user.click(screen.getByRole("button", { name: en.deliver.cashNo }));

    expect(await screen.findByRole("alert")).toHaveTextContent("₹450 is still due");
    expect(submit).toHaveBeenCalledWith({ code: "4821", photoKeys: [KEY], collectedCash: false });
    expect(onClose).not.toHaveBeenCalled();
  });

  it("a wrong code found at the cash step goes back to the code with the error", async () => {
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>().mockRejectedValue(wrong(2));
    const { input, user } = await setup({ amountDuePaise: 45_000, submit });
    await user.type(input(), "1111{Enter}");
    await user.click(screen.getByRole("button", { name: "Cash received ₹450" }));

    expect(await screen.findByRole("alert")).toHaveTextContent("Wrong code. 2 tries left.");
    expect(screen.getByRole("dialog", { name: en.deliver.codeTitle })).toBeInTheDocument();
    expect(input()).toHaveValue("");
  });

  it("a double tap on Yes, collected records the cash once", async () => {
    let finish!: () => void;
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>(() => new Promise((r) => (finish = () => r({}))));
    const { input, user, onClose } = await setup({ amountDuePaise: 45_000, submit });
    await user.type(input(), "4821{Enter}");
    const yes = screen.getByRole("button", { name: "Cash received ₹450" });

    await user.dblClick(yes);
    expect(screen.getByRole("button", { name: en.deliver.cashNo })).toBeDisabled();
    expect(submit).toHaveBeenCalledTimes(1);

    finish();
    await waitFor(() => expect(onClose).toHaveBeenCalledTimes(1));
  });
});

describe("DeliverSheet: collect payment", () => {
  const apiErr = (status: number, code: string) => ApiError.from(status, { statusCode: status, code, message: "x" });
  const toCollect = async (opts: Parameters<typeof setup>[0] = {}) => {
    const ctx = await setup({ amountDuePaise: 24_800, ...opts });
    await ctx.user.type(ctx.input(), "4821{Enter}");
    return ctx;
  };

  it("shows the amount due large, cash first, and the shop QR only as a labelled backup", async () => {
    await toCollect();
    expect(screen.getByTestId("amount-due")).toHaveTextContent("₹248");
    expect(screen.getByText(en.deliver.upiBackupLabel)).toBeInTheDocument();
    const buttons = screen.getAllByRole("button").map((b) => b.textContent);
    expect(buttons.indexOf("Cash received ₹248")).toBeLessThan(buttons.indexOf(en.deliver.upiOption));
  });

  it("records the shop-QR payment for the amount due, then Delivered goes with collectedCash false", async () => {
    const { user, submit, recordShopUpi, onClose } = await toCollect();
    await user.click(screen.getByRole("button", { name: en.deliver.upiOption }));
    await user.type(screen.getByLabelText(en.deliver.upiReference), "UTR-432198765012");
    await user.click(screen.getByRole("button", { name: en.deliver.upiRecord }));

    await screen.findByRole("dialog", { name: en.deliver.upiWaitingTitle });
    expect(recordShopUpi).toHaveBeenCalledWith("o1", { amountPaise: 24_800, reference: "UTR-432198765012" });
    expect(screen.getByRole("dialog")).toHaveTextContent("₹248 paid by UPI to the shop QR");
    expect(submit).not.toHaveBeenCalled();

    await user.click(screen.getByRole("button", { name: en.deliver.markDelivered }));
    await waitFor(() => expect(onClose).toHaveBeenCalled());
    expect(submit).toHaveBeenCalledWith({ code: "4821", photoKeys: [KEY], collectedCash: false });
  });

  it("leaves the reference out when it is blank, and refuses a malformed one without calling the API", async () => {
    const { user, recordShopUpi } = await toCollect();
    await user.click(screen.getByRole("button", { name: en.deliver.upiOption }));
    await user.type(screen.getByLabelText(en.deliver.upiReference), "ab");
    await user.click(screen.getByRole("button", { name: en.deliver.upiRecord }));
    expect(await screen.findByRole("alert")).toHaveTextContent(en.deliver.upiReferenceBad);
    expect(recordShopUpi).not.toHaveBeenCalled();

    await user.clear(screen.getByLabelText(en.deliver.upiReference));
    await user.click(screen.getByRole("button", { name: en.deliver.upiRecord }));
    await screen.findByRole("dialog", { name: en.deliver.upiWaitingTitle });
    expect(recordShopUpi).toHaveBeenCalledWith("o1", { amountPaise: 24_800 });
  });

  it.each([
    ["OVERPAYMENT", 400, en.errors.OVERPAYMENT],
    ["NOTHING_DUE", 409, en.errors.NOTHING_DUE],
    ["DUES_WAIVED", 409, en.errors.DUES_WAIVED],
  ])("explains %s in plain words and stays on the form", async (code, status, message) => {
    const recordShopUpi = vi.fn<RecordUpi>().mockRejectedValue(apiErr(status, code));
    const { user } = await toCollect({ recordShopUpi });
    await user.click(screen.getByRole("button", { name: en.deliver.upiOption }));
    await user.click(screen.getByRole("button", { name: en.deliver.upiRecord }));
    expect(await screen.findByRole("alert")).toHaveTextContent(message);
    expect(screen.getByRole("button", { name: en.deliver.upiRecord })).toBeInTheDocument();
  });

  it("UPI_ALREADY_PENDING says so and lets the partner carry on to the waiting view", async () => {
    const recordShopUpi = vi.fn<RecordUpi>().mockRejectedValue(apiErr(409, "UPI_ALREADY_PENDING"));
    const { user, submit } = await toCollect({ recordShopUpi });
    await user.click(screen.getByRole("button", { name: en.deliver.upiOption }));
    await user.click(screen.getByRole("button", { name: en.deliver.upiRecord }));
    expect(await screen.findByRole("alert")).toHaveTextContent(en.errors.UPI_ALREADY_PENDING);
    await user.click(screen.getByRole("button", { name: en.deliver.upiWaitingTitle }));
    await user.click(screen.getByRole("button", { name: en.deliver.markDelivered }));
    await waitFor(() => expect(submit).toHaveBeenCalledWith({ code: "4821", photoKeys: [KEY], collectedCash: false }));
  });

  it("UPI_PENDING on a cash delivery shows its message", async () => {
    const submit = vi.fn<(b: DeliverRequest) => Promise<unknown>>().mockRejectedValue(apiErr(409, "UPI_PENDING"));
    const { user } = await toCollect({ submit });
    await user.click(screen.getByRole("button", { name: "Cash received ₹248" }));
    expect(await screen.findByRole("alert")).toHaveTextContent(en.errors.UPI_PENDING);
  });

  it("PAYMENT_DUE still names the amount and points at the options", async () => {
    const submit = vi
      .fn<(b: DeliverRequest) => Promise<unknown>>()
      .mockRejectedValue(ApiError.from(400, { statusCode: 400, code: "PAYMENT_DUE", message: "x", details: { amountDuePaise: 24_800 } }));
    const { user } = await toCollect({ submit });
    await user.click(screen.getByRole("button", { name: en.deliver.cashNo }));
    expect(await screen.findByRole("alert")).toHaveTextContent("₹248 is still due");
  });

  it("does not show the collect step, or call the UPI API, when nothing is due", async () => {
    const { input, user, submit, recordShopUpi } = await setup({ amountDuePaise: 0 });
    await user.type(input(), "4821{Enter}");
    await waitFor(() => expect(submit).toHaveBeenCalledWith({ code: "4821", photoKeys: [KEY] }));
    expect(recordShopUpi).not.toHaveBeenCalled();
  });
});

describe("DeliverSheet: the handover photo", () => {
  it("starts with the photo: Next stays off until a photo has uploaded", async () => {
    let finish!: (v: { key: string; url: string }) => void;
    const uploadPhoto = vi.fn<Upload>(() => new Promise((r) => (finish = r)));
    const { user } = await setup({ photo: false, uploadPhoto });
    expect(screen.getByRole("dialog", { name: en.deliver.photoTitle })).toBeInTheDocument();
    expect(screen.queryByLabelText(en.deliver.codeLabel)).not.toBeInTheDocument();
    const next = screen.getByRole("button", { name: en.deliver.next });
    expect(next).toBeDisabled();
    expect(screen.getByText(en.deliver.needPhoto)).toBeInTheDocument();

    await user.upload(fileInput(), photoFile());
    expect(screen.getByRole("status")).toHaveTextContent(en.deliver.uploading);
    expect(next).toBeDisabled();
    finish({ key: KEY, url: "u" });
    await waitFor(() => expect(next).toBeEnabled());
    expect(uploadPhoto).toHaveBeenCalledTimes(1);
  });

  it("a failed upload can be tried again, and a photo can be removed", async () => {
    const uploadPhoto = vi.fn<Upload>().mockRejectedValueOnce(new Error("offline")).mockResolvedValue({ key: KEY, url: "u" });
    const { user } = await setup({ photo: false, uploadPhoto });
    await user.upload(fileInput(), photoFile());
    expect(await screen.findByRole("alert")).toHaveTextContent(en.deliver.uploadFailed);
    expect(screen.getByRole("button", { name: en.deliver.next })).toBeDisabled();

    await user.click(screen.getByRole("button", { name: en.deliver.retryPhoto(1) }));
    await waitFor(() => expect(screen.getByRole("button", { name: en.deliver.next })).toBeEnabled());
    await user.click(screen.getByRole("button", { name: en.deliver.removePhoto(1) }));
    expect(screen.getByRole("button", { name: en.deliver.next })).toBeDisabled();
  });

  it("takes at most 3 photos and sends every key with the code", async () => {
    let n = 0;
    const uploadPhoto = vi.fn<Upload>(async () => ({ key: `delivery/k${++n}.webp`, url: "u" }));
    const { user, input, submit } = await setup({ photo: false, uploadPhoto });
    await user.upload(fileInput(), [photoFile(), photoFile(), photoFile(), photoFile()]);
    expect(screen.getByText(en.deliver.photosMax)).toBeInTheDocument();
    await waitFor(() => expect(screen.getByRole("button", { name: en.deliver.next })).toBeEnabled());
    expect(uploadPhoto).toHaveBeenCalledTimes(3);
    expect(fileInput()).toBeDisabled();

    await user.click(screen.getByRole("button", { name: en.deliver.next }));
    await user.type(input(), "4821{Enter}");
    await waitFor(() => expect(submit).toHaveBeenCalled());
    expect((submit.mock.calls[0][0] as DeliverRequest).photoKeys?.slice().sort()).toEqual(["delivery/k1.webp", "delivery/k2.webp", "delivery/k3.webp"]);
  });

  it("a refused photo goes back to the photo step with the reason, to take it again", async () => {
    const submit = vi
      .fn<(b: DeliverRequest) => Promise<unknown>>()
      .mockRejectedValue(ApiError.from(400, { statusCode: 400, code: "INVALID_PHOTO", message: "x" }));
    const { user, input, onClose } = await setup({ submit });
    await user.type(input(), "4821{Enter}");

    expect(await screen.findByRole("alert")).toHaveTextContent(en.errors.INVALID_PHOTO);
    expect(screen.getByRole("dialog", { name: en.deliver.photoTitle })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: en.deliver.next })).toBeDisabled();
    expect(onClose).not.toHaveBeenCalled();
  });

  it("Back on the code step returns to the photos", async () => {
    const { user } = await setup();
    await user.click(screen.getByRole("button", { name: en.common.back }));
    expect(screen.getByRole("dialog", { name: en.deliver.photoTitle })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: en.deliver.next })).toBeEnabled();
  });
});
