import { getApps, initializeApp, type FirebaseApp } from "firebase/app";
import { getAuth, type Auth } from "firebase/auth";

// The same Firebase project as the admin and the customer app: one phone number is one account everywhere, and the
// API decides from the number's role which app it may sign in to.
const config = {
  apiKey: process.env.NEXT_PUBLIC_FIREBASE_API_KEY,
  authDomain: process.env.NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN,
  projectId: process.env.NEXT_PUBLIC_FIREBASE_PROJECT_ID,
  appId: process.env.NEXT_PUBLIC_FIREBASE_APP_ID,
};

export const firebaseEnabled = Boolean(config.apiKey && config.authDomain && config.projectId);

/** Local development without Firebase: sign in as any registered partner phone. Never enable in production. */
export const devAuthEnabled = process.env.NEXT_PUBLIC_AUTH_DEV_BYPASS === "true";

let app: FirebaseApp | null = null;

/**
 * Firebase Auth for the browser. Its default persistence (IndexedDB) keeps the partner signed in on this phone until
 * they sign out.
 */
export function firebaseAuth(): Auth | null {
  if (!firebaseEnabled || typeof window === "undefined") return null;
  app ??= getApps()[0] ?? initializeApp(config);
  return getAuth(app);
}
