import { render, screen, within } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import type { PaymentMix } from "@/lib/api/types";
import { MixReport } from "./mix-report";

const mix: PaymentMix = {
  from: "2026-11-07",
  to: "2026-12-06",
  buckets: [
    { bucket: "ONLINE_BEFORE_ARRIVAL", count: 10, amountPaise: 400_000 },
    { bucket: "UPI_AT_DOOR", count: 4, amountPaise: 120_000 },
    { bucket: "UPI_SHOP", count: 2, amountPaise: 50_000 },
    { bucket: "CASH", count: 6, amountPaise: 200_000 },
    { bucket: "WAIVED", count: 1, amountPaise: 24_800 },
  ],
  avgDaysToCollect: 1.5,
};

describe("payment mix report", () => {
  it("lists the five buckets with counts and rupees, in the API's order", () => {
    render(<MixReport mix={mix} />);
    const rows = screen.getAllByRole("listitem");
    expect(rows.map((r) => r.getAttribute("data-bucket"))).toEqual(["ONLINE_BEFORE_ARRIVAL", "UPI_AT_DOOR", "UPI_SHOP", "CASH", "WAIVED"]);
    expect(within(rows[0]).getByText("Online before arrival")).toBeInTheDocument();
    expect(within(rows[0]).getByText("₹4,000")).toBeInTheDocument();
    expect(within(rows[0]).getByText("10 orders")).toBeInTheDocument();
    expect(within(rows[4]).getByText("1 order")).toBeInTheDocument();
    expect(within(rows[4]).getByText("₹248")).toBeInTheDocument();
  });

  it("scales the bars to the largest amount", () => {
    render(<MixReport mix={mix} />);
    const bars = screen.getAllByRole("img");
    expect(bars[0].firstElementChild).toHaveStyle({ width: "100%" });
    expect(bars[3].firstElementChild).toHaveStyle({ width: "50%" });
  });

  it("totals the money received without the waived amount, and shows the average days to collect", () => {
    render(<MixReport mix={mix} />);
    expect(screen.getByText("₹7,700")).toBeInTheDocument();
    expect(screen.getByText("22 payments, waived left out")).toBeInTheDocument();
    expect(screen.getByText("1.5")).toBeInTheDocument();
  });

  it("shows a dash and a reason when nothing was paid after delivery, and handles an empty range", () => {
    render(<MixReport mix={{ ...mix, avgDaysToCollect: null, buckets: mix.buckets.map((b) => ({ ...b, count: 0, amountPaise: 0 })) }} />);
    expect(screen.getByText("–")).toBeInTheDocument();
    expect(screen.getByText("No order was paid after delivery in this range")).toBeInTheDocument();
    expect(screen.getAllByRole("img")[0].firstElementChild).toHaveStyle({ width: "0%" });
  });
});
