package main

import "testing"

func TestReturnGuard(t *testing.T) {
	m, boss := combatSample(42)
	m.ensureIDs()
	m.InTown = false
	h, a := m.Party[0], m.Party[1]
	m.rememberRescue(a, h)
	m.rememberRescue(a, h)
	if m.owesGuard(h, a) {
		t.Fatal("not a victory yet")
	}
	m.bondVictory()
	if !m.owesGuard(h, a) || m.owesGuard(a, h) || m.Chronicle.Bonds[pair(a, h)] != 1 {
		t.Fatal("direction")
	}
	c := m.Combat
	c.TurnQueue = []TurnOrderEntry{{HeroRef: h}, {Type: CombatantMonster, MonsterRef: boss}}
	h.MP = 2
	m.orderPartnerGuard()
	if c.TurnIdx != 0 || !m.owesGuard(h, a) {
		t.Fatal("spent without MP")
	}
	h.MP, h.MaxMP = 10, 10
	if m.manualPartner() != a {
		t.Fatal("no rescuer")
	}
	m.orderPartnerGuard()
	if c.TurnIdx != 1 || h.MP != 7 || m.owesGuard(h, a) || !c.PartnerGuard[1] {
		t.Fatal(c.TurnIdx, h.MP, c.PartnerGuard)
	}
	if m.protectedDamage(h, 20) != 20 || m.protectedDamage(a, 0) != 0 || m.protectedDamage(a, 20) != 10 || m.protectedDamage(a, 20) != 20 {
		t.Fatal("wrong shield")
	}
}

func TestBondMemorySave(t *testing.T) {
	m, _ := combatSample(5)
	m.ensureIDs()
	a, b, c := m.Party[0], m.Party[1], m.Party[2]
	m.Chronicle.shift(a, b, -1)
	m.rememberRescue(a, b)
	m.rememberRescue(c, a)
	m.Combat.Frightened = map[int]bool{b.RosterID: true}
	m.bondVictory()
	m.Combat = nil
	m.Party[1], m.Party[2] = c, b
	path := t.TempDir() + "/save"
	if r := checkpoint(path, "{}", m, stream(5, 0), 5, -1, 0, 1, false, false); r["ok"] != true {
		t.Fatal(r)
	}
	e, err := readExp(path)
	if err != nil {
		t.Fatal(err)
	}
	w := &e.World
	a, b, c = w.Party[0], w.Party[2], w.Party[1]
	memory := w.Chronicle.Memories[pair(a, b)]
	if memory == nil || memory.Wins != 1 || memory.Fear != 1 || memory.Conflicts != 1 || !w.owesGuard(b, a) || !w.owesGuard(a, c) {
		t.Fatal(memory)
	}
	if w.owesGuard(w.newCompanion(1), a) {
		t.Fatal("recruit inherited memory")
	}
}

func TestAidBeforeFriendship(t *testing.T) {
	m, boss := aidScenario()
	m.ensureIDs()
	stranger, h, friend := m.Party[0], m.Party[1], m.Party[2]
	m.rememberRescue(friend, h)
	m.bondVictory()
	m.Chronicle.shift(friend, h, 1)
	h.MP, h.MaxMP = 10, 10
	friend.HP = 22
	stranger.HP = 21
	cmd := m.partyAction(h, boss)
	if m.triage(h) != stranger || cmd.Kind == CmdReturnGuard {
		t.Fatal("ignored stranger")
	}
	stranger.HP = 100
	h.Potions = nil
	if m.partyAction(h, boss).Kind != CmdReturnGuard {
		t.Fatal("missed rescue")
	}
	m.Training = true
	if m.guardPartner(h) != nil {
		t.Fatal("training consumed a favor")
	}
}
