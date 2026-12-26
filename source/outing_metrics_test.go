package main

import "testing"

func TestOutingMetrics(t *testing.T) {
	m := cryptFloor(5, 1)
	m.Packs = map[Point]*MonsterPack{}
	m.provisions = 1
	bench := &Hero{HP: 1}
	m.City.Reserve = []*Hero{bench}
	m.trackOuting(false, m.provisions)
	start := m.Stats.TotalSteps
	m.manualMove(1, 0)
	m.PartyPos = m.Crossing.Fire
	m.manualCamp()
	m.Combat = &ActiveCombat{}
	m.fieldStep()
	m.Combat = nil
	h := m.Party[0]
	h.MP = 12
	m.paySkill(h, 5)
	p := createPotion(PotionMP, SizeSmall, 1)
	m.PotionReserve = []*Potion{&p}
	m.drinkPotion(h, h, len(h.Potions))
	m.recordFallenHero(m.Party[1])
	m.InTown = true
	m.trackOuting(false, m.provisions)
	m.Gold = 100
	m.ExecuteTavernRest(TavernOffer{Cost: 12})
	m.recordSpend(spendChurch, 7)
	m.recordSpend(spendTavernInn, 15)
	o := m.LastOuting
	if o.March != 1 || o.Battle != 1 || o.Rest != campTurns || o.March+o.Battle+o.Rest != m.Stats.TotalSteps-start || o.Used != 1 || o.Deaths != 1 || o.Mana != 1 || o.Shared != 1 || o.Skills != 1 || o.SkillMP != 5 || o.Church != 7 || o.Lodging != 12 || o.Net != 0 {
		t.Fatal(o)
	}
	if bench.reservePercent() != 100 || h.reservePercent() != 0 {
		t.Fatal("bench")
	}
	m.InTown = false
	m.trackOuting(false, 0)
	if m.outingMetrics() != (OutingMetrics{}) {
		t.Fatal("metrics carried over")
	}
}
