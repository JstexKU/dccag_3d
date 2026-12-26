package main

import (
	"strings"
	"testing"
)

func pledgeRun(t *testing.T) Model {
	t.Helper()
	m, _ := combatSample(42)
	m.ensureIDs()
	m.InTown = false
	m.ManualMode = true
	h, a := m.Party[0], m.Party[1]
	h.MP, h.MaxMP = 20, 20
	m.Combat.Rite.Black = true
	m.rememberRescue(a, h)
	m.bondVictory()
	m.Combat = nil
	m.InTown = true
	m.departFromTown(departurePlan{Floor: 1})
	if !m.pledgePending() || !strings.Contains(m.taleView()["line1"].(string), "колокола") {
		t.Fatal("missing scene")
	}
	return m
}

func TestPledgeSaveAndKeep(t *testing.T) {
	m := pledgeRun(t)
	m.decidePledge("tick")
	if !m.pledgePending() {
		t.Fatal("manual timeout")
	}
	for _, pending := range []bool{true, false} {
		path := t.TempDir() + "/save"
		if r := checkpoint(path, "{}", m, stream(42, 0), 42, -1, m.provisions, 1, false, false); r["ok"] != true {
			t.Fatal(r)
		}
		e, err := readExp(path)
		if err != nil {
			t.Fatal(err)
		}
		m = e.World
		if m.pledgePending() != pending {
			t.Fatal("save")
		}
		if pending {
			m.decidePledge("tale 1")
		}
	}
	h, a := m.Party[0], m.Party[1]
	h.Stress, a.Stress = 40, 40
	m.Combat = &ActiveCombat{}
	m.returnGuard(h, a)
	if h.Stress != 28 || a.Stress != 28 || m.Chronicle.Bonds[pair(h, a)] != 2 || m.Chronicle.Personal != nil || m.owesGuard(h, a) {
		t.Fatal("reward")
	}
	m.closePledge()
	if a.Stress != 28 {
		t.Fatal("double reward")
	}
}

func TestPledgeChoices(t *testing.T) {
	for _, key := range []string{"tale 2", "tale 3"} {
		m := pledgeRun(t)
		h, a := m.Party[0], m.Party[1]
		m.decidePledge(key)
		m.offerPledge()
		if m.pledgePending() != (key == "tale 2") || !m.owesGuard(h, a) || m.Chronicle.Bonds[pair(h, a)] != 1 {
			t.Fatal(key)
		}
	}
}

func TestPledgeFailure(t *testing.T) {
	for _, reason := range []string{"injured", "no mana", "missed"} {
		m := pledgeRun(t)
		h, a := m.Party[0], m.Party[1]
		m.decidePledge("tale 1")
		m.Combat = &ActiveCombat{}
		if reason == "no mana" {
			h.MP = 0
		}
		m.markOpportunity(h, ManualCmd{Kind: CmdStrike})
		if reason == "injured" {
			h.Injury = Injury{"burn", 2}
		}
		m.closePledge()
		rank := m.Chronicle.Bonds[pair(h, a)]
		if (reason == "missed" && rank != 0) || (reason != "missed" && rank != 1) {
			t.Fatal(reason, rank)
		}
	}
}

func TestPledgePilot(t *testing.T) {
	m := pledgeRun(t)
	m.ManualMode = false
	m.decidePledge("tick")
	h, a := m.Party[0], m.Party[1]
	if !m.promised(h, a) {
		t.Fatal("pilot didn't accept")
	}
	boss := &Monster{ID: 1, Type: MobGoblin, HP: 100, MaxHP: 100}
	m.startCombat(m.PartyPos, &MonsterPack{Members: []*Monster{boss}})
	cmd := m.partyAction(h, boss)
	if cmd.Kind != CmdReturnGuard || cmd.Target != a {
		t.Fatal(cmd)
	}
}

func TestPledgeEmergency(t *testing.T) {
	m := pledgeRun(t)
	m.decidePledge("tale 1")
	m.Combat = &ActiveCombat{}
	h, a := m.Party[0], m.Party[1]
	for _, cmd := range []ManualCmd{{Kind: CmdRescue}, {Kind: CmdCover}, {Kind: CmdPotion, Target: m.Party[2]}} {
		m.markOpportunity(h, cmd)
	}
	m.closePledge()
	if m.Chronicle.Bonds[pair(h, a)] != 1 {
		t.Fatal("emergency aid cost trust")
	}
	m.Combat = nil
	m.City.Reserve = []*Hero{a}
	m.Party[1] = m.newCompanion(1)
	m.offerPledge()
	if m.pledgePending() {
		t.Fatal("recruit inherited promise")
	}
	m.Party[1] = a
	m.City.Reserve = nil
	m.offerPledge()
	if !m.pledgePending() {
		t.Fatal("could not resume")
	}
}
