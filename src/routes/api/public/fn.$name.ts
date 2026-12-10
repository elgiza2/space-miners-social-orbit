import { createFileRoute } from "@tanstack/react-router";
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};

const handle = async (request: Request, name: string): Promise<Response> => {
  const { PUBLIC_FUNCTIONS, runFunction } = await import("@/lib/edge/registry.server");
  if (!PUBLIC_FUNCTIONS.has(name)) return new Response("Not found", { status: 404, headers: corsHeaders });
  if (request.method === "OPTIONS") return new Response(null, { headers: corsHeaders });

  return runFunction(name, request);
};

export const Route = createFileRoute("/api/public/fn/$name")({
  server: {
    handlers: {
      GET: ({ request, params }) => handle(request, params.name),
      POST: ({ request, params }) => handle(request, params.name),
      OPTIONS: ({ request, params }) => handle(request, params.name),
    },
  },
});
