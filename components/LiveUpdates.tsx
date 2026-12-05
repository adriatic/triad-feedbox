"use client";
import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { createPoller, LIVE_PAUSED_TEXT } from "@/lib/live/poller";
import { CHANGES_PATH } from "@/lib/live/words";

/** Asks the Feedbox server (never Supabase) for the board's change marker. */
async function fetchMarker(): Promise<string> {
  const response = await fetch(CHANGES_PATH, { cache: "no-store", headers: { Accept: "application/json" } });
  if (!response.ok) throw new Error(`GET ${CHANGES_PATH} answered ${response.status}`);
  const body: unknown = await response.json();
  const marker = (body as { marker?: unknown } | null)?.marker;
  if (typeof marker !== "string" || marker === "") throw new Error(`GET ${CHANGES_PATH} sent no marker`);
  return marker;
}

/**
 * Live updates for an owner (task LU1), mounted by the header on the board and
 * on Messages. While the tab is visible it asks for the change marker every 5
 * seconds (lib/live/poller.ts); when the marker changes it calls
 * router.refresh(), which renders the page's server parts again and keeps
 * what is typed in a box and the scroll position. A single failed request
 * shows nothing; after several in a row, one quiet line, gone when they work
 * again.
 *
 * Task LU2: drawnMarker is the marker the server read when it drew the page.
 * The first answer is compared with it, so a change made after the page was
 * drawn and before the first answer (for example in a tab opened in the
 * background) shows at that first answer, not only after the next change. Only
 * the value at mount is used: a refresh draws the page again, but the poller
 * already holds the latest answer.
 */
export function LiveUpdates({ drawnMarker = null }: { drawnMarker?: string | null }) {
  const router = useRouter();
  const [paused, setPaused] = useState(false);
  const [firstMarker] = useState(drawnMarker);

  useEffect(() => {
    const poller = createPoller({
      fetchMarker,
      drawnMarker: firstMarker,
      onChange: () => router.refresh(),
      onPausedChange: setPaused,
      isVisible: () => document.visibilityState === "visible",
    });
    const onVisibility = () => poller.visibilityChanged();
    document.addEventListener("visibilitychange", onVisibility);
    poller.start();
    return () => {
      document.removeEventListener("visibilitychange", onVisibility);
      poller.stop();
    };
  }, [router, firstMarker]);

  if (!paused) return null;
  return (
    <p className="live-paused" role="status" data-testid="live-paused">
      {LIVE_PAUSED_TEXT}
    </p>
  );
}
