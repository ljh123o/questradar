"""Contract for data passed from the Gno VM runner to the standalone viewer."""
import json
from pathlib import Path


def check(test, message):
    if not test:
        raise ValueError(message)


def validate(rows):
    stages = ["closed", "taken", "ready", "claimed", "submitted",
              "revision", "protected", "paid", "refunded"]
    check([r["stage"] for r in rows] == [s for s in stages for _ in range(3)], "unexpected recording order")
    actors = [r["receipt"]["actor"] for r in rows[:3]]
    check(len(set(actors)) == 3 and all(actors), "three distinct mock accounts required")
    for i, row in enumerate(rows):
        r = row["receipt"]
        check(r["schema"] == "claimcheck/1" and not r["sample"], "must capture public api against VM storage")
        check(r["actor"] == actors[i % 3] and r["poster"] == actors[1], "actor drift")
        check(r["can_claim"] == (r["next"] == "ClaimQuest"), "action and flag disagree")
        check(r["locked_ugnot"].isdigit() and not r["auto_pay"], "invalid settlement semantics")
    by_stage = {stage: [r["receipt"] for r in rows if r["stage"] == stage] for stage in stages}
    check([by_stage[s][0]["code"] for s in stages] == [
        "REFUND_DUE", "TAKEN", "READY", "YOURS", "IN_REVIEW",
        "YOURS", "IN_REVIEW", "PAID", "REFUNDED"], "wrong trace")
    check(by_stage["ready"][1]["code"] == "OWN_POST", "owner cannot claim")
    check(by_stage["claimed"][2]["code"] == "TAKEN", "only one worker")
    check(by_stage["paid"][0]["locked_ugnot"] == "0", "paid escrow left open")
    check(by_stage["submitted"][1]["alternate"] == "RejectProof", "missing early revision")
    check(by_stage["protected"][1]["alternate"] == "", "late revisions are disabled")
    check(by_stage["protected"][1]["next"] == "ApproveAndPay", "late review protection lost")
    check([int(by_stage[s][0]["locked_ugnot"]) for s in stages[:3]] == [9000000, 5000000, 3000000], "wrong listing sizes")


def build(rows, fingerprint):
    payload = json.dumps(rows, ensure_ascii=True, separators=(",", ":")).replace("<", "\\u003c")
    doc = Path(__file__).with_name("viewer.html").read_text(encoding="utf-8")
    return doc.replace("%%REPLAY%%", payload).replace("%%SOURCE%%", fingerprint)
