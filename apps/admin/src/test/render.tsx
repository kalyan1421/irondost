import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { render, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { toast, Toaster } from "sonner";

const clients = new Set<QueryClient>();

/** Renders inside a fresh query client (no retries, so API errors surface at once) with the toast host. */
export function renderWithApi(ui: React.ReactElement) {
  const queryClient = new QueryClient({
    defaultOptions: { queries: { retry: false, gcTime: Infinity }, mutations: { retry: false } },
  });
  clients.add(queryClient);
  const user = userEvent.setup();
  const result = render(
    <QueryClientProvider client={queryClient}>
      {ui}
      <Toaster />
    </QueryClientProvider>,
  );
  return { ...result, user, queryClient };
}

/**
 * Lets requests a test left running finish before the next test starts, so their toasts
 * (sonner keeps one global store) cannot show up in the next test's screen.
 */
export async function settleApi(): Promise<void> {
  for (const client of clients) {
    await waitFor(() => {
      if (client.isMutating() > 0 || client.isFetching() > 0) throw new Error("still busy");
    });
    client.clear();
  }
  clients.clear();
  toast.dismiss();
}
