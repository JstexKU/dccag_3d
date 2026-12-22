package main

import "slices"

const (
	artifactCrown = 1 + iota
	artifactCoin
	artifactBrand
	artifactMirror
	artifactWillow
	artifactSpore
	artifactScroll
	artifactTooth
	artifactHalo
	artifactSand
	artifactKey
)

func (m *Model) burden(n int) bool {
	c := &m.Chronicle
	return c.Vow != nil && c.Choice == 1 && c.Vow.Trial == n && !m.sharedBurden(c.Vow)
}
func (m *Model) omenSpeed() int {
	speed := 0
	if m.Chronicle.Worn == artifactSand {
		speed = 4
	}
	if m.burden(1) {
		speed -= 5
	}
	return speed
}

func (m *Model) omenAttack(h *Hero, a *Monster, dmg int, kind, combo string) int {
	c := m.Combat
	switch m.Chronicle.Worn {
	case artifactCoin:
		if kind == "strike" {
			h.MP = min(h.MaxMP, h.MP+2)
		}
	case artifactBrand:
		if a.HP*2 < a.MaxHP {
			dmg = dmg * 5 / 4
		}
	case artifactMirror:
		if a.HP == a.MaxHP {
			dmg += 5
		}
	case artifactSpore:
		if combo != "" {
			dmg += 9
		}
	case artifactScroll:
		if kind == "skill" && c.Round == 1 {
			dmg = dmg * 5 / 4
		}
	case artifactKey:
		if a.ID == 1 && (c.Pack.IsBoss || c.Pack.IsMiniBoss) {
			dmg = dmg * 6 / 5
		}
	}
	if m.burden(2) {
		dmg = max(1, dmg*4/5)
	}
	return dmg
}

// Only the closest living ally responds, once per threatened hero in a fight.
// Apply this before damage sharing so it follows the original target.
func (m *Model) omenHit(h *Hero, dmg int) int {
	c := m.Combat
	if m.burden(0) {
		dmg = dmg * 5 / 4
	}
	if m.Chronicle.Worn == artifactCrown && !c.CrownSpent {
		c.CrownSpent = true
		dmg = max(1, dmg/2)
	}
	if m.Chronicle.Worn == artifactTooth && h.HP*2 <= h.MaxHP {
		dmg = max(1, dmg*3/4)
	}
	i := slices.Index(m.Party, h)
	if i < 0 || c.Aided&(1<<i) != 0 || len(m.Chronicle.Bonds) == 0 {
		return dmg
	}
	rank, other := 0, -1
	for j, ally := range m.Party {
		if j == i || !ally.fit() {
			continue
		}
		n := m.Chronicle.Bonds[pair(h, ally)]
		if n > 0 && n > rank || rank <= 0 && n < rank {
			rank, other = n, j
		}
	}
	if other < 0 {
		return dmg
	}
	c.Aided |= 1 << i
	if rank > 0 {
		m.emitBattle(-1-other, -1-i, "trust", 0)
		return max(1, dmg*(5-rank)/5)
	}
	m.emitBattle(-1-other, -1-i, "rift", 0)
	return dmg + max(1, dmg*(-rank)/10)
}

func (m *Model) winChronicle() {
	if m.Training || m.isPartyWiped() {
		return
	}
	if m.Chronicle.Worn == artifactWillow {
		for _, h := range m.Party {
			if h.fit() {
				h.HP = min(h.MaxHP, h.HP+max(1, h.MaxHP*8/100))
			}
		}
	}
	m.settleEncounter()
	m.bondVictory()
}
