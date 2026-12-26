package main

import (
	"sort"
)

// shouldForceRetreatFromCombat решает, критично ли отступать прямо из боя.
func (m *Model) shouldForceRetreatFromCombat(reason RetreatReason) bool {
	switch reason {
	case RetreatLowHP, RetreatNoResources, RetreatTooFewAlive:
		return true
	}
	return false
}

// forceRetreatToTown — экстренное отступление в город со штрафом 20% золота.
func (m *Model) forceRetreatToTown(reason RetreatReason) {
	m.returnCall(reason)
	m.Stats.EmergencyRetreats++
	m.Combat.Pack.RepelledParty = true

	// Штраф −20% золота за паническое бегство
	goldPenalty := int(float64(m.Gold) * 0.20)
	m.Gold -= goldPenalty
	m.recordSpend(spendRetreat, goldPenalty)

	reasonKey := "town.log.retreat_reason.low_hp"
	switch reason {
	case RetreatLowHP:
		reasonKey = "town.log.retreat_reason.low_hp"
	case RetreatNoResources:
		reasonKey = "town.log.retreat_reason.no_resources"
	case RetreatTooFewAlive:
		reasonKey = "town.log.retreat_reason.too_few_alive"
	}
	m.logTownAction("🏃", T(m.Lang, "town.market"), T(m.Lang, "town.log.retreat_penalty", goldPenalty, T(m.Lang, reasonKey)))

	m.addEvent(logDanger, "combat.log.emergency_retreat", goldPenalty)

	m.Combat = nil
	m.enterTown(reason)
	m.TownDialog = T(m.Lang, "combat.log.emergency_retreat_dialog")
}

func (m *Model) shouldAttemptFlee() bool {
	if m.Combat == nil || m.Combat.FleeCooldown > 0 {
		return false
	}

	if m.shouldForceRetreatFromCombat(m.evaluateRetreat()) {
		return true
	}

	curHP, maxHP := 0, 0
	livingCount := 0
	for _, h := range m.Party {
		if !h.IsDead && !h.IsDowned {
			curHP += h.HP
			maxHP += h.MaxHP
			livingCount++
		}
	}
	if maxHP == 0 || livingCount == 0 {
		return false
	}
	hpPercent := float64(curHP) / float64(maxHP)
	fleeAt := float64(m.Tactics.FleeHPPct) / 100
	return hpPercent < fleeAt || (livingCount <= 2 && hpPercent < fleeAt+0.15)
}

// fleeChance — шанс успешно сбежать из боя, %. База 55%, ловкие классы и защитники помогают,
// глубина снижает шанс (по 1% за 4 этажа), но не ниже 45% и не выше 90%: безнадёжный побег
// только калечил отряд и ни разу не удавался.
func (m *Model) fleeChance() int {
	chance := 55
	for _, h := range m.Party {
		if !h.IsDead && !h.IsDowned {
			if h.Class == ClassRogue || h.Class == ClassRanger {
				chance += 15
			}
			if h.Class == ClassTank || h.Class == ClassPaladin {
				chance += 10
			}
		}
	}
	chance -= m.Floor / 4
	return max(45, min(90, chance))
}

func (m *Model) attemptFlee() {
	m.Stats.FleeAttempts++
	chance := m.fleeChance()

	roll := m.randomSource().Intn(100)
	if roll < chance {
		m.Stats.FleeSuccesses++
		m.Combat.Pack.RepelledParty = true
		m.addEvent(logHeal, "combat.log.flee_success")

		m.Combat = nil
		m.returnToTown(RetreatLowHP, true)
		m.TownDialog = T(m.Lang, "combat.log.retreat_dialog")
		m.addEvent(logDanger, "combat.log.retreat_town")
	} else {
		m.addEvent(logDanger, "combat.log.flee_fail")

		for _, h := range m.Party {
			if !h.IsDead && !h.IsDowned {
				chipDamage := int(float64(h.HP) * 0.10)
				if chipDamage < 2 {
					chipDamage = 2
				}
				h.loseHP(chipDamage)
				m.hpEvent(h, "escape")
				h.Feats.DamageTaken += chipDamage
				m.addStress(h, 15)

				if h.HP <= 0 {
					h.HP = 0
					h.IsDowned = true
					h.IsGuarding = false
					h.IsBerserk = false
					h.IsStealthed = false
					h.IsCharged = false
					h.IsAura = false
					h.DeathCauseCode = "combat.log.death_flee"
					h.CauseOfDeath = T(m.Lang, "combat.log.death_flee")
					verb := TVerb(m.Lang, h.Gender, "fell_unconscious")
					m.addEvent(logDanger, "combat.log.hero_downed", h.DisplayName(m.Lang), verb, T(m.Lang, "combat.log.flee_pursuit"))
					m.onLeaderDowned(h)
				}
			}
		}
		m.Combat.FleeCooldown = 8
	}
}

// rescueOrder is shared by the march preview and all town returns.
// Equal scores preserve roster order.
func (m *Model) rescueOrder() (int, []*Hero) {
	var downed []*Hero
	carriers := 0
	for _, h := range m.Party {
		if h.IsDead || h.LostInAbyss {
			continue
		}
		if h.IsDowned {
			downed = append(downed, h)
		} else if h.HP > 0 {
			carriers++
		}
	}
	score := func(h *Hero) int {
		s := h.Mutations.Total()*200 + h.Level*50
		switch h.Class {
		case ClassTank, ClassPaladin:
			s += 400
		case ClassCleric, ClassBard:
			s += 300
		}
		return s
	}
	if len(downed) > 1 {
		sort.SliceStable(downed, func(i, j int) bool {
			if downed[i].IsLeader != downed[j].IsLeader {
				return downed[i].IsLeader
			}
			return score(downed[i]) > score(downed[j])
		})
	}
	return carriers, downed
}

func (m *Model) evacuate(flee bool) {
	carriers, downed := m.rescueOrder()
	rescued := 0
	for i, h := range downed {
		cause := "combat.log.left_in_abyss"
		if h.IsLeader || i < carriers {
			// Only the flee action risks dropping a passenger during pursuit.
			if h.IsLeader || !flee || m.randomSource().Intn(100) < 80 {
				rescued++
				continue
			}
			cause = "combat.log.evac_failed"
			m.addEvent(logDanger, "combat.log.evac_drop", h.DisplayName(m.Lang))
		}
		h.LostInAbyss = true
		h.DeathCauseCode = cause
		h.CauseOfDeath = T(m.Lang, cause)
		m.recordFallenHero(h)
	}
	if rescued > 0 {
		m.addEvent(logAltar, "combat.log.evacuation", rescued)
	}
	if lost := len(downed) - rescued; lost > 0 {
		m.addEvent(logDanger, "combat.log.left_behind", lost)
	}
}
