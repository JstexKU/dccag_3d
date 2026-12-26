package main

import "fmt"

// A personal promise belongs to two people, independently of a relic vow.
type PersonalPromise struct {
	Speaker, Partner      int
	Accepted, Opportunity bool
}

func (m *Model) pledgePending() bool {
	p := m.Chronicle.Personal
	return p != nil && !p.Accepted
}

func (m *Model) pledgePair() (int, int) {
	x, y := -1, -1
	if p := m.Chronicle.Personal; p != nil {
		for i, h := range m.Party {
			if h.RosterID == p.Speaker {
				x = i
			}
			if h.RosterID == p.Partner {
				y = i
			}
		}
	}
	return x, y
}

func (m *Model) offerPledge() {
	if m.Training || m.Chronicle.Personal != nil {
		return
	}
	for _, h := range m.Party {
		if !h.fit() {
			continue
		}
		for _, a := range m.Party {
			if a == h || !a.fit() || !m.owesGuard(h, a) {
				continue
			}
			k := pair(h, a)
			if !m.Chronicle.Memories[k].Asked[bondSide(k, h.RosterID)] {
				m.Chronicle.Personal = &PersonalPromise{Speaker: h.RosterID, Partner: a.RosterID}
				return
			}
		}
	}
}

func (m *Model) promised(h, a *Hero) bool {
	p := m.Chronicle.Personal
	return p != nil && p.Accepted && p.Speaker == h.RosterID && p.Partner == a.RosterID
}

func (m *Model) pledgeChoice(h, a *Hero) int {
	if !m.Tactics.ClassicPilot && h.Injury.Kind == "" && a.Injury.Kind == "" && h.MaxMP >= returnGuardCost && h.Affliction != AfflictionSelfish {
		return 1
	}
	return 2
}

func (m *Model) pledgeView() J {
	i, j := m.pledgePair()
	h, a := m.Party[i], m.Party[j]
	k := pair(h, a)
	memory := m.Chronicle.Memories[k]
	line := "«Ты вытащил меня из-под удара."
	switch memory.Origin[bondSide(k, h.RosterID)] {
	case "bell":
		line = "«У Чёрного колокола ты спас мне жизнь."
	case "revive":
		line = "«Ты вернул меня в строй, когда силы кончились."
	}
	return J{"personal": true, "speaker": i, "partner": j, "rare": "", "prize": -1, "name": "Вернуть долг", "line1": line,
		"line2": "В этом походе я прикрою тебя. Договорились?»", "trait": dispositions[disposition(h)].Name, "trust": trust(m.Chronicle.Bonds[k]), "auto": m.pledgeChoice(h, a)}
}

func (m *Model) decidePledge(key string) string {
	i, j := m.pledgePair()
	h, a := m.Party[i], m.Party[j]
	if key == "tick" && !m.ManualMode {
		key = fmt.Sprintf("tale %d", m.pledgeChoice(h, a))
	}
	k := pair(h, a)
	names := h.DisplayName(m.Lang) + " → " + a.DisplayName(m.Lang)
	text := ""
	switch key {
	case "tale 1":
		m.Chronicle.Personal.Accepted = true
		text = "Дано слово · " + names + " · Y в бою"
	case "tale 2":
		text = "Разговор отложен · " + names
		m.Chronicle.Personal = nil
	case "tale 3":
		text = "Без обещаний · " + names + " · доверие сохранено"
		m.Chronicle.Personal = nil
	default:
		return ""
	}
	m.Chronicle.Memories[k].Asked[bondSide(k, h.RosterID)] = key != "tale 2"
	m.Chronicle.record(text)
	return text
}

func (m *Model) markOpportunity(h *Hero, cmd ManualCmd) {
	p := m.Chronicle.Personal
	if p == nil || !p.Accepted || p.Speaker != h.RosterID || p.Opportunity {
		return
	}
	if cmd.Kind == CmdRescue || cmd.Kind == CmdCover || cmd.Kind == CmdReturnGuard || (cmd.Kind == CmdPotion && cmd.Target != nil && cmd.Target != h) {
		return
	}
	if !m.ManualMode && (!m.adaptive() || m.Combat.Charged || h.Affliction == AfflictionSelfish) {
		return
	}
	if cmd.Kind == CmdSkill || cmd.Kind == CmdNone {
		if m.readyToRevive(h) || (m.canHeal(h) && m.triage(h) != nil) {
			return
		}
	}
	if a := m.guardPartner(h); a != nil && m.promised(h, a) {
		p.Opportunity = true
	}
}

func (m *Model) keepPledge(h, a *Hero) {
	if !m.promised(h, a) {
		return
	}
	m.Chronicle.Personal = nil
	for _, hero := range []*Hero{h, a} {
		hero.Stress = max(0, hero.Stress-12)
	}
	rank := m.Chronicle.shift(h, a, 1)
	m.pledgeResult(fmt.Sprintf("Слово сдержано · %s и %s · %s · стресс −12", h.DisplayName(m.Lang), a.DisplayName(m.Lang), trust(rank)))
}

func (m *Model) pledgeResult(text string) {
	m.Chronicle.record(text)
	m.addTextLog(logAccent, text)
}

func (m *Model) closePledge() {
	p := m.Chronicle.Personal
	if p == nil {
		return
	}
	i, j := m.pledgePair()
	m.Chronicle.Personal = nil
	if !p.Accepted || i < 0 || j < 0 {
		return
	}
	h, a := m.Party[i], m.Party[j]
	names := h.DisplayName(m.Lang) + " → " + a.DisplayName(m.Lang)
	if !p.Opportunity || !h.fit() || !a.fit() || h.Injury.Kind != "" || a.Injury.Kind != "" {
		k := pair(h, a)
		m.Chronicle.Memories[k].Asked[bondSide(k, h.RosterID)] = false
		m.pledgeResult("Обещание отложено · " + names + " · без потери доверия")
		return
	}
	m.Chronicle.shift(h, a, -1)
	m.pledgeResult("Слово не сдержано · " + names + " · доверие −1")
}
