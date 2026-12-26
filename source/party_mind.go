package main

import (
	"fmt"
	"math/bits"
)

// Short, committed calls only. Reading the HUD, exploring a menu or loading a
// save must not draw from the campaign's random stream or change decisions.
type FieldNote struct {
	Step, Floor, Round    int
	Name, Kind, Line, Why string
}

func (m *Model) adaptive() bool { return !m.ManualMode && !m.Tactics.ClassicPilot }

func (m *Model) tell(h *Hero, kind, line, why string) {
	if !m.adaptive() || h == nil || !h.fit() {
		return
	}
	round := 0
	if m.Combat != nil {
		round = m.Combat.Round
	}
	n := FieldNote{m.Stats.TotalSteps, m.Floor, round, h.DisplayName(m.Lang), kind, line, why}
	notes := m.FieldNotes
	// One voice per turn, no chorus repeating the same plan every few steps.
	for i := len(notes) - 1; i >= 0; i-- {
		old := notes[i]
		if old.Floor != n.Floor || n.Step-old.Step > 14 {
			break
		}
		if old.Step == n.Step || old.Line == line {
			return
		}
	}
	m.FieldNotes = append(notes, n)
	if len(m.FieldNotes) > 60 {
		m.FieldNotes = m.FieldNotes[1:]
	}
}

func (m *Model) fieldVoice() J {
	if !m.adaptive() || m.InTown || len(m.FieldNotes) == 0 {
		return J{}
	}
	n := m.FieldNotes[len(m.FieldNotes)-1]
	if n.Floor != m.Floor || (m.Combat != nil) != (n.Round > 0) || m.Stats.TotalSteps-n.Step > 6 {
		return J{}
	}
	return J{"name": n.Name, "line": n.Line, "age": m.Stats.TotalSteps - n.Step, "step": n.Step, "kind": n.Kind, "combat": n.Round > 0}
}

// Use the same 45% healing threshold as the class abilities. Within that
// range, prefer a critical patient, then a marked ally or a trusted partner.
func (m *Model) triage(h *Hero) *Hero {
	var best *Hero
	bestScore := -1
	for i, a := range m.Party {
		if !a.fit() || a.HP*100 > a.MaxHP*45 {
			continue
		}
		if !m.adaptive() {
			return a
		}
		score := 100 - a.HP*100/a.MaxHP
		if a.HP*4 <= a.MaxHP {
			score += 36
		}
		if c := m.Combat; c != nil && c.Charged && !c.Evacuated && !m.Vigil.Candle && i == c.Marked {
			score += 22
		}
		if h != a && a.HP*4 > a.MaxHP {
			score += 2 * m.Chronicle.Bonds[pair(h, a)]
			if m.owesGuard(h, a) {
				score += 2
			}
		}
		if score > bestScore {
			best, bestScore = a, score
		}
	}
	return best
}
func (m *Model) noteHealing(h, a *Hero) {
	if a == h {
		return
	}
	line := a.DisplayName(m.Lang) + ", держись. Сейчас перевяжу."
	if m.owesGuard(h, a) {
		line = a.DisplayName(m.Lang) + ", помню, как ты меня выручил."
	} else if m.Chronicle.Bonds[pair(h, a)] > 0 {
		line = a.DisplayName(m.Lang) + ", мы вместе. Дыши ровно."
	}
	m.tell(h, "Лечение", line, fmt.Sprintf("После лечения у союзника %d из %d HP.", a.HP, a.MaxHP))
}

