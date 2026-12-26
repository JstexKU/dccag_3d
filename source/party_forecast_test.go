package main

import "testing"

func aidScenario() (Model, *Monster) {
	m, a := combatSample(42)
	m.ManualMode, m.InTown = false, false
	m.Floor = 1
	m.Tactics = DefaultTactics()
	for _, h := range m.Party {
		h.HP, h.MaxHP = 100, 100
		h.Potions = nil
	}
	patient, donor, healer := m.Party[0], m.Party[1], m.Party[2]
	patient.HP = 20
	donor.Class = ClassMonk
	donor.Potions = []*Potion{{Type: PotionHP, Power: 40}, {Type: PotionHP, Power: 8}, {Type: PotionHP, Power: 15}}
	healer.Class = ClassPaladin
	healer.MP, healer.MaxMP, healer.SkillCost = 20, 20, 6
	a.Affix, a.Atk = AffixFire, 24
	a.HP, a.MaxHP = 500, 500
	m.Combat.TurnQueue = []TurnOrderEntry{{HeroRef: donor}, {HeroRef: healer}, {Type: CombatantMonster, MonsterRef: a}, {HeroRef: patient}}
	m.Combat.TurnIdx = 1
	return m, a
}

func TestCoordinatedHealing(t *testing.T) {
	m, _ := aidScenario()
	patient, donor, healer := m.Party[0], m.Party[1], m.Party[2]
	m.Combat.TurnIdx = 0
	m.executeCombatTurn()
	if len(donor.Potions) != 3 || patient.HP != 20 {
		t.Fatal("donation before healer")
	}
	m.executeCombatTurn()
	if patient.HP != 20+m.paladinHeal(healer) || healer.MP != 14 || m.Combat.TurnIdx != 2 {
		t.Fatal(patient.HP, healer.MP)
	}
}

func TestAidFallbacks(t *testing.T) {
	m, a := aidScenario()
	patient, donor, healer := m.Party[0], m.Party[1], m.Party[2]
	check := func(index int) {
		t.Helper()
		cmd := m.partyAction(donor, a)
		if (cmd.Kind == CmdPotion) != (index >= 0) || index >= 0 && (cmd.Target != patient || cmd.PotionIdx != index) {
			t.Fatal(cmd.Kind, cmd.PotionIdx, index)
		}
	}
	check(-1)
	healer.ChilledTurns = 1
	check(2)
	healer.ChilledTurns = 0
	healer.MP = 0
	check(2)
	healer.MP = 20
	healer.Class = ClassCleric
	m.Party[3].IsDowned = true
	check(2)
	m.Party[3].IsDowned = false
	check(-1)
	m.Combat.Round = 16
	check(0) // 35 damage: a 15 HP dose would leave the patient at zero.
	m.Combat.Round = 1
	m.Combat.TurnQueue[1], m.Combat.TurnQueue[2] = m.Combat.TurnQueue[2], m.Combat.TurnQueue[1]
	check(2)
	m.Combat.Aimer, m.Combat.Aim = a.ID, 2
	check(1) // The enemy can disable the healer before their turn.
	m.Combat.Aimer = 0
	patient.Potions = []*Potion{{Type: PotionHP, Power: 11}}
	check(-1)
	patient.Potions[0].Power = 10
	check(2)
	if len(donor.Potions) != 3 || patient.HP != 20 || healer.MP != 20 {
		t.Fatal("preview spent resources")
	}
}

func TestTwoHitWindow(t *testing.T) {
	m, a := aidScenario()
	patient, donor := m.Party[0], m.Party[1]
	patient.HP = 35
	a.Atk = 16
	b := *a
	b.ID = 2
	m.Combat.Pack.Members = append(m.Combat.Pack.Members, &b)
	c := m.Combat
	c.TurnQueue = []TurnOrderEntry{{Type: CombatantMonster, MonsterRef: &b}, {HeroRef: patient}, {HeroRef: donor}, {Type: CombatantMonster, MonsterRef: a}}
	c.TurnIdx = 3
	cmd := m.partyAction(donor, a)
	if cmd.Kind != CmdPotion || cmd.PotionIdx != 1 {
		t.Fatal("two attacks across rounds", cmd)
	}
	b.PoisonTurns, b.PoisonDmg = 1, b.HP
	if m.partyAction(donor, a).Kind == CmdPotion || b.PoisonTurns != 1 {
		t.Fatal("fatal poison")
	}
	b.PoisonTurns = 0
	c.Aimer, c.Aim = b.ID, 1
	if m.partyAction(donor, a).Kind == CmdPotion {
		t.Fatal("locked on another target")
	}
	c.Aimer = 0
	c.TurnIdx = 2
	m.executeCombatTurn()
	if patient.HP != 43 || len(donor.Potions) != 2 || donor.Potions[0].Power != 40 || donor.Potions[1].Power != 15 {
		t.Fatal(patient.HP, donor.Potions)
	}
}

func TestAidDose(t *testing.T) {
	m, _ := aidScenario()
	h := m.Party[1]
	if m.aidDose(h, 50) != 0 || m.aidDose(h, 9) != 2 {
		t.Fatal("dose order")
	}
	m.Relic = &PartyRelic{PotionPotency: 1.25}
	if m.aidDose(h, 10) != 1 {
		t.Fatal("relic bonus")
	}
}

func TestInitiativeFinish(t *testing.T) {
	m, a := aidScenario()
	actor := m.Party[1]
	a.HP = 4
	b := *a
	b.ID, b.HP = 2, 2
	c := m.Combat
	c.Pack.Members = append(c.Pack.Members, &b)
	c.TurnQueue = []TurnOrderEntry{{HeroRef: actor}, {Type: CombatantMonster, MonsterRef: a}, {Type: CombatantMonster, MonsterRef: &b}}
	c.TurnIdx = 0
	if m.pickTarget() != a {
		t.Fatal("preview")
	}
	c.TurnIdx = 1
	if m.attackPlan(actor) != a {
		t.Fatal("initiative lost")
	}
	a.PoisonTurns, a.PoisonDmg = 1, 4
	if m.attackPlan(actor) != &b || a.PoisonTurns != 1 || a.HP != 4 {
		t.Fatal("wasted attack")
	}
}
