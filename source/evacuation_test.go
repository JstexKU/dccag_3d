package main

import "testing"

func TestEvacuationAtReturn(t *testing.T) {
	for _, manual := range []bool{false, true} {
		m := cryptFloor(42, 1)
		m.ManualMode = manual
		for i, h := range m.Party {
			h.IsLeader = i == 4
			if i > 0 {
				h.HP = 0
				h.IsDowned = true
			}
		}
		m.enterTown(RetreatTooFewAlive)
		if !m.Party[4].IsDowned || len(m.Stats.FallenHeroes) != 3 {
			t.Fatal(manual, "wrong rescue order")
		}
		for _, h := range m.Party[1:4] {
			if !h.IsDead || !h.LostInAbyss || h.IsDowned {
				t.Fatal(manual, "inconsistent casualty")
			}
		}
		m.Gold = 0
		m.TownPhase = TownPhaseChurch
		m.initChurchScreen()
		m.stepTown()
		if len(m.Stats.FallenHeroes) != 3 || m.Party[4].IsDead || m.Party[4].LostInAbyss {
			t.Fatal("repeat loss")
		}
	}
}

func TestEvacuationAlreadyInTown(t *testing.T) {
	m := cryptFloor(42, 1)
	m.InTown = true
	m.Gold = 0
	m.ManualMode = false
	m.TownPhase = TownPhaseChurch
	for _, h := range m.Party[1:] {
		h.HP = 0
		h.IsDowned = true
	}
	m.initChurchScreen()
	m.autoVisitAction()
	if len(m.Stats.FallenHeroes) != 0 || len(m.ChurchState.Offers) != 4 {
		t.Fatal("church lost existing patients")
	}
}
