package main

import "testing"

func TestReserveDistribution(t *testing.T) {
	m := cryptFloor(5, 1)
	m.Legacy.TanneryLevel = 3
	m.ManualMode = false
	fighter, mage := m.Party[0], m.Party[1]
	fighter.Class, mage.Class = ClassRogue, ClassMage
	mage.MaxMP, mage.MP = 60, 60
	hp := createPotion(PotionHP, SizeSmall, 1)
	mp := createPotion(PotionMP, SizeSmall, 1)
	calm := createPotion(PotionStress, SizeSmall, 1)
	fighter.Potions = []*Potion{&mp, &calm}
	mage.Potions = []*Potion{&hp}
	for _, h := range m.Party[2:] {
		h.IsDowned = true
	}
	m.distributePotions()
	if len(fighter.Potions) != 1 || fighter.Potions[0] != &hp || len(mage.Potions) != 1 || mage.Potions[0] != &mp || len(m.PotionReserve) != 1 || m.PotionReserve[0] != &calm {
		t.Fatal("bottles misplaced")
	}
	m.distributePotions()
	if len(m.PotionReserve) != 1 || len(fighter.Potions)+len(mage.Potions) != 2 {
		t.Fatal("lost bottles")
	}
}

func TestReserveManual(t *testing.T) {
	m, mob := combatSample(42)
	m.InTown = false
	donor, patient := m.Party[0], m.Party[1]
	c := m.Combat
	c.TurnQueue = []TurnOrderEntry{{HeroRef: donor}, {Type: CombatantMonster, MonsterRef: mob}}
	c.TurnIdx = 0
	patient.Stress = 83
	hp := createPotion(PotionHP, SizeSmall, 1)
	calm := createPotion(PotionStress, SizeSmall, 1)
	donor.Potions = []*Potion{&hp}
	m.PotionReserve = []*Potion{&calm}
	for _, k := range []string{"p", "right", "2"} {
		if _, ok := m.performManualAction(manualActionForKey(k)); !ok {
			t.Fatal(k)
		}
	}
	if c.TurnIdx != 1 || patient.Stress != 83-calm.Power || len(m.PotionReserve) != 0 || len(donor.Potions) != 1 {
		t.Fatal("wrong slot or target")
	}
}

func TestReserveAuto(t *testing.T) {
	m := cryptFloor(42, 1)
	m.ManualMode = false
	m.InTown = true
	m.TownPhase = TownPhaseAlchemist
	m.Gold = 1000
	for _, h := range m.Party {
		hp := createPotion(PotionHP, SizeSmall, 1)
		h.Potions = []*Potion{&hp}
	}
	m.Tactics.PurchaseLimit = 1
	m.initAlchemistScreen()
	m.autoVisitAction()
	if len(m.PotionReserve) != 1 || m.Gold != 1000-m.PotionReserve[0].Cost || m.AutoPurchases != 1 {
		t.Fatal("purchase")
	}
	if m.stockReserve(m.Gold) || m.buyReserve(m.PotionReserve[0].Type) {
		t.Fatal("limit")
	}
	path := t.TempDir() + "/slot"
	if r := checkpoint(path, "{}", m, stream(42, 0), 42, -1, 0, 1, false, false); r["ok"] != true {
		t.Fatal(r)
	}
	e, err := readExp(path)
	if err != nil || len(e.World.PotionReserve) != 1 || *m.PotionReserve[0] != *e.World.PotionReserve[0] {
		t.Fatal("save", err)
	}
	m.InTown = false
	h := m.Party[0]
	h.Potions = nil
	hp := createPotion(PotionHP, SizeSmall, 1)
	m.PotionReserve = []*Potion{&hp}
	h.HP = h.MaxHP - 1
	m.checkAndDrinkPotions(h)
	if len(m.PotionReserve) != 1 {
		t.Fatal("waste")
	}
	h.HP = 1
	m.checkAndDrinkPotions(h)
	if h.HP <= 1 || len(m.PotionReserve) != 0 {
		t.Fatal("emergency")
	}
}
