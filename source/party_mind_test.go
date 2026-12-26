package main

import (
	"reflect"
	"testing"
)

func TestVolunteerWindow(t *testing.T) {
	m, boss := combatSample(42)
	m.ManualMode = false
	m.ensureIDs()
	c := m.Combat
	c.Pack.IsMiniBoss = true
	boss.Type = MobMiniExecutioner
	boss.Atk = 24
	c.Marked = 0
	c.Charged = true
	target, friend, other := m.Party[0], m.Party[1], m.Party[2]
	target.HP = 5
	friend.MP, other.MP = friend.MaxMP, other.MaxMP
	m.Chronicle.Bonds = map[fellowship]int{pair(target, friend): 2}
	c.TurnQueue = []TurnOrderEntry{{HeroRef: other}, {HeroRef: friend}, {Type: CombatantMonster, MonsterRef: boss}}
	c.TurnIdx = 1
	if m.intervene(other) != CmdNone {
		t.Fatal("didn't leave room for partner")
	}
	c.TurnIdx = 2
	if m.intervene(other) != CmdRescue {
		t.Fatal("deferred rescue past the windup")
	}
	m.FieldNotes = nil
	c.TurnIdx = 1
	before := friend.MP
	m.executeCombatTurn()
	if !c.Evacuated || friend.MP != before-escapeCost || c.TurnIdx != 2 || c.SavedPair != pair(target, friend) {
		t.Fatal("rescue must consume the partner’s turn and mana")
	}
	if m.intervene(other) != CmdNone || len(m.FieldNotes) != 1 {
		t.Fatal("double rescue")
	}
	c.Evacuated = false
	m.Vigil.Candle = true
	if m.intervene(friend) != CmdNone {
		t.Fatal("wasted candle")
	}
	m.Vigil.Candle = false
	friend.MP = 0
	friend.Role.CanGuard = true
	friend.HP, friend.MaxHP = 130, 130
	if m.intervene(friend) != CmdCover {
		t.Fatal("missed free cover")
	}
	target.MP = 0
	if m.intervene(target) != CmdGuard {
		t.Fatal("no last stand")
	}
	friend.Affliction = AfflictionSelfish
	if m.intervene(friend) != CmdNone {
		t.Fatal("selfish volunteer")
	}
}

func TestFieldMedic(t *testing.T) {
	m, boss := combatSample(42)
	m.ManualMode = false
	first, critical, ally := m.Party[0], m.Party[1], m.Party[2]
	first.MaxHP, first.HP = 100, 42
	critical.MaxHP, critical.HP = 100, 13
	if m.triage(ally) != critical {
		t.Fatal("treated the first instead of the weakest")
	}
	ally.Class = ClassMonk
	ally.Potions = []*Potion{{Type: PotionHP, Power: 20}}
	m.Combat.TurnQueue = []TurnOrderEntry{{HeroRef: ally}, {MonsterRef: boss, Type: CombatantMonster}}
	m.executeCombatTurn()
	if len(ally.Potions) != 0 || critical.HP != 33 || first.HP != 42 || boss.HP != 70 {
		t.Fatal("donation", len(ally.Potions), critical.HP)
	}
	m.ManualMode = true
	if m.triage(ally) != first || len(m.fieldVoice()) != 0 {
		t.Fatal("manual override")
	}
	m.ManualMode = false
	m.pilot("pilot instinct 0")
	if m.triage(ally) != first || len(m.fieldVoice()) != 0 {
		t.Fatal("classic override")
	}
	m.pilot("pilot profile 0")
	if m.adaptive() {
		t.Fatal("profile overrode pilot choice")
	}
}

