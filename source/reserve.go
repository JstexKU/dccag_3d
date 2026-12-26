package main

import "slices"

func (m *Model) hasReserve(t PotionType) bool {
	for _, p := range m.PotionReserve {
		if p.Type == t {
			return true
		}
	}
	return false
}

// Reassign actual bottles, one belt slot per round. Class demand breaks
// ties between equally equipped heroes. Never pool a fallen hero's gear.
func (m *Model) distributePotions() {
	var pool []*Potion
	for _, h := range m.Party {
		if !h.fit() {
			continue
		}
		if len(h.Potions) > m.MaxPotionSlots() {
			return
		}
		for _, p := range h.Potions {
			if p != nil {
				if !slices.Contains(supplyTypes[:], p.Type) {
					return
				}
				pool = append(pool, p)
			}
		}
	}
	for _, h := range m.Party {
		if h.fit() {
			h.Potions = nil
		}
	}
	for len(pool) > 0 {
		var recipient *Hero
		pick, priority, slots := -1, -1, m.MaxPotionSlots()
		for _, h := range m.Party {
			if !h.fit() || len(h.Potions) > slots || !h.HasFreePotionSlot(m.MaxPotionSlots()) {
				continue
			}
			score := m.supplyScores(h)
			for i, p := range pool {
				k := slices.Index(supplyTypes[:], p.Type)
				if k < 0 {
					continue
				}
				if len(h.Potions) < slots || score[k] > priority || (score[k] == priority && pick >= 0 && p.Power > pool[pick].Power) {
					recipient, pick, priority, slots = h, i, score[k], len(h.Potions)
				}
			}
		}
		if pick < 0 {
			break
		}
		p := pool[pick]
		if slots > 0 && !m.hasReserve(p.Type) {
			m.PotionReserve = append(m.PotionReserve, p)
		} else {
			recipient.Potions = append(recipient.Potions, p)
		}
		pool = slices.Delete(pool, pick, pick+1)
	}
}

func (m *Model) buyReserve(t PotionType) bool {
	p := createPotion(t, SizeSmall, m.Floor)
	if !m.InTown || m.TownPhase != TownPhaseAlchemist || !slices.Contains(supplyTypes[:], t) || m.hasReserve(t) || m.Gold < p.Cost {
		return false
	}
	m.Gold -= p.Cost
	m.recordSpend(spendAlchemy, p.Cost)
	m.PotionReserve = append(m.PotionReserve, &p)
	m.initAlchemistScreen()
	return true
}

func (m *Model) reserveOffer(budget int) (Potion, bool) {
	var demand [3]int
	for _, h := range m.Party {
		if !h.fit() {
			continue
		}
		for i, n := range m.supplyScores(h) {
			demand[i] += n
		}
	}
	best := 0
	var offer Potion
	for i, t := range supplyTypes {
		if demand[i] <= best || m.hasReserve(t) {
			continue
		}
		p := createPotion(t, SizeSmall, m.Floor)
		if p.Cost <= budget && p.Cost <= m.Gold {
			offer, best = p, demand[i]
		}
	}
	return offer, best > 0
}

func (m *Model) stockReserve(budget int) bool {
	p, ok := m.reserveOffer(budget)
	if !ok || !m.allows(p.Cost, "Резерв отряда") || !m.buyReserve(p.Type) {
		return false
	}
	m.AlchemistState.ChosenIdx = -1
	m.AlchemistState.ActionSummary = "Резерв отряда · " + potionLabel(p.Type)
	return true
}

func (m *Model) reserveCards() []J {
	cards := []J{}
	for _, p := range m.PotionReserve {
		cards = append(cards, J{"kind": p.Type, "power": m.potionPower(p), "name": potionLabel(p.Type)})
	}
	return cards
}

// The menu lists the active hero's belt first, then the shared bottles.
func (m *Model) potionAt(h *Hero, i int) *Potion {
	if i < 0 {
		return nil
	}
	if i < len(h.Potions) {
		return h.Potions[i]
	}
	i -= len(h.Potions)
	if i >= len(m.PotionReserve) {
		return nil
	}
	return m.PotionReserve[i]
}

func (m *Model) useReserve(h *Hero) {
	for i, p := range m.PotionReserve {
		urgent := false
		switch p.Type {
		case PotionHP:
			urgent = h.HP < h.MaxHP && 100*h.HP <= m.Tactics.PotionHPPct*h.MaxHP
		case PotionMP:
			urgent = h.MaxMP > 0 && h.MP < m.skillPrice(h) && h.MP < h.MaxMP
		case PotionStress:
			urgent = h.Stress >= calmThreshold || h.distressed()
		}
		if urgent {
			m.drinkPotion(h, h, len(h.Potions)+i)
			return
		}
	}
}
