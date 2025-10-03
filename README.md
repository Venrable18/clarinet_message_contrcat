# Fitness Contract (clarinet_message_contrcat)

This repository contains a Clarity smart contract (`contracts/fitness.clar`) that records daily fitness progress for users and mints an NFT achievement after a user completes a 7-day streak. The project includes tests (`tests/fitness.test.ts`) that run against Clarinet's simnet using the Clarinet SDK and `vitest`.

## Architecture Overview

- Contract: `contracts/fitness.clar`
  - Implements a local SIP-009 NFT trait (`nft-trait.clar`) via `impl-trait`.
  - Data structures:
    - `user-daily-progress` (map): keyed by `{ user: principal, date: (string-ascii 10) }`; stores `{ steps, calories, active-time }`.
    - `user-nutrition` (map): keyed by `{ user, date }`; stores `{ protein, total-calories }`.
    - `user-streaks` (map): keyed by `principal`, value `uint` for current streak count.
    - `user-challenges` (map): keyed by `principal`, value `bool` for challenge enrollment.
    - `fitness-achievement-nft`: non-fungible token for achievements.
    - `last-nft-id`: data-var to track the last issued NFT id.
  - Public functions:
    - `record-daily-progress`: accepts steps, calories, active time, protein, optional challenge flag, and an optional date `(string-ascii 10)`. Records progress, nutrition, updates streaks, and mints an NFT on the 7th submission.
    - `transfer`: transfers an NFT after checking ownership and tx-sender equivalence.
  - Read-only functions (SIP-009): `get-last-token-id`, `get-token-uri`, `get-owner`.

## Safety & Defensive Checks

- Defensive checks were added to reduce "use of potentially unchecked data" warnings from Clarinet:
  - Date validation: ensures date string length is exactly 10 characters (expected format `YYYY-MM-DD`), and not empty. Use production oracles or tighter validation for real deployments.
  - `transfer`: ensures token owner exists before calling `nft-transfer?`, unwraps safely, and asserts `nft-transfer?` returned success.
  - `record-daily-progress`: double-checks duplicate entries before `map-set` and enforces error constants on invalid inputs.

## Error Constants

The contract exports explicit error constants for easier mapping in frontends and tests:
- `ERR-DUPLICATE-ENTRY` (err u100)
- `ERR-INVALID-STEPS` (err u101)
- `ERR-INVALID-CALORIES` (err u102)
- `ERR-INVALID-ACTIVE-TIME` (err u103)
- `ERR-INVALID-PROTEIN` (err u104)
- `ERR-NFT-MINT-FAILED` (err u105)
- `ERR-INVALID-CHALLENGE` (err u106)
- `ERR-OWNER-ONLY` (err u107)
- `ERR-NOT-TOKEN-OWNER` (err u108)
- `ERR-INVALID-DATE` (err u109)

## Tests

- `tests/fitness.test.ts` contains Vitest tests that use the Clarinet test harness via `@hirosystems/clarinet-sdk`.
- To ensure consistent serialization of Clarity CVs across environments, tests construct arguments using `@stacks/transactions` CV constructors (e.g., `uintCV`, `stringAsciiCV`, `noneCV`, `someCV`, `principalCV`). This keeps the test code robust against environment differences in `simnet.typed`.

## How to run

1. Install dependencies:

```bash
npm install
```

2. Run contract checks:

```bash
clarinet check
```

3. Run tests:

```bash
npm test
```

## Next improvements

- Validate consecutive-day streaks correctly (currently simplified to increment per submission). Implement a real date comparison (use oracle or block timestamp mapping) to detect consecutive days.
- Replace the hardcoded `get-current-date` with an oracle or a robust on-chain time approximation.
- Add metadata URIs for NFTs with on-chain/off-chain storage and integrate with an indexing layer.

## Notes

- Clarinet may emit warnings about unchecked data if values derived from public input are used directly. Defensive checks were added, but further auditing may be required for production.

---

If you'd like, I can implement a proper consecutive-day streak check and update tests accordingly.