"use client";

import { Info } from "lucide-react";
import { PageBody, PageHeader } from "@/components/page";
import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { CampaignHistory } from "./_components/history";
import { ComposeCampaign } from "./_components/compose";

export default function CampaignsPage() {
  return (
    <>
      <PageHeader title="Notification centre" description="Send offers, news and reminders to customers' phones, with an image and a screen to open." />
      <PageBody className="gap-5">
        <Alert>
          <Info />
          <AlertTitle>Use it sparingly</AlertTitle>
          <AlertDescription>
            One or two notifications a week is plenty. Too many and customers turn notifications off, and then order updates don’t reach them
            either. Order updates are sent automatically and don’t need this page.
          </AlertDescription>
        </Alert>
        <ComposeCampaign />
        <CampaignHistory />
      </PageBody>
    </>
  );
}
