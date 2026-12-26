package main

import (
	"math/rand"
	"testing"
)

func TestStressBelt(t *testing.T) {
	m, mob := combatSample(42)
	m.InTown = false
	donor, patient := m.Party[0], m.Party[1]
	c := m.Combat
	c.TurnQueue = []TurnOrderEntry{{HeroRef: donor}, {Type: CombatantMonster, MonsterRef: mob}}
	c.TurnIdx = 0
	patient.Stress = 83
	patient.Affliction = AfflictionSelfish
	pot := createPotion(PotionStress, SizeSmall, 1)
	donor.Potions = []*Potion{&pot}
	m.Relic = &PartyRelic{PotionPotency: 1.25}
	key := func(k string) {
		t.Helper()
		if _, ok := m.performManualAction(manualActionForKey(k)); !ok {
			t.Fatal(k)
		}
	}
	key("p")
	key("right")
	key("esc")
	if c.PotionMenu || c.TurnIdx != 0 || len(donor.Potions) != 1 {
		t.Fatal("cancel")
	}
	key("p")
	key("right")
	key("1")
	if c.TurnIdx != 1 || patient.Stress != 58 || patient.distressed() || len(donor.Potions) != 0 || donor.Use.CalmPots != 1 {
		t.Fatal(c.TurnIdx, patient.Stress, donor.Use)
	}
	if len(m.History) == 0 || m.History[0].Kind != "calm" || m.History[0].Amount != -25 || m.History[0].Target != -2 {
		t.Fatal(m.History)
	}
}

func TestAutoStressBelt(t *testing.T) {
	m, _ := combatSample(42)
	m.ManualMode, m.InTown = false, false
	h := m.Party[0]
	h.Potions = []*Potion{{Type: PotionStress, Power: 20, Size: SizeSmall}}
	h.Stress, h.Affliction = 65, AfflictionVirtuous
	m.checkAndDrinkPotions(h)
	if h.Stress != 65 || len(h.Potions) != 1 {
		t.Fatal("virtue triggered unnecessary potion")
	}
	m.Relic = &PartyRelic{PotionPotency: 1.25}
	h.Stress = 70
	m.checkAndDrinkPotions(h)
	if h.Stress != 45 || len(h.Potions) != 0 || h.Affliction != AfflictionVirtuous {
		t.Fatal(h.Stress, h.Potions)
	}
}

func TestSupplyLearning(t *testing.T) {
	d := stream(42, 0)
	m := initialModelWithRNG(rand.New(d), TownLegacy{}, nil)
	m.State = StatePlaying
	h := m.Party[0]
	h.Class = ClassMage
	h.Potions = nil
	h.HP, h.MaxHP, h.MP, h.MaxMP = 100, 100, 60, 60
	check := func(want PotionType) {
		t.Helper()
		if got, _ := m.supplyChoice(h); got != want {
			t.Fatal(got, want, h.Use)
		}
	}
	check(PotionMP)
	h.loseHP(80)
	h.HP = 100
	check(PotionHP)
	h.spendMP(60)
	h.MP = 60
	h.spendMP(40)
	h.MP = 60
	check(PotionMP)
	for range 4 {
		h.gainStress(60)
		h.calm(60)
	}
	check(PotionStress)
	m.rememberSupplies()
	file := t.TempDir() + "/supplies"
	if r := checkpoint(file, "{}", m, d, 42, -1, 0, 0, false, false); r["ok"] != true {
		t.Fatal(r)
	}
	e, err := readExp(file)
	if err != nil {
		t.Fatal(err)
	}
	if e.World.Party[0].Use != h.Use || e.World.ClassDemand[ClassMage] != m.ClassDemand[ClassMage] {
		t.Fatal("lost demand")
	}
	m.departFromTown(departurePlan{Floor: 1})
	if h.Use != (SupplyUse{Observed: true, LowHP: h.HP, LowMP: h.MP, PeakStress: h.Stress}) {
		t.Fatal("stale trip")
	}
}

