"use client";

import { useQuery, useQueryClient } from "@tanstack/react-query";
import { Send, Smartphone, Users } from "lucide-react";
import { useDeferredValue, useMemo, useRef, useState } from "react";
import { ConfirmDialog } from "@/components/confirm-dialog";
import { FormField } from "@/components/form-field";
import { ImageUpload } from "@/components/image-upload";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { RadioGroup, RadioGroupItem } from "@/components/ui/radio-group";
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select";
import { Textarea } from "@/components/ui/textarea";
import { Alert, AlertDescription } from "@/components/ui/alert";
import { api, ApiError, explainErrors, unwrap } from "@/lib/api/client";
import { useApiMutation } from "@/lib/api/mutation";
import type { CampaignAudience } from "@/lib/api/types";
import { dateTime } from "@/lib/format";
import { isImageUrl, wholeNumber } from "@/lib/validation";
import { fromIstInput, toIstInput } from "../../promotions/_components/promotion-meta";
import { AUDIENCES, LINK_PRESETS, isCampaignLink, parsePincodes, type LinkPreset } from "./audience";
import { PhonePreview } from "./phone-preview";

const TITLE_MAX = 65;
const BODY_MAX = 240;

const TOO_EARLY = "Pick a time at least a minute from now.";

/** A scheduled time must be at least a minute ahead when it is sent. */
function isTooEarly(iso: string | null): boolean {
  return iso !== null && Date.parse(iso) < Date.now() + 60_000;
}

/**
 * The request may have reached the server even though no answer came back (no connection, or the free server's
 * gateway timing out), so the notification may already be going out.
 */
function outcomeUnknown(err: unknown): boolean {
  return err instanceof ApiError && (err.status === 0 || err.status === 502 || err.status === 504);
}

