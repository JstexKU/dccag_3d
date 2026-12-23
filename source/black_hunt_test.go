package main

import (
	"fmt"
	"testing"
)

func TestHuntRights(t *testing.T) {
	for floor := 1; floor <= 11; floor++ {
		for _, mode := range []string{"free", "bind", "leave"} {
			m := cryptFloor(42, floor)
			m.ensureIDs()
			m.Training = true
			if m.chooseHunt("hunt swear", 42) != "" || len(m.huntView(42)) != 0 {
				t.Fatal("training")
			}
			m.Training = false
			preview := m.huntView(42)
			if preview["stage"] != "offer" || m.chooseHunt("hunt swear", 42) == "" || m.Hunt.Mark != preview["mark"] {
				t.Fatal("offer", floor, preview)
			}
			if m.chooseHunt("hunt wear 0", 42) != "" || m.chooseHunt("hunt swear", 42) != "" {
				t.Fatal("early payout")
			}
			m.huntWin()
			if !m.Hunt.pending() || m.Hunt.Stage != crossroadsHunt || !m.validHunt() {
				t.Fatal("choice")
			}
			h := m.Party[0]
			h.HP = h.MaxHP / 2
			m.chooseHunt("hunt "+mode, 42)
			if mode == "leave" {
				if m.Vigil.Ash != 2 || m.Hunt.Broken != 1 || m.Hunt.Stage != "" || m.huntAvailable() {
					t.Fatal("withdrawal")
				}
			} else {
				if (h.HP > h.MaxHP/2) != (mode == "free") || m.Combat == nil || !m.validHunt() {
					t.Fatal("rescue", mode)
				}
				a := m.Combat.Pack.Members[0]
				if a.Hunter != m.Hunt.Mark || !m.Combat.telegraphs(a) || m.chooseHunt("hunt melt", 42) != "" {
					t.Fatal("wrong hunter")
				}
				for _, a := range m.Combat.Pack.Members {
					a.HP = 0
					a.IsDead = true
				}
				m.executeCombatTurn()
				if m.Hunt.Stage != coronet || m.Vigil.pending() || !m.validHunt() {
					t.Fatal("victory")
				}
				m.chooseHunt("hunt wear 7", 42)
				if !m.Hunt.pending() {
					t.Fatal("invalid hero cost the crown")
				}
				old := h.Head
				mark := m.Hunt.Mark
				m.chooseHunt("hunt wear 0", 42)
				if h.Head.Crown != mark || h.Head.Bound != (mode == "bind") || !h.Head.Protected || h.Head.Instance == 0 || m.Hunt.Stage != "" {
					t.Fatal("loot", h.Head)
				}
				if old != nil {
					found := false
					for _, x := range m.possessions() {
						found = found || x.it.Instance == old.Instance
					}
					if !found {
						t.Fatal("lost old helmet")
					}
				}
				id := h.Head.Instance
				// Put the original class-specific helmet back on before passing
				// the crown to a teammate with an incompatible helmet.
				if old != nil {
					m.changeGear(fmt.Sprintf("bag equip 0 %d", old.Instance))
					if h.Head == nil || h.Head.Instance != old.Instance {
						t.Fatal("original helmet")
					}
				}
				reason := m.changeGear(fmt.Sprintf("bag equip 1 %d", id))
				if m.Party[1].Head == nil || m.Party[1].Head.Instance != id {
					t.Fatal("transfer", reason, floor, m.Party[1].Head, id)
				}
				if m.chooseHunt("hunt melt", 42) != "" || m.Vigil.Hearts != 0 {
					t.Fatal("repeated reward")
				}
			}
			m.saveCurrentFloorState()
			m.restoreFloorState(m.VisitedFloors[floor])
			if m.huntAvailable() || !m.Crossing.HuntPaid {
				t.Fatal("farmable on reentry")
			}
		}
	}
}

func TestHuntRetreat(t *testing.T) {
	m := cryptFloor(71, 1)
	m.chooseHunt("hunt swear", 71)
	m.huntWin()
	m.chooseHunt("hunt bind", 71)
	pos := m.PartyPos
	if m.Packs[pos] == nil {
		t.Fatal("no hunter")
	}
	m.Combat = nil
	m.enterTown(RetreatLowHP)
	if m.Hunt.Stage != "" || m.Packs[pos] != nil || m.VisitedFloors[1].Packs[pos] != nil || m.Hunt.BoundWins != 0 {
		t.Fatal("orphaned hunter")
	}
}

func TestHuntRules(t *testing.T) {
	m, a := combatSample(42)
	h := m.Party[0]
	h.MaxHP = 100
	h.HP = 30
	h.MP = 2
	h.MaxMP = 30
	h.Stress = 0
	h.Head = nil
	for i := 1; i <= len(curses); i++ {
		a.Hunter = i
		m.Hunt = BlackHunt{Mark: i, Stage: showdown}
		a.MaxHP = 120
		a.HP = 120
		h.IsGuarding = false
		m.Combat.Pack.Members = []*Monster{a, {HP: 4, MaxHP: 4}}
		switch i {
		case hunger:
			if m.curseBlow(h, 100) != 130 {
				t.Fatal("blood curse")
			}
			a.HP = 60
			m.hunterHit(a, h, 20)
			if a.HP != 70 {
				t.Fatal("leech")
			}
			h.IsGuarding = true
			m.hunterHit(a, h, 20)
			if a.HP != 70 {
				t.Fatal("guard")
			}
		case hoarfrost:
			m.Combat.Round = 1
			if m.huntDamage(h, a, 100, "skill") != 75 || m.huntDamage(h, a, 100, "strike") != 100 {
				t.Fatal("silence")
			}
			m.hunterHit(a, h, 20)
			if h.MP != 0 {
				t.Fatal("mana")
			}
		case bastion:
			if m.huntDamage(h, a, 100, "strike") != 37 {
				t.Fatal("bastion")
			}
			m.Combat.Pack.Members[1].IsDead = true
			if m.huntDamage(h, a, 100, "strike") != 75 {
				t.Fatal("escort")
			}
		case thorns:
			m.Combat.Round = 2
			if m.curseBlow(h, 100) != 130 {
				t.Fatal("night")
			}
			m.huntDamage(h, a, 100, "skill")
			if h.Stress != 0 {
				t.Fatal("skill backlash")
			}
			m.huntDamage(h, a, 100, "strike")
			if h.Stress == 0 {
				t.Fatal("no backlash")
			}
		}
	}
	m.Hunt = BlackHunt{}
	a.Hunter = 0
	for n := 1; n <= 2; n++ {
		for i := 1; i <= len(curses); i++ {
			h.Head = &EquipItem{Crown: i, Bound: n == 2, Slot: SlotHead}
			h.HP, h.MP = 30, 0
			basic := m.huntDamage(h, a, 100, "strike")
			if i == hunger && h.HP != 30+n*3 || i == hoarfrost && h.MP != n*2 || i == bastion && basic != 100+40*n || i == thorns && m.huntDamage(h, a, 100, "skill") != 100+20*n {
				t.Fatal("crown", n, i)
			}
			h.Stress = 0
			m.startCombat(m.PartyPos, m.Combat.Pack)
			if (h.Stress > 0) != (n == 2) {
				t.Fatal("price", n, i)
			}
		}
	}
}
