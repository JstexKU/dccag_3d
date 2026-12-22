package main

import (
	"math/bits"
	"testing"
)

func TestLockedStrike(t *testing.T) {
	for seed := int64(33); seed < 62; seed++ {
		m, a := combatSample(seed)
		m.announceStrike()
		target := m.Combat.Aim
		if m.Combat.Aimer != a.ID || m.dangerView()["aim"] != target {
			t.Fatal("no aim", seed)
		}
		for n := 0; n < 10; n++ {
			m.announceStrike()
		}
		m.executeCombatTurn()
		if m.Combat.Aimer != 0 || m.visualAttack == nil {
			t.Fatal(seed)
		}
		if m.visualAttack["outcome"] != "guarded" && m.visualAttack["victim"] != target {
			t.Fatal(seed, target, m.visualAttack)
		}
	}
}

func TestAllBossTelegraphs(t *testing.T) {
	if len(waves) != 6 || len(threats) != len(waves) {
		t.Fatal("missing move")
	}
	for kind, w := range waves {
		for _, rage := range []bool{false, true} {
			for primary := range partySize {
				m, b := combatSample(42)
				b.Type = kind
				if kind == MobDragon {
					m.Combat.Pack.IsBoss = true
				} else {
					m.Combat.Pack.IsMiniBoss = true
				}
				n := w.count
				if rage {
					b.HP = b.MaxHP / 2
					n++
				}
				m.announceStrike()
				if m.Combat.Aimer != 0 {
					t.Fatal("ordinary strike before windup")
				}
				for _, h := range m.Party {
					h.MP = 12
					h.IsGuarding = false
				}
				m.prepare(b, m.Party[primary])
				area := m.Combat.Flanks
				if area&(1<<primary) != 0 || bits.OnesCount(uint(area)) != n || m.dangerView()["name"] != w.name || m.Combat.Raging != rage {
					t.Fatal(kind, primary, n, area)
				}
				b.HP = b.MaxHP
				if m.dangerView()["rage"] != rage {
					t.Fatal("phase not locked")
				}
				m.sweep(b)
				for i, h := range m.Party {
					if (h.HP < h.MaxHP || h.MP != 12) != (area&(1<<i) != 0) {
						t.Fatal(kind, primary, i, h.HP, h.MaxHP, h.MP)
					}
					h.HP, h.MP, h.IsGuarding = h.MaxHP, 12, true
				}
				m.sweep(b)
				for _, h := range m.Party {
					if h.HP != h.MaxHP || h.MP != 12 {
						t.Fatal("shield", kind)
					}
				}
			}
		}
	}
}
func TestRescueConsumesTurn(t *testing.T) {
	m, b := combatSample(42)
	m.Combat.Pack.IsMiniBoss = true
	b.Type = MobMiniExecutioner
	defended := m.Party[1]
	m.prepare(b, defended)
	if m.rescue() == "" {
		t.Fatal("foe turn")
	}
	m.Combat.TurnIdx = 1
	h := m.Party[0]
	h.MP = 4
	if m.rescue() == "" || h.MP != 4 || m.Combat.Evacuated {
		t.Fatal("insufficient mana")
	}
	h.MP = 10
	if m.rescue() != "" || h.MP != 5 || m.awaitingCommand() || !m.Combat.Evacuated || m.rescue() == "" {
		t.Fatal("wrong costs or double cast", h.MP)
	}
	before := defended.HP
	flank := bits.TrailingZeros(uint(m.Combat.Flanks))
	side := m.Party[flank]
	side.HP = 2
	m.executeCombatTurn()
	if defended.HP != before || side.HP != 1 || m.warning() != "" {
		t.Fatal("direct and side hit", defended.HP, side.HP)
	}
	for _, ev := range m.History {
		if ev.Kind == "evade" {
			return
		}
	}
	t.Fatal("no event")
}

func TestCandleProtectsEntireParty(t *testing.T) {
	m, b := combatSample(71)
	m.Combat.Pack.IsBoss = true
	b.Type = MobDragon
	m.Vigil.Candle = true
	m.prepare(b, m.Party[0])
	m.executeCombatTurn()
	if m.Vigil.Candle || m.warning() != "" {
		t.Fatal("still charged")
	}
	for _, h := range m.Party {
		if h.HP != h.MaxHP || h.MP != h.MaxMP {
			t.Fatal(h.HP, h.MP)
		}
	}
}
