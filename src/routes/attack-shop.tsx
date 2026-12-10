import { createFileRoute } from "@tanstack/react-router";
import Page from "@/pages/AttackShopPage";

export const Route = createFileRoute("/attack-shop")({
  component: Page,
  head: () => ({
    meta: [
      { title: "Space - Mine, Battle & Earn Gram" },
      { name: "description", content: "Space: mine SPACE, battle monsters, and earn Gram cryptocurrency" },
    ],
  }),
});