// The panel and the actual turn use this same pure comparison. No future
// attack rolls, enemy intentions or unrevealed rooms are consulted.
func (m *Model) attackPlan(h *Hero) *Monster {
	c := m.Combat
	focus := c.Pack.GetLowestHPFocus()
	if focus == nil || c.Pack.LivingCount() < 2 {
		return focus
	}
	if c.Pack.Members[0].Hunter == bastion && !c.Pack.Members[0].IsDead {
		for _, a := range c.Pack.Members {
			if a.Hunter == 0 && !a.IsDead && a.HP > 0 {
				return a
			}
		}
	}
	// A wounded opponent about to fall usually takes precedence over a combo.
	next := m.nextAttacker(h)
	finish := max(4, h.TotalAtk()/2)
	best := -1
	for _, a := range c.Pack.Members {
		if a.IsDead || a.HP <= 0 {
			continue
		}
		value := 0
		if a.HP <= finish {
			value += 65
			if a == next {
				value += 15
			}
		}
		combo := comboFor(h, a) != ""
		if combo {
			value += 45
		}
		if c.Charged && c.telegraphs(a) {
			if c.Rite.Second && c.Flanks != 0 && !c.Rite.Broken && m.Crossing.Wards == 0 {
				value += 55
				if combo || bits.OnesCount(c.Rite.Hands)+1 >= c.Rite.needed() {
					value += 50
				}
			}
			if a.HP <= h.TotalAtk()+4 {
				value += 44
			}
		}
		// Poison resolves before a monster attacks. Save the strike for a live threat.
		if m.poisonWillFinish(a) {
			value = -1
		}
		if value > best || value == best && a.HP < focus.HP {
			best, focus = value, a
		}
	}
	return focus
}

func (m *Model) partyAction(h *Hero, target *Monster) ManualCmd {
	c := m.Combat
	if target == nil {
		return ManualCmd{}
	}
	if cmd := m.intervene(h); cmd != CmdNone {
		return ManualCmd{Kind: cmd}
	}
	// Don't spend a healer's turn or reserve on a minor finish if someone
	// needs that turn more. Leave resurrection priority to the class itself.
	if m.readyToRevive(h) {
		return ManualCmd{}
	}
	patient := m.triage(h)
	if a := patient; a != nil {
		if m.canHeal(h) {
			return ManualCmd{}
		}
		if a != h && h.Affliction != AfflictionSelfish && a.HP*100 <= a.MaxHP*m.Tactics.PotionHPPct {
			if cmd := m.planAid(h, a); cmd.Kind != CmdNone {
				return cmd
			}
		}
	}
	if a := m.guardPartner(h); a != nil && h.Affliction != AfflictionSelfish && (patient == nil || patient == a) && !c.Charged && m.needsPartnerGuard(h, a) {
		return ManualCmd{Kind: CmdReturnGuard, Target: a}
	}
	if c.Pack.LivingCount() > 1 && c.Pack.Members[0].Hunter == bastion && target.Hunter == 0 {
		m.tell(h, "Цель", "Сначала скелет. Он держит щит!", "Пока жив скелет, Бастион получает половину урона.")

	}
	if target.Hunter == thorns && h.MP >= m.skillPrice(h) {
		return ManualCmd{Kind: CmdSkill}
	}
	if c.Pack.LivingCount() == 1 && !c.Charged && target.HP <= max(3, h.TotalAtk()/3) && h.MP > 0 && (h.MP*3 < h.MaxMP || m.Hunt.Mark == hoarfrost && c.Round%2 == 1) {
		m.tell(h, "Экономия", "Сберегу силы. Хватит простого удара.", "Остался один раненый враг. Обычный удар не стоит маны.")
		return ManualCmd{Kind: CmdStrike}
	}
	return ManualCmd{}
}

