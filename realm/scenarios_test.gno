package questradar

import (
	"chain"
	"strings"
	"testing"
	"time"
)

const demoNow = int64(1900000000)

func expect(t *testing.T, id int64, who address, code string, next string, locked int64) {
	r := ClaimCheck(id, who)
	if r.Code != code || r.Next != next || r.Locked != locked {
		t.Fatalf("quest %d actor %s: %s/%s/%d wanted %s/%s/%d", id, who, r.Code, r.Next, r.Locked, code, next, locked)
	}
}

func blocked(t *testing.T, got any, want string) {
	if got == nil || got != want {
		t.Fatalf("expected exact rejection %s, got %v", want, got)
	}
}

func emit(id int64, stage string) {
	for _, a := range []address{worker, poster, other} {
		result := Render("api/" + dec(id) + "/" + string(a))
		println("QR_EVENT {\"stage\":\"" + stage + "\",\"receipt\":" + result + "}")
	}
}

func TestReceiptReplay(cur realm, t *testing.T) {
	at(demoNow - 300)
	vault := cur.Address()
	before := balance(vault)
	wBefore := balance(worker)
	pBefore := balance(poster)
	rep := ReputationOf(worker)
	fund(cross(cur), 9000000)
	testing.SetRealm(testing.NewUserRealm(poster))
	closed := PostQuest(cross(cur), "Repair a glossary", "Two missing entries", demoNow)
	fund(cross(cur), 5000000)
	testing.SetRealm(testing.NewUserRealm(poster))
	taken := PostQuest(cross(cur), "Review a release", "Check the changelog", demoNow+300)
	fund(cross(cur), 3000000)
	testing.SetRealm(testing.NewUserRealm(poster))
	ready := PostQuest(cross(cur), "Translate the quickstart", "Submit a bilingual Markdown guide", demoNow+300)
	testing.SetOriginSend(nil)
	testing.SetRealm(testing.NewUserRealm(other))
	ClaimQuest(cross(cur), taken)
	at(demoNow)
	if balance(vault)-before != 17000000 {
		t.Fatal("escrow credit mismatch")
	}
	expect(t, closed, worker, "REFUND_DUE", "ExpireRefund", 9000000)
	expect(t, taken, worker, "TAKEN", "", 5000000)
	expect(t, taken, other, "YOURS", "SubmitProof", 5000000)
	expect(t, ready, worker, "READY", "ClaimQuest", 3000000)
	expect(t, ready, poster, "OWN_POST", "CancelQuest", 3000000)
	emit(closed, "closed")
	emit(taken, "taken")
	emit(ready, "ready")
	testing.SetRealm(testing.NewUserRealm(poster))
	blocked(t, revive(func() { ClaimQuest(cross(cur), ready) }), "ClaimQuest: OWN_POST")
	testing.SetRealm(testing.NewUserRealm(worker))
	ClaimQuest(cross(cur), ready)
	expect(t, ready, worker, "YOURS", "SubmitProof", 3000000)
	expect(t, ready, other, "TAKEN", "", 3000000)
	emit(ready, "claimed")
	testing.SetRealm(testing.NewUserRealm(other))
	blocked(t, revive(func() { ClaimQuest(cross(cur), ready) }), "ClaimQuest: TAKEN")
	blocked(t, revive(func() { SubmitProof(cross(cur), ready, "example.org") }), "SubmitProof: TAKEN")
	testing.SetRealm(testing.NewUserRealm(worker))
	SubmitProof(cross(cur), ready, "https://example.org/guide/v1")
	expect(t, ready, poster, "IN_REVIEW", "ApproveAndPay", 3000000)
	if ClaimCheck(ready, poster).Alternate != "RejectProof" {
		t.Fatal("early revision missing")
	}
	emit(ready, "submitted")
	blocked(t, revive(func() { ApproveAndPay(cross(cur), ready) }), "ApproveAndPay: IN_REVIEW")
	testing.SetRealm(testing.NewUserRealm(poster))
	RejectProof(cross(cur), ready)
	expect(t, ready, worker, "YOURS", "SubmitProof", 3000000)
	if mustGetQuest(ready).ProofURL != "" || ClaimCheck(ready, poster).Revisions != 1 {
		t.Fatal("revision must clear prior proof")
	}
	emit(ready, "revision")
	at(demoNow + 299)
	testing.SetRealm(testing.NewUserRealm(worker))
	SubmitProof(cross(cur), ready, "https://example.org/guide/v2")
	at(demoNow + 300)
	expect(t, ready, poster, "IN_REVIEW", "ApproveAndPay", 3000000)
	if ClaimCheck(ready, poster).Alternate != "" {
		t.Fatal("late rework would have no delivery time")
	}
	emit(ready, "protected")
	testing.SetRealm(testing.NewUserRealm(poster))
	blocked(t, revive(func() { ExpireRefund(cross(cur), ready) }), "ExpireRefund: IN_REVIEW")
	blocked(t, revive(func() { RejectProof(cross(cur), ready) }), "RejectProof: IN_REVIEW")
	ApproveAndPay(cross(cur), ready)
	expect(t, ready, worker, "PAID", "", 0)
	if balance(worker)-wBefore != 3000000 || balance(vault)-before != 14000000 || ReputationOf(worker) != rep+1 {
		t.Fatal("incorrect payout")
	}
	emit(ready, "paid")
	blocked(t, revive(func() { ApproveAndPay(cross(cur), ready) }), "ApproveAndPay: PAID")
	testing.SetRealm(testing.NewUserRealm(other))
	ExpireRefund(cross(cur), closed)
	emit(closed, "refunded")
	ExpireRefund(cross(cur), taken)
	if balance(poster)-pBefore != 14000000 || balance(vault) != before || balance(worker)-wBefore != 3000000 {
		t.Fatal("funds do not reconcile")
	}
}

