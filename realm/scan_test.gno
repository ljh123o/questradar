package questradar

import (
	"strings"
	"testing"
)

// A new posting between page reads must not push old entries into page two.
// Tests navigate exactly the public read routes used by a walletless agent.
func TestSweepAndCursor(cur realm, t *testing.T) {
	at(demoNow)
	for i := int64(0); i < 10; i++ {
		fund(cross(cur), 9000000)
		testing.SetRealm(testing.NewUserRealm(poster))
		PostQuest(cross(cur), "Translate", "Version A", demoNow+300)
	}
	testing.SetOriginSend(nil)
	n, _ := Stats()
	testing.SetRealm(testing.NewUserRealm(other))
	ClaimQuest(cross(cur), n-1)
	path := "scan/head/" + string(worker)
	got := Render(path)
	if strings.Count(got, "\"schema\":\"claimcheck/1\"") != 8 ||
		!strings.Contains(got, "\"can_claim_count\":7") ||
		!strings.Contains(got, "\"before\":\""+dec(n-8)+"\"") {
		t.Fatalf("expected 8 inspections, 7 ready and exclusive cursor: %s", got)
	}
	if !strings.Contains(Render("mine/head/"+string(worker)), "7 of 8") {
		t.Fatal("human and JSON results differ")
	}
	if !strings.Contains(Render("scan/head/"+string(poster)), "\"can_claim_count\":0") {
		t.Fatal("poster must not receive its own postings")
	}
	fund(cross(cur), 8000)
	testing.SetRealm(testing.NewUserRealm(poster))
	PostQuest(cross(cur), "Newcomer", "", demoNow+60)
	testing.SetOriginSend(nil)
	next := Render("scan/" + dec(n-8) + "/" + string(worker))
	if !strings.Contains(next, "\"id\":\""+dec(n-9)+"\"") || strings.Contains(next, "\"id\":\""+dec(n-8)+"\"") {
		t.Fatal("cursor drift after insert")
	}
	at(demoNow + 300)
	if !strings.Contains(Render(path), "\"can_claim_count\":0") {
		t.Fatal("sweep listed an expired reward")
	}
	if !strings.Contains(Render("scan/head/x"), "BAD_ADDRESS") {
		t.Fatal("invalid actor accepted")
	}
}
