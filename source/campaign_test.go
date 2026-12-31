package main

import (
	"math/rand"
	"os"
	"testing"
)

func TestCampaignEnd(t *testing.T) {
	path := t.TempDir() + "/test"
	d := stream(91, 0)
	m := initialModelWithRNG(rand.New(d), TownLegacy{SmithyLevel: 3}, nil)
	m.State = StatePlaying
	save := func(rotate bool) {
		r := checkpoint(path, "{}", m, d, 91, -1, 0, 0, false, rotate)
		if r["ok"] != true {
			t.Fatal(r)
		}
	}
	save(false)
	save(true)
	if _, err := os.Stat(path + ".bak"); err != nil {
		t.Fatal(err)
	}
	m.State = StateDefeat
	save(true)
	e, r := recoverExp(path)
	if e == nil || r["available"] != false || e.World.State != StateDefeat {
		t.Fatal(r)
	}
	if _, err := os.Stat(path + ".bak"); !os.IsNotExist(err) {
		t.Fatal("defeat backup still active")
	}
	l, _ := inheritProfile(path)
	if l.SmithyLevel != 3 || l.TreasuryGold != legacyAfterRun(m).TreasuryGold {
		t.Fatal(l)
	}
}
func TestCampaignReferences(t *testing.T) {
	path := t.TempDir() + "/test"
	d := stream(42, 0)
	m := initialModelWithRNG(rand.New(d), TownLegacy{}, nil)
	m.State = StatePlaying
	for pos, p := range m.Packs {
		m.startCombat(pos, p)
		c := m.Combat
		c.Focus = p.Members[0]
		c.PotionTo = m.Party[1]
		c.Cmd.Target = m.Party[2]
		c.Focus.PoisonBy = m.Party[3]
		r := checkpoint(path, "{}", m, d, 42, -1, 1, 7, false, false)
		if r["ok"] != true {
			t.Fatal(r)
		}
		e, err := readExp(path)
		if err != nil {
			t.Fatal(err)
		}
		w := e.World
		c = w.Combat
		if c.Pack != w.Packs[pos] || c.Focus != c.Pack.Members[0] || c.PotionTo != w.Party[1] || c.Cmd.Target != w.Party[2] || c.Focus.PoisonBy != w.Party[3] {
			t.Fatal("identity lost")
		}
		for i, tr := range c.TurnQueue {
			idx := e.Links.Queue[i]
			if tr.Type == CombatantHero && tr.HeroRef != w.Party[idx] || tr.Type == CombatantMonster && tr.MonsterRef != c.Pack.Members[idx] {
				t.Fatal(i)
			}
		}
		return
	}
	t.Fatal("no packs")
}

func TestCampaignSquares(t *testing.T) {
	d := stream(42, 0)
	m := initialModelWithRNG(rand.New(d), TownLegacy{}, nil)
	m.State = StatePlaying
	points := []Point{{40, 28}, {49, 29}, {15, 15}, {72, 14}, {71, 42}, {73, 45}}
	for _, p := range points {
		if !m.Town.walkable(p) {
			t.Fatal("new square is blocked", p)
		}
		m.Town.setWall(p.X, p.Y)
	}
	path := t.TempDir() + "/old-map"
	if r := checkpoint(path, "{}", m, d, 42, -1, 0, 0, false, false); r["ok"] != true {
		t.Fatal(r)
	}
	e, r := recoverExp(path)
	if e == nil || e.Draws != d.N {
		t.Fatal(r)
	}
	for _, p := range points {
		if !e.World.Town.walkable(p) {
			t.Fatal("old map still blocked", p)
		}
	}
	for _, p := range []Point{{14, 12}, {43, 40}, {70, 42}} {
		if e.World.Town.walkable(p) {
			t.Fatal("obstacle removed", p)
		}
	}
}
