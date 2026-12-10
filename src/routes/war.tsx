import { createFileRoute } from "@tanstack/react-router";
import Page from "@/pages/WarPage";

export const Route = createFileRoute("/war")({
  component: Page,
  head: () => ({
    meta: [
      { title: "Space - Mine, Battle & Earn Gram" },
      { name: "description", content: "Space: mine SPACE, battle monsters, and earn Gram cryptocurrency" },
    ],
  }),
});