func TestIntentPreview(t *testing.T) {
	m, a := combatSample(42)
	m.ManualMode = false
	h := m.Party[2]
	h.Class = ClassMage
	m.Combat.TurnQueue[1].HeroRef = h
	b := &Monster{ID: 2, Type: MobSkeleton, HP: 95, MaxHP: 95, PoisonTurns: 2}
	m.Combat.Pack.Members = append(m.Combat.Pack.Members, b)
	m.Combat.TurnIdx = 1
	for i := 0; i < 5; i++ {
		if m.pickTarget() != b || len(m.FieldNotes) != 0 || b.PoisonTurns != 2 {
			t.Fatal("impure preview")
		}
	}
	a.HP = 1
	if m.attackPlan(h) != a {
		t.Fatal("ignored easy finish")
	}
	a.Hunter = bastion
	if m.attackPlan(h) != b {
		t.Fatal("ignored bastion escort")
	}
	m.ManualMode = true
	m.Combat.Focus = a
	if m.pickTarget() != a {
		t.Fatal("player focus lost")
	}
}

func TestMarchDecisions(t *testing.T) {
	m := cryptFloor(42, 1)
	m.ManualMode = false
	m.CurrentQuest = AutoQuest{Type: QuestFindRelic, TargetCount: 1}
	m.Tactics = profile(2)
	if m.safeWay() {
		t.Fatal("bold and healthy")
	}
	hero := m.Party[0]
	hero.Stress = 80
	if !m.safeWay() {
		t.Fatal("stressed")
	}
	m.approachStep()
	m.PartyPos.Y += signOf(m.Crossing.Offset)
	hero.Stress = 0
	if !m.safeWay() {
		t.Fatal("changed course halfway")
	}
	m.Crossing.Selected = 1
	if m.safeWay() {
		t.Fatal("ignored explicit route")
	}
	m.Site = "cache"
	hero.HP = hero.MaxHP / 3
	if m.siteView()["auto"] != 3 {
		t.Fatal("ignored wounds")
	}
	m.Site = "trap"
	if m.siteView()["auto"] != 1 {
		t.Fatal("trap danger")
	}
	for _, h := range m.Party {
		h.HP, h.MaxHP = 100, 100
		h.Stress = 0
		h.MP = h.MaxMP
	}
	hero.Class = ClassRogue
	if m.siteView()["auto"] != 2 {
		t.Fatal("no specialist")
	}
	m.Tactics.SkipTraps = true
	if m.siteView()["auto"] != 1 {
		t.Fatal("ignored skip")
	}
	m.Site = ""
	m.Packs = map[Point]*MonsterPack{}
	m.Stats.TotalSteps = 41
	hero.HP = 21
	m.PartyPos = m.Crossing.Fire
	m.provisions = 1
	if !m.stepCamp() {
		t.Fatal("waiting for fixed rest tick")
	}
	if m.restOpportunity() {
		t.Fatal("repeat rest")
	}
}

func TestKnownDetour(t *testing.T) {
	m := cryptFloor(42, 1)
	m.ManualMode = false
	m.CurrentQuest = AutoQuest{Type: QuestOpenChests, TargetCount: 1}
	m.Packs = map[Point]*MonsterPack{}
	p := m.Crossing.Fork
	for y := range m.Explored {
		clear(m.Explored[y])
	}
	for i := 0; i <= 9; i++ {
		m.Grid[p.Y][p.X+i] = TileFloor
		m.Explored[p.Y][p.X+i] = true
	}
	m.Grid[p.Y][p.X+9] = TileChest
	check := func(expected bool) {
		t.Helper()
		step, ok := m.marchRoutes(dungeonBFSDirections[:]).nearbyErrand()
		if ok != expected || ok && step != (Point{p.X + 1, p.Y}) {
			t.Fatal(step, ok, expected)
		}
	}
	check(false)
	m.Grid[p.Y][p.X+8] = TileChest
	check(true)
	m.Explored[p.Y][p.X+3] = false
	check(false)
	m.Explored[p.Y][p.X+3] = true
	block := Point{p.X + 4, p.Y}
	m.Packs[block] = &MonsterPack{}
	check(false)
	delete(m.Packs, block)
	m.Grid[block.Y][block.X] = TileTrappedChest
	check(false)
	m.Grid[block.Y][block.X] = TileStairs
	check(false)
	old := m.FieldNotes
	m.pilot("pilot show")
	if !reflect.DeepEqual(old, m.FieldNotes) || len(old) != 1 {
		t.Fatal("preview journal")
	}
}