export function ComposeCampaign() {
  const queryClient = useQueryClient();
  const [title, setTitle] = useState("");
  const [body, setBody] = useState("");
  const [imageUrl, setImageUrl] = useState("");
  const [preset, setPreset] = useState<LinkPreset>("/catalogue");
  const [customLink, setCustomLink] = useState("");
  const [audience, setAudience] = useState<CampaignAudience>("ALL");
  const [pincodesRaw, setPincodesRaw] = useState("");
  const [daysRaw, setDaysRaw] = useState("30");
  const [when, setWhen] = useState<"now" | "later">("now");
  // The time is typed and shown in IST, whatever the browser's time zone.
  const [at, setAt] = useState(() => toIstInput(new Date(Date.now() + 60 * 60 * 1000).toISOString()));
  const [testPhone, setTestPhone] = useState("");
  const [submitted, setSubmitted] = useState(false);
  const [confirming, setConfirming] = useState(false);
  const [tooEarly, setTooEarly] = useState<string | null>(null);
  // Set when a send failed without an answer: it may have gone out, so check the list before sending again.
  const [maybeSent, setMaybeSent] = useState(false);

  const t = title.trim();
  const b = body.trim();
  const image = imageUrl.trim();
  const link = preset === "custom" ? customLink.trim() : (LINK_PRESETS.find((p) => p.value === preset)?.link ?? null);
  const pincodes = parsePincodes(pincodesRaw);
  const days = wholeNumber(daysRaw);
  const scheduledAt = when === "later" ? fromIstInput(at) : null;

  const errors = {
    title: !t ? "Add a short title." : t.length > TITLE_MAX ? `Keep it to ${TITLE_MAX} characters so it isn't cut off.` : null,
    body: !b ? "Write the message." : b.length > BODY_MAX ? `Keep it to ${BODY_MAX} characters.` : null,
    image: image && !isImageUrl(image) ? "Upload an image, or paste a link that starts with https://" : null,
    link: preset === "custom" && (!link || !isCampaignLink(link)) ? "Enter an app screen such as /offers, or a link starting with https://" : null,
    pincodes: audience === "AREA" && !pincodes ? "Enter one or more 6-digit PIN codes, separated by commas." : null,
    days: audience === "INACTIVE" && (!days || days < 1) ? "Enter a number of days, 1 or more." : null,
    at: when === "later" && scheduledAt === null ? "Pick a date and time." : tooEarly,
  };
  const valid = Object.values(errors).every((e) => !e);
  const show = (k: keyof typeof errors, touched: boolean) => (submitted || touched ? errors[k] : null);

  // The audience the count is for. Deferred, so typing PIN codes doesn't fire a request per keystroke.
  const spec = useMemo(
    () =>
      audience === "AREA"
        ? pincodes
          ? { audience, pincodes }
          : null
        : audience === "INACTIVE"
          ? days
            ? { audience, inactiveDays: days }
            : null
          : { audience },
    // eslint-disable-next-line react-hooks/exhaustive-deps -- pincodes is a fresh array each render; its text is the key
    [audience, pincodesRaw, days],
  );
  const deferredSpec = useDeferredValue(spec);
  const count = useQuery({
    queryKey: ["campaign-audience", deferredSpec],
    queryFn: () => unwrap(api.POST("/v1/admin/campaigns/audience-count", { body: deferredSpec! })),
    enabled: deferredSpec !== null,
  });

  const payload = () => ({
    title: t,
    body: b,
    imageUrl: image || null,
    link,
    audience,
    ...(audience === "AREA" ? { pincodes: pincodes ?? [] } : {}),
    ...(audience === "INACTIVE" ? { inactiveDays: days ?? 30 } : {}),
  });

  const test = useApiMutation(
    () => unwrap(api.POST("/v1/admin/campaigns/test", { body: { ...payload(), phone: testPhone.trim() } })),
    {
      success: (r) =>
        r.delivered
          ? "Test sent. Check that phone."
          : r.devices === 0
            ? "Saved to their inbox, but that phone hasn't turned on notifications in the app."
            : "Saved to their inbox, but the push was refused by their phone.",
    },
  );

  // One id per notification, reused when the same content is sent again: the server returns the campaign it already
  // created for that id instead of sending twice. Changed content gets a new id, so an edit is never swallowed.
  const attempt = useRef<{ content: string; id: string } | null>(null);
  function requestIdFor(content: string): string {
    if (attempt.current?.content !== content) attempt.current = { content, id: crypto.randomUUID() };
    return attempt.current.id;
  }
  const send = useApiMutation(
    () => {
      const body = { ...payload(), scheduledAt };
      return explainErrors(unwrap(api.POST("/v1/admin/campaigns", { body: { ...body, clientRequestId: requestIdFor(JSON.stringify(body)) } })), {
        SCHEDULE_IN_PAST: TOO_EARLY,
      });
    },
    {
      invalidate: [["campaigns"]],
      success: (c) => (c.status === "SCHEDULED" ? "Scheduled. You can cancel it below until it goes out." : "Sending now. Progress shows below."),
      onSuccess: () => {
        setTitle("");
        setBody("");
        setImageUrl("");
        setSubmitted(false);
        setMaybeSent(false);
        attempt.current = null;
      },
    },
  );

  function submit(e: React.FormEvent) {
    e.preventDefault();
    setSubmitted(true);
    // Checked on submit, not while rendering: "now" keeps moving.
    const early = when === "later" && isTooEarly(scheduledAt);
    setTooEarly(early ? TOO_EARLY : null);
    if (valid && !early) setConfirming(true);
  }

  async function confirmSend() {
    // The dialog may have been open for a while: check the time again.
    if (when === "later" && isTooEarly(scheduledAt)) {
      setTooEarly(TOO_EARLY);
      setConfirming(false);
      return;
    }
    try {
      await send.mutateAsync(undefined);
    } catch (err) {
      if (err instanceof ApiError && err.code === "SCHEDULE_IN_PAST") {
        setTooEarly(TOO_EARLY);
        setConfirming(false);
        return;
      }
      if (outcomeUnknown(err)) {
        setMaybeSent(true);
        setConfirming(false);
        await queryClient.invalidateQueries({ queryKey: ["campaigns"] });
        return;
      }
      throw err;
    }
  }

  const reach = count.data?.reachable;
  const audienceLabel = AUDIENCES.find((a) => a.value === audience)?.label ?? audience;

  return (
    <Card>
      <CardHeader>
        <CardTitle>New notification</CardTitle>
        <CardDescription>
          Goes to customers’ phones as a push, and into the Notifications inbox in the app. Use it for offers, news and reminders.
        </CardDescription>
      </CardHeader>
      <CardContent>
        <div className="grid gap-8 xl:grid-cols-[minmax(0,1fr)_300px]">
          <form id="campaign-form" className="grid gap-5" onSubmit={submit} noValidate>
            <FormField id="c-title" label="Title" hint={`${t.length}/${TITLE_MAX}. Short and specific works best.`} error={show("title", title !== "")}>
              {(p) => <Input {...p} value={title} maxLength={TITLE_MAX + 10} placeholder="e.g. Free pickup & delivery this week" onChange={(e) => setTitle(e.target.value)} />}
            </FormField>
            <FormField id="c-body" label="Message" hint={`${b.length}/${BODY_MAX}`} error={show("body", body !== "")}>
              {(p) => (
                <Textarea
                  {...p}
                  rows={3}
                  value={body}
                  maxLength={BODY_MAX + 20}
                  placeholder="e.g. First 200 homes in LB Nagar get free pickup and delivery till 31 Dec. Book in 2 taps."
                  onChange={(e) => setBody(e.target.value)}
                />
              )}
            </FormField>
            <FormField id="c-image" label="Image (optional)" hint="Shown large on Android and as an attachment on iPhone. Wide images (2:1) look best." error={show("image", imageUrl !== "")}>
              {(p) => <ImageUpload {...p} purpose="promotion" aspect="wide" value={imageUrl} onChange={setImageUrl} alt="Notification image" />}
            </FormField>
            <div className="grid gap-3 sm:grid-cols-2">
              <FormField id="c-link" label="When tapped, open">
                {(p) => (
                  <Select value={preset} onValueChange={(v) => setPreset(v as LinkPreset)}>
                    <SelectTrigger {...p} className="w-full">
                      <SelectValue />
                    </SelectTrigger>
                    <SelectContent>
                      {LINK_PRESETS.map((o) => (
                        <SelectItem key={o.value} value={o.value}>
                          {o.label}
                        </SelectItem>
                      ))}
                    </SelectContent>
                  </Select>
                )}
              </FormField>
              {preset === "custom" ? (
                <FormField id="c-custom-link" label="Screen or link" hint="e.g. /orders or https://irondost.in/get" error={show("link", customLink !== "")}>
                  {(p) => <Input {...p} value={customLink} spellCheck={false} onChange={(e) => setCustomLink(e.target.value)} />}
                </FormField>
              ) : null}
            </div>

            <fieldset className="grid gap-3">
              <legend className="mb-1 text-sm font-medium">Send to</legend>
              <RadioGroup value={audience} onValueChange={(v) => setAudience(v as CampaignAudience)} className="grid gap-2 sm:grid-cols-2">
                {AUDIENCES.map((a) => (
                  <Label key={a.value} htmlFor={`aud-${a.value}`} className="flex cursor-pointer items-start gap-3 rounded-lg border p-3 font-normal has-[[data-state=checked]]:border-primary has-[[data-state=checked]]:bg-primary/5">
                    <RadioGroupItem id={`aud-${a.value}`} value={a.value} className="mt-0.5" />
                    <span className="grid gap-0.5">
                      <span className="font-medium">{a.label}</span>
                      <span className="text-xs text-muted-foreground">{a.hint}</span>
                    </span>
                  </Label>
                ))}
              </RadioGroup>
              {audience === "AREA" ? (
                <FormField id="c-pins" label="PIN codes" hint="Separate with commas, e.g. 500074, 500070, 500035" error={show("pincodes", pincodesRaw !== "")}>
                  {(p) => <Input {...p} value={pincodesRaw} inputMode="numeric" onChange={(e) => setPincodesRaw(e.target.value)} />}
                </FormField>
              ) : null}
              {audience === "INACTIVE" ? (
                <FormField id="c-days" label="No order in the last … days" error={show("days", true)}>
                  {(p) => <Input {...p} className="tabular w-28" inputMode="numeric" value={daysRaw} onChange={(e) => setDaysRaw(e.target.value)} />}
                </FormField>
              ) : null}
              <p className="flex items-center gap-2 rounded-md bg-muted px-3 py-2 text-sm" aria-live="polite">
                <Users className="size-4 text-muted-foreground" aria-hidden />
                {spec === null ? (
                  <span className="text-muted-foreground">Finish the audience details to see who it reaches.</span>
                ) : count.isError ? (
                  <span className="text-destructive">Couldn’t count the audience.</span>
                ) : !count.data ? (
                  <span className="text-muted-foreground">Counting…</span>
                ) : (
                  <span>
                    <b className="tabular">{count.data.reachable}</b> of <span className="tabular">{count.data.customers}</span> matching customers will get the push.
                    {count.data.customers > count.data.reachable ? " The rest only see it in their inbox when they open the app." : ""}
                  </span>
                )}
              </p>
            </fieldset>

            <fieldset className="grid gap-3">
              <legend className="mb-1 text-sm font-medium">When</legend>
              <RadioGroup value={when} onValueChange={(v) => setWhen(v as "now" | "later")} className="flex flex-wrap gap-4">
                <div className="flex items-center gap-2">
                  <RadioGroupItem id="when-now" value="now" />
                  <Label htmlFor="when-now" className="font-normal">Send now</Label>
                </div>
                <div className="flex items-center gap-2">
                  <RadioGroupItem id="when-later" value="later" />
                  <Label htmlFor="when-later" className="font-normal">Schedule</Label>
                </div>
              </RadioGroup>
              {when === "later" ? (
                <FormField id="c-at" label="Send at (IST)" hint="Customers respond best between 7–9 AM and 6–8 PM." error={show("at", true)}>
                  {(p) => <Input {...p} type="datetime-local" className="w-60" value={at} onChange={(e) => {
                    setAt(e.target.value);
                    setTooEarly(null);
                  }} />}
                </FormField>
              ) : null}
            </fieldset>

            <div className="grid gap-2 rounded-lg border border-dashed p-3">
              <Label htmlFor="c-test">Send a test first (recommended)</Label>
              <div className="flex flex-wrap gap-2">
                <Input id="c-test" className="w-52" inputMode="tel" placeholder="Customer mobile number" value={testPhone} onChange={(e) => setTestPhone(e.target.value)} />
                <Button
                  type="button"
                  variant="outline"
                  disabled={test.isPending || !valid || testPhone.trim().length < 10}
                  onClick={() => test.mutate(undefined)}
                >
                  <Smartphone /> Send test
                </Button>
              </div>
              <p className="text-xs text-muted-foreground">The number must belong to a customer account with the IronDost app. Only that phone gets it.</p>
            </div>

            {maybeSent ? (
              <Alert variant="destructive">
                <AlertDescription>
                  The connection dropped before the server answered, so this notification may already be going out. Check “Sent and
                  scheduled” below. Sending it again unchanged is safe: if the first attempt got through, it is not sent twice.
                </AlertDescription>
              </Alert>
            ) : null}
            <div className="flex flex-wrap items-center gap-3 border-t pt-4">
              <Button type="submit" disabled={send.isPending}>
                <Send /> {when === "later" ? "Schedule notification" : "Send notification"}
              </Button>
              {submitted && !valid ? <span className="text-sm text-destructive">Fix the highlighted fields first.</span> : null}
            </div>
          </form>

          <div className="grid max-w-[300px] content-start gap-2 xl:sticky xl:top-4">
            <span className="text-sm font-medium">Preview</span>
            <PhonePreview title={t} body={b} imageUrl={image && isImageUrl(image) ? image : null} />
          </div>
        </div>
      </CardContent>
      <ConfirmDialog
        open={confirming}
        onOpenChange={setConfirming}
        title={when === "later" ? "Schedule this notification?" : "Send this notification now?"}
        confirmLabel={when === "later" ? "Schedule" : `Send${reach !== undefined ? ` to ${reach}` : ""}`}
        description={
          <>
            “{t}” goes to <b>{audienceLabel}</b>
            {reach !== undefined ? <> ({reach} with notifications on)</> : null}
            {scheduledAt ? <> at {dateTime(scheduledAt)} IST</> : null}. A sent notification can’t be taken back.
            {maybeSent ? (
              <>
                {" "}
                <b>The last attempt may already have gone out. Unchanged, it is not sent twice; if you edited it, this is a new notification.</b>
              </>
            ) : null}
          </>
        }
        onConfirm={confirmSend}
      />
    </Card>
  );
}