// TurnIdx already points to the next actor. Only volunteers who can act
// before the announced strike can make us defer a rescue. If a volunteer
// loses their turn, the next survivor reassesses the situation.
func (m *Model) intervene(h *Hero) ManualCmdKind {
	c := m.Combat
	if !c.Charged || c.Evacuated || m.Vigil.Candle || c.Marked < 0 || c.Marked >= len(m.Party) || len(c.Pack.Members) == 0 {
		return CmdNone
	}
	boss := c.Pack.Members[0]
	victim := m.Party[c.Marked]
	if !victim.fit() || boss.IsDead || !c.telegraphs(boss) {
		return CmdNone
	}
	// Estimate danger without rolling a hit or running the special's effects.
	exposure := max(2, affixRawDamage(boss, victim.TotalDef()))
	if victim.IsGuarding {
		exposure = exposure * 3 / 5
	} else if boss.Type == MobMiniExecutioner && victim.HP*2 < victim.MaxHP {
		exposure *= 2
	} else {
		exposure += 5
	}
	cautious, bold := m.Tactics.RetreatHPPct >= 50, m.Tactics.RetreatHPPct <= 20
	margin := max(1, victim.MaxHP/6)
	if cautious {
		margin = victim.MaxHP / 3
	} else if bold {
		margin = 0
	}
	if victim.HP > exposure+margin && !(c.Rite.Black && !bold && !victim.IsGuarding && victim.HP <= 2*exposure) {
		return CmdNone
	}
	// A near-dead attacker can still be interrupted. Don't abandon a lethal
	// mark for a speculative kill, even on the bold profile.
	if boss.HP <= max(4, h.TotalAtk()/2) && victim.HP > exposure {
		return CmdNone
	}
	willing := func(a *Hero) int {
		if !a.fit() || (a.Affliction == AfflictionSelfish && a != victim) {
			return 0
		}
		score := 0
		if a.MP >= escapeCost {
			score = 20
		} else if a == victim && !a.IsGuarding {
			score = 8
		} else if a != victim && a.Role.CanGuard && a.HP > max(a.MaxHP/2, exposure) && !victim.IsGuarding {
			score = 10
		} else {
			return 0
		}
		if a != victim {
			score += 3 * m.Chronicle.Bonds[pair(a, victim)]
			if m.owesGuard(a, victim) {
				score += 3
			}
		}
		if a.Role.CanGuard {
			score += 3
		}
		if a.MP >= m.skillPrice(a)+escapeCost {
			score += 2
		}
		if comboFor(a, boss) != "" && c.Rite.Second && c.Flanks != 0 {
			score -= 5
		}
		if a.Stress >= 100 {
			score -= 2
		}
		return max(1, score)
	}
	score := willing(h)
	if score == 0 {
		return CmdNone
	}
	for i := range c.TurnQueue {
		e := c.TurnQueue[(c.TurnIdx+i)%len(c.TurnQueue)]
		if e.MonsterRef == boss || e.HeroRef == h {
			break
		}
		if e.HeroRef != nil && willing(e.HeroRef) > score {
			return CmdNone
		}
	}
	why := fmt.Sprintf("%s под меткой · %d из %d HP.", victim.DisplayName(m.Lang), victim.HP, victim.MaxHP)
	if h != victim && h.Role.CanGuard && h.MP >= escapeCost && h.MP < escapeCost+m.skillPrice(h) && h.HP > max(h.MaxHP*2/3, exposure*2) && !victim.IsGuarding && !c.Rite.Black {
		m.tell(h, "Прикрытие", victim.DisplayName(m.Lang)+", за спину! Я приму удар.", why+" Берегу ману для следующего приёма.")
		return CmdCover
	}
	if h.MP >= escapeCost {
		line := victim.DisplayName(m.Lang) + [...]string{
			", ко мне! Пригнись!", ", с метки! Сейчас накроет!", ", за мной! Уходим из-под удара!", ", в сторону! Живо!",
		}[disposition(h)]
		if h == victim {
			line = "Метят в меня. Ухожу с линии удара!"
		} else if h.Stress >= 100 {
			line = victim.DisplayName(m.Lang) + ", беги! Не оглядывайся!"
		} else if m.Chronicle.Bonds[pair(h, victim)] > 0 {
			line = victim.DisplayName(m.Lang) + ", руку! Я тебя вытащу!"
		}
		m.tell(h, "Отвод", line, why+" Отвод стоит ход и 5 MP.")
		return CmdRescue
	}
	if h != victim {
		m.tell(h, "Прикрытие", victim.DisplayName(m.Lang)+", за спину! Я приму удар.", why+" Прикрываю вместо отвода.")
		return CmdCover
	}
	m.tell(h, "Защита", "Не успею уйти. Держу удар!", why+" На отвод не хватает маны.")
	return CmdGuard
}
