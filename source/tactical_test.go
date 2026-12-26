package main

import "testing"

func TestScreenEncounter(t *testing.T) {
	m := cryptFloor(42, 1)
	m.ManualMode = false
	m.Crossing.Passed = true
	m.CurrentQuest = AutoQuest{Type: QuestPurgeBiome}
	m.Tactics = DefaultTactics()
	m.MapWidth, m.MapHeight = 4, 1
	m.Grid = [][]Tile{{TileExit, TileFloor, TileFloor, TileFloor}}
	m.Explored = [][]bool{{true, true, true, true}}
	m.PartyPos = Point{2, 0}
	enemy := Point{3, 0}
	back := Point{1, 0}
	mob := &Monster{HP: 50, Atk: 1}
	m.Packs = map[Point]*MonsterPack{enemy: {Members: []*Monster{mob}}}
	h := m.Party[0]
	h.HP, h.MaxHP = 20, 100
	check := func(want Point, withdraw bool) {
		t.Helper()
		if got := m.findNextStep(); got != want || m.PilotWithdraw != withdraw {
			t.Fatal(got, m.PilotWithdraw, m.evaluateRetreat())
		}
	}
	check(enemy, false)
	mob.Atk = 80
	m.Tactics.ClassicPilot = true
	check(enemy, false)
	m.Tactics = profile(2)
	check(enemy, false)
	m.Tactics = DefaultTactics()
	m.Grid[0][1] = TileWall
	check(enemy, false)
	m.Grid[0][1] = TileFloor
	check(back, true)
	delete(m.Packs, enemy)
	m.PartyPos = back
	check(Point{0, 0}, true)
	m.Combat = &ActiveCombat{}
	if m.evaluateRetreat() != RetreatNone {
		t.Fatal("march order forced a paid escape")
	}
	m.Combat = nil
	m.changeManualMode()
	if m.PilotWithdraw {
		t.Fatal("stale retreat order")
	}
}

func TestAidBeforeStrike(t *testing.T) {
	m, mob := combatSample(42)
	m.ManualMode = false
	m.Tactics = DefaultTactics()
	patient, donor := m.Party[0], m.Party[1]
	patient.HP, patient.MaxHP = 35, 100
	donor.Class = ClassMonk
	donor.HP = donor.MaxHP
	donor.Potions = []*Potion{{Type: PotionHP, Power: 20}}
	mob.Atk = 40
	mob.Affix = AffixFire
	c := m.Combat
	c.TurnQueue = []TurnOrderEntry{{HeroRef: donor}, {HeroRef: patient}, {Type: CombatantMonster, MonsterRef: mob}}
	c.TurnIdx = 1
	if m.partyAction(donor, mob).Kind == CmdPotion {
		t.Fatal("patient moves first")
	}
	c.TurnQueue[1], c.TurnQueue[2] = c.TurnQueue[2], c.TurnQueue[1]
	c.Aimer, c.Aim = mob.ID, 1
	if m.partyAction(donor, mob).Kind == CmdPotion {
		t.Fatal("enemy targets another hero")
	}
	c.Aimer = 0
	patient.IsGuarding = true
	if m.partyAction(donor, mob).Kind == CmdPotion {
		t.Fatal("guard already sufficient")
	}
	patient.IsGuarding = false
	m.Tactics.PotionHPPct = 30
	if m.partyAction(donor, mob).Kind == CmdPotion {
		t.Fatal("ignored potion threshold")
	}
	m.Tactics.PotionHPPct = 40
	c.TurnIdx = 0
	m.executeCombatTurn()
	if patient.HP != 55 || len(donor.Potions) != 0 || c.TurnIdx != 1 || mob.HP != 70 {
		t.Fatal(patient.HP, donor.Potions, c.TurnIdx, mob.HP)
	}
}
