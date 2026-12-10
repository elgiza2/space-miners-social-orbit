import { chargeAmountTon, TREASURY_ADDRESS, WITHDRAWAL_FEE_TON } from "@/lib/payment-rules";

describe("payment rules", () => {
  it("charges exactly 0.3 Gram for wallet verification, even if a different amount is requested", () => {
    expect(chargeAmountTon("wallet_verification", 30)).toBe(0.3);
    expect(chargeAmountTon("wallet_verification", 0.01)).toBe(0.3);
  });
  it("charges exactly 0.3 Gram for every withdrawal", () => {
    expect(WITHDRAWAL_FEE_TON).toBe(0.3);
  });
  it("charges the requested amount for other payments", () => {
    expect(chargeAmountTon("deposit", 5)).toBe(5);
  });
  it("sends payments to the owner's wallet", () => {
    expect(TREASURY_ADDRESS).toBe("UQA2K4hs7OuSUku-bBS1ghwB6L8WuOrU7LmLylbD7naEItJo");
  });
});
