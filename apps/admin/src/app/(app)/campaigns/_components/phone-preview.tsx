/* eslint-disable @next/next/no-img-element -- an uploaded image of any host, shown as the phone would show it */
import { Bell } from "lucide-react";

/** Roughly how the push looks on a phone's lock screen, so staff can check length and image before sending. */
export function PhonePreview({ title, body, imageUrl }: { title: string; body: string; imageUrl: string | null }) {
  return (
    <div className="rounded-[2rem] border-4 border-foreground/80 bg-gradient-to-b from-sky-900 to-slate-900 p-3 shadow-sm" aria-label="Notification preview">
      <div className="mb-6 mt-2 text-center text-3xl font-light text-white/90 tabular">9:41</div>
      <div className="overflow-hidden rounded-2xl bg-white/90 text-slate-900 shadow backdrop-blur">
        <div className="flex items-center gap-2 px-3 pt-2.5 text-[11px] uppercase tracking-wide text-slate-500">
          <Bell className="size-3" aria-hidden /> IronDost · now
        </div>
        <div className="px-3 pb-3 pt-1">
          <div className="line-clamp-1 text-sm font-semibold">{title || "Notification title"}</div>
          <div className="line-clamp-3 text-[13px] leading-snug text-slate-700">{body || "Your message appears here."}</div>
        </div>
        {imageUrl ? <img src={imageUrl} alt="" className="aspect-[2/1] w-full object-cover" /> : null}
      </div>
      <div className="h-24" />
    </div>
  );
}
