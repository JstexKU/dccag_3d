package main

import (
	"reflect"
	"strings"
	"testing"
)

func storySample(seed int64, floor int) Model {
	m := initialModelWithRNG(newSessionRNG(seed), TownLegacy{}, nil)
	m.ensureIDs()
	m.State = StatePlaying
	m.ManualMode = true
	m.Floor = floor
	m.PartyPos = Point{wingWidth, 5}
	m.meet(seed)
	return m
}

func TestEncounterFlow(t *testing.T) {
	for i := range biomeCount {
		m := storySample(42, i+1)
		c := &m.Chronicle
		o := c.Offer
		if !m.validChronicle() || o == nil || o.Land != i || o.Speaker == o.Partner {
			t.Fatal(i, o)
		}
		o.Rare = ""
		o.Prize = i
		v := m.taleView()
		if v["name"] != legends[i].Title || v["item"] != legends[i].Name {
			t.Fatal(v)
		}
		for _, cmd := range []string{"partner +", "partner -", "tick", "tale 4", "site 1"} {
			m.decideEncounter(cmd)
		}
		if !reflect.DeepEqual(v, m.taleView()) {
			t.Fatal("preview rerolled", i)
		}
		m.decideEncounter("tale 1")
		if !m.validChronicle() || c.Vow == nil || c.Worn != 0 || !m.burden(o.Trial) {
			t.Fatal(i)
		}
		m.settleEncounter()
		if !c.Collection[i] || c.Worn != i+1 || c.Vow != nil || m.trustOf(o) != -1 || m.burden(o.Trial) {
			t.Fatal(i)
		}
		m.settleEncounter()
		m.meet(42)
		if c.Offer != nil || len(c.Entries) != 1 {
			t.Fatal("repeated encounter", i)
		}
		m.leaveEncounter()
		m.City.Visits++
		m.meet(42)
		if c.Offer == nil || m.trustOf(c.Offer) != -1 {
			t.Fatal("no reunion", i)
		}
		c.Offer.Rare = ""
		if m.taleView()["name"] != "Пепел ссоры" {
			t.Fatal("missing grudge")
		}
		m.decideEncounter("tale 2")
		m.settleEncounter()
		if m.trustOf(o) != 1 {
			t.Fatal("reconciliation")
		}
		c.shift(m.Party[o.Speaker], m.Party[o.Partner], 1)
		c.Offer = o
		if m.taleView()["name"] != "Два сердца" {
			t.Fatal("friendship")
		}
		m.decideEncounter("tale 1")
		if m.burden(o.Trial) {
			t.Fatal("friends gain curse")
		}
		m.settleEncounter()
		if m.Vigil.Ash < 3 || m.trustOf(o) != 1 {
			t.Fatal("copy")
		}
	}
}
func TestRareAndLostOaths(t *testing.T) {
	for _, seed := range []int64{4, 61} {
		m := storySample(seed, 1)
		o := m.Chronicle.Offer
		if o.Rare == "" || seed == 61 && o.Prize != 9 {
			t.Fatal(seed, o)
		}
		m.decideEncounter("tale 2")
		m.settleEncounter()
		if m.trustOf(o) != 2 {
			t.Fatal("rare pledge")
		}
	}
	m := storySample(42, 1)
	o := m.Chronicle.Offer
	m.decideEncounter("tale 2")
	m.Party[o.Partner].IsDowned = true
	m.settleEncounter()
	if m.trustOf(o) != 0 || m.Chronicle.Vow != nil {
		t.Fatal("fallen ally")
	}
	m.Chronicle.Offer = o
	m.decideEncounter("tale 1")
	m.leaveEncounter()
	if !m.validChronicle() || m.Chronicle.Worn != 0 || m.burden(o.Trial) {
		t.Fatal("early return")
	}
	m.Training = true
	m.meet(42)
	if m.Chronicle.Offer != nil {
		t.Fatal("training")
	}
	m.Training = false
	m.meet(42)
	m.decideEncounter("tale 3")
	m.settleEncounter()
	if m.Chronicle.Worn != 0 || m.Chronicle.Vow != nil {
		t.Fatal("decline")
	}
}
func TestPersistentBonds(t *testing.T) {
	m, _ := combatSample(42)
	m.ensureIDs()
	c := &m.Chronicle
	a, b := m.Party[0], m.Party[1]
	c.shift(a, b, -1)
	if m.omenHit(a, 20) != 22 || m.omenHit(a, 20) != 20 {
		t.Fatal("grudge or duplicate")
	}
	m.Combat.Aided = 0
	m.Party[1] = m.newCompanion(1)
	if m.omenHit(a, 20) != 20 {
		t.Fatal("recruit inherited bond")
	}
	m.Party[3] = b
	m.Combat.SavedPair = pair(b, a)
	m.bondVictory()
	if c.Bonds[pair(a, b)] != 0 {
		t.Fatal("rescue")
	}
	c.shift(a, b, 1)
	c.shift(a, m.Party[2], 2)
	if m.omenHit(a, 20) != 12 || m.omenHit(b, 20) != 16 || m.omenHit(b, 20) != 20 {
		t.Fatal("support or double trigger")
	}
	m.Combat.Aided = 0
	a.IsDowned = true
	if m.omenHit(b, 20) != 20 {
		t.Fatal("downed protector")
	}
}
func TestElevenArtifacts(t *testing.T) {
	m, a := combatSample(42)
	m.ensureIDs()
	h := m.Party[0]
	c := &m.Chronicle
	c.Worn = artifactCrown
	if m.omenHit(h, 20) != 10 || m.omenHit(h, 20) != 20 {
		t.Fatal("crown")
	}
	h.MP = 0
	c.Worn = artifactCoin
	m.omenAttack(h, a, 10, "strike", "")
	if h.MP != 2 {
		t.Fatal("coin")
	}
	for _, q := range []struct {
		id, hp      int
		kind, combo string
		want        int
	}{
		{artifactBrand, 10, "strike", "", 25}, {artifactMirror, a.MaxHP, "skill", "", 25},
		{artifactSpore, 10, "strike", "blast", 29}, {artifactSpore, 10, "skill", "shatter", 29},
		{artifactScroll, 10, "skill", "", 25}, {artifactKey, 10, "strike", "", 24},
	} {
		c.Worn = q.id
		a.HP = q.hp
		m.Combat.Pack.IsMiniBoss = true
		if n := m.omenAttack(h, a, 20, q.kind, q.combo); n != q.want {
			t.Fatal(q.id, n)
		}
	}
	h.MaxHP = 100
	h.HP = 40
	c.Worn = artifactWillow
	m.winChronicle()
	if h.HP != 48 {
		t.Fatal("willow")
	}
	c.Worn = artifactTooth
	if m.omenHit(h, 20) != 15 {
		t.Fatal("tooth")
	}
	c.Worn = artifactSand
	if m.omenSpeed() != 4 {
		t.Fatal("sand")
	}
	before := m.reduceStress(h, 100)
	c.Worn = artifactHalo
	if m.reduceStress(h, 100) >= before {
		t.Fatal("halo")
	}
	c.Collection[artifactHalo-1] = true
	c.Collection[0] = true
	m.attune("attune 1")
	if c.Worn != artifactHalo {
		t.Fatal("changed in combat")
	}
	m.Combat = nil
	m.InTown = true
	m.attune("attune 3")
	if c.Worn != artifactHalo || !strings.Contains(m.attune("attune 1"), legends[0].Name) || c.Worn != 1 {
		t.Fatal("collection")
	}
}
