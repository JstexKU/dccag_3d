package main

import (
	"fmt"
	"math/bits"
	"testing"
)

func summon(t *testing.T, land int) (Model, *Monster) {
	t.Helper()
	m, _ := combatSample(42)
	m.Floor = land
	m.Combat = nil
	m.vigilWin()
	if m.Vigil.Stage != bellFound {
		t.Fatal("missing bell", land)
	}
	m.chooseBell("bell 2")
	if m.Combat == nil || m.Vigil.Stage != bellFight {
		t.Fatal("missing challenger", land)
	}
	return m, m.Combat.Pack.Members[0]
}

func TestAllDominions(t *testing.T) {
	names, forms, spells, prizes := map[string]bool{}, map[string]bool{}, map[string]bool{}, map[string]bool{}
	for i, l := range lords {
		if names[l.Name] || forms[l.Form] || spells[l.Spell] || prizes[l.Seal] || l.Gift == "" || l.Effect == "" {
			t.Fatal("duplicate profile", l)
		}
		names[l.Name], forms[l.Form], spells[l.Spell], prizes[l.Seal] = true, true, true, true
		m, b := summon(t, i+1)
		c := m.Combat
		if b.Lord != i+1 || b.title(m.Lang) != l.Name || b.form() != l.Form || b.Type == MobDragon || !c.telegraphs(b) {
			t.Fatal(l.Name)
		}
		m.prepare(b, m.Party[0])
		if !c.Charged || m.dangerView()["rage"] != false {
			t.Fatal("first phase", l.Name)
		}
		m.injure(b, b.HP*3)
		m.enchantStrike(m.Party[1], b, 99)
		m.finishRite()
		if b.HP != b.MaxHP/2 || b.IsDead || !c.Rite.Second || m.dangerView()["name"] != l.Spell || bits.OnesCount(uint(c.Flanks)) != l.Radius+1 {
			t.Fatal("bad transition", l.Name, c.Rite, m.dangerView())
		}
		m.strikeWard(b, m.Party[0], "")
		m.strikeWard(b, m.Party[0], "")
		if c.Rite.Broken || c.Flanks == 0 {
			t.Fatal("duplicate actor", l.Name)
		}
		m.strikeWard(b, m.Party[1], "")
		if !c.Rite.Broken || c.Flanks != 0 || !c.Charged {
			t.Fatal("missing break", l.Name)
		}
		if h, hit := m.prepare(b, nil); !hit || h != m.Party[c.Marked] {
			t.Fatal("lost direct threat", l.Name)
		}
		m.prepare(b, m.Party[0])
		if c.Rite.Broken || c.Rite.Hands != 0 || c.Flanks == 0 {
			t.Fatal("stale wave", l.Name)
		}
		m.strikeWard(b, m.Party[3], "shatter")
		if !c.Rite.Broken || c.Flanks != 0 {
			t.Fatal("combo", l.Name)
		}
		m.injure(b, b.HP)
		if b.HP != 0 {
			t.Fatal("permanent invulnerability", l.Name)
		}
		b.IsDead = true
		if m.warning() != "" || m.Regalia.Seal != 0 {
			t.Fatal("early reward", l.Name)
		}
		c.Pack.Members[1].IsDead = true
		m.executeCombatTurn()
		if m.Regalia.Seal != i+1 || m.Regalia.Crowns[i] != 1 || m.Vigil.Stage != bellWon {
			t.Fatal("missing seal", l.Name)
		}
		m.chooseBell("bell 3")
		if m.Regalia.Crowns[i] != 1 || !m.InTown {
			t.Fatal("payout duplicated", l.Name)
		}
	}
}
func TestSummonRules(t *testing.T) {
	m, b := summon(t, 12)
	if b.Lord != 1 {
		t.Fatal("second cycle")
	}
	m.endVigil()
	if m.Regalia.Seal != 0 || m.Packs[m.PartyPos] != nil {
		t.Fatal("retreat rewarded")
	}
	m, b = summon(t, 1)
	m.prepare(b, m.Party[2])
	m.Combat.Evacuated = true
	b.HP = b.MaxHP/2 + 1
	b.PoisonTurns = 1
	b.PoisonDmg = 200
	if m.tickMonsterStatuses(b) {
		t.Fatal("poison skipped phase")
	}
	m.finishRite()
	if m.Combat.Marked != 2 || !m.Combat.Evacuated || !m.Combat.Rite.Second {
		t.Fatal("lost rescue")
	}
	m.Vigil.Candle = true
	if h, ok := m.prepare(b, nil); ok || h != nil || m.Vigil.Candle || m.warning() != "" {
		t.Fatal("candle")
	}
	if p := spawnMonsterPack(true, 10); p.Members[0].Type != MobDragon || p.Members[0].Lord != 0 {
		t.Fatal("replaced dragon")
	}
}
func TestSealEffects(t *testing.T) {
	m, b := combatSample(42)
	m.Combat.Round = 2
	h := m.Party[0]
	for i := 1; i <= biomeCount; i++ {
		m.Regalia.Seal = i
		h.HP, h.MaxHP, h.MP, h.MaxMP, h.Stress = 20, 100, 0, 20, 36
		h.IsGuarding = true
		b.HP, b.PoisonTurns = 22, 1
		if i == basalt {
			b.HP = b.MaxHP
		}
		hit := m.sealAttack(b, 100, "skill", "blast")
		guard := m.sealDefend(h, 100)
		m.sealVictory()
		if hit == 100 && guard == 100 && h.HP == 20 && h.MP == 0 && h.Stress == 36 {
			t.Fatal("inert seal", i)
		}
	}
	m.Regalia = regalia{}
	m.Combat = nil
	m.InTown = true
	for n := 1; n <= biomeCount; n++ {
		cmd := fmt.Sprintf("seal %d", n)
		m.wearSeal(cmd)
		if m.Regalia.Seal == n {
			t.Fatal("unearned seal", n)
		}
		m.Regalia.Crowns[n-1] = 1
		m.wearSeal(cmd)
		if m.Regalia.Seal != n {
			t.Fatal("could not equip", n)
		}
	}
	m.InTown = false
	m.wearSeal("seal 1")
	if m.Regalia.Seal != biomeCount {
		t.Fatal("swapped on road")
	}
}
func TestLordWaveEffects(t *testing.T) {
	for i := 1; i <= biomeCount; i++ {
		m, b := summon(t, i)
		m.Combat.Rite.Second = true
		m.Combat.Round = 2
		m.Combat.Marked = 0
		m.Combat.Flanks = 6
		m.Party[4].IsDowned = true
		h := m.Party[1]
		h.HP, h.MaxHP, h.MP, h.PoisonTurns = 60, 130, 0, 1
		if i == tide {
			h.MP = 10
		}
		m.Party[2].IsGuarding = true
		before := m.Party[2].HP
		b.HP = 20
		m.sweep(b)
		want := [...]int{0, 20, 10, 10, 10 + h.TotalDef()/3, 10, 30, 30, 20, 9, 30, 18}
		if 60-h.HP != want[i] || m.Party[2].HP != before || i == tide && h.MP != 4 || i == pyre && h.Stress <= 0 || i == willow && b.HP != 25 {
			t.Fatal("wave", i, h.HP, h.MP, h.Stress, b.HP)
		}
		h.HP = 1
		m.sweep(b)
		if h.HP != 1 {
			t.Fatal("wave lethal", i)
		}
	}
}
