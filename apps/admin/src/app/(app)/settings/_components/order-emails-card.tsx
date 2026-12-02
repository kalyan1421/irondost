"use client";

import { useQueryClient } from "@tanstack/react-query";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Switch } from "@/components/ui/switch";
import { Textarea } from "@/components/ui/textarea";
import { api, errorMessage, unwrap } from "@/lib/api/client";
import { useApiMutation } from "@/lib/api/mutation";
import type { BusinessSettings } from "@/lib/api/types";

const PLACEHOLDERS = ["{orderNumber}", "{total}", "{customerName}", "{area}", "{pickupSlot}"];
const MAX_RECIPIENTS = 10;
const MAX_SUBJECT = 120;

/** One address per line (commas work too); trimmed, lower-cased, blanks and repeats dropped. The API checks them again. */
export function parseRecipients(text: string): string[] {
  return [
    ...new Set(
      text
        .split(/[\n,;]+/)
        .map((s) => s.trim().toLowerCase())
        .filter(Boolean),
    ),
  ];
}

/**
 * Settings → Order emails: the team gets an email (sent through Resend) for every new order. On/off, who gets it and the
 * subject. Saved on its own, apart from the other settings.
 */
export function OrderEmailsCard({ settings, canEdit }: { settings: BusinessSettings; canEdit: boolean }) {
  const queryClient = useQueryClient();
  const [enabled, setEnabled] = useState(settings.orderEmailEnabled);
  const [recipientsText, setRecipientsText] = useState(settings.orderEmailRecipients.join("\n"));
  const [subject, setSubject] = useState(settings.orderEmailSubject);

  const recipients = parseRecipients(recipientsText);
  const save = useApiMutation(
    () =>
      unwrap(
        api.PATCH("/v1/admin/settings", {
          body: { orderEmailEnabled: enabled, orderEmailRecipients: recipients, orderEmailSubject: subject.trim() },
        }),
      ),
    {
      success: "Order emails saved",
      onSuccess: (data) => {
        queryClient.setQueryData(["settings"], data);
        setEnabled(data.orderEmailEnabled);
        setRecipientsText(data.orderEmailRecipients.join("\n"));
        setSubject(data.orderEmailSubject);
      },
    },
  );

  const dirty =
    enabled !== settings.orderEmailEnabled ||
    subject.trim() !== settings.orderEmailSubject ||
    recipients.join("\n") !== settings.orderEmailRecipients.join("\n");
  const tooMany = recipients.length > MAX_RECIPIENTS;
  const badSubject = subject.trim().length === 0 || subject.trim().length > MAX_SUBJECT;
  const noRecipients = enabled && recipients.length === 0;

  const reset = () => {
    setEnabled(settings.orderEmailEnabled);
    setRecipientsText(settings.orderEmailRecipients.join("\n"));
    setSubject(settings.orderEmailSubject);
    save.reset();
  };

  return (
    <Card className="max-w-4xl">
      <CardHeader>
        <CardTitle className="text-base">Order emails</CardTitle>
        <CardDescription>Email the team as soon as a customer places an order, with the order, customer, pickup and items.</CardDescription>
      </CardHeader>
      <CardContent className="grid gap-5">
        {!settings.orderEmailConfigured ? (
          <p role="note" className="rounded-md border border-amber-300 bg-amber-50 px-3 py-2 text-sm text-amber-900 dark:border-amber-800 dark:bg-amber-950 dark:text-amber-200">
            Emails won&apos;t send until the Resend key and sender are set on the server.
          </p>
        ) : null}
        <fieldset disabled={!canEdit || save.isPending} className="grid gap-5">
          <legend className="sr-only">Order emails</legend>
          <div className="flex items-start justify-between gap-4 rounded-lg border p-3">
            <div className="grid gap-0.5">
              <Label htmlFor="order-email-enabled">Send order emails</Label>
              <p id="order-email-enabled-hint" className="text-xs text-muted-foreground">
                One email per new order, to every address below.
              </p>
            </div>
            <Switch id="order-email-enabled" aria-describedby="order-email-enabled-hint" checked={enabled} onCheckedChange={setEnabled} />
          </div>

          <div className="grid max-w-xl gap-1.5">
            <Label htmlFor="order-email-recipients">Recipients</Label>
            <Textarea
              id="order-email-recipients"
              aria-describedby="order-email-recipients-hint"
              aria-invalid={tooMany || noRecipients || undefined}
              rows={4}
              value={recipientsText}
              placeholder={"orders@example.com\nowner@example.com"}
              onChange={(e) => setRecipientsText(e.target.value)}
            />
            <p id="order-email-recipients-hint" className={tooMany || noRecipients ? "text-xs text-destructive" : "text-xs text-muted-foreground"}>
              {tooMany
                ? `Up to ${MAX_RECIPIENTS} addresses (${recipients.length} now).`
                : noRecipients
                  ? "Add at least one address, or turn order emails off."
                  : `One email address per line, up to ${MAX_RECIPIENTS}.`}
            </p>
          </div>

          <div className="grid max-w-xl gap-1.5">
            <Label htmlFor="order-email-subject">Subject</Label>
            <Input
              id="order-email-subject"
              aria-describedby="order-email-subject-hint"
              aria-invalid={badSubject || undefined}
              maxLength={MAX_SUBJECT}
              value={subject}
              onChange={(e) => setSubject(e.target.value)}
            />
            <p id="order-email-subject-hint" className="text-xs text-muted-foreground">
              You can use {PLACEHOLDERS.map((p, i) => (
                <span key={p}>
                  {i > 0 ? " " : null}
                  <code className="rounded bg-muted px-1">{p}</code>
                </span>
              ))}
              . Up to {MAX_SUBJECT} characters.
            </p>
          </div>

          {save.isError ? (
            <p role="alert" className="text-sm text-destructive">
              {errorMessage(save.error)}
            </p>
          ) : null}
        </fieldset>
      </CardContent>
      {canEdit ? (
        <CardFooter className="justify-end gap-3">
          <Button type="button" variant="ghost" disabled={!dirty || save.isPending} onClick={reset}>
            Discard
          </Button>
          <Button type="button" disabled={!dirty || tooMany || badSubject || noRecipients || save.isPending} onClick={() => save.mutate()}>
            {save.isPending ? "Saving…" : "Save order emails"}
          </Button>
        </CardFooter>
      ) : null}
    </Card>
  );
}
