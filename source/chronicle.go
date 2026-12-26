package main

import (
	"fmt"
	"math/rand"
	"strconv"
	"strings"
)

// Roster numbers survive a change of slot, a stay at the tavern and gob round trips.
type fellowship [2]int
type crossroads struct {
	Land, Prize, Speaker, Partner, Trial int
	Rare                                 string
}

// On later visits old friendships and grudges can change the price.
func (m *Model) trustOf(o *crossroads) int {
	return m.Chronicle.Bonds[pair(m.Party[o.Speaker], m.Party[o.Partner])]
}
func (m *Model) sharedBurden(o *crossroads) bool {
	return o.Rare == "" && m.trustOf(o) == 2
}
func (m *Model) accord(o *crossroads) int {
	if o.Rare != "" {
		return 2
	}
	if n := m.trustOf(o); n < 0 {
		return 1 - n
	}
	return 1
}

type Chronicle struct {
	Personal   *PersonalPromise
	Memories   map[fellowship]*BondMemory
	Seen       map[int]bool
	Offer      *crossroads
	Vow        *crossroads
	Choice     int
	Bonds      map[fellowship]int
	Collection [biomeCount]bool
	Worn       int // one based, zero means no attuned artifact
	Entries    []string
}

type legend struct{ Title, Line1, Line2, Take, Spare, Name, Power string }

var legends = [biomeCount]legend{
	{"Последний караул", "Из каменного шлема доносится шёпот.", "Страж просит сменить его до рассвета.", "Снять венец со стража", "Встать на караул", "Венец дозорного", "Первый удар врага в каждом бою слабее вдвое."},
	{"Плата лодочнику", "Чёлн без вёсел скользит против течения.", "Под плащом гребца плачет ребёнок.", "Забрать плату мёртвых", "Перевезти ребёнка", "Обол утопленника", "Обычные попадания возвращают герою 2 маны."},
	{"Кузня на костях", "Под мехами дышит пленная саламандра.", "Каждый выдох раскаляет железо добела.", "Закалить клеймо", "Разбить оковы", "Клеймо горнила", "Удары по целям ниже половины здоровья сильнее на 25%."},
	{"Седьмое отражение", "В зеркале у отряда на две тени больше.", "Одна поднимает руку и обнажает кинжал.", "Вырезать осколок", "Свести тени вместе", "Осколок двойника", "Удар по невредимому врагу наносит ещё 5 урона."},
	{"Дерево висельников", "Корни тянут вниз могильные петли.", "На одной ещё бьётся зелёный побег.", "Надрезать кору", "Срезать петли", "Сердцевина ивы", "После победы каждый боец в строю лечится на 8%."},
	{"Хор под землёй", "В грибных шляпках светятся лица шахтёров.", "Они просят не дать спорам взойти.", "Собрать споры", "Засыпать грибницу", "Глаз грибницы", "Взрыв и раскол наносят ещё 9 урона."},
	{"Долг переписчика", "Невидимое перо выводит имена ваших героев.", "На полях уже стоят даты их смерти.", "Вырвать страницу", "Переписать финал", "Чёрный палимпсест", "В первом раунде урон навыков выше на 25%."},
	{"Стучащая жила", "За стеной кто-то стучит в такт сердцу.", "В трещине блестит обсидиановый зуб.", "Выломать зуб", "Расчистить проход", "Зуб глубин", "Пока у героя не больше половины здоровья, входящий урон −25%."},
	{"Исповедь статуи", "У ног святой лежит почерневший нимб.", "На каменных щеках проступает соль.", "Присвоить нимб", "Выслушать исповедь", "Нимб молчания", "Герои получают на 20% меньше стресса."},
	{"Секунда до падения", "Песок повис над разбитым циферблатом.", "Под часами навеки застыл прыжок ловчего.", "Повернуть стрелки вспять", "Вернуть время ловчему", "Песок затмения", "В начале каждого боя у всех героев +4 к инициативе."},
	{"Пустующий трон", "К подлокотнику прикован последний король.", "Он протягивает вам ключ от своих цепей.", "Принять присягу короля", "Освободить пленника", "Ключ самозванца", "По главному врагу в бою с боссом урон выше на 20%."},
}
var burdens = [...]string{"Враги бьют на 25% сильнее", "У отряда −5 к инициативе", "Урон героев снижен на 20%"}
var dispositions = [...]struct{ Name, Gift string }{
	{"Целитель", "Паре +20% здоровья"},
	{"Мистик", "Паре +8 маны"},
	{"Миротворец", "Паре −18 стресса"},
	{"Искатель", "Отряду +1 пепел"},
}

