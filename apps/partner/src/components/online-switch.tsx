"use client";

import { useI18n } from "@/i18n/i18n-provider";
import { describeError } from "@/lib/errors";
import { useOnline } from "@/lib/online";
import { cx } from "./ui";

/** The big Online / Offline switch at the top of Today. The whole row is the touch target. */
export function OnlineSwitch() {
  const { t } = useI18n();
  const { isOnline, switching, switchError, setOnline } = useOnline();
  return (
    <div className="flex flex-col gap-2">
      <button
        type="button"
        role="switch"
        aria-checked={isOnline}
        aria-label={t.online.toggleLabel}
        disabled={switching}
        onClick={() => setOnline(!isOnline)}
        className={cx(
          "flex min-h-20 w-full items-center justify-between gap-4 rounded-2xl px-5 text-left transition-colors disabled:opacity-80",
          isOnline ? "bg-success text-white" : "border-2 border-border-strong bg-surface text-text",
        )}
      >
        <span className="flex flex-col">
          <span className="font-heading text-2xl font-bold">{isOnline ? t.online.online : t.online.offline}</span>
          <span className={cx("text-[15px]", isOnline ? "text-white/90" : "text-muted")}>
            {isOnline ? t.online.onlineHint : t.online.offlineHint}
          </span>
        </span>
        <span
          aria-hidden
          className={cx(
            "relative h-9 w-16 shrink-0 rounded-full transition-colors",
            isOnline ? "bg-white/30" : "bg-surface-soft",
          )}
        >
          <span
            className={cx(
              "absolute top-1 size-7 rounded-full shadow transition-all",
              isOnline ? "left-8 bg-white" : "left-1 bg-border-strong",
            )}
          />
        </span>
      </button>
      {switchError ? (
        <p role="alert" className="px-1 text-[15px] font-medium text-danger">
          {describeError(switchError, t).message}
        </p>
      ) : null}
    </div>
  );
}
