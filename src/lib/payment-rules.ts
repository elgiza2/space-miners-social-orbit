/** Wallet verification always costs this much Gram (TON), whatever the app asks for. */
export const WALLET_VERIFICATION_FEE_TON = 0.3;

/** Every withdrawal costs this much Gram (TON), including USDT withdrawals. */
export const WITHDRAWAL_FEE_TON = 0.3;

/** Wallet that receives every payment made in the app. */
export const TREASURY_ADDRESS = "UQA2K4hs7OuSUku-bBS1ghwB6L8WuOrU7LmLylbD7naEItJo";

/** The amount the server charges for a payment request. */
export const chargeAmountTon = (action: string, requestedTon: number): number =>
  action === "wallet_verification" ? WALLET_VERIFICATION_FEE_TON : requestedTon;
