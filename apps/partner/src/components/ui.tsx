"use client";

import { Loader2 } from "lucide-react";
import { forwardRef, useEffect, useId, useRef } from "react";

export function cx(...parts: Array<string | false | null | undefined>): string {
  return parts.filter(Boolean).join(" ");
}

type Variant = "primary" | "secondary" | "danger" | "ghost" | "success";

const VARIANTS: Record<Variant, string> = {
  primary: "bg-primary text-on-primary active:bg-primary-pressed disabled:bg-border-strong",
  secondary: "border-2 border-primary bg-surface text-primary active:bg-primary-soft disabled:border-border disabled:text-muted",
  danger: "border-2 border-danger bg-surface text-danger active:bg-danger-soft disabled:border-border disabled:text-muted",
  success: "bg-success text-white active:brightness-95 disabled:bg-border-strong",
  ghost: "bg-transparent text-primary active:bg-primary-soft disabled:text-muted",
};

type ButtonProps = React.ButtonHTMLAttributes<HTMLButtonElement> & {
  variant?: Variant;
  /** "lg" is the one big next-step button: 64px tall. Every size is at least 48px, above the 44px minimum. */
  size?: "md" | "lg";
  busy?: boolean;
};

export const Button = forwardRef<HTMLButtonElement, ButtonProps>(function Button(
  { variant = "primary", size = "md", busy, disabled, className, children, type = "button", ...rest },
  ref,
) {
  return (
    <button
      ref={ref}
      type={type}
      disabled={disabled || busy}
      aria-busy={busy || undefined}
      className={cx(
        "inline-flex w-full select-none items-center justify-center gap-2 rounded-xl px-4 font-semibold transition-colors disabled:cursor-not-allowed",
        size === "lg" ? "min-h-16 text-lg" : "min-h-12 text-base",
        VARIANTS[variant],
        className,
      )}
      {...rest}
    >
      {busy ? <Loader2 aria-hidden className="size-5 animate-spin" /> : null}
      {children}
    </button>
  );
});

/** A link styled as a button (tel:, maps). */
export function LinkButton({
  variant = "secondary",
  className,
  children,
  ...rest
}: React.AnchorHTMLAttributes<HTMLAnchorElement> & { variant?: Variant }) {
  return (
    <a
      className={cx(
        "inline-flex min-h-12 w-full select-none items-center justify-center gap-2 rounded-xl px-4 text-base font-semibold",
        VARIANTS[variant],
        className,
      )}
      {...rest}
    >
      {children}
    </a>
  );
}

export function Card({ className, children, ...rest }: React.HTMLAttributes<HTMLDivElement>) {
  return (
    <div className={cx("rounded-2xl border border-border bg-surface p-4", className)} {...rest}>
      {children}
    </div>
  );
}

export function Badge({ tone = "neutral", children }: { tone?: "neutral" | "offer" | "success" | "warning" | "primary"; children: React.ReactNode }) {
  const tones = {
    neutral: "bg-surface-soft text-text",
    offer: "bg-offer text-on-offer",
    success: "bg-success-soft text-success",
    warning: "bg-warning-soft text-warning",
    primary: "bg-primary-soft text-primary",
  };
  return <span className={cx("inline-flex items-center rounded-full px-2.5 py-0.5 text-[13px] font-semibold", tones[tone])}>{children}</span>;
}

export function Banner({
  tone = "warning",
  children,
  role = "status",
}: {
  tone?: "warning" | "danger" | "info" | "success";
  children: React.ReactNode;
  role?: "status" | "alert";
}) {
  const tones = {
    warning: "bg-warning-soft text-warning border-warning/30",
    danger: "bg-danger-soft text-danger border-danger/30",
    info: "bg-primary-soft text-primary border-primary/20",
    success: "bg-success-soft text-success border-success/30",
  };
  return (
    <div role={role} className={cx("rounded-xl border px-4 py-3 text-[15px] font-medium leading-snug", tones[tone])}>
      {children}
    </div>
  );
}

export function Spinner({ label }: { label: string }) {
  return (
    <div role="status" className="flex items-center justify-center gap-2 py-10 text-muted">
      <Loader2 aria-hidden className="size-5 animate-spin" />
      <span>{label}</span>
    </div>
  );
}

export function SectionTitle({ children, count }: { children: React.ReactNode; count?: number }) {
  return (
    <h2 className="flex items-center gap-2 px-1 font-heading text-xl font-semibold">
      {children}
      {count !== undefined ? (
        <span className="rounded-full bg-surface-soft px-2 text-sm font-semibold text-muted tabular">{count}</span>
      ) : null}
    </h2>
  );
}

/**
 * A bottom sheet / dialog for confirmations. Traps nothing fancy: focus moves to the first button and Escape closes,
 * which is enough for a phone. `children` holds the actions.
 */
export function Sheet({
  open,
  title,
  description,
  onClose,
  children,
}: {
  open: boolean;
  title: string;
  description?: React.ReactNode;
  onClose: () => void;
  children: React.ReactNode;
}) {
  const titleId = useId();
  const panel = useRef<HTMLDivElement>(null);
  const closeRef = useRef(onClose);
  useEffect(() => {
    closeRef.current = onClose;
  });

  // Focus moves in when the sheet opens or its title changes (a new step), not on every render.
  useEffect(() => {
    if (!open) return;
    const first = panel.current?.querySelector<HTMLElement>("input:not([disabled]), button:not([disabled])");
    first?.focus();
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") closeRef.current();
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open, title]);

  if (!open) return null;
  return (
    <div className="fixed inset-0 z-50 flex items-end justify-center bg-scrim sm:items-center" onClick={onClose}>
      <div
        ref={panel}
        role="dialog"
        aria-modal="true"
        aria-labelledby={titleId}
        className="pb-safe w-full max-w-md rounded-t-3xl bg-surface p-5 shadow-xl sm:rounded-3xl"
        onClick={(e) => e.stopPropagation()}
      >
        <h2 id={titleId} className="font-heading text-xl font-semibold">
          {title}
        </h2>
        {description ? <div className="mt-2 text-[15px] text-muted">{description}</div> : null}
        <div className="mt-5 flex flex-col gap-3">{children}</div>
      </div>
    </div>
  );
}
