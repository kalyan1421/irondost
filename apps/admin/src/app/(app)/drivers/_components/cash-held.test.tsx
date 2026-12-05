import { render, screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { makeDriver } from "@/test/fixtures";
import { PartnerCards } from "./partner-cards";
import { CashHeld } from "./cash-held";

describe("cash held", () => {
  it("shows the cash a partner holds, without a badge under the cap", () => {
    render(<CashHeld driver={makeDriver({ cashHeldPaise: 123_450, overCap: false })} />);
    expect(screen.getByText("₹1,234.50")).toBeInTheDocument();
    expect(screen.queryByText("Over cap")).not.toBeInTheDocument();
  });

  it("flags a partner over the cap", () => {
    render(<CashHeld driver={makeDriver({ cashHeldPaise: 600_000, overCap: true })} />);
    expect(screen.getByText("₹6,000")).toBeInTheDocument();
    expect(screen.getByText("Over cap")).toBeInTheDocument();
  });

  it("shows on the phone cards too, only when the partner holds cash", () => {
    render(
      <PartnerCards
        drivers={[makeDriver({ id: "a", name: "Ravi", cashHeldPaise: 600_000, overCap: true }), makeDriver({ id: "b", name: "Omar" })]}
        problemOf={() => null}
        maxLegs={null}
        onOpen={() => {}}
      />,
    );
    expect(screen.getAllByText("Cash held")).toHaveLength(1);
    expect(screen.getByText("Over cap")).toBeInTheDocument();
  });
});
