import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { en } from "@/i18n/en";
import type { Offer } from "@/lib/api/types";
import { order } from "@/lib/test-fixtures";
import { apiError, mockApi, offer, renderWithProviders, spyInvalidations } from "@/test/harness";
import { OfferList, OfferOverlay } from "./offers";

const push = vi.fn();
vi.mock("next/navigation", () => ({ useRouter: () => ({ push, replace: vi.fn() }) }));

const playNewJobAlert = vi.fn();
vi.mock("@/lib/alert", () => ({ playNewJobAlert: () => playNewJobAlert() }));

beforeEach(() => {
  push.mockReset();
  playNewJobAlert.mockReset();
});

/** GET /driver/offers answers with `pending` (a live list the test can change). */
function offersApi(pending: Offer[], respond: Record<string, () => unknown> = {}) {
  const state = { pending };
  const api = mockApi({
    "GET /driver/offers": () => state.pending,
    "GET /driver/tasks": () => [],
    ...Object.fromEntries(Object.entries(respond).map(([k, fn]) => [k, () => fn()])),
  });
  return { ...api, state };
}

describe("OfferList (Today)", () => {
  it("shows a pending offer with where, when and how much", async () => {
    offersApi([offer()]);
    renderWithProviders(<OfferList />);

    expect(await screen.findByRole("heading", { name: en.today.newJobs })).toBeInTheDocument();
    expect(screen.getByText("ID001042")).toBeInTheDocument();
    expect(screen.getByText("Banjara Hills")).toBeInTheDocument();
    expect(screen.getByText("2.4 km away")).toBeInTheDocument();
    expect(screen.getByText(/6 items · ₹450 · /)).toBeInTheDocument();
    expect(screen.getByRole("timer")).toHaveTextContent(/^Ends in 1:(2|3)\d$/);
  });

  it("shows nothing when there are no offers, and leaves out offers that have already expired", async () => {
    const api = offersApi([offer({ expiresAt: new Date(Date.now() - 1_000).toISOString() })]);
    const { container } = renderWithProviders(<OfferList />);
    await waitFor(() => expect(api.sent("GET", "/driver/offers")).toHaveLength(1));
    expect(container).toBeEmptyDOMElement();
  });

  it("drops an offer from the screen the moment it runs out", async () => {
    offersApi([offer({ expiresAt: new Date(Date.now() + 1_200).toISOString() })]);
    renderWithProviders(<OfferList />);
    expect(await screen.findByText("ID001042")).toBeInTheDocument();
    await waitFor(() => expect(screen.queryByText("ID001042")).not.toBeInTheDocument(), { timeout: 3_000 });
  });

  it("accepting sends the accept call, refreshes offers and tasks, and opens the order", async () => {
    const api = offersApi([offer()], { "POST /driver/offers/of1/accept": () => order({ id: "o1" }) });
    const { queryClient } = renderWithProviders(<OfferList />);
    const invalidated = spyInvalidations(queryClient);

    await userEvent.click(await screen.findByRole("button", { name: en.offer.accept }));

    await waitFor(() => expect(push).toHaveBeenCalledWith("/order?id=o1"));
    expect(api.sent("POST", "/driver/offers/of1/accept")).toHaveLength(1);
    expect(api.sent("POST", "/driver/offers/of1/reject")).toHaveLength(0);
    expect(invalidated).toEqual(expect.arrayContaining([JSON.stringify(["offers"]), JSON.stringify(["tasks", "active"])]));
  });

  it("rejecting sends the reject call and the offer leaves the list, without opening anything", async () => {
    const api = offersApi([offer()], {
      "POST /driver/offers/of1/reject": () => {
        api.state.pending = [];
        return undefined;
      },
    });
    renderWithProviders(<OfferList />);

    await userEvent.click(await screen.findByRole("button", { name: en.offer.reject }));

    await waitFor(() => expect(screen.queryByText("ID001042")).not.toBeInTheDocument());
    expect(api.sent("POST", "/driver/offers/of1/reject")).toHaveLength(1);
    expect(push).not.toHaveBeenCalled();
  });

  it("a double tap on Accept sends one request", async () => {
    let release!: () => void;
    const api = offersApi([offer()], {
      "POST /driver/offers/of1/accept": () => new Promise((r) => (release = () => r(order({ id: "o1" })))),
    });
    renderWithProviders(<OfferList />);
    const accept = await screen.findByRole("button", { name: en.offer.accept });

    await userEvent.dblClick(accept);
    await userEvent.click(screen.getByRole("button", { name: en.offer.reject }));
    expect(accept).toBeDisabled();
    release();

    await waitFor(() => expect(push).toHaveBeenCalledTimes(1));
    expect(api.sent("POST", "/driver/offers/of1/accept")).toHaveLength(1);
    expect(api.sent("POST", "/driver/offers/of1/reject")).toHaveLength(0);
  });

  it("tells the partner when another partner took the job first, even though the offer is gone", async () => {
    const api = offersApi([offer()], {
      "POST /driver/offers/of1/accept": () => {
        // The server has closed this offer: the refresh that follows no longer lists it.
        api.state.pending = [];
        return apiError(409, "OFFER_TAKEN", "Another partner accepted this order first");
      },
    });
    renderWithProviders(<OfferList />);

    await userEvent.click(await screen.findByRole("button", { name: en.offer.accept }));

    expect(await screen.findByRole("alert")).toHaveTextContent(en.errors.OFFER_TAKEN);
    await waitFor(() => expect(screen.queryByText("ID001042")).not.toBeInTheDocument());
    expect(screen.getByRole("alert")).toHaveTextContent(en.errors.OFFER_TAKEN);
    expect(push).not.toHaveBeenCalled();

    // Closing the notice leaves nothing behind once there are no offers.
    await userEvent.click(screen.getByRole("button", { name: en.common.close }));
    expect(screen.queryByRole("heading", { name: en.today.newJobs })).not.toBeInTheDocument();
  });

  it("tells the partner when the offer expired before the accept reached the server", async () => {
    const api = offersApi([offer()], {
      "POST /driver/offers/of1/accept": () => {
        api.state.pending = [];
        return apiError(409, "OFFER_EXPIRED", "This offer has expired");
      },
    });
    renderWithProviders(<OfferList />);

    await userEvent.click(await screen.findByRole("button", { name: en.offer.accept }));

    await waitFor(() => expect(screen.queryByText("ID001042")).not.toBeInTheDocument());
    expect(screen.getByRole("alert")).toHaveTextContent(en.errors.OFFER_EXPIRED);
  });

  it("keeps the offer open with a plain reason when the partner has too many jobs", async () => {
    offersApi([offer()], {
      "POST /driver/offers/of1/accept": () => apiError(409, "TOO_MANY_ACTIVE", "Finish your current pickups and deliveries first"),
    });
    renderWithProviders(<OfferList />);

    await userEvent.click(await screen.findByRole("button", { name: en.offer.accept }));

    expect(await screen.findByRole("alert")).toHaveTextContent(en.errors.TOO_MANY_ACTIVE);
    expect(screen.getByText("ID001042")).toBeInTheDocument();
    expect(screen.getByRole("button", { name: en.offer.accept })).toBeEnabled();
    expect(push).not.toHaveBeenCalled();
  });

  it("shows no internet plainly when the accept cannot reach the server", async () => {
    mockApi({ "GET /driver/offers": () => [offer()] });
    renderWithProviders(<OfferList />);
    const accept = await screen.findByRole("button", { name: en.offer.accept });
    vi.mocked(fetch).mockRejectedValueOnce(new TypeError("Failed to fetch"));

    await userEvent.click(accept);

    expect(await screen.findByRole("alert")).toHaveTextContent(en.errors.NETWORK);
  });
});

