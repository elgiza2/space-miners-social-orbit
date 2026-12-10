import { createFileRoute } from "@tanstack/react-router";
import { authenticateCronRequest } from "@/integrations/supabase/cron-auth";

export const Route = createFileRoute("/api/public/cron/$name")({
  server: {
    handlers: {
      POST: async ({ request, params }) => {
        const denied = await authenticateCronRequest(request);
        if (denied) return denied;
        const { CRON_FUNCTIONS, runFunction } = await import("@/lib/edge/registry.server");
        if (!CRON_FUNCTIONS.has(params.name)) return new Response("Not found", { status: 404 });
        return runFunction(params.name, request);
      },
    },
  },
});
