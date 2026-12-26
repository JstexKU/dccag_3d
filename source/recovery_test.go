package main

import (
	"strings"
	"testing"
)

func TestInjuryRecovery(t *testing.T) {
	m := cryptFloor(5, 1)
	h := m.Party[1]
	h.HP = 1
	h.Speed = 12
	speed := h.TotalSpeed()
	m.impact(h, MobOrc, h.MaxHP)
	m.impact(h, MobDragon, h.MaxHP)
	if h.TotalSpeed() != speed-3 || h.Injury.Battles != 2 {
		t.Fatal(h.Injury)
	}
	m.Combat = &ActiveCombat{}
	m.afterBattle()
	if h.Injury.Battles != 2 {
		t.Fatal("counted initial fight")
	}
	m.Gold = 0
	m.provisions = 0
	for n := 1; n >= 0; n-- {
		for pos, pack := range m.Packs {
			m.startCombat(pos, pack)
			break
		}
		m.afterBattle()
		if h.Injury.Battles != n {
			t.Fatal(h.Injury)
		}
	}
	if h.TotalSpeed() != speed {
		t.Fatal("penalty remained")
	}
	m.Combat = nil
	h.Injury = Injury{"burn", 2}
	cost := m.skillPrice(h)
	m.City.Reserve = []*Hero{h}
	m.Party = append(m.Party[:1], m.Party[2:]...)
	m.Combat = &ActiveCombat{}
	m.afterBattle()
	if m.skillPrice(h) != cost-2 {
		t.Fatal("reserve")
	}
}

func TestWoundCamp(t *testing.T) {
	m := cryptFloor(5, 1)
	h := m.Party[1]
	h.MaxHP, h.HP = 80, 1
	m.impact(h, MobSkeleton, 35)
	if h.Injury.Kind != "wound" {
		t.Fatal(h.Injury)
	}
	m.applyPotion(h, h, &Potion{Type: PotionHP, Power: 20, Size: SizeSmall})
	if h.HP != 16 {
		t.Fatal(h.HP)
	}
	m.Packs = map[Point]*MonsterPack{}
	m.PartyPos = m.Crossing.Fire
	m.provisions = 1
	m.manualCamp()
	if h.HP != 37 || h.Injury.Kind != "" {
		t.Fatal(h.HP, h.Injury)
	}
}

func TestRecoveryOrders(t *testing.T) {
	m := cryptFloor(5, 1)
	h := m.Party[1]
	h.Injury = Injury{"burn", 2}
	m.Gold = 60
	m.InTown, m.TownVisit = true, true
	m.TownPhase = TownPhaseChurch
	m.LastOuting = &Outing{}
	m.confirmOrder(&m.provisions, 0)
	if h.Injury.Kind != "" || m.Gold != 40 || m.LastOuting.Church != 20 {
		t.Fatal("church", m.Gold, h.Injury)
	}
	it := &EquipItem{Slot: SlotWeapon, Material: MaterialTier{BonusMult: 1}, BaseStat: 20, Wear: 76}
	h.Weapon = it
	m.Combat = &ActiveCombat{}
	m.afterBattle()
	m.Combat = nil
	if it.TotalStat() != 15 || it.Wear != 80 {
		t.Fatal(it)
	}
	m.TownPhase = TownPhaseSmithy
	orders := m.commissions(&m.provisions)
	for i, o := range orders {
		if strings.HasPrefix(o.name, "Починка") && o.cost == 16 {
			m.confirmOrder(&m.provisions, i)
			break
		}
	}
	if m.Gold != 24 || it.Wear != 0 || it.TotalStat() != 20 || m.repair(it) {
		t.Fatal("smith", m.Gold, it)
	}
}

func TestWearAndInjurySave(t *testing.T) {
	m := cryptFloor(42, 1)
	h := m.Party[0]
	h.Chest = &EquipItem{Slot: SlotChest, Wear: 99}
	h.HP = 0
	m.impact(h, MobGolem, 4)
	path := t.TempDir() + "/save"
	if r := checkpoint(path, "{}", m, stream(42, 0), 42, -1, 0, 1, false, false); r["ok"] != true {
		t.Fatal(r)
	}
	e, err := readExp(path)
	if err != nil {
		t.Fatal(err)
	}
	loaded := e.World.Party[0]
	if loaded.Chest.Wear != 100 || loaded.Injury.Kind != "fracture" {
		t.Fatal(loaded.Injury, loaded.Chest)
	}
}

func TestFreeRecovery(t *testing.T) {
	for _, manual := range []bool{false, true} {
		m := cryptFloor(5, 1)
		m.InTown, m.TownVisit, m.ManualMode = true, true, manual
		m.TownPhase = TownPhaseTavern
		m.Gold = 0
		h, other := m.Party[0], m.Party[1]
		h.Injury = Injury{"burn", 2}
		other.Injury = Injury{"fracture", 2}
		if !m.townNeedsVisit(TownPhaseTavern) {
			t.Fatal("skipped tavern")
		}
		if manual {
			m.confirmOrder(&m.provisions, 0)
		} else {
			m.autoVisitAction()
		}
		if h.Injury.Kind != "" || m.restFree(other) || other.Injury.Kind == "" || m.Gold != 0 {
			t.Fatal("free bed", manual)
		}
	}
}

func TestAutoRepairBudget(t *testing.T) {
	m := cryptFloor(5, 1)
	m.InTown, m.TownVisit, m.ManualMode = true, true, false
	m.TownPhase = TownPhaseSmithy
	m.Gold = 500
	it := &EquipItem{Slot: SlotWeapon, Material: MaterialTier{BonusMult: 1}, BaseStat: 20, Wear: 60}
	m.Party[0].Weapon = it
	m.Tactics.Reserve = 500
	m.autoVisitAction()
	if m.Gold != 500 || it.Wear != 60 {
		t.Fatal("spent reserve")
	}
	m.TownPhase = TownPhaseSmithy
	m.Tactics.Reserve = 0
	m.autoVisitAction()
	if m.Gold != 488 || it.Wear != 0 || m.AutoPurchases != 1 {
		t.Fatal(m.Gold, it.Wear, m.AutoPurchases)
	}
}

func TestRescueWithInjury(t *testing.T) {
	m, _ := aidScenario()
	patient, healer := m.Party[0], m.Party[2]
	healer.Class = ClassCleric
	patient.HP = 0
	m.impact(patient, MobGolem, 40)
	patient.IsDowned = true
	m.executeCombatTurn()
	if !patient.fit() || patient.Injury.Kind != "fracture" || m.Stats.Resurrections == 0 {
		t.Fatal("revival", patient.HP, patient.Injury)
	}
	m.Combat = nil
	m.InTown = true
	m.TownPhase = TownPhaseChurch
	m.Gold = treatmentPrice
	m.autoVisitAction()
	if patient.Injury.Kind != "" || m.Gold != 0 || m.AutoPurchases != 1 {
		t.Fatal("treatment", patient.Injury, m.Gold)
	}
}
