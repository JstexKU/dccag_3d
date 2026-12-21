package main

import (
	"strings"
	"testing"
)

func TestVigilStake(t *testing.T) {
	for _, branch := range []string{"leave", "take", "lose", "win"} {
		m, _ := combatSample(42)
		m.Combat = nil
		m.Outing = &Outing{}
		m.Vigil = Vigil{Ash: 9, Hearts: 4}
		m.Training = true
		m.vigilWin()
		if m.Vigil.pending() {
			t.Fatal("training")
		}
		m.Training = false
		m.vigilWin()
		m.chooseBell("tick")
		if m.Vigil.Stage != bellFound {
			t.Fatal("manual timer", branch)
		}
		if branch == "leave" {
			m.chooseBell("bell 3")
			if !m.InTown || m.Vigil.Ash != 11 || m.Vigil.Hearts != 4 || m.Outing.LostAsh != 0 {
				t.Fatal("evacuation", m.Vigil)
			}
			continue
		}
		m.chooseBell("bell 2")
		if m.Combat == nil || m.Vigil.Stage != bellFight || m.Combat.Pack.Members[0].Type != MobMiniExecutioner {
			t.Fatal("missing boss")
		}
		for _, mob := range m.Combat.Pack.Members {
			mob.IsDead = true
			mob.HP = 0
		}
		m.executeCombatTurn()
		if m.Vigil.Stage != bellWon || m.Vigil.Ash != 9 {
			t.Fatal("premature payout")
		}
		if branch == "take" {
			m.chooseBell("bell 1")
			m.chooseBell("bell 1")
			m.vigilWin()
			if m.Vigil.Ash != 15 || m.Vigil.Hearts != 5 || m.Vigil.pending() {
				t.Fatal("duplicate reward")
			}
			continue
		}
		m.chooseBell("bell 2")
		m.vigilWin()
		if m.Vigil.Remaining != 1 || m.Vigil.Ash != 9 {
			t.Fatal("oath progress")
		}
		if branch == "lose" {
			m.endVigil()
			if m.Outing.LostAsh != 6 || m.Vigil.Ash != 9 || m.Vigil.Hearts != 4 {
				t.Fatal("lost secured loot")
			}
		} else {
			m.vigilWin()
			if m.Vigil.Ash != 21 || m.Vigil.Hearts != 6 || m.Outing.Ash != 12 || m.Outing.Hearts != 2 {
				t.Fatal("oath payout")
			}
		}
		if m.Vigil.Stage != "" || m.Vigil.stake() != 0 {
			t.Fatal("uncleared stake")
		}
	}
}

func TestVigilCoverAndCandle(t *testing.T) {
	m, b := combatSample(42)
	b.Type = MobMiniExecutioner
	m.Combat.Pack.IsMiniBoss = true
	m.prepare(b, m.Party[1])
	m.coverMarked()
	if m.Combat.Marked != 1 {
		t.Fatal("cover on enemy turn")
	}
	m.Combat.TurnIdx = 1
	m.coverMarked()
	if m.Combat.Marked != 0 || !m.Party[0].IsGuarding || m.awaitingCommand() {
		t.Fatal("cover did not consume action or guard")
	}
	m.Vigil.Candle = true
	if a, hit := m.prepare(b, m.Party[4]); a != nil || hit || m.Vigil.Candle || m.warning() != "" {
		t.Fatal("candle")
	}
	m.prepare(b, m.Party[2])
	if a, hit := m.prepare(b, m.Party[4]); a != m.Party[2] || !hit {
		t.Fatal("candle used twice")
	}
}

func TestVigilServices(t *testing.T) {
	m, _ := combatSample(42)
	m.Combat = nil
	m.Bag = []EquipItem{{Protected: true}, {}}
	m.salvage(m.possessions()[0])
	m.salvage(m.possessions()[1])
	if len(m.Bag) != 1 || !m.Bag[0].Protected || m.Vigil.Ash != 1 {
		t.Fatal("salvage")
	}
	m.InTown, m.TownVisit = true, true
	m.TownPhase = TownPhaseTavern
	food := 0
	order := func(name string) {
		t.Helper()
		for i, o := range m.commissions(&food) {
			if strings.Contains(o.name, name) {
				m.confirmOrder(&food, i)
				return
			}
		}
		t.Fatal("missing service", name)
	}
	gold := m.Gold
	order("Чёрная свеча")
	if !m.Vigil.Candle || m.Gold != gold-15 || m.Vigil.Ash != 1 {
		t.Fatal("gold payment")
	}
	m.Vigil = Vigil{Ash: 5, Hearts: 1}
	order("Чёрная свеча")
	if !m.Vigil.Candle || m.Gold != gold-15 || m.Vigil.Ash != 3 {
		t.Fatal("ash payment")
	}
	m.TownPhase = TownPhaseSmithy
	weapon := m.Party[0].Weapon
	before := weapon.UpgradeLevel
	order("Клеймо")
	if weapon.UpgradeLevel != before+1 || m.Vigil.Ash != 0 || m.Vigil.Hearts != 0 {
		t.Fatal("forge")
	}
}
