package main

import (
	"fmt"
	"math/bits"
	"slices"
	"strconv"
	"strings"
)

// Lord and Seal are 1-based so zero is also safe in campaigns before 0.49.
// Keep the original elite type for kill quests and use the local creature rig
// for the encounter. Ordinary elites and the dragon retain their own attacks.
type dominion struct {
	Name, Form, Hue, Spell, Effect string
	Radius                         int
	Seal, Gift                     string
}

const (
	gallows = iota + 1
	tide
	pyre
	prism
	willow
	spore
	scripture
	basalt
	blood
	hour
	eclipse
)

var lords = [biomeCount]dominion{
	{"Палач Полуночи", "mini_executioner", "ff9e54", "Коса приговора", "Двойной урон при запасе HP ниже 50%", 1, "Зуб плахи", "Удары и навыки сильнее на 15% по врагам ниже 50% HP."},
	{"Вдовец прилива", "drowned", "59efe4", "Чёрный прилив", "Потеря 6 MP", 2, "Морская соль", "Каждая победа возвращает всем в строю 3 MP."},
	{"Зольный князь", "mini_reaver", "ff5936", "Костёр клятв", "Стресс +12", 2, "Остывший уголь", "Победа снимает 5 стресса со всех в строю."},
	{"Регент граней", "mini_colossus", "8cdfff", "Битое зеркало", "Сильнее против тяжёлой брони", 1, "Грань света", "Прямой удар по герою под щитом слабее ещё на 30%."},
	{"Корень скорби", "mini_boneblight", "b7e372", "Терновый круг", "Половина урона лечит владыку", 2, "Живая ветвь", "Победа лечит на 8% HP тех, у кого меньше половины сил."},
	{"Мать спор", "toxic_basil", "daff52", "Едкий туман", "Урон втрое выше по отравленным", 2, "Сухая спора", "Прямой урон по отравленной цели выше на 20%."},
	{"Слепой писец", "archive_keeper", "ffc97b", "Запретное имя", "Без маны урон утраивается", 1, "Поле рукописи", "Навыки наносят на 12% больше урона."},
	{"Глас недр", "deep_troll", "ff8456", "Раскол породы", "Двойной урон по переднему ряду", 2, "Каменная жила", "Урон по врагам с полным здоровьем выше на 25%."},
	{"Алая аббатиса", "shadow_inquisitor", "ff547d", "Кровавая десятина", "Отнимает 15% текущих HP", 2, "Алый шёлк", "Удар по герою с запасом HP ниже трети слабее на 25%."},
	{"Ткач затмения", "astral_weaver", "a091ff", "Петля времени", "На чётном раунде урон втрое выше", 2, "Нить судьбы", "Во втором раунде урон героев выше на 30%."},
	{"Пустой король", "void_demon", "ed78ff", "Падение трона", "Урон растёт с каждым павшим героем", 3, "Чёрная звезда", "Взрыв и раскол наносят ещё 12 урона."},
}

type regalia struct {
	Crowns [biomeCount]int
	Black  [biomeCount]bool
	Seal   int
}
type coronation struct {
	Second, Waking, Broken, Black, Fallen bool
	Hands                                 uint
	Chances                               int
}

func (a *Monster) title(lang Language) string {
	if a.Hunter > 0 {
		return curses[a.Hunter-1].Hunter
	}
	if a.Lord != 0 {
		return lords[a.Lord-1].Name
	}
	return T(lang, a.NameKey)
}
func (a *Monster) form() string {
	if a.Lord != 0 {
		return lords[a.Lord-1].Form
	}
	return string(a.Type)
}
func (m *Model) challenge(black bool) *MonsterPack {
	// Draw the same escort as the elite of this land, even on dragon floors.
	p := &MonsterPack{IsBoss: true, IsMiniBoss: true}
	populateElite(p, m.Floor, 1+m.Floor/8)
	p.Members = p.Members[:2]
	a := p.Members[0]
	a.Lord = biomeIndex(m.Floor) + 1
	a.MaxHP = a.MaxHP * 5 / 4
	a.Atk = a.Atk * 4 / 5
	if black {
		a.MaxHP *= 2
		a.Atk = a.Atk * 7 / 4
	}
	a.HP = a.MaxHP
	a.Speed = 30
	if a.Lord != gallows {
		escort := getBiomeDef(m.Floor).Mobs[0]
		b := p.Members[1]
		b.Type, b.NameKey, b.Glyph, b.Color = escort.Type, "mob."+string(escort.Type), escort.Glyph, escort.Color
	}
	return p
}