describe("OfferOverlay (New job card)", () => {
  it("opens for a new offer and plays the alert once", async () => {
    const api = offersApi([offer()]);
    const { queryClient } = renderWithProviders(<OfferOverlay />);

    const dialog = await screen.findByRole("dialog", { name: en.offer.newJob });
    expect(within(dialog).getByText("ID001042")).toBeInTheDocument();
    expect(playNewJobAlert).toHaveBeenCalledTimes(1);

    // The same offer coming back on a refresh does not ring again.
    await queryClient.refetchQueries({ queryKey: ["offers"] });
    await waitFor(() => expect(api.sent("GET", "/driver/offers")).toHaveLength(2));
    expect(playNewJobAlert).toHaveBeenCalledTimes(1);
  });

  it("rings again for a second, different offer", async () => {
    const api = offersApi([offer()]);
    const { queryClient } = renderWithProviders(<OfferOverlay />);
    await screen.findByRole("dialog");

    api.state.pending = [offer(), offer({ offerId: "of2", orderNumber: "ID001043" })];
    await queryClient.refetchQueries({ queryKey: ["offers"] });

    await waitFor(() => expect(playNewJobAlert).toHaveBeenCalledTimes(2));
  });

  it("See later closes the card without answering the offer", async () => {
    const api = offersApi([offer()]);
    renderWithProviders(<OfferOverlay />);

    await screen.findByRole("dialog");
    // The X in the header and the button under the actions both say "See later".
    const later = screen.getAllByRole("button", { name: en.offer.later });
    expect(later).toHaveLength(2);
    await userEvent.click(later[1]);
    expect(screen.queryByRole("dialog")).not.toBeInTheDocument();
    expect(api.requests.filter((r) => r.method === "POST")).toHaveLength(0);
  });

  it("accepting from the card opens the order", async () => {
    const api = offersApi([offer()], { "POST /driver/offers/of1/accept": () => order({ id: "o1" }) });
    renderWithProviders(<OfferOverlay />);

    const dialog = await screen.findByRole("dialog");
    await userEvent.click(within(dialog).getByRole("button", { name: en.offer.accept }));

    await waitFor(() => expect(push).toHaveBeenCalledWith("/order?id=o1"));
    expect(api.sent("POST", "/driver/offers/of1/accept")).toHaveLength(1);
  });

  it("keeps the card open to say the job was taken, until the partner closes it", async () => {
    const api = offersApi([offer()], {
      "POST /driver/offers/of1/accept": () => {
        api.state.pending = [];
        return apiError(409, "OFFER_TAKEN", "Another partner accepted this order first");
      },
    });
    renderWithProviders(<OfferOverlay />);

    const dialog = await screen.findByRole("dialog");
    await userEvent.click(within(dialog).getByRole("button", { name: en.offer.accept }));

    expect(await screen.findByRole("alert")).toHaveTextContent(en.errors.OFFER_TAKEN);
    await waitFor(() => expect(screen.queryByText("ID001042")).not.toBeInTheDocument());
    expect(screen.getByRole("alert")).toHaveTextContent(en.errors.OFFER_TAKEN);

    await userEvent.click(screen.getByRole("button", { name: en.common.close }));
    expect(screen.queryByRole("dialog")).not.toBeInTheDocument();
  });
});
