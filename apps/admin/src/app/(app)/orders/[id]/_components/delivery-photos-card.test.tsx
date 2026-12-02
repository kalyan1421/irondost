import { screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { makeOrder } from "@/test/fixtures";
import { renderWithApi } from "@/test/render";
import { DeliveryPhotosCard } from "./delivery-photos-card";

describe("delivery photos card", () => {
  it("shows the handover photo with when and who took it", () => {
    const url = "https://api.example.com/v1/photos/delivery/k1.webp?exp=1&sig=x";
    renderWithApi(
      <DeliveryPhotosCard
        order={makeOrder({ status: "DELIVERED", delivery: { photos: [{ url, takenAt: "2026-12-06T10:30:00.000Z", takenBy: { id: "drv_1", name: "Ravi Kumar" } }] } })}
      />,
    );
    expect(screen.getByText("Delivery photo")).toBeInTheDocument();
    expect(screen.getByText("Ravi Kumar")).toBeInTheDocument();
    expect(screen.getByRole("img", { name: /Delivery photo 1 of 1/ })).toHaveAttribute("src", url);
    expect(screen.getByRole("link", { name: /Delivery photo 1 of 1/ })).toHaveAttribute("href", url);
  });

  it("is not shown without photos", () => {
    renderWithApi(<DeliveryPhotosCard order={makeOrder({ status: "DELIVERED", delivery: null })} />);
    expect(screen.queryByText(/Delivery photo/)).not.toBeInTheDocument();
  });
});
