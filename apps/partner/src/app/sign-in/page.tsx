"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { Banner, Button, cx } from "@/components/ui";
import { useI18n } from "@/i18n/i18n-provider";
import { useAuth } from "@/lib/auth/auth-provider";
import { describeError } from "@/lib/errors";

const MOBILE = /^[6-9]\d{9}$/;

/** "+91 98765 43210", "098765 43210" and "+919876543210" all become "9876543210". */
function toLocalMobile(input: string): string {
  const d = input.replace(/\D/g, "");
  if (d.length >= 12 && d.startsWith("91")) return d.slice(2, 12);
  if (d.length === 11 && d.startsWith("0")) return d.slice(1);
  return d.slice(0, 10);
}

const inputClass =
  "h-14 w-full rounded-xl border-2 border-border-strong bg-surface px-4 text-xl font-semibold tabular focus:border-primary";

export default function SignInPage() {
  const { t, lang, setLang } = useI18n();
  const { state, firebaseEnabled, devAuthEnabled, sendOtp, verifyOtp, devSignIn } = useAuth();
  const router = useRouter();
  const [mobile, setMobile] = useState("");
  const [code, setCode] = useState("");
  const [step, setStep] = useState<"phone" | "code">("phone");
  const [busy, setBusy] = useState(false);
  const [localError, setLocalError] = useState<string | null>(null);

  useEffect(() => {
    if (state.status === "signedIn") router.replace("/");
  }, [state.status, router]);

  const sessionError =
    state.status === "signedOut" && state.error
      ? state.error.kind === "codeWrong"
        ? t.signIn.codeWrong
        : describeError(state.error.error, t).message
      : null;
  const error = localError ?? sessionError;
  const validMobile = MOBILE.test(mobile);
  const signingIn = state.status === "loading" && (busy || step === "code");

  async function onSendCode(e: React.FormEvent) {
    e.preventDefault();
    if (!validMobile) return setLocalError(t.signIn.mobileInvalid);
    setBusy(true);
    setLocalError(null);
    try {
      await sendOtp(mobile);
      setCode("");
      setStep("code");
    } catch {
      setLocalError(t.signIn.sendFailed);
    } finally {
      setBusy(false);
    }
  }

  async function onVerify(e: React.FormEvent) {
    e.preventDefault();
    if (code.length !== 6) return;
    setBusy(true);
    setLocalError(null);
    await verifyOtp(code);
    setBusy(false);
  }

  async function onDevSignIn() {
    if (!validMobile) return setLocalError(t.signIn.mobileInvalid);
    setLocalError(null);
    await devSignIn(mobile);
  }

  return (
    <main className="mx-auto flex min-h-dvh max-w-md flex-col gap-6 px-5 py-8">
      <div className="flex items-center justify-between">
        {/* eslint-disable-next-line @next/next/no-img-element -- a static export has no image optimiser */}
        <img src="/brand/irondost-logo.svg" alt="IronDost" width={160} height={40} className="h-10 w-auto" />
        <button
          type="button"
          onClick={() => setLang(lang === "en" ? "te" : "en")}
          lang={lang === "en" ? "te" : "en"}
          className="min-h-12 rounded-xl px-3 text-base font-semibold text-primary active:bg-primary-soft"
        >
          {lang === "en" ? "తెలుగు" : "English"}
        </button>
      </div>

      <div>
        <h1 className="font-heading text-3xl font-bold">{t.signIn.title}</h1>
        <p className="mt-1 text-[15px] text-muted">{t.signIn.subtitle}</p>
      </div>

      {error ? (
        <Banner tone="danger" role="alert">
          {error}
        </Banner>
      ) : null}

      {step === "phone" ? (
        <form onSubmit={onSendCode} className="flex flex-col gap-4" noValidate>
          <div className="flex flex-col gap-2">
            <label htmlFor="mobile" className="text-[15px] font-semibold">
              {t.signIn.mobileLabel}
            </label>
            <div className="flex">
              <span className="inline-flex items-center rounded-l-xl border-2 border-r-0 border-border-strong bg-surface-soft px-3 text-xl font-semibold tabular">
                +91
              </span>
              <input
                id="mobile"
                type="tel"
                inputMode="numeric"
                autoComplete="tel-national"
                placeholder="98765 43210"
                aria-describedby="mobile-hint"
                className={cx(inputClass, "rounded-l-none")}
                value={mobile}
                onChange={(e) => setMobile(toLocalMobile(e.target.value))}
                // The only thing to do on this screen.
                autoFocus
              />
            </div>
            <p id="mobile-hint" className="text-[13px] text-muted">
              {t.signIn.mobileHint}
            </p>
          </div>
          {firebaseEnabled ? (
            <Button type="submit" size="lg" busy={busy} disabled={!validMobile}>
              {busy ? t.signIn.sending : t.signIn.sendCode}
            </Button>
          ) : null}
          {devAuthEnabled ? (
            <div className="flex flex-col gap-2 rounded-xl border-2 border-dashed border-primary/50 bg-primary-soft p-3">
              <p className="text-[13px] text-muted">{t.signIn.devTitle}</p>
              <Button variant="secondary" onClick={onDevSignIn} busy={state.status === "loading"} disabled={!validMobile}>
                {t.signIn.devButton}
              </Button>
            </div>
          ) : null}
          {!firebaseEnabled && !devAuthEnabled ? <Banner tone="danger">{t.signIn.notConfigured}</Banner> : null}
        </form>
      ) : (
        <form onSubmit={onVerify} className="flex flex-col gap-4">
          <div className="flex flex-col gap-2">
            <label htmlFor="code" className="text-[15px] font-semibold">
              {t.signIn.codeLabel}
            </label>
            <p className="text-[15px] text-muted">{t.signIn.codeSentTo(`+91 ${mobile.slice(0, 5)} ${mobile.slice(5)}`)}</p>
            <input
              id="code"
              type="text"
              inputMode="numeric"
              pattern="[0-9]*"
              autoComplete="one-time-code"
              maxLength={6}
              className={cx(inputClass, "text-center font-mono text-2xl tracking-[0.5em]")}
              value={code}
              onChange={(e) => setCode(e.target.value.replace(/\D/g, "").slice(0, 6))}
              // The partner just asked for this code.
              autoFocus
            />
          </div>
          <Button type="submit" size="lg" busy={signingIn} disabled={code.length !== 6}>
            {signingIn ? t.signIn.verifying : t.signIn.verify}
          </Button>
          <Button
            variant="ghost"
            onClick={() => {
              setStep("phone");
              setCode("");
              setLocalError(null);
            }}
          >
            {t.signIn.otherNumber}
          </Button>
        </form>
      )}
      <div id="recaptcha-container" />
    </main>
  );
}