// A damage packet, including its enchants, cannot erase the entire second
// phase. The mantle falls once, at the end of the action, even for poison.
func (m *Model) injure(a *Monster, dmg int) int {
	if a.Lord != 0 && !m.Combat.Rite.Second {
		dmg = min(dmg, max(0, a.HP-a.MaxHP/2))
		if a.HP-dmg <= a.MaxHP/2 {
			m.Combat.Rite.Waking = true
		}
	}
	a.HP -= dmg
	return dmg
}
func (m *Model) finishRite() {
	c := m.Combat
	if c == nil || !c.Rite.Waking || m.isPartyWiped() {
		return
	}
	a := c.Pack.Members[0]
	c.Rite = coronation{Second: true, Black: c.Rite.Black, Fallen: c.Rite.Fallen}
	protected := c.Charged
	c.Charged = false
	c.Interrupted = false
	// A new warning replaces the opening attack. Never move an existing
	// rescue or cover onto a different hero during the transition.
	target := m.Party[c.Marked]
	rescued := protected && c.Evacuated
	if !protected || !target.fit() || (!rescued && !target.IsGuarding) {
		target = m.lordTarget(a)
		rescued = false
	}
	m.emitBattle(a.ID, a.ID, "ascend", 0)
	m.prepare(a, target)
	c.Evacuated = rescued
}

func (m *Model) lordTarget(a *Monster) *Hero {
	best := -1
	var target *Hero
	fallen := 0
	for _, h := range m.Party {
		if !h.fit() {
			fallen++
		}
	}
	for i, h := range m.Party {
		if !h.fit() {
			continue
		}
		score := 100 * h.HP / max(1, h.MaxHP)
		switch a.Lord {
		case gallows, willow:
			score = 100 - score
		case tide:
			score = h.MP
		case pyre:
			score = h.Stress
		case prism:
			score = h.TotalDef()
		case spore:
			score = 100*h.PoisonTurns + 100 - score
		case scripture:
			score = 1000 - h.MP
		case basalt:
			score = 5 - i
		case hour:
			score = h.TotalSpeed()
		case eclipse:
			if fallen != 0 {
				score = 100 - score
			}
		}
		if score > best {
			best, target = score, h
		}
	}
	return target
}

func (r coronation) needed() int {
	if r.Black {
		return 3
	}
	return 2
}
func (m *Model) strikeWard(a *Monster, h *Hero, combo string) {
	c := m.Combat
	if a.Lord == 0 || !c.Rite.Second || !c.Charged || c.Rite.Broken || a.HP <= 0 || c.Flanks == 0 {
		return
	}
	i := slices.Index(m.Party, h)
	if i < 0 {
		return
	}
	if c.Rite.Hands == 0 && m.Crossing.Wards == 0 {
		m.tell(h, "Срыв волны", "Вместе! Бейте владыку!", fmt.Sprintf("Для срыва нужны удары разных героев (%d) или комбо.", c.Rite.needed()))
	}
	c.Rite.Hands |= 1 << i
	if combo != "" || bits.OnesCount(c.Rite.Hands) >= c.Rite.needed() {
		c.Flanks = 0
		c.Rite.Broken = true
		m.emitBattle(-1-i, a.ID, "sunder", 0)
	}
}

