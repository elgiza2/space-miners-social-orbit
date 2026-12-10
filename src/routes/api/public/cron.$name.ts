import { createFileRoute } from "@tanstack/react-router";
import { authenticateCronRequest } from "@/integrations/supabase/cron-auth";

// pg_cron in the database calls with a token derived from the bot token (stored in the DB vault).
async function dbCronAllowed(request: Request): Promise<boolean> {
  const bot = process.env.TELEGRAM_BOT_TOKEN;
  const token = /^Bearer (\S+)$/.exec(request.headers.get("authorization") ?? "")?.[1];
  if (!bot || !token) return false;
  const { createHash, timingSafeEqual } = await import("node:crypto");
  const h = (v: string) => createHash("sha256").update(v).digest();
  return timingSafeEqual(h(token), h(createHash("sha256").update(`db-cron:${bot}`).digest("hex")));
}

export const Route = createFileRoute("/api/public/cron/$name")({
  server: {
    handlers: {
      POST: async ({ request, params }) => {
        if (!(await dbCronAllowed(request))) {
          const denied = await authenticateCronRequest(request);
          if (denied) return denied;
        }
        const { CRON_FUNCTIONS, runFunction } = await import("@/lib/edge/registry.server");
        if (!CRON_FUNCTIONS.has(params.name)) return new Response("Not found", { status: 404 });
        return runFunction(params.name, request);
      },
    },
  },
});
