package main

import (
	"strings"
	"testing"
)

func TestJourneyManual(t *testing.T) {
	m := pilotWorld()
	m.ManualMode = true
	m.enterBuilding(m.Town.buildingFor(TownPhaseGuild))
	goal := -1
	pick := func(i int) string { m.GuildState.Cursor = len(m.ordinaryRows()) + i; return m.boardKey("enter", &goal) }
	pick(0)
	if m.Journey.Kind != 1 {
		t.Fatal(m.Journey)
	}
	m.departFromTown(departurePlan{Floor: 1})
	for i := 0; i < 800 && !m.InTown; i++ {
		if m.State == StateDefeat {
			t.Fatal("defeat")
		}
		if m.Combat != nil {
			if m.awaitingCommand() {
				m.performManualAction(manualActionForKey("a"))
			} else {
				m.executeCombatTurn()
			}
			continue
		}
		if m.Journey.ready() && m.Grid[m.PartyPos.Y][m.PartyPos.X] == TileExit {
			m.manualLeave()
			break
		}
		p, ok := m.firstDungeonStep(dungeonBFSDirections[:], false, false, func(p Point, v Tile) bool {
			if m.Journey.ready() {
				return v == TileExit
			}
			return m.Packs[p] != nil
		})
		if !ok {
			p, ok = m.firstDungeonStep(dungeonBFSDirections[:], false, false, m.isFrontier)
		}
		if !ok {
			t.Fatal("no path")
		}
		m.manualMove(p.X-m.PartyPos.X, p.Y-m.PartyPos.Y)
	}
	if !m.InTown || !m.Journey.ready() {
		t.Fatal(m.Journey, m.InTown)
	}
	m.enterBuilding(m.Town.buildingFor(TownPhaseGuild))
	before := m.Gold
	pick(0)
	if m.Gold != before+90 || m.collectJourney(false) != "" || m.Journey.Paid != 1 {
		t.Fatal(m.Gold, before)
	}
}
func TestJourneyRefuseDefeatAndResume(t *testing.T) {
	m := pilotWorld()
	m.ManualMode = true
	m.enterBuilding(m.Town.buildingFor(TownPhaseGuild))
	m.journeyKey(1)
	if !strings.Contains(m.journeyKey(1), "Повторите") {
		t.Fatal("no warning")
	}
	m.journeyKey(1)
	m.autoJourney()
	if m.Journey.Kind != 0 {
		t.Fatal("decline")
	}
	m.journeyKey(1)
	m.InTown = false
	m.checkQuestProgress(QuestOpenChests, "", 1)
	for i := 0; i < 4; i++ {
		m.advance("kill")
	}
	m.advance("win")
	m.InTown = true
	m.State = StateDefeat
	if m.collectJourney(true) != "" {
		t.Fatal("paid on defeat")
	}
	m.State = StatePlaying
	path := t.TempDir() + "/quest"
	save := func() {
		if r := checkpoint(path, "{}", m, stream(42, 0), 42, -1, 0, 0, false, false); r["ok"] != true {
			t.Fatal(r)
		}
		e, _ := recoverExp(path)
		if e == nil {
			t.Fatal("load")
		}
		m = e.World
	}
	save()
	if m.collectJourney(true) == "" || m.Legacy.TotalInvested != 300 {
		t.Fatal(m.Journey)
	}
	save()
	if m.collectJourney(false) != "" || m.Journey.Paid != 1 {
		t.Fatal("duplicate")
	}
}
func TestJourneyAuto(t *testing.T) {
	m := pilotWorld()
	m.departFromTown(departurePlan{Floor: 1})
	for i := 0; i < 6000 && m.Journey.Paid < 2; i++ {
		m.advanceAutomaticTick(m.TickGen)
	}
	if m.Journey.Paid < 2 {
		t.Fatal(m.Journey, m.Floor)
	}
}
func TestCycle(t *testing.T) {
	m := pilotWorld()
	m.InTown = false
	for i := 1; i <= 11; i++ {
		m.Floor = i
		m.initDungeonForFloor(i)
		m.descend("")
		if m.Journey.Summary != (i == 11) {
			t.Fatal(i)
		}
	}
	m.Journey.Summary = false
	m.Floor = 11
	m.descend("")
	if m.Journey.Summary || m.Floor != 12 {
		t.Fatal("repeat")
	}
}
func TestThreats(t *testing.T) {
	for typ := range threats {
		m, b := combatSample(42)
		b.ID = 1
		b.Type = typ
		b.HP = 40
		b.MaxHP = 80
		m.Combat.Pack.IsMiniBoss = true
		h := m.Party[0]
		h.HP = 1
		h.MP = 12
		h.Stress = 0
		if a, _ := m.prepare(b, h); a != nil || m.warning() == "" {
			t.Fatal(typ)
		}
		if a, on := m.prepare(b, m.Party[1]); a != h || !on || m.warning() != "" {
			t.Fatal("target")
		}
		h.IsGuarding = true
		if m.special(b, h, 12) != 12 || h.Stress != 0 || h.MP != 12 || b.HP != 40 {
			t.Fatal("guard")
		}
		h.IsGuarding = false
		d := m.special(b, h, 12)
		if d == 12 && h.Stress == 0 && h.MP == 12 && b.HP == 40 {
			t.Fatal("no effect", typ)
		}
	}
}

func TestChargedTurn(t *testing.T) {
	for typ := range threats {
		m, b := combatSample(71)
		m.Combat.Pack.IsMiniBoss = true
		b.Type = typ
		m.executeCombatTurn()
		if m.warning() == "" || len(m.History) == 0 || m.History[0].Kind != "windup" {
			t.Fatal(typ, m.History)
		}
		target := m.Combat.Marked
		m.manualGuard(m.Party[target])
		m.Combat.TurnIdx = 0
		m.executeCombatTurn()
		if m.warning() != "" || m.visualAttack["victim"] != target {
			t.Fatal(typ, target, m.visualAttack)
		}
	}
}
