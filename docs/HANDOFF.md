# Showing and releasing ClaimCheck

## 90-second walkthrough

| Time | Screen and action | Narration |
| --- | --- | --- |
| 0–10 s | Open the offline replay with Alice selected. | Three jobs hold real-looking balances. This is a local VM replay, not live money. Which one could Alice take? |
| 10–24 s | Open 9 GNOT, then its JSON. | Open is a stored label. At the exact cutoff, those nine units are still locked but can only go back to the poster. |
| 24–38 s | Pick 5 GNOT, switch Alice to Bob. | The same quest says Taken to Alice and Yours to Bob. He can submit, she cannot. |
| 38–51 s | Return to Alice. Pick 3 GNOT, then switch to Poster and back. | Only this one is available to Alice. Its owner cannot claim it. The write repeats the check, so an old receipt never reserves a slot. |
| 51–73 s | Advance through claim, proof, revision and second proof. Switch to Poster at the cutoff. | Alice resubmitted one second early. For 24 hours, the poster can pay but cannot demand an impossible late revision or refund the pending submission. |
| 73–90 s | Show the paid receipt and the Gno policy source. | With approval, exactly three units reach Alice. A silent reviewer still does not guarantee a payout. Machines and humans can inspect the same rule before committing. |

For a live submission, replace the closing offline-only segment with the verified realm and captured transaction evidence. Never pass off this local recording as on-chain use. Do not show keys or personal wallet screens.

## Deployment gates, not executable payment instructions

1. Pick **one** release candidate. Compare the team branch and the code here. This version changes deadline and refund terms; never silently change the terms of existing jobs. Use a clean path and empty state. Keep older releases intact. Confirm the publisher has permission to publish the team code and comply with network licensing.
2. Set `realm/gnomod.toml` to a free path under the authorized deployer's **public address**, e.g. `gno.land/r/DEPLOYER/questradar/v2` where DEPLOYER is replaced with the actual lower-case address. Keep the package declaration `questradar`. Run verification again. Verify the source release matches the target, especially `chain/runtime`, `chain/markdown` and `avl/v0`. The pinned RC was a local test target only.
3. Only the authorized operator may publish. Scope the deployable unit to `realm/` (module and non-test Gno sources). Keep HTML, tools, docs, wallet files and test files out of the on-chain code payload. First simulate costs. Gas and [storage deposit](https://docs.gno.land/resources/storage-deposit/) are separate. Do not self-fund, assume sponsorship or sign on behalf of a user.
4. On [Onyx](https://gno.land/r/gnoland/blog:p/onyx-1), confirm the package is **enabled**, not merely uploaded. Check the exact package path in [GPAS](https://gpas.onyx.testnets.gno.land/). Open `:lab`, inspect real empty-board behavior and recheck the query result against the same address. With separate authorization only, record a real, disclosed team test and reconcile actual transaction hashes and balances. Testnet funds are not revenue.
5. [The organizer's December 11 update](https://teapaw.org/_gnoland/article/2131425976332730521) requires the final subsidy screening and GPAS pass by **2026-12-16 01:00 UTC**. The final distribution is scheduled by 13:00 UTC. Use the same authorized deployment key on both networks. If the allocation cannot cover the deployment, stop and report the shortfall. It is not a prize.
6. A live mainnet gnoweb URL and full realm path belong at the top of the [DoraHacks entry](https://dorahacks.io/hackathon/gnome-tavern/detail) before **2026-12-18 01:00 UTC**. The organizer says a revised submission replaces the prior one. Do not submit a draft over a working entry. Verify current rules and use the selected, authorized entry only.

### Evidence log

| Item | Status in this package |
| --- | --- |
| Gno test, lint, format; walletless local replay | Reproducible via README |
| Public source commit for this version | Not published here |
| GPAS and Onyx link, execution hashes | Not verified |
| Mainnet realm URL and path, executed examples | Not verified |
| Narrated video, accepted submission, award | Not included / not confirmed |

For every live claim record the network, exact realm path, release commit, observation height, URL and relevant transaction hashes. Label team tests separately from actual third-party adoption. Once an owner updates publication status, replace the local-only notice rather than leaving contradictory claims.
