package main

import (
	"os"
	"regexp"
	"slices"
	"testing"
)

func combatSample(seed int64) (Model, *Monster) {
	m := initialModelWithRNG(newSessionRNG(seed), TownLegacy{}, nil)
	m.ManualMode = true
	m.State = StatePlaying
	a := &Monster{ID: 1, Type: MobGoblin, NameKey: "mob.goblin", HP: 70, MaxHP: 70, Atk: 14}
	m.startCombat(m.PartyPos, &MonsterPack{Members: []*Monster{a}})
	m.Combat.TurnQueue = []TurnOrderEntry{{Type: CombatantMonster, MonsterRef: a}, {Type: CombatantHero, HeroRef: m.Party[0]}}
	return m, a
}
func TestMeter(t *testing.T) {
	m, a := combatSample(42)
	h := m.Party[0]
	h.HP = 12
	h.PoisonTurns = 1
	h.PoisonDmg = 3
	m.beginTrace(m.Combat, m.Combat.TurnQueue[0])
	m.tickHeroStatuses(h)
	h.HP += 5
	m.hpEvent(h, "heal")
	h.HP -= 7
	m.hpEvent(h, "strike")
	m.finishTrace()
	got := []int{}
	kinds := []string{}
	for _, v := range m.History {
		got = append(got, v.Amount)
		kinds = append(kinds, v.Kind)
	}
	if !slices.Equal(got, []int{-3, 5, -7}) || !slices.Equal(kinds, []string{"poison", "heal", "strike"}) || h.HP != 7 {
		t.Fatal(m.History)
	}
	a.HP = 2
	a.PoisonBy = h
	a.PoisonTurns = 1
	a.PoisonDmg = 80
	m.executeCombatTurn()
	if m.visualAttack != nil || !a.IsDead || m.trace.events[0].Amount != -2 || m.trace.events[0].Source != -1 || m.trace.events[1].Kind != "fall" {
		t.Fatal(m.trace.events)
	}
}
func TestBattleRoster(t *testing.T) {
	data, err := os.ReadFile("types_monster.go")
	if err != nil {
		t.Fatal(err)
	}
	ids := regexp.MustCompile(`MonsterType = "([^"]+)"`).FindAllSubmatch(data, -1)
	if len(ids) != 38 {
		t.Fatal(len(ids))
	}
	n := 0
	for _, id := range ids {
		for _, aff := range []MonsterAffix{AffixFire, AffixPoison, AffixStone, AffixVampiric, AffixFrost} {
			n++
			m, a := combatSample(int64(n))
			a.Type = MonsterType(id[1])
			a.NameKey = "mob." + string(a.Type)
			a.Affix = aff
			if len(m.initiative()) != 2 || m.initiative()[0]["key"] != 1 {
				t.Fatal(id)
			}
			m.executeCombatTurn()
			if m.visualAttack == nil || m.visualAttack["style"] != mobStyle(a) || len(m.History) == 0 {
				t.Fatal(id, aff, m.History)
			}
			if len(m.initiative()) > 0 && m.initiative()[0]["key"] == 1 && !m.Party[0].IsDowned {
				t.Fatal(m.initiative())
			}
		}
	}
	t.Log("38 species x 5 aspects", n)
}
func TestSkippedTurnAndThorns(t *testing.T) {
	m, a := combatSample(77)
	m.Combat.TurnIdx = 1
	h := m.Party[0]
	h.IsDowned = true
	m.executeCombatTurn()
	if len(m.History) != 0 || len(m.trace.events) != 0 {
		t.Fatal("skipped hero attacked")
	}
	h.IsDowned = false
	m.beginTrace(m.Combat, m.Combat.TurnQueue[0])
	m.visualAttack = J{"hero": false, "victim": 0, "outcome": "hit"}
	a.HP -= 3
	m.hpEvent(a, "retaliate")
	if m.History[0].Source != -1 || m.History[0].Target != 1 {
		t.Fatal(m.History)
	}
}
