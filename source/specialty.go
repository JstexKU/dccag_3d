package main

import (
	"fmt"
	"slices"
)

const pathLevel = 2

type branch struct{ Name, Trigger, Effect string }

var paths = map[HeroClass][2]branch{
	ClassTank: {
		{"Бастион", "Сосед по строю получает удар", "За 1 ману снимает 2 + половину уровня урона. Минимум 1 урон."},
		{"Таран", "Попадание по готовящему приём мини-боссу", "За 2 маны сбивает замах, один раз за бой."}},
	ClassWarrior: {
		{"Дуэлянт", "Повторное попадание по той же цели", "Дополнительный урон в размере трети атаки."},
		{"Разрушитель", "После попадания по врагу", "Открывает брешь. Следующий удар по этой цели нанесёт ещё 4 урона."}},
	ClassRogue: {
		{"Охотник", "После удара у врага осталось до 35% здоровья", "Добивающий удар на половину атаки."},
		{"Диверсант", "После попадания по врагу", "Следующее попадание врага наносит на треть меньше урона."}},
	ClassRanger: {
		{"Снайпер", "После попадания по врагу", "Ставит метку. Следующий удар по цели наносит ещё 3 урона."},
		{"Ловчий", "В первом раунде боя", "Первое попадание каждого врага в раунде наносит на треть меньше урона."}},
	ClassMonk: {
		{"Наставник", "В начале хода, если союзник в панике", "За 2 маны снимает паранойю и до 12 стресса с одного героя."},
		{"Шквал", "После уклонения", "Ответный удар на величину атаки, без расхода маны."}},
	ClassMage: {
		{"Мороз", "После попадания по врагу", "Ослабляет удар врага холодом на один ход."},
		{"Гроза", "При наличии второй цели", "Молния задевает ещё одного врага на треть атаки."}},
	ClassWarlock: {
		{"Кровавый обет", "В начале хода при нехватке 4 маны", "Обменивает 3 здоровья на 4 маны, пока здоровье выше половины."},
		{"Печать тени", "Попадание по вампиру", "Лишает цель следующего лечения от вампиризма."}},
	ClassCleric: {
		{"Целитель", "В начале хода, если у союзника до 35% здоровья", "За 2 маны лечит самого раненого на 4 + уровень."},
		{"Оберег", "При наложении яда или холода на отряд", "За 2 маны предотвращает один такой эффект в каждом раунде."}},
	ClassBard: {
		{"Марш", "В начале хода, когда союзнику не хватает маны", "За 1 ману передаёт 3 маны союзнику с наименьшим запасом."},
		{"Баллада", "При победе над стаей", "Снимает до 8 стресса с каждого стоящего на ногах героя."}},
	ClassPaladin: {
		{"Хранитель", "У союзника не больше половины здоровья", "Принимает треть урона за него, оставляя себе хотя бы 1 ОЗ."},
		{"Воздаяние", "После успешного блока за 2 маны", "Контрудар на половину атаки. Без маны не срабатывает."}},
}

