type Handler = (req: Request) => Response | Promise<Response>;

const load = async (name: string): Promise<Handler | null> => {
  switch (name) {
    case "create-ton-payment-intent":
      return (await import("./create-ton-payment-intent.server")).handler;
    case "verify-ton-transaction":
      return (await import("./verify-ton-transaction.server")).handler;
    case "tonconnect-manifest":
      return (await import("./tonconnect-manifest.server")).handler;
    case "ai-smart-offer":
      return (await import("./ai-smart-offer.server")).handler;
    case "ai-chat":
      return (await import("./ai-chat.server")).handler;
    case "ai-media":
      return (await import("./ai-media.server")).handler;
    case "ai-subscription":
      return (await import("./ai-subscription.server")).handler;
    case "ai-deapi":
      return (await import("./ai-deapi.server")).handler;
    case "generate-nft":
      return (await import("./generate-nft.server")).handler;
    case "telegram-bot":
      return (await import("./telegram-bot.server")).handler;
    case "battle-bots":
      return (await import("./battle-bots.server")).handler;
    case "channel-poster":
      return (await import("./channel-poster.server")).handler;
    case "send-notifications":
      return (await import("./send-notifications.server")).handler;
    default:
      return null;
  }
};

/** Functions the mini app calls directly from the browser. */
export const PUBLIC_FUNCTIONS = new Set([
  "create-ton-payment-intent",
  "verify-ton-transaction",
  "tonconnect-manifest",
  "ai-smart-offer",
  "ai-chat",
  "ai-media",
  "ai-subscription",
  "ai-deapi",
  "generate-nft",
  "telegram-bot",
]);

/** Functions only scheduled jobs may run. */
export const CRON_FUNCTIONS = new Set(["battle-bots", "channel-poster", "send-notifications", "telegram-bot"]);

export const runFunction = async (name: string, req: Request): Promise<Response> => {
  const handler = await load(name);
  if (!handler) return new Response("Not found", { status: 404 });
  return handler(req);
};

/** Same secret Telegram sends in X-Telegram-Bot-Api-Secret-Token, derived from the bot token. */
export const telegramWebhookSecret = async (botToken: string): Promise<string> => {
  const { createHash } = await import("node:crypto");
  return createHash("sha256").update(`telegram-webhook:${botToken}`).digest("base64url");
};