func TestFinalReviewBoundary(cur realm, t *testing.T) {
	at(demoNow)
	start := balance(poster)
	fund(cross(cur), 12345)
	testing.SetRealm(testing.NewUserRealm(poster))
	id := PostQuest(cross(cur), "Translate", "", demoNow+10)
	testing.SetOriginSend(nil)
	testing.SetRealm(testing.NewUserRealm(worker))
	ClaimQuest(cross(cur), id)
	SubmitProof(cross(cur), id, "proof")
	at(demoNow + 10 + 86400 - 1)
	expect(t, id, poster, "IN_REVIEW", "ApproveAndPay", 12345)
	at(demoNow + 10 + 86400)
	expect(t, id, poster, "REFUND_DUE", "ExpireRefund", 12345)
	testing.SetRealm(testing.NewUserRealm(poster))
	blocked(t, revive(func() { ApproveAndPay(cross(cur), id) }), "ApproveAndPay: REFUND_DUE")
	testing.SetRealm(testing.NewUserRealm(other))
	ExpireRefund(cross(cur), id)
	expect(t, id, worker, "REFUNDED", "", 0)
	if balance(poster)-start != 12345 {
		t.Fatal("only the original poster gets a refund")
	}
	blocked(t, revive(func() { ExpireRefund(cross(cur), id) }), "ExpireRefund: REFUNDED")
}

func TestProofDeadlineAndCancellation(cur realm, t *testing.T) {
	at(demoNow)
	p0 := balance(poster)
	fund(cross(cur), 2000000)
	testing.SetRealm(testing.NewUserRealm(poster))
	cancel := PostQuest(cross(cur), "Cancel this", "", demoNow+5)
	fund(cross(cur), 2222)
	testing.SetRealm(testing.NewUserRealm(poster))
	id := PostQuest(cross(cur), "Delivery test", "", demoNow+5)
	testing.SetOriginSend(nil)
	testing.SetRealm(testing.NewUserRealm(worker))
	blocked(t, revive(func() { CancelQuest(cross(cur), cancel) }), "CancelQuest: READY")
	testing.SetRealm(testing.NewUserRealm(poster))
	CancelQuest(cross(cur), cancel)
	if balance(poster)-p0 != 2000000 {
		t.Fatal("cancellation refund missing")
	}
	expect(t, cancel, worker, "REFUNDED", "", 0)
	testing.SetRealm(testing.NewUserRealm(worker))
	ClaimQuest(cross(cur), id)
	at(demoNow + 5)
	blocked(t, revive(func() { SubmitProof(cross(cur), id, "too late") }), "SubmitProof: REFUND_DUE")
	expect(t, id, worker, "REFUND_DUE", "ExpireRefund", 2222)
}

