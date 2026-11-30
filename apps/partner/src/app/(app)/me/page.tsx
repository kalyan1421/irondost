"use client";

import { LogOut, Phone, Smartphone } from "lucide-react";
import { useState } from "react";
import { Button, Card, LinkButton, Sheet, cx } from "@/components/ui";
import { useI18n } from "@/i18n/i18n-provider";
import { partnerApi } from "@/lib/api/partner-api";
import { useAuth } from "@/lib/auth/auth-provider";
import { phone, telHref, type Locale } from "@/lib/format";
import { useOnline } from "@/lib/online";
import { useSupportPhone } from "@/lib/queries";

const LANGS: Array<{ id: Locale; label: string }> = [
  { id: "en", label: "English" },
  { id: "te", label: "తెలుగు" },
];

export default function MePage() {
  const { t, lang, setLang } = useI18n();
  const { user, signOut } = useAuth();
  const supportPhone = useSupportPhone();
  const { isOnline } = useOnline();
  const [confirmOut, setConfirmOut] = useState(false);
  const [signingOut, setSigningOut] = useState(false);

  return (
    <div className="flex flex-col gap-5">
      <h1 className="font-heading text-2xl font-bold">{t.me.title}</h1>

      <Card className="flex flex-col gap-1">
        <p className="font-heading text-xl font-semibold">{user?.name ?? "—"}</p>
        <p className="text-[15px] text-muted tabular">
          {t.me.phone}: {phone(user?.phone)}
        </p>
      </Card>

      <Card className="flex flex-col gap-3">
        <h2 id="lang-label" className="text-[13px] font-semibold uppercase tracking-wide text-muted">
          {t.me.language}
        </h2>
        <div role="radiogroup" aria-labelledby="lang-label" className="grid grid-cols-2 gap-3">
          {LANGS.map((l) => (
            <button
              key={l.id}
              type="button"
              role="radio"
              aria-checked={lang === l.id}
              lang={l.id}
              onClick={() => setLang(l.id)}
              className={cx(
                "min-h-12 rounded-xl border-2 text-base font-semibold",
                lang === l.id ? "border-primary bg-primary-soft text-primary" : "border-border bg-surface text-text",
              )}
            >
              {l.label}
            </button>
          ))}
        </div>
      </Card>

      <Card className="flex flex-col gap-3">
        <h2 className="text-[13px] font-semibold uppercase tracking-wide text-muted">{t.me.support}</h2>
        <p className="text-[15px]">{t.me.supportHelp}</p>
        <LinkButton href={telHref(supportPhone)} aria-label={`${t.common.callShop} ${supportPhone}`}>
          <Phone aria-hidden className="size-5" />
          {supportPhone}
        </LinkButton>
      </Card>

      <Card className="flex gap-3">
        <Smartphone aria-hidden className="mt-0.5 size-5 shrink-0 text-primary" />
        <div className="flex flex-col gap-1">
          <h2 className="text-[15px] font-semibold">{t.me.install}</h2>
          <p className="text-[15px] text-muted">{t.me.installHelp}</p>
        </div>
      </Card>

      <Button variant="danger" onClick={() => setConfirmOut(true)}>
        <LogOut aria-hidden className="size-5" />
        {t.me.signOut}
      </Button>

      <Sheet open={confirmOut} title={t.me.signOut} description={t.me.signOutConfirm} onClose={() => setConfirmOut(false)}>
        <Button
          variant="danger"
          busy={signingOut}
          onClick={async () => {
            setSigningOut(true);
            // A signed-out phone should not keep getting job offers.
            if (isOnline) await partnerApi.setOnline(false).catch(() => {});
            await signOut();
          }}
        >
          {t.me.signOut}
        </Button>
        <Button variant="ghost" onClick={() => setConfirmOut(false)}>
          {t.common.cancel}
        </Button>
      </Sheet>
    </div>
  );
}
