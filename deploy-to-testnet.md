# Deploying `fitness` to Hiro Testnet

This guide shows three safe deployment flows and the exact code snippets to use for each. Picks:

- Option A — Self-contained contract (recommended): trait defined inline in `contracts/fitness.clar`. Deploy directly.
- Option B — Separate trait contract: deploy `nft-trait` first, then deploy `fitness` referencing the deployed trait principal (multi-contract flow).
- Option C — Local testing with Clarinet (how to mirror names and test locally before testnet deploy).

NOTE: You should deploy whichever flow matches your needs. For a first deployment, Option A avoids cross-contract dependencies and is recommended.

---

## Option A — Self-contained contract (recommended)

What it is
- The `nft-trait` is defined inside `contracts/fitness.clar` using `define-trait` and your contract implements the trait functions. The contract is self-contained and requires no external trait module at deploy time.

Why use it
- Simple: a single artifact to deploy to testnet.
- Avoids principal-binding steps.

How to deploy (Hiro Explorer web UI)
1. Open https://explorer.hiro.so/ (Testnet) and connect your Hiro Wallet.
2. Go to the "Contracts" or "Deploy Contract" area and paste the contents of `contracts/fitness.clar` into the source field.
3. Use the contract name `fitness` (or the name you prefer) in the form.
4. Submit the deploy transaction via your wallet. Wait for confirmation.

How to deploy (command-line / programmatic)
- If you use a deployment tool or script (Stacks CLI / Hiro deploy action) paste the same file contents and use the contract name `fitness`.

SIP-009 / trait notes
- No further binding required — the trait is defined inline. Wallets and services looking for SIP-009 functions will find them on the deployed contract.

---

## Option B — Separate trait contract (multi-contract flow)

What it is
- Deploy `nft-trait` as its own contract first, note its on-chain principal (ST... address + contract name). Then deploy `fitness` configured to `use-trait`/`impl-trait` referring to that principal.

When to use this
- When you want a single canonical trait module shared across multiple NFT contracts.

Steps
1. Prepare `contracts/nft-trait.clar` containing only the trait definition, for example (minimal):

```clarity
(define-trait nft-trait
  (
    (transfer (uint principal principal) (response bool uint))
    (get-last-token-id () (response uint uint))
    (get-token-uri (uint) (response (optional (string-utf8 256)) uint))
    (get-owner (uint) (response (optional principal) uint))
  ))
```

2. Deploy `nft-trait.clar` first (via Hiro Explorer or your deployment tool). After the transaction confirms, note the deployed contract principal. It looks like `ST2.../nft-trait` (principal + contract name).

3. Update `contracts/fitness` source to reference the trait. Replace `<DEPLOYED_TRAIT_PRINCIPAL>` with the actual principal (no angle brackets).

Example (top of `fitness` when using an external trait):

```clarity
;; import the trait from the deployed contract principal
(use-trait nft-trait <DEPLOYED_TRAIT_PRINCIPAL>.nft-trait)

;; declare that this contract implements the imported trait
(impl-trait nft-trait)
```

Notes on exact syntax
- `use-trait <alias> <principal>.<contract-name>.<trait-name>` imports the trait under alias `<alias>`.
- `impl-trait <alias>` instructs the compiler to verify the contract implements the trait.

4. Deploy `fitness` (with trait `use-trait`/`impl-trait`) using the same contract name you intend to use on testnet.

5. Verify the functions `get-owner`, `get-token-uri`, `get-last-token-id`, and `transfer` exist and behave correctly.

---

## Option C — Local testing with Clarinet (mirror testnet names locally)

Why
- Make local tests match deployment by using the same contract name and by publishing any trait module you plan to deploy separately.

How (Clarinet)
1. In `Clarinet.toml`, set the contract name and path explicitly. We already set:

```toml
[contracts.fitness]
path = 'contracts/fitness.clar'
clarity_version = 3
epoch = '3.2'
name = 'fitness'
```

2. If you plan to deploy a separate `nft-trait` contract on testnet, add it to `Clarinet.toml` under `[contracts]` with the same name you'll use on testnet so local publishing order is correct.

3. Run local checks and tests:

```bash
npx clarinet check
npx vitest run
```

This ensures your local simulation uses the same contract names and will reveal linking errors before live deployment.

---

## Replacement / binding steps (after deploying trait on testnet)

If you deployed `nft-trait` first:

1. Get the deployed principal from the transaction details or block explorer. It will look like `ST<...>.<contract-name>`.
2. Edit `contracts/fitness` locally to replace the placeholder in your `use-trait` line. Example:

```clarity
;; before replacement (placeholder):
(use-trait nft-trait <DEPLOYED_TRAIT_PRINCIPAL>.nft-trait)

;; after replacement (real principal):
(use-trait nft-trait ST2..ABCD.nft-trait)
(impl-trait nft-trait)
```

3. Re-run `clarinet check` locally to ensure the binding compiles.
4. Deploy the updated `fitness` contract to testnet.

---

## Quick checklist before deploying to testnet

- [ ] Confirm `fitness.clar` compiles locally: `npx clarinet check`.
- [ ] Run unit tests: `npx vitest run`.
- [ ] If using separate trait: deploy `nft-trait` first and note its principal.
- [ ] Update `fitness` `use-trait` line with the principal and `clarinet check` again.
- [ ] Use Hiro Explorer or your deploy script to publish `fitness`.

---

If you want, I can:

- Add a small deploy script (example using a CLI you prefer) for automated deployment.
- Replace the placeholder principal in `contracts/fitness-external-trait.clar` with a real principal once you have deployed `nft-trait` and re-run local checks.

---

Keep me posted which flow you want to use on testnet and I will prepare the exact artifact and replacement steps for you.
