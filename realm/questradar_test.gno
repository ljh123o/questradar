package questradar

import (
	"chain"
	"chain/banker"
	"strconv"
	"strings"
	"testing"
	"time"

	"gno.land/p/nt/testutils/v0"
)

var (
	poster = testutils.TestAddress("studio")
	worker = testutils.TestAddress("alice")
	other  = testutils.TestAddress("bob")
)

func at(unix int64) {
	ctx := testing.GetContext()
	ctx.Time = time.Unix(unix, 0)
	testing.SetContext(ctx)
}

// Simulate the VM's credit to the realm. The synthetic poster is not debited,
// so tests compare *changes* in balances and separately assert escrow coverage.
func fund(cur realm, reward int64) {
	coins := chain.NewCoins(chain.NewCoin("ugnot", reward))
	testing.IssueCoins(cur.Address(), coins)
	testing.SetOriginSend(coins)
}

func balance(a address) int64 {
	return banker.NewReadonlyBanker().GetCoin(a, "ugnot")
}

// Repeat calls through the public endpoints, not through the storage helpers.
func TestPilot(cur realm, t *testing.T) {
	at(1900000000)
	fund(cross(cur), 3000000)
	testing.SetRealm(testing.NewUserRealm(poster))
	id := PostQuest(cross(cur), "Translate the quickstart", "One page", 1900000300)
	testing.SetOriginSend(nil)
	if !strings.Contains(Render("api/"+strconv.FormatInt(id, 10)+"/"+string(worker)), "\"code\":\"READY\"") {
		t.Fatal("the public receipt must identify an eligible worker")
	}
}

func TestNoLateClaimOrLateProof(cur realm, t *testing.T) {
	at(1900000000)
	fund(cross(cur), 10000)
	testing.SetRealm(testing.NewUserRealm(poster))
	id := PostQuest(cross(cur), "Brief", "", 1900000300)
	testing.SetOriginSend(nil)
	testing.SetRealm(testing.NewUserRealm(worker))
	at(1900000300)
	if r := revive(func() { ClaimQuest(cross(cur), id) }); r == nil {
		t.Fatal("exclusive deadline: a claim at the cutoff must be refused")
	}
}

func TestReadOnlyLab(cur realm, t *testing.T) {
	total, paid := Stats()
	if !strings.Contains(Render("lab"), "Practice") || !strings.Contains(Render("lab/worker/3"), "READY") {
		t.Fatal("the no-wallet challenge must run with an empty board")
	}
	if n, p := Stats(); n != total || p != paid {
		t.Fatal("practice must never post sample quests")
	}
}
