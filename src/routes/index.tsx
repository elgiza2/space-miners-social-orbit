import { createFileRoute } from "@tanstack/react-router";
import Page from "@/pages/MiningPage";

export const Route = createFileRoute("/")({
  component: Page,
  head: () => ({
    meta: [
      { title: "Space - Mine, Battle & Earn Gram" },
      { name: "description", content: "Space: mine SPACE, battle monsters, and earn Gram cryptocurrency" },
    ],
  }),
});
