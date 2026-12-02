"use client";

import { CheckCircle2, Home, Route as RouteIcon, UserRound } from "lucide-react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useI18n } from "@/i18n/i18n-provider";
import { cx } from "./ui";

export function BottomNav() {
  const { t } = useI18n();
  const pathname = usePathname();
  const tabs = [
    { href: "/", label: t.nav.today, Icon: Home, active: pathname === "/" || pathname.startsWith("/order") },
    { href: "/route", label: t.nav.route, Icon: RouteIcon, active: pathname.startsWith("/route") },
    { href: "/done", label: t.nav.done, Icon: CheckCircle2, active: pathname.startsWith("/done") },
    { href: "/me", label: t.nav.me, Icon: UserRound, active: pathname.startsWith("/me") },
  ];
  return (
    <nav aria-label={t.nav.label} className="pb-safe fixed inset-x-0 bottom-0 z-30 border-t border-border bg-surface">
      <ul className="mx-auto grid max-w-md grid-cols-4">
        {tabs.map(({ href, label, Icon, active }) => (
          <li key={href}>
            <Link
              href={href}
              aria-current={active ? "page" : undefined}
              className={cx(
                "flex min-h-16 flex-col items-center justify-center gap-1 text-[13px] font-semibold",
                active ? "text-primary" : "text-muted",
              )}
            >
              <Icon aria-hidden className="size-6" strokeWidth={active ? 2.5 : 2} />
              {label}
            </Link>
          </li>
        ))}
      </ul>
    </nav>
  );
}
