import { createFileRoute } from "@tanstack/react-router";

export const Route = createFileRoute("/api/public/telegram/webhook")({
  server: {
    handlers: {
      POST: async ({ request }) => {
        const token = process.env["TELEGRAM_BOT_TOKEN"];
        if (!token) return new Response("Bot not configured", { status: 500 });
        const { runFunction, telegramWebhookSecret } = await import("@/lib/edge/registry.server");
        const { timingSafeEqual } = await import("node:crypto");
        const expected = Buffer.from(await telegramWebhookSecret(token));
        const actual = Buffer.from(request.headers.get("X-Telegram-Bot-Api-Secret-Token") ?? "");
        if (expected.length !== actual.length || !timingSafeEqual(expected, actual)) {
          return new Response("Unauthorized", { status: 401 });
        }
        const body = (await request.clone().json().catch(() => null)) as Record<string, unknown> | null;
        // Telegram updates never carry a task; tasks belong to the cron route.
        if (!body || "task" in body || "action" in body) return Response.json({ ok: true, ignored: true });
        return runFunction("telegram-bot", request);
      },
    },
  },
});