func (m *Model) lordWave(a *Monster, i int, h *Hero) (damage, mana, stress int) {
	damage = max(2, h.MaxHP/13)
	switch a.Lord {
	case gallows:
		if h.HP*2 < h.MaxHP {
			damage *= 2
		}
	case tide:
		mana = 6
	case pyre:
		stress = 12
	case prism:
		damage += h.TotalDef() / 3
	case willow: // Leech applies to actual damage in sweep.
	case spore:
		if h.PoisonTurns > 0 {
			damage *= 3
		}
	case scripture:
		if h.MP == 0 {
			damage *= 3
		}
	case basalt:
		if i < 3 {
			damage *= 2
		}
	case blood:
		damage = max(1, h.HP*15/100)
	case hour:
		if m.Combat.Round%2 == 0 {
			damage *= 3
		}
	case eclipse:
		for _, ally := range m.Party {
			if !ally.fit() {
				damage += max(1, h.MaxHP/16)
			}
		}
	}
	return
}

func (m *Model) lordPrize() {
	if m.Training || m.isPartyWiped() || m.Vigil.Stage != bellFight {
		return
	}
	a := m.Combat.Pack.Members[0]
	if a.Lord == 0 {
		return
	}
	i := a.Lord - 1
	l := lords[i]
	m.Regalia.Crowns[i]++
	msg := "Печать «" + l.Seal + "»"
	if m.Regalia.Seal == 0 {
		m.Regalia.Seal = a.Lord
		msg += " действует"
	}
	if m.Regalia.Crowns[i] > 1 {
		m.City.Cargo[i].Relics++
		msg = "Дополнительный трофей в добыче"
	}
	if m.Combat.Rite.Black && m.Combat.Rite.Fallen {
		msg = "Печать «" + l.Seal + "»   ·   Испытание без потерь провалено"
	} else if m.Combat.Rite.Black {
		m.Regalia.Black[i] = true
		m.secureAsh(0, 1)
		msg = "Чёрный звон   ·   " + l.Seal + "   ·   Сердце +1"
	}
	m.Chronicle.record(l.Name + "   /   " + msg)
}

func (r regalia) lordView() []J {
	list := []J{}
	for i, l := range lords {
		list = append(list, J{"name": l.Name, "form": l.Form, "hue": l.Hue, "spell": l.Spell, "effect": l.Effect, "seal": l.Seal, "power": l.Gift, "wins": r.Crowns[i], "black": r.Black[i]})
	}
	return list
}
func (m *Model) wearSeal(cmd string) string {
	n, err := strconv.Atoi(strings.TrimPrefix(cmd, "seal "))
	if !m.InTown || m.Combat != nil || err != nil || n < 1 || n > biomeCount || m.Regalia.Crowns[n-1] < 1 {
		return "Выберите добытую печать в столице"
	}
	m.Regalia.Seal = n
	return fmt.Sprintf("Печать   ·   %s", lords[n-1].Seal)
}
func (m *Model) sealAttack(a *Monster, d int, kind, combo string) int {
	switch m.Regalia.Seal {
	case gallows:
		if a.HP*2 < a.MaxHP {
			return d + d*15/100
		}
	case spore:
		if a.PoisonTurns > 0 || combo == "blast" {
			return d + d/5
		}
	case scripture:
		if kind == "skill" {
			return d + d*12/100
		}
	case basalt:
		if a.HP == a.MaxHP {
			return d + d/4
		}
	case hour:
		if m.Combat.Round == 2 {
			return d + d*3/10
		}
	case eclipse:
		if combo != "" {
			return d + 12
		}
	}
	return d
}
func (m *Model) sealDefend(h *Hero, d int) int {
	if m.Regalia.Seal == prism && h.IsGuarding {
		return max(1, d*7/10)
	}
	if m.Regalia.Seal == blood && h.HP*3 < h.MaxHP {
		return max(1, d*3/4)
	}
	return d
}
func (m *Model) sealVictory() {
	if m.Training {
		return
	}
	for _, h := range m.Party {
		if !h.fit() {
			continue
		}
		switch m.Regalia.Seal {
		case tide:
			h.MP = min(h.MaxMP, h.MP+3)
		case pyre:
			h.Stress = max(0, h.Stress-5)
		case willow:
			if h.HP*2 < h.MaxHP {
				h.HP = min(h.MaxHP, h.HP+max(1, h.MaxHP*8/100))
			}
		}
	}
}