func disposition(h *Hero) int {
	switch h.Class {
	case ClassPaladin, ClassCleric:
		return 0
	case ClassMage, ClassWarlock:
		return 1
	case ClassMonk, ClassBard, ClassTank:
		return 2
	default:
		return 3
	}
}
func pair(a, b *Hero) fellowship {
	return fellowship{min(a.RosterID, b.RosterID), max(a.RosterID, b.RosterID)}
}
func (c *Chronicle) record(entry string) {
	c.Entries = append(c.Entries, entry)
	if len(c.Entries) > 20 {
		c.Entries = c.Entries[1:]
	}
}
func (c *Chronicle) shift(a, b *Hero, delta int) int {
	if c.Bonds == nil {
		c.Bonds = map[fellowship]int{}
	}
	k := pair(a, b)
	if delta < 0 {
		c.memory(k).Conflicts++
	}
	c.Bonds[k] = clampInt(c.Bonds[k]+delta, -2, 2)
	return c.Bonds[k]
}

// Use a separate deterministic stream. Reading the journal or reloading a scene
// must never change the encounter, initiative, loot, or the next dungeon.
func (m *Model) meet(seed int64) {
	c := &m.Chronicle
	if m.State != StatePlaying || m.InTown || m.Training || m.PartyPos.X < wingWidth || m.Site != "" || m.Combat != nil || m.Vigil.pending() || m.Journey.Summary || m.RestTurnsLeft > 0 || m.pledgePending() || c.Seen[m.Floor] || c.Offer != nil || c.Vow != nil {
		return
	}
	var alive []int
	for i, h := range m.Party {
		if h.fit() {
			alive = append(alive, i)
		}
	}
	if len(alive) < 2 {
		return
	}
	r := rand.New(rand.NewSource(seed + int64(m.Floor)*104729 + int64(m.City.Visits)*9973))
	land := biomeIndex(m.Floor)
	o := &crossroads{Land: land, Prize: land, Trial: r.Intn(len(burdens))}
	r.Shuffle(len(alive), func(i, j int) { alive[i], alive[j] = alive[j], alive[i] })
	o.Speaker, o.Partner = alive[0], alive[1]
	switch r.Intn(12) {
	case 0:
		o.Rare = "stars"
		for _, i := range r.Perm(biomeCount) {
			if !c.Collection[i] && i != land {
				o.Prize = i
				break
			}
		}
	case 1:
		o.Rare = "thread"
	}
	// Prefer a known pair on a return visit. Never iterate a map here:
	// reloading a slot must not change who is waiting at the altar.
	if len(c.Bonds) > 0 {
		found := false
		for _, i := range alive {
			for _, j := range alive {
				if i != j && c.Bonds[pair(m.Party[i], m.Party[j])] != 0 {
					o.Speaker, o.Partner = i, j
					found = true
					break
				}
			}
			if found {
				break
			}
		}
	}
	if c.Seen == nil {
		c.Seen = map[int]bool{}
	}
	c.Seen[m.Floor] = true
	c.Offer = o
}
func (m *Model) decideEncounter(k string) string {
	c := &m.Chronicle
	o := c.Offer
	if o == nil {
		return ""
	}
	if k == "partner +" || k == "partner -" {
		step := 1
		if k == "partner -" {
			step = -1
		}
		for n := 1; n <= len(m.Party); n++ {
			i := (o.Partner + len(m.Party) + n*step) % len(m.Party)
			if i != o.Speaker && m.Party[i].fit() {
				o.Partner = i
				break
			}
		}
		return ""
	}
	if k == "tick" && !m.ManualMode {
		k = "tale 2"
	}
	if k != "tale 1" && k != "tale 2" && k != "tale 3" {
		return ""
	}
	c.Offer = nil
	if k == "tale 3" {
		c.record(m.legendAt(o).Title + "   /   Отряд прошёл мимо.")
		return "Вы прошли мимо. Никто не взял на себя долг."
	}
	c.Vow = o
	c.Choice = 2
	if k == "tale 1" {
		c.Choice = 1
	}
	return m.promise()
}
func (m *Model) promise() string {
	vow := m.relicVow()
	if p := m.Chronicle.Personal; p != nil && p.Accepted {
		i, j := m.pledgePair()
		if i >= 0 && j >= 0 {
			line := "Y · " + m.Party[i].DisplayName(m.Lang) + " → " + m.Party[j].DisplayName(m.Lang) + " · 3 MP"
			if vow != "" {
				line += "    /    " + vow
			}
			return line
		}
	}
	return vow
}
func (m *Model) relicVow() string {
	c := &m.Chronicle
	o := c.Vow
	if o == nil {
		return ""
	}
	if c.Choice == 1 {
		if m.sharedBurden(o) {
			return "Братство   ·   Победите вместе без проклятия"
		}
		return "До победы   ·   " + burdens[o.Trial]
	}
	return "До победы   ·   " + m.Party[o.Speaker].DisplayName(m.Lang) + " и " + m.Party[o.Partner].DisplayName(m.Lang) + " должны выстоять"
}
func (m *Model) settleEncounter() {
	c := &m.Chronicle
	o := c.Vow
	if o == nil || m.Training || m.isPartyWiped() {
		return
	}
	defer func() { c.Vow = nil; c.Choice = 0 }()
	a, b := m.Party[o.Speaker], m.Party[o.Partner]
	names := a.DisplayName(m.Lang) + " и " + b.DisplayName(m.Lang)
	chapter := m.legendAt(o).Title + "   /   "
	if (c.Choice == 2 || m.sharedBurden(o)) && (!a.fit() || !b.fit()) {
		c.record(chapter + names + "   ·   Обет не исполнен. Один из двоих пал.")
		return
	}
	if c.Choice == 1 {
		award := legends[o.Prize].Name
		if c.Collection[o.Prize] {
			m.secureAsh(3, 0)
			award = "Копия обращена в 3 пепла"
		} else {
			c.Collection[o.Prize] = true
			if c.Worn == 0 {
				c.Worn = o.Prize + 1
				award += " · действует"
			}
		}
		if o.Rare == "" {
			award += fmt.Sprintf("   /   %s · %s", names, trust(c.shift(a, b, -1)))
		}
		c.record(chapter + award)
		return
	}
	d := disposition(b)
	for _, h := range []*Hero{a, b} {
		switch d {
		case 0:
			h.HP = min(h.MaxHP, h.HP+max(1, h.MaxHP/5))
		case 1:
			h.MP = min(h.MaxMP, h.MP+8)
		case 2:
			h.Stress = max(0, h.Stress-18)
		}
	}
	if d == 3 {
		m.secureAsh(1, 0)
	}
	delta := m.accord(o)
	c.record(chapter + fmt.Sprintf("%s · %s   /   %s", names, trust(c.shift(a, b, delta)), dispositions[d].Gift))
}
func trust(n int) string {
	return []string{"Вражда −2", "Разлад −1", "Нейтрально", "Доверие +1", "Братство +2"}[n+2]
}
func (m *Model) leaveEncounter() {
	c := &m.Chronicle
	if c.Vow != nil {
		c.record("Вы покинули Бездну до победы. Обет снят без награды.")
	}
	c.Offer, c.Vow, c.Choice, c.Seen = nil, nil, 0, nil
}
func (m *Model) attune(k string) string {
	c := &m.Chronicle
	n, err := strconv.Atoi(strings.TrimPrefix(k, "attune "))
	if !m.InTown || m.Combat != nil || err != nil || n < 1 || n > biomeCount || !c.Collection[n-1] {
		return "Выберите найденную реликвию в столице"
	}
	c.Worn = n
	return "Реликвия   ·   " + legends[n-1].Name
}
