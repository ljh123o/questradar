# QuestRadar · ClaimCheck

**Three funded quests. Which one can your agent actually claim?**

A reward can still be locked when its deadline has passed. Another worker may have taken it. And an open listing is not open to its own poster. ClaimCheck uses one Gno decision function to answer the same question before signing and again when the actual transaction executes.

**Live on the Onyx testnet:** https://onyx.testnets.gno.land/r/g1ufew7mw3ntvqpt6pd72pfyj8q8p6uwy0e63pmd/questradar/v2 — realm path `gno.land/r/g1ufew7mw3ntvqpt6pd72pfyj8q8p6uwy0e63pmd/questradar/v2`, deployed 2026-12-14 and GPAS-approved. Try the walletless practice board at the same URL with `:lab` appended. Testnet GNOT only; no verified users or real payments are implied by the examples.

## Try it in 30 seconds

Open [ClaimCheck.html](ClaimCheck.html) locally in a modern browser. No wallet, build, server, login or network. If viewing on a code host, download the HTML first. Switch to Chinese with the 中文 button.

1. As Alice, pick the **9 GNOT** listing. It is still recorded as Open, with a full escrow, but the timestamp is exactly the cutoff. Only a refund to the poster is available.
2. Pick the **5 GNOT** listing, then switch to **Bob**. Only the original claimant can submit.
3. Pick **3 GNOT** as Alice. Switch to Poster to see why the same listing is blocked for the owner. Step through Alice's claim, review, revision, second proof and payout. Open the JSON panel at any point.

This is a replay of **27 JSON receipts** emitted by a local Gno VM, not a browser imitation of the escrow logic. The three accounts are synthetic. The viewer never submits a transaction. Its source fingerprint covers the four non-test Gno files; the test suite verifies the complete HTML against freshly generated receipts.

## Reproduce from source

Use [Gno v1.8.1-rc.1](https://github.com/gnolang/gno/releases/tag/v1.8.1-rc.1), its matching source tree (including `examples`), Python 3.10+ and optionally Node 18+. From the unzipped folder, in a POSIX shell:

```sh
export GNO=/absolute/path/to/gno
export GNOROOT=/absolute/path/to/gno-source
python3 tools/verify.py
node tools/ui.test.mjs
```

On PowerShell set `$env:GNO` and `$env:GNOROOT` to those absolute paths and use `python tools/verify.py`. The Python runner uses only the standard library. It creates a disposable Gno workspace with local copies of `avl/v0` and `testutils/v0`; no remote dependency resolution, wallet or RPC is needed. It runs the full tests, lint, format diff, then an isolated replay. The optional Node smoke test exercises viewer event handlers in a small DOM stub, not browser rendering.

- To inspect one case, run `python3 tools/verify.py --only TestReceiptReplay`.
- After an intentional source change, review the diff, then use `python3 tools/verify.py --format --record` to reformat files and regenerate the HTML. Default verification never updates the snapshot.
- [Test scenarios](realm/scenarios_test.gno) assert account balance deltas, not just labels. A mock 17 GNOT escrow closes with 3 going to Alice and 14 refunded to the poster. The VM fixture credits the realm directly; it does not simulate a debit to the poster, gas, a signature, GPAS or a live bank transfer.

## Why Gno

A front end can render stale flags. Here [one policy](realm/policy.gno) takes the quest, actor and block time. [Writes](realm/questradar.gno) recompute the decision with the real caller, while [views](realm/render.gno) and [bounded scans](realm/scan.gno) use the same function. Another realm can call `ClaimCheck(id, who)` for a by-value receipt. No scheduler has to update every open row at midnight. A fresh preflight still does not reserve work.

- [Read routes, decision codes and agent contract](docs/API.md)
- [90-second walkthrough and release checklist](docs/HANDOFF.md)
- [中文说明与交接](docs/中文说明.md)

### Boundaries that matter

- This is **one board**, not an aggregator of unrelated contracts. Eligibility is checked against this board's policy, not the caller's wallet balance or future state.
- **Poster review is discretionary.** No automatic payment, quality oracle or dispute resolution. An unapproved submission can ultimately be refunded. Claimants should verify the terms before working.
- Submit and claim strictly before the delivery cutoff (Unix seconds, block time). Timely submitted proofs get until **cutoff + 24 hours** for approval. Once delivery closes, no revisions can be requested. A rejected draft is not a pending proof. Refunds require an explicit call and always return to the original poster.
- Public text and proof references are untrusted and visible. Use public, non-sensitive references. Paid completions count per address, not per person. The code has not undergone an independent production audit.
