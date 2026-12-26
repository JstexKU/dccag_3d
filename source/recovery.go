package main

import "fmt"

type Injury struct {
	Kind    string
	Battles int
}

const treatmentPrice = 20

func (h *Hero) injuryText() string {
	var effect string
	switch h.Injury.Kind {
	case "fracture":
		effect = "Перелом · скорость −3"
	case "burn":
		effect = "Ожог · основной навык +2 MP"
	case "wound":
		effect = "Рана · лечение зельем и отдыхом −25%"
	default:
		return ""
	}
	return fmt.Sprintf("%s · до выздоровления боёв %d", effect, h.Injury.Battles)
}

func (h *Hero) recoveryHP(n int) int {
	if h.Injury.Kind == "wound" && n > 0 {
		return max(1, n*3/4)
	}
	return n
}

// Called after damage redirection, so only the hero who took the hit is hurt.
func (m *Model) impact(h *Hero, kind MonsterType, damage int) {
	if damage <= 0 {
		return
	}
	for _, it := range []*EquipItem{h.Head, h.Chest, h.Legs} {
		if it != nil {
			it.Wear = min(100, it.Wear+2)
		}
	}
	if h.Injury.Kind != "" || h.MaxHP <= 0 || (h.HP > 0 && (5*h.HP > h.MaxHP || 3*damage < h.MaxHP)) {
		return
	}
	injury := "wound"
	switch kind {
	case MobDragon, MobImp, MobVoidDemon:
		if !GetRaceModifiers(h.Race).FireImmune {
			injury = "burn"
		}
	case MobGolem, MobOrc, MobDeepTroll:
		injury = "fracture"
	}
	// The battle that caused the injury doesn't count towards recovery.
	h.Injury = Injury{injury, 2}
	m.addTextLog(logDanger, h.DisplayName(m.Lang)+" · "+h.injuryText())
}

func (m *Model) recoverHero(h *Hero) {
	if h.Injury.Kind == "" {
		return
	}
	h.Injury = Injury{}
	m.addTextLog(logHeal, h.DisplayName(m.Lang)+" · травма вылечена")
}

func (m *Model) afterBattle() {
	m.City.CharityUsed = false
	for i, h := range m.Party {
		if h.IsDead || h.IsDowned {
			continue
		}
		if h.Weapon != nil {
			h.Weapon.Wear = min(100, h.Weapon.Wear+4)
		}
		if h.Injury.Kind == "" || !m.Combat.Recovering[i] {
			continue
		}
		h.Injury.Battles--
		if h.Injury.Battles <= 0 {
			m.recoverHero(h)
		}
	}
	for _, h := range m.City.Reserve {
		if h.fit() {
			m.recoverHero(h)
		}
	}
}

func (m *Model) treat(h *Hero) bool {
	if !m.InTown || m.TownPhase != TownPhaseChurch || !h.fit() || h.Injury.Kind == "" || m.Gold < treatmentPrice {
		return false
	}
	m.Gold -= treatmentPrice
	m.recordSpend(spendChurch, treatmentPrice)
	m.recoverHero(h)
	return true
}

func (m *Model) autoTreat() bool {
	for _, h := range m.Party {
		if h.fit() && h.Injury.Kind != "" && m.allows(treatmentPrice, "Лечение травмы") && m.treat(h) {
			m.ChurchState.ActionSummary = h.DisplayName(m.Lang) + " · травма вылечена"
			return true
		}
	}
	return false
}

func (it *EquipItem) repairPrice() int { return (it.Wear + 4) / 5 }

func (m *Model) repair(it *EquipItem) bool {
	if !m.InTown || m.TownPhase != TownPhaseSmithy || it.Wear <= 0 || m.Gold < it.repairPrice() {
		return false
	}
	cost := it.repairPrice()
	m.Gold -= cost
	m.recordSpend(spendForge, cost)
	it.Wear = 0
	m.initSmithyScreen()
	return true
}

func (m *Model) wornGear(budget int) *EquipItem {
	var worst *EquipItem
	for _, h := range m.Party {
		if !h.fit() {
			continue
		}
		for _, it := range h.gearItems() {
			if it != nil && it.Wear >= 50 && it.repairPrice() <= budget && (worst == nil || it.Wear > worst.Wear) {
				worst = it
			}
		}
	}
	return worst
}

func (m *Model) repairOrders() []commission {
	var orders []commission
	for _, x := range m.possessions() {
		it := x.it
		if it.Wear <= 0 {
			continue
		}
		owner := "Рюкзак"
		if x.owner >= 0 {
			owner = m.Party[x.owner].DisplayName(m.Lang)
		} else if x.owner == stored {
			owner = "Склад"
		}
		title := fmt.Sprintf("Починка · %s · %s · %d%%", owner, m.describe(it), 100-it.Wear)
		orders = append(orders, commission{name: title, cost: it.repairPrice(), execute: func() bool { return m.repair(it) }})
	}
	return orders
}

// A victory renews the free bed. Walking back through the gate does not.
func (m *Model) canRestFree(h *Hero) bool {
	return !m.City.CharityUsed && m.Gold < treatmentPrice && h.fit() && h.Injury.Kind != ""
}
func (m *Model) restFree(h *Hero) bool {
	if !m.InTown || m.TownPhase != TownPhaseTavern || !m.canRestFree(h) {
		return false
	}
	m.City.CharityUsed = true
	m.recoverHero(h)
	return true
}