func (h *Hero) path() string {
	if h.Specialty < 1 || h.Specialty > 2 || h.Level < pathLevel {
		return ""
	}
	return paths[h.Class][h.Specialty-1].Name
}
func (h *Hero) fit() bool { return !h.IsDead && !h.IsDowned && h.HP > 0 }
func (m *Model) pathEvent(h *Hero, target int, amount int) {
	m.emitBattle(-1-slices.Index(m.Party, h), target, h.path(), amount)
}
func (m *Model) shareHit(victim *Hero, d int) int {
	for i, h := range m.Party {
		if h == victim || !h.fit() {
			continue
		}
		switch h.path() {
		case "Хранитель":
			if 2*victim.HP > victim.MaxHP {
				continue
			}
			n := min(d/3, h.HP-1)
			if n <= 0 {
				continue
			}
			h.loseHP(n)
			h.Feats.DamageTaken += n
			m.hpEvent(h, h.path())
			m.pathEvent(h, -1-slices.Index(m.Party, victim), 0)
			m.Stats.DamageGuarded += n
			return d - n
		case "Бастион":
			if absInt(i-slices.Index(m.Party, victim)) == 1 && h.MP >= 1 && d > 1 {
				h.spendMP(1)
				m.pathEvent(h, -1-slices.Index(m.Party, victim), 0)
				return d - min(d-1, 2+h.Level/2)
			}
		}
	}
	return d
}
func (m *Model) pathDamage(h *Hero, mob *Monster, d int) { m.bonus(h, mob, d, h.path()) }
func (m *Model) bonus(h *Hero, mob *Monster, d int, kind string) {
	if mob.IsDead || mob.HP <= 0 || d <= 0 {
		return
	}
	n := min(d, mob.HP)
	n = m.injure(mob, n)
	h.Feats.DamageDealt += n
	if m.trace != nil {
		prev := m.trace.actor
		m.trace.actor = -1 - slices.Index(m.Party, h)
		m.hpEvent(mob, kind)
		m.trace.actor = prev
	}
	if mob.HP == 0 {
		m.onMonsterKilled(h, mob)
	}
}
func (m *Model) reaction(h *Hero, mob *Monster, block bool) {
	if !block && h.path() == "Шквал" {
		m.pathDamage(h, mob, max(1, h.TotalAtk()))
	}
	if block && h.path() == "Воздаяние" && h.MP >= 2 {
		h.spendMP(2)
		m.pathDamage(h, mob, max(1, h.TotalAtk()/2))
	}
}
func (m *Model) canRetrain() bool { return m.InTown && m.TownVisit && m.TownPhase == TownPhaseGuild }
func (h *Hero) tuition() int {
	if h.Retrains == 0 {
		return 0
	}
	return 50
}
func (m *Model) pickPath(k string) string {
	var i, b, price int
	if n, err := fmt.Sscanf(k, "path %d %d %d", &i, &b, &price); err != nil || n != 3 || i < 0 || i >= len(m.Party) || b < 0 || b > 2 || m.Combat != nil || m.State != StatePlaying {
		return "Выбор недоступен"
	}
	h := m.Party[i]
	if !h.fit() {
		return "Сначала восстановите героя"
	}
	if h.Level < pathLevel {
		if price != 0 {
			return "Условия изменились"
		}
		h.Planned = b
		if b == 0 {
			return "Решение отложено"
		}
		return "План сохранён до второго уровня"
	}
	if b == 0 || b == h.Specialty {
		return "Без изменений"
	}
	cost := 0
	if h.Specialty != 0 {
		if !m.canRetrain() {
			return "Смена пути доступна в гильдии"
		}
		cost = h.tuition()
	}
	if price != cost {
		return "Цена изменилась"
	}
	if m.Gold < cost {
		return "Не хватает золота"
	}
	if h.Specialty != 0 {
		h.Retrains++
	}
	m.Gold -= cost
	h.Specialty = b
	h.Planned = 0
	return "Выбрано • " + h.path()
}
func (m *Model) applyPlans() {
	if m.Combat != nil || m.State != StatePlaying {
		return
	}
	for _, h := range m.Party {
		if h.fit() && h.Specialty == 0 && h.Level >= pathLevel && h.Planned >= 1 && h.Planned <= 2 {
			h.Specialty, h.Planned = h.Planned, 0
		}
	}
}

func (m *Model) pathStart(h *Hero) {
	switch h.path() {
	case "Наставник":
		for i, t := range m.Party {
			if t.fit() && t.Affliction == AfflictionParanoid && h.MP >= 2 {
				t.Affliction = AfflictionNone
				t.Stress = max(0, t.Stress-12)
				h.spendMP(2)
				m.pathEvent(h, -1-i, 0)
				return
			}
		}
	case "Кровавый обет":
		if h.MaxMP-h.MP >= 4 && h.HP*2 > h.MaxHP && h.HP > 3 {
			h.loseHP(3)
			h.MP += 4
			m.hpEvent(h, h.path())
		}
	case "Целитель":
		var weak *Hero
		for _, t := range m.Party {
			if t.fit() && t.HP*100 <= 35*t.MaxHP && (weak == nil || t.HP*weak.MaxHP < weak.HP*t.MaxHP) {
				weak = t
			}
		}
		if weak != nil && h.MP >= 2 {
			weak.HP = min(weak.MaxHP, weak.HP+4+h.Level)
			h.spendMP(2)
			m.hpEvent(weak, h.path())
		}
	case "Марш":
		idx := -1
		for i, t := range m.Party {
			if t != h && t.fit() && t.MaxMP-t.MP >= 3 && (idx < 0 || t.MP < m.Party[idx].MP) {
				idx = i
			}
		}
		if idx >= 0 && h.MP > 0 {
			m.Party[idx].MP += 3
			h.spendMP(1)
			m.pathEvent(h, -1-idx, 0)
		}
	}
}
func (m *Model) pathWard(v *Hero) bool {
	c := m.Combat
	if c == nil || c.WardRound == c.Round {
		return false
	}
	for _, h := range m.Party {
		if h.fit() && h.path() == "Оберег" && h.MP >= 2 {
			c.WardRound = c.Round
			h.spendMP(2)
			m.pathEvent(h, -1-slices.Index(m.Party, v), 0)
			return true
		}
	}
	return false
}
func (m *Model) pathVictory() {
	for _, h := range m.Party {
		if h.fit() && h.path() == "Баллада" {
			for i, t := range m.Party {
				if t.fit() && t.Stress > 0 {
					t.Stress = max(0, t.Stress-8)
					m.pathEvent(h, -1-i, 0)
				}
			}
			return
		}
	}
}
func (m *Model) slowStrike(a *Monster, v *Hero, d int) int {
	if a.Snared {
		a.Snared = false
		return d - d/3
	}
	if m.Combat.Round == 1 {
		for _, h := range m.Party {
			if h.fit() && h.path() == "Ловчий" {
				m.pathEvent(h, a.ID, 0)
				return d - d/3
			}
		}
	}
	return d
}

