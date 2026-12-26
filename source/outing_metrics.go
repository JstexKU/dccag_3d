package main

// Count game turns, never UI requests, real time or time spent in town.
type OutingMetrics struct {
	March, Battle, Rest            int
	Skills, SkillMP, Deaths        int
	Healing, Mana, Calming, Shared int
	Church, Lodging                int
}

func (m *Model) fieldStep() {
	m.Stats.TotalSteps++
	if o := m.Outing; o != nil {
		switch {
		case m.RestTurnsLeft > 0:
			o.Rest++
		case m.Combat != nil:
			o.Battle++
		default:
			o.March++
		}
	}
	for _, h := range m.Party {
		if !h.IsDead {
			h.FieldTurns++
		}
	}
	for _, h := range m.City.Reserve {
		if !h.IsDead {
			h.ReserveTurns++
		}
	}
}

func (h *Hero) reservePercent() int {
	return 100 * h.ReserveTurns / max(1, h.FieldTurns+h.ReserveTurns)
}

// Count actual class skill activations, excluding enemy drains and escapes.
func (m *Model) paySkill(h *Hero, cost int) {
	h.spendMP(cost)
	if o := m.Outing; o != nil {
		o.Skills++
		o.SkillMP += cost
	}
}

func (m *Model) outingMetrics() OutingMetrics {
	if m.Outing != nil {
		return m.Outing.OutingMetrics
	}
	if m.LastOuting != nil {
		return m.LastOuting.OutingMetrics
	}
	return OutingMetrics{}
}