func TestViewsAndMalformedRoutes(cur realm, t *testing.T) {
	at(demoNow)
	if !strings.Contains(Render("labapi/worker/3"), "\"sample\":true") {
		t.Fatal("sandbox must be unmistakable")
	}
	for _, bad := range []string{"api", "api//z", "api/01/z", "api/-1/z", "api/0/a/b", "page/9999999999", "lab/poster/0", "other", "q/abc"} {
		if !strings.Contains(Render(bad), "BAD_REQUEST") {
			t.Fatalf("bad route %s", bad)
		}
	}
	if !strings.Contains(Render("api/0/not-a-wallet"), "BAD_ADDRESS") {
		t.Fatal("bad account not rejected")
	}
	expect(t, 9999999, worker, "NOT_FOUND", "", 0)
	fund(cross(cur), 1001)
	testing.SetRealm(testing.NewUserRealm(poster))
	id := PostQuest(cross(cur), "[A] *title*", "No\nsurprise", demoNow+1)
	testing.SetOriginSend(nil)
	if !strings.Contains(Render("check/"+dec(id)+"/"+string(worker)), "READY") {
		t.Fatal("human receipt must agree")
	}
	if strings.Contains(Render("q/"+dec(id)), "No\nsurprise") {
		t.Fatal("multiline breaks layout")
	}
	if !strings.Contains(Render(""), "0.001001 GNOT") {
		t.Fatal("precision loss")
	}
	at(demoNow + 1)
	if !strings.Contains(Render(""), "Refund due") {
		t.Fatal("open-but-expired appears open")
	}
}

func TestBoundedBoard(cur realm, t *testing.T) {
	at(demoNow)
	for i := int64(0); i < 9; i++ {
		fund(cross(cur), 1000)
		testing.SetRealm(testing.NewUserRealm(poster))
		PostQuest(cross(cur), "page-item-"+dec(i), "", demoNow+60)
	}
	testing.SetOriginSend(nil)
	if strings.Contains(Render(""), "item\\-0") || !strings.Contains(Render("page/1"), "item\\-0") {
		t.Fatal("paging boundary")
	}
}

func TestAttachedCoinRules(cur realm, t *testing.T) {
	at(demoNow)
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(nil)
	if revive(func() { PostQuest(cross(cur), "Empty", "", demoNow+10) }) == nil {
		t.Fatal("post without funding")
	}
	fund(cross(cur), 1000)
	testing.SetRealm(testing.NewUserRealm(poster))
	id := PostQuest(cross(cur), "Funded", "", demoNow+10)
	testing.SetRealm(testing.NewUserRealm(worker))
	testing.SetOriginSend(chain.NewCoins(chain.NewCoin("ugnot", 1000)))
	blocked(t, revive(func() { ClaimQuest(cross(cur), id) }), "this call takes no coins")
	testing.SetOriginSend(nil)
	expect(t, id, worker, "READY", "ClaimQuest", 1000)
}

func TestAssessmentMatrix(t *testing.T) {
	n := 0
	for _, s := range []QuestStatus{StatusOpen, StatusClaimed, StatusSubmitted, StatusPaid, StatusExpired, StatusCancelled} {
		q := Quest{Poster: poster, RewardUgnot: 1000, Status: s, Deadline: time.Unix(demoNow, 0)}
		if s != StatusOpen && s != StatusCancelled {
			q.Claimer = worker
		}
		for _, who := range []address{worker, other, poster} {
			for _, at := range []int64{demoNow - 1, demoNow, demoNow + 86399, demoNow + 86400} {
				n++
				r := assess(q, who, at)
				finished := s == StatusPaid || s == StatusExpired || s == StatusCancelled
				if (r.Next == "ClaimQuest") != (s == StatusOpen && who != poster && at < demoNow) {
					t.Fatal("claim drift")
				}
				if (r.Next == "SubmitProof") != (s == StatusClaimed && who == worker && at < demoNow) {
					t.Fatal("submit drift")
				}
				if (r.Next == "ApproveAndPay") != (s == StatusSubmitted && who == poster && at < demoNow+86400) {
					t.Fatal("review drift")
				}
				if (r.Alternate == "RejectProof") != (s == StatusSubmitted && who == poster && at < demoNow) {
					t.Fatal("revision drift")
				}
				if (r.Next == "CancelQuest") != (s == StatusOpen && who == poster && at < demoNow) {
					t.Fatal("cancel drift")
				}
				if (r.Next == "ExpireRefund") != (!finished && at >= demoNow && (s != StatusSubmitted || at >= demoNow+86400)) {
					t.Fatal("refund drift")
				}
				if finished != (r.Locked == 0) || r.Code == "" {
					t.Fatal("funds or code drift")
				}
			}
		}
	}
	if n != 72 {
		t.Fatal("matrix incomplete")
	}
}
