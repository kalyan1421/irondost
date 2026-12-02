import { screen, waitFor, within } from "@testing-library/react";
import { describe, expect, it, vi } from "vitest";
import { apiError, held, onApi, sent, type SentRequest } from "@/test/api";
import { makeCategory, makeItem } from "@/test/fixtures";
import { renderWithApi } from "@/test/render";
import { ItemDialog } from "./item-dialog";

const shirt = makeItem({ id: "item_shirt", name: "Shirt", pricePaise: 1500, sortOrder: 0 });
const categories = [makeCategory({ items: [shirt, makeItem({ id: "item_kurta", name: "Kurta", sortOrder: 4 })] })];
const ITEM = "/v1/admin/catalog/items/item_shirt";

/** The API echoes the item back. */
const echo = (req: SentRequest) => ({ body: { ...shirt, ...(req.body as object) } });

function renderDialog(item: typeof shirt | null = shirt) {
  const onClose = vi.fn();
  const view = renderWithApi(<ItemDialog categories={categories} item={item ?? undefined} categoryId="cat_iron" onClose={onClose} />);
  return { ...view, onClose, dialog: screen.getByRole("dialog") };
}

async function replace(user: ReturnType<typeof renderDialog>["user"], label: string | RegExp, value: string) {
  const input = screen.getByLabelText(label);
  await user.clear(input);
  if (value) await user.type(input, value);
}

describe("catalogue item (rate card)", () => {
  it("shows the item's current price and offer", () => {
    renderDialog(makeItem({ ...shirt, offerPricePaise: 1200 }));
    expect(screen.getByRole("dialog", { name: "Edit Shirt" })).toBeInTheDocument();
    expect(screen.getByLabelText(/^Price/)).toHaveValue("15");
    expect(screen.getByLabelText(/^Offer price/)).toHaveValue("12");
  });

  it("saves a new price and offer in paise with the full item", async () => {
    onApi("PATCH /v1/admin/catalog/items/:id", echo);
    const { user, onClose } = renderDialog();
    await replace(user, /^Price/, "18");
    await replace(user, /^Offer price/, "16.50");
    await user.click(screen.getByRole("button", { name: "Save item" }));

    await waitFor(() => expect(sent("PATCH", ITEM)).toHaveLength(1));
    expect(sent("PATCH", ITEM)[0].body).toEqual({
      categoryId: "cat_iron",
      name: "Shirt",
      description: null,
      unit: "PIECE",
      pricePaise: 1800,
      offerPricePaise: 1650,
      imageUrl: null,
      sortOrder: 0,
      isActive: true,
    });
    expect(await screen.findByText("Shirt saved")).toBeInTheDocument();
    expect(onClose).toHaveBeenCalled();
  });

  it("adds a new item at the end of its category", async () => {
    onApi("POST /v1/admin/catalog/items", (req) => ({ body: { ...makeItem(), ...(req.body as object), id: "item_saree" } }));
    const { user } = renderDialog(null);
    expect(screen.getByLabelText("Sort order")).toHaveValue("5");
    await user.type(screen.getByLabelText("Name"), "Saree");
    await user.type(screen.getByLabelText(/^Price/), "60");
    await user.click(screen.getByRole("button", { name: "Add item" }));

    await waitFor(() => expect(sent("POST", "/v1/admin/catalog/items")).toHaveLength(1));
    expect(sent("POST", "/v1/admin/catalog/items")[0].body).toEqual({
      categoryId: "cat_iron",
      name: "Saree",
      unit: "PIECE",
      pricePaise: 6000,
      sortOrder: 5,
      isActive: true,
    });
    expect(await screen.findByText("Saree added to Ironing")).toBeInTheDocument();
  });

  it("refuses an offer that is not below the price, without calling the API", async () => {
    const { user, dialog } = renderDialog();
    await replace(user, /^Offer price/, "15");
    expect(within(dialog).getByText("The offer price must be lower than the price (₹15).")).toBeInTheDocument();
    await replace(user, /^Price/, "0");
    await user.click(screen.getByRole("button", { name: "Save item" }));
    expect(within(dialog).getByText("Enter the price in rupees, such as 15 or 12.50.")).toBeInTheDocument();
    expect(sent("PATCH", ITEM)).toHaveLength(0);
  });

  it("shows the API's refusal and stays open", async () => {
    onApi("PATCH /v1/admin/catalog/items/:id", apiError(409, "ITEM_NAME_TAKEN", "Ironing already has an item called Shirt."));
    const { user, onClose } = renderDialog();
    await replace(user, /^Price/, "18");
    await user.click(screen.getByRole("button", { name: "Save item" }));
    expect(await screen.findByText("Ironing already has an item called Shirt.")).toBeInTheDocument();
    expect(onClose).not.toHaveBeenCalled();
  });

  it("saves once when Save is pressed twice or Enter is hit while saving", async () => {
    const reply = held({ body: shirt });
    onApi("PATCH /v1/admin/catalog/items/:id", reply.handler);
    const { user } = renderDialog();
    await replace(user, /^Price/, "18");
    const save = screen.getByRole("button", { name: "Save item" });
    await user.click(save);
    await user.click(save);
    await user.type(screen.getByLabelText("Name"), "{Enter}");
    expect(save).toBeDisabled();
    reply.release();
    await screen.findByText("Shirt saved");
    expect(sent("PATCH", ITEM)).toHaveLength(1);
  });
});