// Resolve once per turn, after the base skill has finished its own kill accounting.
func (m *Model) pathFollow(h *Hero) {
	if !h.fit() || m.Combat == nil || m.trace == nil {
		return
	}
	for _, e := range m.trace.events {
		if e.Source != m.trace.actor || e.Target < 0 || e.Amount >= 0 || (e.Kind != "skill" && e.Kind != "strike" && e.Kind != "crit") {
			continue
		}
		for _, a := range m.Combat.Pack.Members {
			if a.ID == e.Target && !a.IsDead && a.HP > 0 {
				m.pathHit(h, a)
				return
			}
		}
	}
}
func (m *Model) pathHit(h *Hero, a *Monster) {
	c := m.Combat
	if a.Exposed > 0 {
		n := a.Exposed
		a.Exposed = 0
		m.bonus(h, a, n, "Брешь")
		if a.IsDead {
			return
		}
	}
	switch h.path() {
	case "Таран":
		if a.ID == 1 && c.Charged && !c.Interrupted && h.MP >= 2 {
			c.Charged = false
			c.Interrupted = true
			h.spendMP(2)
			m.pathEvent(h, a.ID, 0)
		}
	case "Дуэлянт":
		i := slices.Index(m.Party, h)
		if c.LastVictim[i] == a.ID+1 {
			m.pathDamage(h, a, max(1, h.TotalAtk()/3))
		}
		c.LastVictim[i] = a.ID + 1
	case "Разрушитель", "Снайпер":
		a.Exposed = 4
		if h.path() == "Снайпер" {
			a.Exposed = 3
		}
		m.pathEvent(h, a.ID, 0)
	case "Охотник":
		if a.HP*100 <= a.MaxHP*35 {
			m.pathDamage(h, a, max(1, h.TotalAtk()/2))
		}
	case "Диверсант":
		a.Snared = true
		m.pathEvent(h, a.ID, 0)
	case "Мороз":
		a.ChilledTurns = max(1, a.ChilledTurns)
		m.pathEvent(h, a.ID, 0)
	case "Гроза":
		for _, other := range c.Pack.Members {
			if a != other && !other.IsDead && other.HP > 0 {
				m.pathDamage(h, other, max(1, h.TotalAtk()/3))
				break
			}
		}
	case "Печать тени":
		if a.Affix == AffixVampiric {
			a.Sealed = true
			m.pathEvent(h, a.ID, 0)
		}
	}
}

// Text is evaluated with current equipment; the catalogue remains immutable.
func (h *Hero) pathCards() [2]branch {
	cards := paths[h.Class]
	atk := h.TotalAtk()
	for i, card := range cards {
		switch card.Name {
		case "Воздаяние":
			cards[i].Effect = fmt.Sprintf("Ответный удар на %d урона при текущей атаке. Нужны 2 маны.", max(1, atk/2))
		case "Дуэлянт":
			cards[i].Effect = fmt.Sprintf("Дополнительно %d урона при текущей атаке.", max(1, atk/3))
		case "Шквал":
			cards[i].Effect = fmt.Sprintf("Ответный удар на %d урона без расхода маны.", max(1, atk))
		case "Гроза":
			cards[i].Effect = fmt.Sprintf("Молния наносит %d урона ещё одному врагу.", max(1, atk/3))
		case "Охотник":
			cards[i].Effect = fmt.Sprintf("Добивающий удар на %d урона при текущей атаке.", max(1, atk/2))
		case "Целитель":
			cards[i].Effect = fmt.Sprintf("За 2 маны восстанавливает до %d ОЗ самому раненому.", 4+h.Level)
		case "Бастион":
			cards[i].Effect = fmt.Sprintf("За 1 ману предотвращает до %d урона. Пропускает минимум 1.", 2+h.Level/2)
		}
	}
	return cards
}
