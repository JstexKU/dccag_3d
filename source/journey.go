package main

import "fmt"

// Guild commissions run alongside the single ordinary contract.
type Journey struct {
	Kind, Stage, Count, Paid int
	Declined, Cycle, Summary bool
}
type objective struct {
	event, label string
	need         int
}

var jobs = [...]struct {
	name   string
	goals  []objective
	reward int
}{
	{},
	{"Дозор Врат", []objective{{"win", "Выиграть бой", 1}, {"kill", "Сразить чудовищ", 3}}, 90},
	{"Пропавший караван", []objective{{"chest", "Открыть сундук", 1}, {"kill", "Сразить охрану", 4}, {"win", "Выиграть бой", 1}}, 150},
}

func (j Journey) ready() bool { return j.Kind != 0 && j.Stage == len(jobs[j.Kind].goals) }
func (m *Model) advance(event string) {
	j := &m.Journey
	if j.Kind == 0 || j.ready() || m.State == StateDefeat || m.InTown {
		return
	}
	goal := jobs[j.Kind].goals[j.Stage]
	if goal.event != event {
		return
	}
	j.Count++
	if j.Count == goal.need {
		j.Stage++
		j.Count = 0
	}
}
func (j Journey) label() string {
	if j.Kind == 0 {
		return ""
	}
	job := jobs[j.Kind]
	if j.ready() {
		return job.name + "  ·  Получить награду в гильдии"
	}
	g := job.goals[j.Stage]
	return fmt.Sprintf("%s  %d/%d   ·   %s  %d/%d", job.name, j.Stage+1, len(job.goals), g.label, j.Count, g.need)
}
func (j Journey) rows() []J {
	row := func(s string) J { return J{"name": s, "info": true, "cost": 0} }
	if j.ready() {
		r := jobs[j.Kind].reward
		return []J{row(fmt.Sprintf("%s · взять %d золота", jobs[j.Kind].name, r)), row(fmt.Sprintf("Передать столице %d золота на ополчение", 2*r))}
	}
	if j.Kind != 0 {
		return []J{row(j.label()), row("Отказаться от поручения Корвина")}
	}
	return []J{row("Дозор Врат · победа → 3 врага  /  90 зол."), row("Пропавший караван · сундук → 4 врага → победа  /  150 зол.")}
}
func (m *Model) collectJourney(city bool) string {
	j := &m.Journey
	if !j.ready() || m.State != StatePlaying || !m.InTown || m.TownPhase != TownPhaseGuild {
		return ""
	}
	reward := jobs[j.Kind].reward
	j.Paid++
	j.Kind, j.Stage, j.Count = 0, 0, 0
	m.Stats.QuestsCompleted++
	if city {
		m.Legacy.TotalInvested += 2 * reward
		return fmt.Sprintf("Ополчение столицы получило %d золота", 2*reward)
	}
	m.Gold += reward
	m.Stats.TotalGoldEarned += reward
	return fmt.Sprintf("Корвин выплатил %d золота", reward)
}
func (m *Model) journeyKey(i int) string {
	j := &m.Journey
	if j.ready() {
		m.GuildState.Cursor = 0
		return m.collectJourney(i == 1)
	}
	if j.Kind != 0 {
		if i == 0 {
			return j.label()
		}
		if m.confirmQuest != -1 {
			m.confirmQuest = -1
			return "Отказаться и потерять прогресс? Повторите Enter"
		}
		j.Kind, j.Stage, j.Count, j.Declined = 0, 0, 0, true
		m.confirmQuest = 0
		m.GuildState.Cursor = 0
		return "Поручение отменено · обычный контракт сохранён"
	}
	j.Kind = i + 1
	j.Declined = false
	m.GuildState.Cursor = 0
	return j.label()
}
func (m *Model) autoJourney() {
	j := &m.Journey
	if j.Declined || j.Kind != 0 {
		return
	}
	j.Kind = 1 + j.Paid%2
}
func (m *Model) progressView() J {
	j := m.Journey
	tier := militiaTierForInvestment(m.Legacy.TotalInvested)
	kills := 0
	for _, n := range m.Stats.MonsterKills {
		kills += n
	}
	marked := -1
	warning := m.warning()
	if warning != "" {
		marked = m.Combat.Marked
	}
	return J{"task": j.label(), "ready": j.ready(), "paid": j.Paid, "investment": m.Legacy.TotalInvested, "rank": T(m.Lang, tier.TitleKey), "level": tier.FloorEquiv, "summary": j.Summary, "kills": kills, "earned": m.Stats.TotalGoldEarned, "quests": m.Stats.QuestsCompleted, "warning": warning, "marked": marked}
}

var threats = map[MonsterType]string{
	MobDragon:          "Выдох · пламя по флангам",
	MobMiniExecutioner: "Казнь · двойной урон при HP ниже 50%",
	MobMiniReaver:      "Пожар · отряд получит стресс",
	MobMiniColossus:    "Таран · пробивает броню",
	MobMiniBoneblight:  "Иссушение · потеря 8 MP",
	MobMiniStalker:     "Пир тени · похищение здоровья",
}

func (m *Model) warning() string {
	c := m.Combat
	if c == nil || !c.Charged || c.Marked < 0 || c.Marked >= len(m.Party) {
		return ""
	}
	for _, mob := range c.Pack.Members {
		if mob.ID == 1 && !mob.IsDead {
			if mob.Lord != 0 && c.Rite.Second {
				return lords[mob.Lord-1].Spell + " · " + lords[mob.Lord-1].Effect + "  →  " + m.Party[c.Marked].DisplayName(m.Lang)
			}
			return threats[mob.Type] + "  →  " + m.Party[c.Marked].DisplayName(m.Lang)
		}
	}
	return ""
}

// A marked hero has a full initiative rotation to guard or interrupt by killing the boss.
func (m *Model) prepare(mob *Monster, victim *Hero) (*Hero, bool) {
	c := m.Combat
	if !c.telegraphs(mob) {
		return victim, false
	}
	if c.Charged {
		c.Charged = false
		target := m.Party[c.Marked]
		if target.IsDead || target.IsDowned {
			return nil, false
		}
		if m.Vigil.Candle {
			m.Vigil.Candle = false
			m.emitBattle(mob.ID, -1-c.Marked, "candle", 0)
			m.addEvent(logHeal, "vigil.candle")
			return nil, false
		}
		return target, true
	}
	for i, h := range m.Party {
		if victim == h {
			c.Marked = i
			c.Charged = true
			m.chargeGround(mob, i)
			m.emitBattle(mob.ID, -1-i, "windup", 0)
			break
		}
	}
	return nil, false
}
func (m *Model) special(mob *Monster, h *Hero, damage int) int {
	if h.IsGuarding {
		return damage
	}
	if mob.Lord != 0 && m.Combat.Rite.Second {
		return damage + max(2, damage/5)
	}
	switch mob.Type {
	case MobDragon:
		return damage + max(4, damage/5)
	case MobMiniExecutioner:
		if h.HP*2 < h.MaxHP {
			return damage * 2
		}
		return damage + 5
	case MobMiniReaver:
		for _, a := range m.Party {
			if !a.IsDead && !a.IsDowned {
				m.addStress(a, 7)
			}
		}
	case MobMiniColossus:
		return damage + max(4, h.TotalDef()/2)
	case MobMiniBoneblight:
		h.spendMP(min(h.MP,8))
	case MobMiniStalker:
		mob.HP = min(mob.MaxHP, mob.HP+max(1, damage/2))
	}
	return damage
}
