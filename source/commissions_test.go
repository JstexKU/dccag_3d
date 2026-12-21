package main

import "testing"

func TestManualCommissions(t *testing.T) {
	for phase := TownPhaseSellLoot; phase <= TownPhaseDepart; phase++ {
		m := initialModelWithRNG(newSessionRNG(42), TownLegacy{}, nil)
		m.InTown, m.ManualMode, m.TownVisit = true, true, true
		m.TownPhase = phase
		m.Gold = 10000
		m.Party[0].Stress = 29
		m.Party[0].HP -= 12
		m.Party[1].Level = 2
		m.initTownScreen(phase)
		food := 0
		orders := m.commissions(&food)
		if len(orders) == 0 {
			t.Fatal("empty", phase)
		}
		before := m.Gold
		m.confirmOrder(&food, -1)
		if m.Gold != before {
			t.Fatal("bad index")
		}
		m.Gold = 0
		m.confirmOrder(&food, 0)
		if m.Gold != 0 || food != 0 {
			t.Fatal("overdraft", phase)
		}
		m.Gold = before
		result := m.confirmOrder(&food, 0)
		if before-m.Gold != orders[0].cost {
			t.Fatal("quoted total", phase, result)
		}
		switch phase {
		case TownPhaseSellLoot:
			if food != 3 {
				t.Fatal(food)
			}
			food = 6
			if len(m.commissions(&food)) != 0 {
				t.Fatal("capacity")
			}
		case TownPhaseChurch:
			if m.Party[0].HP != m.Party[0].MaxHP {
				t.Fatal("hp")
			}
		case TownPhaseTavern:
			if m.Party[0].Stress != 11 {
				t.Fatal("stress")
			}
		case TownPhaseGuild:
			if m.Party[0].Exp != 45 {
				t.Fatal("xp")
			}
		case TownPhaseAlchemist:
			if len(m.Party[0].Potions) == 0 {
				t.Fatal("potion")
			}
		}
		m.ManualMode = false
		if len(m.commissions(&food)) > 0 {
			t.Fatal("auto")
		}
	}
}
