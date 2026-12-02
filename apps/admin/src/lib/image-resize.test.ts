import { afterEach, describe, expect, it, vi } from "vitest";
import { fitWithin, mapWithLimit, shrinkPhoto } from "./image-resize";

describe("fitWithin", () => {
  it("scales the long edge down to 1600 px, keeping the shape", () => {
    expect(fitWithin(4000, 3000)).toEqual({ width: 1600, height: 1200 });
    expect(fitWithin(3024, 4032)).toEqual({ width: 1200, height: 1600 });
  });

  it("never enlarges a small photo", () => {
    expect(fitWithin(1200, 900)).toEqual({ width: 1200, height: 900 });
    expect(fitWithin(1600, 1600)).toEqual({ width: 1600, height: 1600 });
  });

  it("keeps at least 1 px on a very thin photo", () => {
    expect(fitWithin(10_000, 2)).toEqual({ width: 1600, height: 1 });
  });
});

describe("shrinkPhoto", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  function fakeCanvas(output: Blob | null) {
    const drawImage = vi.fn();
    vi.spyOn(HTMLCanvasElement.prototype, "getContext").mockReturnValue({ drawImage } as unknown as CanvasRenderingContext2D);
    const toBlob = vi
      .spyOn(HTMLCanvasElement.prototype, "toBlob")
      .mockImplementation(function (this: HTMLCanvasElement, cb: BlobCallback) {
        cb(output);
      });
    return { drawImage, toBlob };
  }

  function decodesAs(width: number, height: number) {
    const close = vi.fn();
    vi.stubGlobal("createImageBitmap", vi.fn(async () => ({ width, height, close })));
    return close;
  }

  const photo = (type = "image/jpeg", bytes = 5_000_000) => new File([new Uint8Array(bytes)], "IMG_0042.HEIC.jpeg", { type });

  it("redraws a large camera photo at 1600 px as a JPEG at quality 0.82", async () => {
    const close = decodesAs(4032, 3024);
    const { drawImage, toBlob } = fakeCanvas(new Blob([new Uint8Array(400_000)], { type: "image/jpeg" }));
    const out = await shrinkPhoto(photo());
    expect(drawImage).toHaveBeenCalledWith(expect.anything(), 0, 0, 1600, 1200);
    expect(toBlob).toHaveBeenCalledWith(expect.any(Function), "image/jpeg", 0.82);
    expect(out.type).toBe("image/jpeg");
    expect(out.name).toBe("IMG_0042.HEIC.jpg");
    expect(out.size).toBe(400_000);
    expect(close).toHaveBeenCalled();
  });

  it("sends a small JPEG unchanged", async () => {
    decodesAs(1200, 900);
    const { drawImage } = fakeCanvas(null);
    const file = photo("image/jpeg", 300_000);
    await expect(shrinkPhoto(file)).resolves.toBe(file);
    expect(drawImage).not.toHaveBeenCalled();
  });

  it("keeps a small PNG when the JPEG would not be smaller", async () => {
    decodesAs(800, 600);
    fakeCanvas(new Blob([new Uint8Array(200_000)], { type: "image/jpeg" }));
    const file = photo("image/png", 100_000);
    await expect(shrinkPhoto(file)).resolves.toBe(file);
  });

  it("falls back to the original when the browser cannot decode it", async () => {
    vi.stubGlobal("createImageBitmap", vi.fn(async () => Promise.reject(new DOMException("bad", "InvalidStateError"))));
    const file = photo("image/heic");
    await expect(shrinkPhoto(file)).resolves.toBe(file);
  });
});

describe("mapWithLimit", () => {
  it("runs at most the limit at once and keeps the input order", async () => {
    let running = 0;
    let peak = 0;
    const out = await mapWithLimit([30, 10, 20, 5, 15], 3, async (ms, i) => {
      running++;
      peak = Math.max(peak, running);
      await new Promise((r) => setTimeout(r, ms));
      running--;
      return i;
    });
    expect(peak).toBe(3);
    expect(out).toEqual([0, 1, 2, 3, 4]);
  });

  it("handles an empty list", async () => {
    await expect(mapWithLimit([], 3, async () => 1)).resolves.toEqual([]);
  });
});
