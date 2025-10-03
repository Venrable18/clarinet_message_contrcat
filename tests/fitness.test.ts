// Using globals declared in tests/ambient.d.ts for vitest and simnet
import { describe, it, expect, beforeEach } from "vitest";
import {
  uintCV,
  stringAsciiCV,
  noneCV,
  someCV,
  principalCV,
} from "@stacks/transactions";

const accounts = simnet.getAccounts();
const user = accounts.get("wallet_1")!;

// determine whether the simnet environment exposes the typed helpers
// typed helper using @stacks/transactions CV constructors (always use these so args serialize correctly)
const typed = {
  uint: (n: number) => uintCV(n),
  ascii: (s: string) => stringAsciiCV(s),
  none: () => noneCV(),
  some: (v: any) => someCV(v),
  principal: (p: any) => principalCV(p),
};

const fitness = "fitness";

describe("fitness contract", () => {
  beforeEach(() => {
    expect(simnet.blockHeight).toBeDefined();
  });

  it("get-last-token-id starts at 0", () => {
    const { result } = simnet.callReadOnlyFn(fitness, "get-last-token-id", [], user);
    expect(result).toBeDefined();
    // result is a Clarity JSON shape: { type: 'ok', value: { type: 'uint', value: '0' }}
    expect(result.type).toBe("ok");
    expect(result.value.type).toBe("uint");
    expect(String(result.value.value)).toBe("0");
  });

  it("get-owner returns none for unknown token id", () => {
  const { result } = simnet.callReadOnlyFn(fitness, "get-owner", [typed.uint(1)], user);
    expect(result).toBeDefined();
    expect(result.type).toBe("ok");
    // Accept any representation containing 'none' (compact or structured)
    expect(JSON.stringify(result).toLowerCase()).toContain("none");
  });

  it("record-daily-progress succeeds first time and stores history", () => {
    const tx = simnet.callPublicFn(
      fitness,
      "record-daily-progress",
      [
        typed.uint(1000),
        typed.uint(500),
        typed.uint(30),
        typed.uint(50),
  typed.none(),
  typed.some(typed.uint(20251003)),
      ],
      user
    );

    expect(tx.result).toBeDefined();
    expect(tx.result.type).toBe("ok");

    const { result: history } = simnet.callReadOnlyFn(
      fitness,
      "get-progress-history",
      [typed.principal(user), typed.uint(20251003)],
      user
    );
    expect(history).toBeDefined();
    // history JSON contains the stored numbers — check presence of steps value
    const hs = JSON.parse(JSON.stringify(history));
    expect(JSON.stringify(hs)).toContain("1000");
  });

  it("record-daily-progress fails on duplicate entry", () => {
  const theDate = typed.some(typed.uint(20251003));
    const first = simnet.callPublicFn(
      fitness,
      "record-daily-progress",
      [
        typed.uint(10),
        typed.uint(20),
        typed.uint(5),
        typed.uint(3),
  typed.none(),
  theDate,
      ],
      user
    );
    expect(first.result).toBeDefined();
    expect(first.result.type).toBe("ok");

    const dup = simnet.callPublicFn(
      fitness,
      "record-daily-progress",
      [
        typed.uint(10),
        typed.uint(20),
        typed.uint(5),
        typed.uint(3),
  typed.none(),
  theDate,
      ],
      user
    );

    // error constant is (err u100)
    expect(dup.result).toBeDefined();
    expect(dup.result.type).toBe("err");
    // err value will be a uint string like "100" in the nested value
    // ensure the error code is present in the serialized form
    expect(JSON.stringify(dup.result)).toContain("100");
  });

  it("last-nft-id stays 0 after a single record", () => {
    const user2 = accounts.get("wallet_2")!;
    const tx = simnet.callPublicFn(
      fitness,
      "record-daily-progress",
      [
        typed.uint(1),
        typed.uint(1),
        typed.uint(1),
        typed.uint(1),
  typed.none(),
  typed.some(typed.uint(20251003)),
      ],
      user2
    );
    expect(tx.result).toBeDefined();
    expect(tx.result.type).toBe("ok");
    const { result: lastId } = simnet.callReadOnlyFn(fitness, "get-last-token-id", [], user2);
    expect(lastId).toBeDefined();
    expect(lastId.type).toBe("ok");
    expect(String(lastId.value.value)).toBe("0");
  });

  it("mints NFT to connected wallet after 7-day streak", () => {
    const wallet = accounts.get("wallet_3")!;
    // Submit 7 distinct days by passing date overrides
    for (let i = 1; i <= 7; i++) {
      // produce YYYYMMDD integers for October 2025
      const day = 20251000 + i;
      const tx = simnet.callPublicFn(
        fitness,
        "record-daily-progress",
        [
          typed.uint(100),
          typed.uint(200),
          typed.uint(20),
          typed.uint(10),
          typed.none(),
          typed.some(typed.uint(day)),
        ],
        wallet
      );
      expect(tx.result).toBeDefined();
      expect(tx.result.type).toBe("ok");
    }

    // After 7th entry, last-nft-id should be 1 and owner should be wallet
    const { result: lastId } = simnet.callReadOnlyFn(fitness, "get-last-token-id", [], wallet);
    expect(lastId).toBeDefined();
  expect(lastId.type).toBe("ok");
  expect(String(lastId.value.value)).toBe("1");

  const { result: owner } = simnet.callReadOnlyFn(fitness, "get-owner", [typed.uint(1)], wallet);
    expect(owner).toBeDefined();
    expect(owner.type).toBe("ok");
  // owner may be returned as some(address) — check that the address matches the expected wallet
  const ownerSerialized = JSON.stringify(owner).toLowerCase();
  const expectedAddr = String(wallet).toLowerCase();
  expect(ownerSerialized).toContain(expectedAddr);
  });

});