func TestAutoRestock(t *testing.T) {
	m := initialModelWithRNG(newSessionRNG(42), TownLegacy{TanneryLevel: 5}, nil)
	m.State, m.ManualMode, m.InTown, m.TownVisit = StatePlaying, false, true, true
	m.TownPhase = TownPhaseAlchemist
	m.Gold = 1000
	m.Tactics = DefaultTactics()
	m.Tactics.PurchaseLimit = 1
	h := m.Party[3]
	h.Use.Stress = 190
	m.initAlchemistScreen()
	m.autoVisitAction()
	if len(h.Potions) != 1 || h.Potions[0].Type != PotionStress || m.AutoPurchases != 1 || m.Gold != 1000-h.Potions[0].Cost {
		t.Fatal(m.Gold, h.Potions, m.AutoPurchases)
	}
	gold := m.Gold
	m.autoVisitAction()
	if m.Gold != gold {
		t.Fatal("purchase limit")
	}
	m.Tactics.PurchaseLimit = 0
	m.Tactics.Reserve = gold
	if m.stockBelt(m.GenerateAlchemistOffers(), gold, true) || m.Gold != gold {
		t.Fatal("reserve")
	}
	h.Class = ClassMage
	h.Use = SupplyUse{}
	h.Potions = []*Potion{{Type: PotionMP, Power: 20}}
	if k, _ := m.supplyChoice(h); k != PotionHP {
		t.Fatal("ignored stock", k)
	}
}

func TestGrossResourceUse(t *testing.T) {
	m, _ := combatSample(91)
	h, ally := m.Party[0], m.Party[1]
	h.HP, h.MaxHP, h.MP, h.MaxMP = 100, 100, 50, 50
	h.IsLeader = true
	h.Stress, ally.Stress = 0, 0
	h.Use, ally.Use = SupplyUse{}, SupplyUse{}
	n := m.reduceStress(h, 40)
	m.addStress(h, 40)
	if h.Use.Stress != n || ally.Use.Stress != n/2 {
		t.Fatal(h.Use, ally.Use, n)
	}
	h.PoisonTurns, h.PoisonDmg = 1, 7
	m.tickHeroStatuses(h)
	h.spendMP(12)
	for _, kind := range supplyTypes {
		p := createPotion(kind, SizeSmall, 1)
		m.applyPotion(h, h, &p)
	}
	if h.HP != 100 || h.MP != 50 || h.Stress != max(0, n-20) || h.Use != (SupplyUse{HP: 7, MP: 12, Stress: n, Observed: true, LowHP: 93, LowMP: 38, PeakStress: n, HealthPots: 1, ManaPots: 1, CalmPots: 1}) {
		t.Fatal(h.Use, h.HP, h.MP, h.Stress)
	}
	h.loseHP(120)
	if h.Use.HP != 107 {
		t.Fatal("overkill", h.Use)
	}
}

func TestRegenerationAndSupplyPressure(t *testing.T) {
	m := Model{Floor: 1}
	h := Hero{Class: ClassRanger, HP: 38, MaxHP: 38, MP: 30, MaxMP: 30, SkillCost: 9}
	// The same total expenditure in small bursts and in two empty pools.
	for range 10 {
		h.spendMP(6)
		h.MP = 30
	}
	h.gainStress(17)
	if k, _ := m.supplyChoice(&h); k != PotionHP || h.Use.LowMP != 24 {
		t.Fatal(k, h.Use)
	}
	m.Party = []*Hero{&h}
	m.rememberSupplies()
	if m.ClassDemand[ClassRanger][1] != 0 {
		t.Fatal("regeneration counted as shortage")
	}
	h.Use = SupplyUse{}
	for range 2 {
		h.spendMP(30)
		h.MP = 30
	}
	if k, _ := m.supplyChoice(&h); k != PotionMP || h.Use.LowMP != 0 {
		t.Fatal(k, h.Use)
	}
	h.gainStress(calmThreshold - h.Stress)
	if k, _ := m.supplyChoice(&h); k != PotionStress {
		t.Fatal(k, h.Use)
	}
	h.calm(70)
	if h.Use.PeakStress != 70 {
		t.Fatal("rest erased peak")
	}
}

func TestSkillShortageAfterRecovery(t *testing.T) {
	for _, stock := range []bool{false, true} {
		m, a := combatSample(42)
		m.ManualMode, m.InTown = false, false
		h := m.Party[0]
		h.MP, h.MaxMP, h.SkillCost = 0, 30, 10
		h.Potions = nil
		if stock {
			h.Potions = []*Potion{{Type: PotionMP, Size: SizeSmall, Power: 20}}
		}
		m.Combat.TurnQueue = []TurnOrderEntry{{HeroRef: h}, {Type: CombatantMonster, MonsterRef: a}}
		m.executeCombatTurn()
		if stock && (h.Use.ShortMP != 0 || h.Use.ManaPots != 1) || !stock && h.Use.ShortMP != 1 {
			t.Fatal(stock, h.Use)
		}
	}
}
