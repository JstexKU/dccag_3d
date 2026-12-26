package main

import "fmt"

// Gross flows, never netted against rest, healing or mana regeneration.
type SupplyUse struct {
	HP, MP, Stress                 int
	HealthPots, ManaPots, CalmPots int
	LowHP, LowMP, PeakStress       int
	ShortMP                        int // Skill turns below the base skill cost after automatic recovery.
	Observed                       bool
}

// Include the departure state and sample at the point of loss, before a
// potion, rest or a stress break can hide the lowest point of the trip.
func (h *Hero) observeSupply() {
	u := &h.Use
	if !u.Observed {
		u.LowHP, u.LowMP, u.Observed = max(0, h.HP), max(0, h.MP), true
	}
	u.LowHP = min(u.LowHP, max(0, h.HP))
	u.LowMP = min(u.LowMP, max(0, h.MP))
	u.PeakStress = max(u.PeakStress, h.Stress)
}

func (h *Hero) loseHP(n int) {
	h.Use.HP += min(max(0, h.HP), max(0, n))
	h.HP -= n
	h.observeSupply()
}
func (h *Hero) spendMP(n int) {
	h.Use.MP += min(max(0, h.MP), max(0, n))
	h.MP -= n
	h.observeSupply()
}
func (h *Hero) gainStress(n int) {
	h.Use.Stress += max(0, n)
	h.Stress += n
	h.observeSupply()
}
func (h *Hero) usedPotion(t PotionType) {
	switch t {
	case PotionHP:
		h.Use.HealthPots++
	case PotionMP:
		h.Use.ManaPots++
	case PotionStress:
		h.Use.CalmPots++
	}
}

func (h *Hero) distressed() bool {
	return h.Affliction != AfflictionNone && h.Affliction != AfflictionVirtuous && h.Affliction != ""
}

func (h *Hero) calm(power int) {
	h.Stress = max(0, h.Stress-power)
	if h.distressed() {
		h.Affliction = AfflictionNone
	}
}

var supplyTypes = [...]PotionType{PotionHP, PotionMP, PotionStress}

func potionLabel(t PotionType) string {
	switch t {
	case PotionMP:
		return "Мана"
	case PotionStress:
		return "Спокойствие"
	default:
		return "Здоровье"
	}
}

// Frequent small losses that regenerate between turns should not crowd out
// a dangerous spike. Cap the contribution of trip length and old save data.
func supplyPressure(total, capacity, peak int) int {
	volume := min(250, 100*total/max(1, capacity))
	return volume * min(100, max(0, peak)) / 100
}

func (h *Hero) demand() [3]int {
	u := h.Use
	hp, mp, stress := 100, 100, 100
	if u.Observed {
		hp = 100 * (h.MaxHP - u.LowHP) / max(1, h.MaxHP)
		mp = 100 * (h.MaxMP - u.LowMP) / max(1, h.MaxMP)
		stress = 100 * u.PeakStress / calmThreshold
		if u.ShortMP == 0 && u.ManaPots == 0 && mp < 70 && h.MaxMP-u.LowMP < smallPotionPower {
			mp = 0
		}
	}
	return [3]int{
		supplyPressure(u.HP, h.MaxHP, hp) + 40*u.HealthPots,
		supplyPressure(u.MP, h.MaxMP, mp) + 40*u.ManaPots + 20*min(3, u.ShortMP),
		supplyPressure(u.Stress, stressBreakingPoint, stress) + 40*u.CalmPots,
	}
}

func (u SupplyUse) idle() bool {
	return u.HP == 0 && u.MP == 0 && u.Stress == 0 && u.ShortMP == 0 &&
		u.HealthPots == 0 && u.ManaPots == 0 && u.CalmPots == 0
}

func (m *Model) rememberSupplies() {
	if m.ClassDemand == nil {
		m.ClassDemand = make(map[HeroClass][3]int)
	}
	sum := map[HeroClass][3]int{}
	count := map[HeroClass]int{}
	for _, h := range m.Party {
		if h.Use.idle() {
			continue
		}
		s := sum[h.Class]
		for i, n := range h.demand() {
			s[i] += n
		}
		sum[h.Class] = s
		count[h.Class]++
	}
	for class, s := range sum {
		old, ok := m.ClassDemand[class]
		for i := range s {
			s[i] /= count[class]
			if ok {
				s[i] = (min(350, old[i]) + s[i]) / 2
			}
		}
		m.ClassDemand[class] = s
	}
}

