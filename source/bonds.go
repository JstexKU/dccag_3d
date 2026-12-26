package main

import (
	"fmt"
	"slices"
)

const returnGuardCost = 3

// Indices follow the sorted roster IDs in fellowship, never party positions.
type BondMemory struct {
	Asked                 [2]bool
	Origin                [2]string
	Wins, Fear, Conflicts int
	Saved                 [2]int
	Ready                 [2]bool
}

type rescueLink struct{ Helper, Patient int }

func bondSide(p fellowship, id int) int {
	if p[0] == id {
		return 0
	}
	return 1
}

func (c *Chronicle) memory(p fellowship) *BondMemory {
	if c.Memories == nil {
		c.Memories = map[fellowship]*BondMemory{}
	}
	if c.Memories[p] == nil {
		c.Memories[p] = &BondMemory{}
	}
	return c.Memories[p]
}

func (m *Model) rememberRescue(helper, patient *Hero) {
	if m.Training || helper == patient || helper.RosterID == 0 || patient.RosterID == 0 {
		return
	}
	link := rescueLink{helper.RosterID, patient.RosterID}
	if !slices.Contains(m.Combat.Rescues, link) {
		m.Combat.Rescues = append(m.Combat.Rescues, link)
	}
}

func (m *Model) bondVictory() {
	if m.Training {
		return
	}
	c := &m.Chronicle
	for i, a := range m.Party {
		if !a.fit() || a.RosterID == 0 {
			continue
		}
		for _, b := range m.Party[i+1:] {
			if !b.fit() || b.RosterID == 0 {
				continue
			}
			p := pair(a, b)
			memory := c.memory(p)
			memory.Wins++
			if a.Stress >= stressBreakingPoint || b.Stress >= stressBreakingPoint || m.Combat.Frightened[a.RosterID] || m.Combat.Frightened[b.RosterID] {
				memory.Fear++
			}
			helped := false
			for _, link := range m.Combat.Rescues {
				if (link.Helper == a.RosterID && link.Patient == b.RosterID) || (link.Helper == b.RosterID && link.Patient == a.RosterID) {
					j := bondSide(p, link.Patient)
					memory.Saved[j]++
					memory.Asked[j] = false
					memory.Origin[j] = "rescue"
					if m.Combat.Rite.Black {
						memory.Origin[j] = "bell"
					} else if m.Combat.RevivedBy[link] {
						memory.Origin[j] = "revive"
					}
					memory.Ready[j] = true
					helped = true
				}
			}
			// Older saves only recorded the pair, with no direction.
			if helped || m.Combat.SavedPair == p {
				c.record(fmt.Sprintf("Спасение   /   %s и %s   ·   %s", a.DisplayName(m.Lang), b.DisplayName(m.Lang), trust(c.shift(a, b, 1))))
			}
		}
	}
}

func (m *Model) owesGuard(h, ally *Hero) bool {
	p := pair(h, ally)
	memory := m.Chronicle.Memories[p]
	return memory != nil && memory.Ready[bondSide(p, h.RosterID)]
}

func (m *Model) guardPartner(h *Hero) *Hero {
	if m.Combat == nil || m.Training || h == nil || !h.fit() || h.MP < returnGuardCost {
		return nil
	}
	var best *Hero
	for i, a := range m.Party {
		if a == h || !a.fit() || m.Combat.PartnerGuard[i] || !m.owesGuard(h, a) {
			continue
		}
		if m.promised(h, a) {
			return a
		}
		if best == nil || a.HP*best.MaxHP < best.HP*a.MaxHP {
			best = a
		}
	}
	return best
}

func (m *Model) manualPartner() *Hero {
	if !m.awaitingCommand() || m.Combat.PotionMenu {
		return nil
	}
	return m.guardPartner(m.pendingHero())
}

func (m *Model) returnGuard(h, a *Hero) {
	if a == nil || m.guardPartner(h) != a {
		return
	}
	p := pair(h, a)
	m.Chronicle.Memories[p].Ready[bondSide(p, h.RosterID)] = false
	h.spendMP(returnGuardCost)
	i := slices.Index(m.Party, a)
	m.Combat.PartnerGuard[i] = true
	name := a.DisplayName(m.Lang)
	reason := "Помню спасение."
	if m.promised(h, a) {
		reason = "Я дал слово защитить спасителя."
	}
	if disposition(h) == 2 && a.Stress >= calmThreshold && m.Chronicle.Memories[p].Fear > 0 {
		reason = "Мы уже вместе пережили страх. У товарища снова высокий стресс."
	}
	m.tell(h, "Ответная защита", name+", теперь я тебя прикрою!", reason+" Трачу ход и 3 MP, чтобы вдвое ослабить следующий удар.")
	m.Chronicle.record("Ответная защита · " + h.DisplayName(m.Lang) + " → " + name + " · ход и 3 MP")
	m.keepPledge(h, a)
	m.emitBattle(-1-slices.Index(m.Party, h), -1-i, "trust", 0)
}

func (m *Model) protectedDamage(h *Hero, dmg int) int {
	if dmg <= 0 || m.Combat == nil {
		return dmg
	}
	i := slices.Index(m.Party, h)
	if i < 0 || !m.Combat.PartnerGuard[i] {
		return dmg
	}
	m.Combat.PartnerGuard[i] = false
	return max(1, dmg/2)
}

func (m *Model) needsPartnerGuard(h, a *Hero) bool {
	if m.promised(h, a) || a.HP*2 <= a.MaxHP {
		return true
	}
	p := pair(h, a)
	memory := m.Chronicle.Memories[p]
	return disposition(h) == 2 && memory != nil && memory.Fear > 0 && a.Stress >= calmThreshold
}

func (m *Model) orderPartnerGuard() {
	if a := m.manualPartner(); a != nil {
		m.Combat.Cmd = ManualCmd{Kind: CmdReturnGuard, Target: a}
		m.commitManualAction()
	}
}
