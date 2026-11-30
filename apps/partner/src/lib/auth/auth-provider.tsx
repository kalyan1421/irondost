"use client";

import { useQueryClient } from "@tanstack/react-query";
import {
  onAuthStateChanged,
  RecaptchaVerifier,
  signInWithPhoneNumber,
  signOut as firebaseSignOut,
  type ConfirmationResult,
} from "firebase/auth";
import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from "react";
import { ApiError, setTokenProvider } from "@/lib/api/client";
import { partnerApi } from "@/lib/api/partner-api";
import type { User } from "@/lib/api/types";
import { devAuthEnabled, firebaseAuth, firebaseEnabled } from "./firebase";

/** Why the partner is on the sign-in screen: a wrong SMS code, or the API refused the session (NOT_REGISTERED …). */
export type SignInError = { kind: "codeWrong" } | { kind: "api"; error: unknown };

type AuthState =
  | { status: "loading" }
  | { status: "signedOut"; error?: SignInError }
  | { status: "signedIn"; user: User };

interface AuthContextValue {
  state: AuthState;
  user: User | null;
  firebaseEnabled: boolean;
  devAuthEnabled: boolean;
  /** Sends an SMS code to a 10-digit Indian mobile number. */
  sendOtp: (mobile: string) => Promise<void>;
  verifyOtp: (code: string) => Promise<void>;
  devSignIn: (mobile: string) => Promise<void>;
  signOut: () => Promise<void>;
}

const AuthContext = createContext<AuthContextValue | null>(null);
const DEV_KEY = "irondost.partner.devPhone";

function readDevPhone(): string | null {
  try {
    return devAuthEnabled ? window.localStorage.getItem(DEV_KEY) : null;
  } catch {
    return null;
  }
}

/**
 * Firebase phone sign-in, then POST /v1/auth/session { app: "PARTNER" }. The API refuses numbers that are not active
 * delivery partners (NOT_REGISTERED, WRONG_APP, ACCOUNT_DISABLED); the partner is signed out of Firebase again so
 * the next attempt starts clean.
 */
export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [state, setState] = useState<AuthState>({ status: "loading" });
  const confirmation = useRef<ConfirmationResult | null>(null);
  const verifier = useRef<RecaptchaVerifier | null>(null);
  const queryClient = useQueryClient();

  /** Registers this partner with the API. Resolves to the resulting auth state; never throws. */
  const openSession = useCallback(async (): Promise<AuthState> => {
    try {
      const user = await partnerApi.startSession();
      return { status: "signedIn", user };
    } catch (error) {
      try {
        window.localStorage.removeItem(DEV_KEY);
      } catch {}
      const auth = firebaseAuth();
      if (auth?.currentUser) await firebaseSignOut(auth);
      setTokenProvider(async () => null);
      return { status: "signedOut", error: { kind: "api", error } };
    }
  }, []);

  // Restore a session on load: a saved dev sign-in, or Firebase's persisted user.
  useEffect(() => {
    let active = true;
    const apply = (next: AuthState) => {
      if (active) setState(next);
    };
    const devPhone = readDevPhone();
    const auth = firebaseAuth();
    let unsubscribe: (() => void) | undefined;

    if (devPhone) {
      setTokenProvider(async () => `dev:${devPhone}`);
      void openSession().then(apply);
    } else if (auth) {
      unsubscribe = onAuthStateChanged(auth, (fbUser) => {
        if (!fbUser) {
          setTokenProvider(async () => null);
          setState((s) => (s.status === "signedOut" ? s : { status: "signedOut" }));
          return;
        }
        setTokenProvider(() => fbUser.getIdToken());
        void openSession().then(apply);
      });
    } else {
      void Promise.resolve<AuthState>({ status: "signedOut" }).then(apply);
    }
    return () => {
      active = false;
      unsubscribe?.();
    };
  }, [openSession]);

  const signOut = useCallback(async () => {
    try {
      window.localStorage.removeItem(DEV_KEY);
    } catch {}
    const auth = firebaseAuth();
    if (auth?.currentUser) await firebaseSignOut(auth);
    setTokenProvider(async () => null);
    queryClient.clear();
    setState({ status: "signedOut" });
  }, [queryClient]);

  // An expired or revoked session anywhere in the app sends the partner back to sign-in.
  useEffect(() => {
    return queryClient.getQueryCache().subscribe((event) => {
      const err = event.query.state.error;
      if (event.type === "updated" && err instanceof ApiError && err.status === 401) void signOut();
    });
  }, [queryClient, signOut]);

  const sendOtp = useCallback(async (mobile: string) => {
    const auth = firebaseAuth();
    if (!auth) throw new Error("Phone sign-in is not configured");
    verifier.current ??= new RecaptchaVerifier(auth, "recaptcha-container", { size: "invisible" });
    try {
      confirmation.current = await signInWithPhoneNumber(auth, `+91${mobile}`, verifier.current);
    } catch (err) {
      // A used reCAPTCHA cannot be reused; start fresh on the next try.
      verifier.current.clear();
      verifier.current = null;
      throw err;
    }
  }, []);

  const verifyOtp = useCallback(async (code: string) => {
    if (!confirmation.current) {
      setState({ status: "signedOut", error: { kind: "codeWrong" } });
      return;
    }
    setState({ status: "loading" });
    try {
      await confirmation.current.confirm(code);
      // onAuthStateChanged takes it from here and starts the API session.
    } catch {
      setState({ status: "signedOut", error: { kind: "codeWrong" } });
    }
  }, []);

  const devSignIn = useCallback(
    async (mobile: string) => {
      if (!devAuthEnabled) throw new Error("Dev sign-in is disabled");
      try {
        window.localStorage.setItem(DEV_KEY, mobile);
      } catch {}
      setTokenProvider(async () => `dev:${mobile}`);
      setState({ status: "loading" });
      setState(await openSession());
    },
    [openSession],
  );

  const value = useMemo<AuthContextValue>(
    () => ({
      state,
      user: state.status === "signedIn" ? state.user : null,
      firebaseEnabled,
      devAuthEnabled,
      sendOtp,
      verifyOtp,
      devSignIn,
      signOut,
    }),
    [state, sendOtp, verifyOtp, devSignIn, signOut],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error("useAuth must be used inside AuthProvider");
  return ctx;
}