func (m *Model) supplyScores(h *Hero) [3]int {
	score := [3]int{30, 12, 8}
	switch h.Class {
	case ClassMage, ClassCleric, ClassWarlock, ClassBard:
		score = [3]int{15, 32, 8}
	case ClassPaladin, ClassMonk, ClassRanger:
		score = [3]int{25, 22, 10}
	}
	history := m.ClassDemand[h.Class]
	for i, n := range h.demand() {
		score[i] += (n*2 + min(350, history[i])) / 3
	}
	score[0] += 100 * max(0, h.MaxHP-h.HP) / max(1, h.MaxHP)
	if h.needsMana(m.skillPrice(h), smallPotionPower) {
		score[1] += 100 * max(0, h.MaxMP-h.MP) / max(1, h.MaxMP)
	}
	// Low stress often dissipates at camp. Increase urgency near the point
	// at which the pilot would actually use a calming potion.
	score[2] += h.Stress * min(h.Stress, calmThreshold) / calmThreshold
	if h.distressed() || h.Stress >= calmThreshold {
		score[2] += max(score[0], score[1])
	}
	if h.MaxMP <= 0 {
		score[1] = 0
	}
	for _, p := range h.Potions {
		if p == nil {
			continue
		}
		for i, t := range supplyTypes {
			if t == p.Type {
				score[i] = score[i] * 10 / (10 + max(1, p.Power))
			}
		}
	}
	return score
}
func (m *Model) supplyChoice(h *Hero) (PotionType, int) {
	score := m.supplyScores(h)
	best := 0
	for i := range score {
		if score[i] > score[best] {
			best = i
		}
	}
	return supplyTypes[best], score[best]
}

func (m *Model) supplyCard(h *Hero) J {
	t, _ := m.supplyChoice(h)
	belt := []J{}
	for i, p := range h.Potions {
		if p != nil {
			belt = append(belt, J{"slot": i + 1, "kind": p.Type, "power": m.potionPower(p), "name": potionLabel(p.Type)})
		}
	}
	u := h.Use
	if !u.Observed {
		u.LowHP, u.LowMP, u.PeakStress = h.HP, h.MP, h.Stress
	}
	return J{
		"lowHP": u.LowHP, "lowMP": u.LowMP, "peakStress": u.PeakStress, "shortMP": u.ShortMP,
		"hp": u.HP, "mp": u.MP, "stress": u.Stress,
		"belt": belt, "want": t, "label": potionLabel(t),
	}
}

func supplyReason(h *Hero, t PotionType) string {
	u := h.Use
	if u.Observed {
		switch t {
		case PotionHP:
			return fmt.Sprintf("Здоровье · минимум %d HP, потери %d", u.LowHP, u.HP)
		case PotionMP:
			return fmt.Sprintf("Мана · мин. %d MP · ходов без маны на навык %d", u.LowMP, u.ShortMP)
		case PotionStress:
			return fmt.Sprintf("Настойка · пик стресса %d, прирост +%d", u.PeakStress, u.Stress)
		}
	}
	return fmt.Sprintf("%s · −%d HP, −%d MP, стресс +%d", potionLabel(t), u.HP, u.MP, u.Stress)
}

// Give every empty belt a chance before a second purchase. Within the same
// belt size, higher relative demand wins. All spending goes through allows.
func (m *Model) stockBelt(offers []AlchemistOffer, budget int, emptyOnly bool) bool {
	best, slots, priority := -1, m.MaxPotionSlots()+1, -1
	for i, o := range offers {
		if o.Type != AlchemistActionPotion || !o.CanAfford || o.Cost > budget || !m.alchemistPotionHasRoom(o) {
			continue
		}
		h := m.Party[o.HeroIdx]
		n := len(h.Potions)
		if emptyOnly && n != 0 || n > slots {
			continue
		}
		score := 0
		if m.adaptive() {
			_, score = m.supplyChoice(h)
		}
		if n < slots || score > priority {
			best, slots, priority = i, n, score
		}
	}
	if best < 0 {
		return false
	}
	o := offers[best]
	if !m.allows(o.Cost, potionLabel(o.PotType)) || !m.ExecuteAlchemistOffer(o) {
		return false
	}
	st := &m.AlchemistState
	st.Cursor, st.ChosenIdx = best, best
	st.ActionSummary = T(m.Lang, "town.sum.alchemist_potion", getPotionName(createPotion(o.PotType, SizeSmall, m.Floor), m.Lang), o.HeroName, o.Cost)
	st.Offers = m.GenerateAlchemistOffers()
	return true
}
