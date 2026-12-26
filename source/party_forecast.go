package main

import "fmt"

func (m *Model) poisonWillFinish(a *Monster) bool {
	return a.PoisonTurns > 0 && max(1, a.PoisonDmg) >= a.HP && (a.Lord == 0 || m.Combat.Rite.Second)
}

// Preview starts on the acting hero, execution starts just past them.
func (m *Model) nextAttacker(actor *Hero) *Monster {
	c := m.Combat
	for i := range c.TurnQueue {
		e := c.TurnQueue[(c.TurnIdx+i)%len(c.TurnQueue)]
		if e.HeroRef != nil && e.HeroRef.fit() {
			if i == 0 && e.HeroRef == actor {
				continue
			}
			break
		}
		a := e.MonsterRef
		if a != nil && !a.IsDead && a.HP > 0 && !m.poisonWillFinish(a) && !c.telegraphs(a) {
			return a
		}
	}
	return nil
}

func (m *Model) readyToRevive(h *Hero) bool {
	if h.Class != ClassCleric || h.ReviveCooldown > 0 || h.MP < m.skillPrice(h)+4 {
		return false
	}
	for _, a := range m.Party {
		if a.IsDowned && !a.IsDead {
			return true
		}
	}
	return false
}

func (m *Model) canHeal(h *Hero) bool {
	return h.MP >= m.skillPrice(h) && (h.Class == ClassPaladin || h.Class == ClassCleric && h.Affliction != AfflictionSelfish)
}

// Only count a heal before the first attack. Do not rely on a random mana
// refill, a maximum healing roll, or a healer who might have to rescue someone.
func (m *Model) reliableHeal(h, patient *Hero, round int) int {
	if !h.fit() || h.ChilledTurns > 0 || h.Affliction == AfflictionParanoid || m.Combat.Charged ||
		!m.canHeal(h) || m.readyToRevive(h) || m.triage(h) != patient {
		return 0
	}
	switch h.path() {
	case "Марш", "Наставник", "Целитель":
		if h.MP < m.skillPrice(h)+2 {
			return 0
		}
	}
	if h.Class == ClassPaladin {
		return m.paladinHeal(h)
	}
	return m.clericHeal(round, 0)
}

// Estimate a possible pair of ordinary hits before the patient's turn.
// The two attacks need not actually land or choose the same target.
func (m *Model) aidWindow(donor, patient *Hero) (damage, hits int, healer *Hero, heal int) {
	c := m.Combat
	beforeEnemy := true
	for i := range c.TurnQueue {
		idx := c.TurnIdx + i
		e := c.TurnQueue[idx%len(c.TurnQueue)]
		round := c.Round + idx/len(c.TurnQueue)
		if a := e.HeroRef; a != nil {
			if a == patient || a == donor {
				break
			}
			if beforeEnemy && healer == nil {
				if n := m.reliableHeal(a, patient, round); n > 0 {
					healer, heal = a, n
				}
			}
			continue
		}
		mob := e.MonsterRef
		if mob == nil || mob.IsDead || mob.HP <= 0 || m.poisonWillFinish(mob) {
			continue
		}
		// Even a strike aimed elsewhere can disable the healer.
		beforeEnemy = false
		if c.telegraphs(mob) {
			continue
		}
		if c.Aimer > 0 && c.Aimer == mob.ID && c.Aim >= 0 && c.Aim < len(m.Party) && m.Party[c.Aim].fit() && m.Party[c.Aim] != patient {
			continue
		}
		// tickMonsterStatuses refreshes this flag at the start of its turn.
		preview := *mob
		preview.ChillWeak = mob.ChilledTurns > 0
		enrage := enemyEnrage(round)
		damage += m.scaleEnemyHit(c.Pack.ordinaryDamage(&preview, patient), enrage)
		hits++
		if hits == 2 {
			break
		}
	}
	return
}

// Pick the smallest dose that clears the danger threshold. If none can,
// use the strongest one available.
func (m *Model) aidDose(donor *Hero, need int) int {
	best, power := -1, 0
	for i, p := range donor.Potions {
		if p == nil || p.Type != PotionHP || p.Power <= 0 {
			continue
		}
		n := m.potionPower(p)
		if power < need && n > power || n >= need && n < power {
			best, power = i, n
		}
	}
	return best
}

func (m *Model) planAid(donor, patient *Hero) ManualCmd {
	if len(donor.Potions) == 0 {
		return ManualCmd{}
	}
	damage, hits, healer, heal := m.aidWindow(donor, patient)
	goal := min(patient.MaxHP, max(patient.MaxHP/4, damage)+1)
	if patient.HP >= goal {
		return ManualCmd{}
	}
	need := goal - patient.HP
	// checkAndDrinkPotions runs before an incoming strike and on the
	// patient's own turn. Count only the first HP dose it can use for sure.
	for _, p := range patient.Potions {
		if p != nil && p.Type == PotionHP && p.Power > 0 {
			if m.potionPower(p) >= need {
				return ManualCmd{}
			}
			break
		}
	}
	idx := m.aidDose(donor, need)
	if idx < 0 {
		return ManualCmd{}
	}
	if healer != nil && heal >= need && damage < patient.MaxHP {
		m.tell(donor, "Подстраховка", healer.DisplayName(m.Lang)+", лечение за тобой.", "У лекаря есть мана и время помочь. Сберегу зелье.")
		return ManualCmd{}
	}
	why := fmt.Sprintf("У союзника %d из %d HP. Трачу ход на помощь.", patient.HP, patient.MaxHP)
	if damage >= patient.HP {
		attack := "Один удар может отнять"
		if hits == 2 {
			attack = "Два удара могут отнять"
		}
		why = fmt.Sprintf("%s %d HP. У союзника осталось %d HP.", attack, damage, patient.HP)
	}
	m.tell(donor, "Помощь", patient.DisplayName(m.Lang)+", бери моё зелье!", why)
	return ManualCmd{Kind: CmdPotion, Target: patient, PotionIdx: idx}
}
