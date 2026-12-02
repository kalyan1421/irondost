/**
 * Shrinks camera photos on the device before upload. A phone photo is often 4000 px and 3–8 MB; the API stores
 * pickup photos far smaller anyway, so sending the full file only costs time on a slow connection.
 */

export const MAX_PHOTO_EDGE = 1600;
export const PHOTO_JPEG_QUALITY = 0.82;

/** The size that fits within `maxEdge` on the long side, keeping the aspect ratio. Never enlarges. */
export function fitWithin(width: number, height: number, maxEdge: number = MAX_PHOTO_EDGE): { width: number; height: number } {
  const long = Math.max(width, height);
  if (long <= maxEdge || long === 0) return { width, height };
  const scale = maxEdge / long;
  return { width: Math.max(1, Math.round(width * scale)), height: Math.max(1, Math.round(height * scale)) };
}

interface Decoded {
  source: CanvasImageSource;
  width: number;
  height: number;
  close: () => void;
}

async function decode(file: Blob): Promise<Decoded> {
  if (typeof createImageBitmap === "function") {
    // from-image: honour the EXIF rotation so portrait photos stay upright.
    const bitmap = await createImageBitmap(file, { imageOrientation: "from-image" });
    return { source: bitmap, width: bitmap.width, height: bitmap.height, close: () => bitmap.close() };
  }
  const url = URL.createObjectURL(file);
  try {
    const img = new Image();
    img.src = url;
    await img.decode();
    return { source: img, width: img.naturalWidth, height: img.naturalHeight, close: () => {} };
  } finally {
    URL.revokeObjectURL(url);
  }
}

function jpegName(name: string): string {
  return `${name.replace(/\.[^./\\]+$/, "") || "photo"}.jpg`;
}

/**
 * Returns the photo as a JPEG at most `maxEdge` px on its long side. A photo already small enough, one the browser
 * cannot decode (the API still checks it), or one that would not get smaller is returned unchanged.
 */
export async function shrinkPhoto(
  file: File,
  { maxEdge = MAX_PHOTO_EDGE, quality = PHOTO_JPEG_QUALITY }: { maxEdge?: number; quality?: number } = {},
): Promise<File> {
  let decoded: Decoded;
  try {
    decoded = await decode(file);
  } catch {
    return file;
  }
  try {
    const size = fitWithin(decoded.width, decoded.height, maxEdge);
    const alreadySmall = size.width === decoded.width && size.height === decoded.height;
    if (alreadySmall && file.type === "image/jpeg") return file;

    const canvas = document.createElement("canvas");
    canvas.width = size.width;
    canvas.height = size.height;
    const ctx = canvas.getContext("2d");
    if (!ctx) return file;
    ctx.drawImage(decoded.source, 0, 0, size.width, size.height);
    const blob = await new Promise<Blob | null>((resolve) => canvas.toBlob(resolve, "image/jpeg", quality));
    if (!blob || (alreadySmall && blob.size >= file.size)) return file;
    return new File([blob], jpegName(file.name), { type: "image/jpeg", lastModified: file.lastModified });
  } catch {
    return file;
  } finally {
    decoded.close();
  }
}

/** Runs `fn` over `items` with at most `limit` running at once. Results keep the input order. */
export async function mapWithLimit<T, R>(items: readonly T[], limit: number, fn: (item: T, index: number) => Promise<R>): Promise<R[]> {
  const results = new Array<R>(items.length);
  let next = 0;
  async function worker() {
    while (next < items.length) {
      const index = next++;
      results[index] = await fn(items[index], index);
    }
  }
  await Promise.all(Array.from({ length: Math.min(Math.max(1, limit), items.length) }, worker));
  return results;
}
