package main

import (
	"fmt"
	"slices"
	"strings"
)

// Negative keys are party slots -1..-5. Monster IDs are nonnegative and
// stay associated with individuals when the enemy line closes ranks.
type BattleEvent struct {
	Action, Round, Source, Target, Amount int
	Kind, From, To                        string
}
type turnTrace struct {
	actor  int
	hp     map[int]int
	names  map[int]string
	events []BattleEvent
}

func (m *Model) beginTrace(c *ActiveCombat, entry TurnOrderEntry) {
	m.ActionNo++
	tr := &turnTrace{hp: map[int]int{}, names: map[int]string{}}
	for i, h := range m.Party {
		tr.hp[-1-i] = max(0, h.HP)
		tr.names[-1-i] = h.DisplayName(m.Lang)
	}
	for _, a := range c.Pack.Members {
		tr.hp[a.ID] = max(0, a.HP)
		tr.names[a.ID] = fmt.Sprintf("%s №%d", a.title(m.Lang), a.ID)
	}
	if entry.HeroRef != nil {
		tr.actor = -1 - slices.Index(m.Party, entry.HeroRef)
	} else {
		tr.actor = entry.MonsterRef.ID
	}
	m.trace = tr
}
func (m *Model) emitBattle(src, target int, kind string, amt int) {
	tr := m.trace
	if tr == nil {
		return
	}
	e := BattleEvent{m.ActionNo, m.Combat.Round, src, target, amt, kind, tr.names[src], tr.names[target]}
	tr.events = append(tr.events, e)
	m.History = append(m.History, e)
	if len(m.History) > 64 {
		m.History = m.History[1:]
	}
}
func (m *Model) hpEvent(target any, kind string) {
	tr := m.trace
	if tr == nil || m.Combat == nil {
		return
	}
	var id, hp int
	src := tr.actor
	switch a := target.(type) {
	case *Hero:
		id = -1 - slices.Index(m.Party, a)
		hp = a.HP
	case *Monster:
		id = a.ID
		hp = a.HP
		if kind == "poison" && a.PoisonBy != nil {
			src = -1 - slices.Index(m.Party, a.PoisonBy)
		}
	default:
		return
	}
	hp = max(0, hp)
	delta := hp - tr.hp[id]
	tr.hp[id] = hp
	if delta == 0 {
		return
	}
	switch kind {
	case "potion", "level", "stress":
		src = id
	case "retaliate":
		if i, ok := m.visualAttack["victim"].(int); ok {
			src = -1 - i
		}
	case "poison":
		if id < 0 {
			src = -100
			tr.names[src] = target.(*Hero).PoisonOrigin
			if tr.names[src] == "" {
				tr.names[src] = "Яд"
			}
		}
	case "strike":
		if m.visualAttack["critical"] == true {
			kind = "crit"
		}
	case "change":
		if delta > 0 {
			kind = "heal"
		} else {
			kind = "hit"
		}
	}
	m.emitBattle(src, id, kind, delta)
	if hp == 0 && delta < 0 {
		if id < 0 && m.Combat.Rite.Black {
			m.Combat.Rite.Fallen = true
		}
		m.emitBattle(src, id, "fall", 0)
	}
}
func (m *Model) finishTrace() {
	if m.Combat == nil {
		return
	}
	tr := m.trace
	for _, h := range m.Party {
		m.hpEvent(h, "change")
	}
	for _, a := range m.Combat.Pack.Members {
		m.hpEvent(a, "change")
	}
	if a := m.visualAttack; a != nil {
		dst := 0
		if a["hero"] == true {
			dst = a["enemy"].(int)
		} else {
			dst = -1 - a["victim"].(int)
		}
		outcome, _ := a["outcome"].(string)
		if outcome == "guarded" || outcome == "block" || outcome == "dodge" || outcome == "miss" {
			m.emitBattle(tr.actor, dst, outcome, 0)
		}
	}
}
func status(p, c int, flags ...string) string {
	var tags []string
	if p > 0 {
		tags = append(tags, fmt.Sprintf("Яд %d", p))
	}
	if c > 0 {
		tags = append(tags, fmt.Sprintf("Холод %d", c))
	}
	for _, f := range flags {
		if f != "" {
			tags = append(tags, f)
		}
	}
	return strings.Join(tags, " · ")
}
func (m *Model) heroStatus(h *Hero) string {
	var flags []string
	if m.Combat != nil {
		if i := slices.Index(m.Party, h); i >= 0 && m.Combat.PartnerGuard[i] {
			flags = append(flags, "Защита союзника")
		}
	}
	if h.IsGuarding {
		flags = append(flags, "Щит")
	}
	if h.IsStealthed {
		flags = append(flags, "Тень")
	}
	if h.IsBerserk {
		flags = append(flags, "Ярость")
	}
	if h.IsAura {
		flags = append(flags, "Аура")
	}
	if h.IsCharged {
		flags = append(flags, "Заряд")
	}
	if h.IsDowned {
		flags = append(flags, "Без сознания")
	}
	return status(h.PoisonTurns, h.ChilledTurns, flags...)
}
func (m *Model) skillPrice(h *Hero) int {
	cost := h.SkillCost
	if h.Injury.Kind == "burn" {
		cost += 2
	}
	if getBiome(m.Floor).Name == BiomeCrystal {
		cost += 3
	}
	return cost
}
func ranged(a *Monster) bool {
	switch a.Type {
	case MobImp, MobPhantom, MobVoidDemon, MobDragon, MobDryad, MobTomeBook, MobBloodCultist, MobAstralWeaver:
		return true
	}
	return false
}
func (m *Model) initiative() []J {
	c := m.Combat
	out := []J{}
	if c == nil || c.Pack.LivingCount() == 0 || m.isPartyWiped() {
		return out
	}
	for j := range c.TurnQueue {
		idx := c.TurnIdx + j
		e := c.TurnQueue[idx%len(c.TurnQueue)]
		row := J{"round": c.Round + idx/len(c.TurnQueue)}
		if h := e.HeroRef; h != nil {
			if h.IsDead || h.IsDowned {
				continue
			}
			row["key"] = -1 - slices.Index(m.Party, h)
			row["name"] = h.DisplayName(m.Lang)
			row["state"] = m.heroStatus(h)
			row["intent"] = fmt.Sprintf("%s · %d MP", T(m.Lang, h.SkillNameKey), m.skillPrice(h))
		} else {
			a := e.MonsterRef
			if a.IsDead || a.HP <= 0 {
				continue
			}
			row["key"] = a.ID
			row["name"] = a.title(m.Lang)
			row["state"] = monsterState(a)
			row["intent"] = "Ближний удар"
			if ranged(a) {
				row["intent"] = "Дальняя атака"
			}
			if c.telegraphs(a) {
				row["intent"] = "Подготовка"
				if c.Charged {
					row["intent"] = strings.Split(threats[a.Type], " · ")[0]
					if a.Lord != 0 && c.Rite.Second {
						row["intent"] = lords[a.Lord-1].Spell
					}
				}
			}
			row["aspect"] = a.Affix
		}
		out = append(out, row)
	}
	return out
}

func (m *Model) potionEffect(user, target *Hero, kind string, delta int) {
	if m.Combat == nil || m.trace == nil {
		return
	}
	m.emitBattle(-1-slices.Index(m.Party, user), -1-slices.Index(m.Party, target), kind, delta)
}
