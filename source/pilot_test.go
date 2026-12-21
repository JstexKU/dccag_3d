package main

import (
	"math/rand"
	"strings"
	"testing"
)

func pilotWorld() Model {
	m := initialModelWithRNG(rand.New(rand.NewSource(42)), TownLegacy{ChurchLevel: 10}, nil)
	m.State = StatePlaying
	m.ManualMode = false
	m.InTown = true
	m.Gold = 65
	m.Tactics.Reserve = 50
	m.enterBuilding(m.Town.buildingFor(TownPhaseChurch))
	m.TownDwell = 0
	return m
}
func TestReserveAndLimit(t *testing.T) {
	m := pilotWorld()
	m.Party[0].Stress = 55
	m.initChurchScreen()
	if len(m.ChurchState.Offers) == 0 || m.ChurchState.Offers[0].Cost != 20 {
		t.Fatal(m.ChurchState)
	}
	m.stepTownVisit()
	if m.Gold != 65 || m.Party[0].Stress != 55 || len(m.Decisions) != 1 || !m.Decisions[0].Skipped || !strings.Contains(m.Decisions[0].Reason, "65 − 20 = 45, резерв 50") {
		t.Fatal(m.Decisions)
	}
	t.Log(m.Decisions)
	m = pilotWorld()
	m.Gold = 90
	m.Party[0].Stress = 55
	m.Party[1].Stress = 55
	m.Tactics.PurchaseLimit = 1
	m.initChurchScreen()
	m.stepTownVisit()
	m.stepTownVisit()
	if m.Gold != 70 || m.AutoPurchases != 1 || !strings.Contains(m.Decisions[1].Reason, "Лимит") {
		t.Fatal(m.Decisions)
	}
	m.enterTown(RetreatBagFull)
	if m.AutoPurchases != 0 {
		t.Fatal("counter not reset")
	}
}
func TestHandoffAndCheaperAlternative(t *testing.T) {
	m := pilotWorld()
	m.enterBuilding(m.Town.buildingFor(TownPhaseTavern))
	m.TownDwell = 0
	m.stepTownVisit()
	if m.Gold != 55 || m.AutoPurchases != 1 || len(m.Decisions) != 2 || !m.Decisions[0].Skipped {
		t.Fatal(m.Decisions)
	}
	m.handover()
	if !m.ManualMode || m.TownVisit {
		t.Fatal("manual")
	}
	m.handover()
	if m.TownPhase == TownPhaseTavern || m.AutoPurchases != 1 || m.Gold != 55 {
		t.Fatal("duplicate rest")
	}
	m = pilotWorld()
	m.ManualMode = true
	m.enterBuilding(m.Town.buildingFor(TownPhaseTavern))
	m.visitKey("enter")
	m.handover()
	if m.TownPhase == TownPhaseTavern || m.Gold != 25 || m.AutoPurchases != 0 {
		t.Fatal("manual purchase")
	}
}
func TestPilotSaveAndContract(t *testing.T) {
	m := pilotWorld()
	m.pilot("pilot adjust 10 1")
	m.pilot("pilot profile 0")
	if m.Tactics.Reserve != 50 || m.Tactics.PurchaseLimit != 1 || !m.Tactics.SkipTraps {
		t.Fatal(m.Tactics)
	}
	m.Party[0].Stress = 55
	m.initChurchScreen()
	m.stepTownVisit()
	path := t.TempDir() + "/pilot"
	d := stream(42, 0)
	m.AutoPurchases = 1
	if r := checkpoint(path, "{}", m, d, 42, -1, 0, 0, false, false); r["ok"] != true {
		t.Fatal(r)
	}
	e, _ := recoverExp(path)
	if e == nil || e.World.Tactics != m.Tactics || e.World.AutoPurchases != 1 || e.World.Decisions[0] != m.Decisions[0] {
		t.Fatal("restore")
	}
	m.ManualMode = true
	m.enterBuilding(m.Town.buildingFor(TownPhaseGuild))
	m.CurrentQuest = m.board()[1]
	m.CurrentQuest.Current = 1
	goal := -1
	if !strings.Contains(m.boardKey("enter", &goal), "Повторите") || m.CurrentQuest.Current != 1 || goal != -1 {
		t.Fatal("quest changed without consent")
	}
	m.boardKey("enter", &goal)
	if m.CurrentQuest.Type != m.board()[0].Type || goal != m.Town.Gate {
		t.Fatal("confirmation failed")
	}
}
