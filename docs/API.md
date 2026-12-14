# Read before acting

Use the actual deployed realm path, not the development module. This document shows relative suffixes. The local HTML is a static replay; these routes belong to the Gno realm.

| Append to realm URL | Purpose |
| --- | --- |
| `:lab` | Walletless three-quest challenge. Fixed synthetic fixtures. |
| `:lab/worker/3` · `:labapi/worker/3` | Human / JSON for sample 3. Roles: worker, poster, peer. |
| `:q/ID` | Recorded state, title, proof reference, deadlines, poster and worker. |
| `:check/ID/ADDRESS` · `:api/ID/ADDRESS` | Personal decision, human / machine. |
| `:mine/head/ADDRESS` · `:scan/head/ADDRESS` | Newest eight or fewer inspected entries, human / machine. |
| `:scan/BEFORE/ADDRESS` | Continue from the exclusive ID in `before`; the empty string means done. |
| `:page/1` | Next generic board page; display paging is offset-based. For automation use the exclusive cursor above. |

`ID` and `BEFORE` are canonical nonnegative decimal strings (cursor > 0). Use a valid Gno address. Browser pages render Markdown; for raw responses use the **read-only** [vm/qrender query](https://docs.gno.land/users/interact-with-gnokey/), after independently confirming the actual public realm and network:

```sh
gnokey query vm/qrender --data "${REALM}:scan/head/${ACTOR}" -remote "$RPC"
gnokey query vm/qrender --data "${REALM}:api/${QUEST_ID}/${ACTOR}" -remote "$RPC"
```

No key, signature or send is needed. Do not substitute an untrusted path or operate on a sample receipt. A scan is intentionally capped at eight **inspections**. It may have zero claimable entries even when later pages have some. Insertions at the head cannot shift the next cursor. Each page is a fresh snapshot; states may change between pages.

## Receipt contract

`schema=claimcheck/1`. The normal `:api` route marks `sample=false` even in local VM tests: the bit distinguishes the synthetic **lab route** only. It does not attest that a receipt is live, signed or on a particular network. Always bind data to the trusted chain, path, block and actor you queried. An empty or mismatched response means stop, not ready. Treat RPC output as a snapshot, not a permanent certificate.

- `state`: stored state. `code`: present-tense outcome for this address. A stale Open record may return REFUND_DUE. Only READY and `can_claim=true` qualify to consider a claim.
- `next` and `alternate` are names of actions allowed by role and time if arguments and coin envelope are valid. Empty means none. The result is not an authorization token.
- `reward_ugnot` and `locked_ugnot`: decimal strings, 1 GNOT = 1,000,000 ugnot. Locked is the quest's accounting obligation, not an independently attested bank balance. The payout also checks actual realm funds.
- `height`, `as_of`, `deadline`, `review_end`: observed block height and Unix seconds; `review_end` applies only to a submitted proof. `poster` is the reviewer. `worker` is empty until claimed. `revisions` counts requested changes. `auto_pay` is false.
- Scan envelope `claimcheck/scan/1`: `can_claim_count`, `before`, `rows`. Machine output excludes uncontrolled task titles, descriptions and proof strings. Read those separately as data.
- Errors include BAD_ADDRESS, NOT_FOUND and BAD_REQUEST. A malformed response may lack ordinary fields. Do not proceed.

| Code | What the actor can do |
| --- | --- |
| READY | ClaimQuest; the first included eligible transaction wins. |
| OWN_POST | CancelQuest while still open. |
| TAKEN | No further claim. |
| YOURS | SubmitProof before the cutoff. |
| IN_REVIEW | Only the poster can ApproveAndPay; RejectProof is possible only before delivery closes. |
| REFUND_DUE | Anyone may initiate ExpireRefund; funds always return to the poster. |
| PAID / REFUNDED | Terminal. |

## Write interface for review

PostQuest(title, description, deadlineUnix) uses the direct caller's attached native reward, minimum 1,000 ugnot. Only a direct user origin may post. Title, description, proof reference: 100, 1,000, 500 bytes respectively. Other calls take no coins; ClaimQuest, ApproveAndPay, RejectProof, CancelQuest and ExpireRefund take an ID. SubmitProof takes an ID and a nonblank proof reference. The board checks presence and length, not content or URL reachability. No tokens are moved by the local viewer or by the read routes.
