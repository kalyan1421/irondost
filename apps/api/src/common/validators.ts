import { registerDecorator, type ValidationOptions } from 'class-validator';

let uploadsBaseUrl: string | null = null;

/** Set once from the validated config, so links to our own uploads are accepted. */
export function setUploadsBaseUrl(url: string): void {
  uploadsBaseUrl = url.replace(/\/$/, '');
}

/**
 * An image link the apps can load: any https:// URL, or a file stored by our
 * own uploader (STORAGE_PUBLIC_BASE_URL, which is plain http on a dev machine).
 */
export function isImageUrl(value: unknown): boolean {
  if (typeof value !== 'string' || value.length > 2048) return false;
  if (uploadsBaseUrl && value.startsWith(`${uploadsBaseUrl}/`)) return true;
  try {
    const url = new URL(value);
    return url.protocol === 'https:' && url.hostname.includes('.');
  } catch {
    return false;
  }
}

export function IsImageUrl(options?: ValidationOptions): PropertyDecorator {
  return (target, propertyName) =>
    registerDecorator({
      name: 'isImageUrl',
      target: target.constructor,
      propertyName: String(propertyName),
      options: { message: `${String(propertyName)} must be an https:// link or an uploaded image`, ...options },
      validator: { validate: isImageUrl },
    });
}

/** Characters as Postgres char_length counts them (code points), so an emoji counts once, not twice as in String.length. */
export function codePointLength(value: string): number {
  return [...value].length;
}

/** Like MaxLength, but counted the way the database CHECK counts (code points). */
export function MaxCodePoints(max: number, options?: ValidationOptions): PropertyDecorator {
  return (target, propertyName) =>
    registerDecorator({
      name: 'maxCodePoints',
      target: target.constructor,
      propertyName: String(propertyName),
      constraints: [max],
      options: { message: `${String(propertyName)} must be at most ${max} characters`, ...options },
      validator: { validate: (value: unknown) => typeof value !== 'string' || codePointLength(value) <= max },
    });
}
