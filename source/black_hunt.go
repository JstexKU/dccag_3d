package main

import (
	"fmt"
	"math/rand"
	"strconv"
	"strings"
)

// The floor owns the right to a payout. The campaign owns the active hunt
// and its history, so a training trip cannot reroll an already claimed crown.
type BlackHunt struct {
	Stage                    string
	Mark                     int
	Bound                    bool
	Freed, BoundWins, Broken int
}

const (
	spoor          = "trail"
	crossroadsHunt = "prison"
	showdown       = "duel"
	coronet        = "reward"

	hunger    = 1
	hoarfrost = 2
	bastion   = 3
	thorns    = 4
)

type curse struct {
	Name, Rule, Trail, Prison, Hunter, Tactic, Crown, Power string
	Magnitude                                               int
	Form                                                    MonsterType
}

var curses = [...]curse{
	{"Алый голод", "Удары врагов на 30% сильнее по героям с HP ниже половины.", "У врат лежит пустой бурдюк. Изнутри доносится стук сердца.", "В клетке бьётся сердце звонаря. Отпустите его или скормите венцу.", "Кровопийца", "Лечится от ударов по героям без защиты.", "Багряный нимб", "Попадание возвращает %d HP", 3, MobMiniReaver},
	{"Стылое слово", "В нечётных раундах навыки наносят на 25% меньше урона.", "На камне застыла чужая молитва. У последней строки ещё идёт пар.", "Певчая застыла во льду. Верните ей голос или вплетите его в венец.", "Глас стужи", "У героев без защиты удар отнимает ещё 5 MP.", "Звезда инея", "Обычный удар возвращает %d MP", 2, MobMiniBoneblight},
	{"Каменная кожа", "По невредимым врагам отряд наносит на 25% меньше урона.", "Зодчий замуровал в стену собственную тень. На ней остался след венца.", "Тень зодчего просит света. Разбейте стену или заточите тень в венце.", "Бастион", "Пока жив скелет, Бастион получает вдвое меньше урона.", "Венец излома", "Урон по невредимым врагам +%d%%", 40, MobMiniColossus},
	{"Терновая ночь", "В чётных раундах враги бьют на 30% сильнее.", "Из щели в камне растёт терновник. На шипах висят имена пропавших.", "В ветвях шевелится пленник. Срежьте путы или затяните их на венце.", "Терновый ловчий", "Обычный удар по ловчему даёт до 6 стресса. Используйте навыки.", "Чёрный терновник", "Урон навыков +%d%%", 20, MobMiniStalker},
}

func (h BlackHunt) pending() bool { return h.Stage == crossroadsHunt || h.Stage == coronet }

func (m *Model) huntAvailable() bool {
	c := &m.Crossing
	return m.State == StatePlaying && !m.InTown && !m.Training && m.Hunt.Stage == "" && !c.HuntPaid && !c.Passed && c.Fork.X > 0 && m.PartyPos == c.Fork && m.Combat == nil && m.Site == "" && m.Vigil.Stage == "" && !m.Vigil.Seen && !m.Journey.Summary && !m.pledgePending() && m.Chronicle.Offer == nil && m.Chronicle.Vow == nil && m.RestTurnsLeft == 0
}

func (m *Model) huntMark(seed int64) int {
	// Never use the encounter stream while looking at the offer.
	return 1 + rand.New(rand.NewSource(seed+int64(m.Floor)*65147+int64(m.City.Visits)*7823)).Intn(len(curses))
}

func crownEffect(n int, bound bool) string {
	if n < 1 || n > len(curses) {
		return ""
	}
	c := curses[n-1]
	if bound {
		return fmt.Sprintf(c.Power, 2*c.Magnitude) + " · до +6 стресса в начале боя"
	}
	return fmt.Sprintf(c.Power, c.Magnitude)
}

func (m *Model) huntView(seed int64) J {
	h := m.Hunt
	if h.Stage == "" {
		if !m.huntAvailable() {
			return J{}
		}
		h.Mark = m.huntMark(seed)
		h.Stage = "offer"
	}
	c := curses[h.Mark-1]
	return J{"stage": h.Stage, "mark": h.Mark, "name": c.Name, "rule": c.Rule, "trail": c.Trail, "prison": c.Prison, "hunter": c.Hunter, "tactic": c.Tactic, "form": c.Form, "crown": c.Crown, "power": crownEffect(h.Mark, h.Bound), "bound": h.Bound, "boost": fmt.Sprintf(c.Power, 2*c.Magnitude), "freed": h.Freed, "boundWins": h.BoundWins, "broken": h.Broken}
}

func (m *Model) hunterPack() *MonsterPack {
	h := m.Hunt
	p := &MonsterPack{IsBoss: true, IsMiniBoss: true}
	populateElite(p, m.Floor, 1+m.Floor/8)
	p.Members = p.Members[:2]
	a := p.Members[0]
	a.Hunter = h.Mark
	a.Type = curses[h.Mark-1].Form
	a.Affix = AffixNone
	a.NameKey = "mob." + string(a.Type)
	a.MaxHP = a.MaxHP * 5 / 4
	a.Atk = max(6, a.Atk*4/5)
	if h.Bound {
		a.MaxHP += a.MaxHP / 2
	}
	a.HP = a.MaxHP
	a.Speed = 30
	return p
}

func (m *Model) quitHunt() {
	h := &m.Hunt
	if h.Stage == showdown {
		if p := m.Packs[m.PartyPos]; p != nil && len(p.Members) > 0 && p.Members[0].Hunter != 0 {
			delete(m.Packs, m.PartyPos)
		}
	}
	if h.Stage != "" {
		m.Chronicle.record("Охота прервана · " + curses[h.Mark-1].Hunter)
	}
	h.Stage, h.Mark, h.Bound = "", 0, false
}

func (m *Model) huntWin() bool {
	h := &m.Hunt
	switch h.Stage {
	case spoor:
		h.Stage = crossroadsHunt
	case showdown:
		h.Stage = coronet
		m.Crossing.HuntPaid = true
		if h.Bound {
			h.BoundWins++
		} else {
			h.Freed++
		}
	default:
		return false
	}
	return true
}

func (m *Model) chooseHunt(k string, seed int64) string {
	h := &m.Hunt
	if k == "hunt swear" && m.huntAvailable() {
		h.Mark = m.huntMark(seed)
		h.Stage = spoor
		m.Chronicle.record("Принято проклятие · " + curses[h.Mark-1].Name)
		return "Чёрная охота · победите первую стаю"
	}
	if !h.pending() || m.State != StatePlaying || m.InTown || m.Training || m.Combat != nil {
		return ""
	}
	c := curses[h.Mark-1]
	if h.Stage == crossroadsHunt {
		if k == "hunt leave" {
			m.Crossing.HuntPaid = true
			h.Broken++
			m.secureAsh(2, 0)
			m.Chronicle.record("Сломанные цепи · " + c.Name + " · +2 пепла")
			h.Stage, h.Mark, h.Bound = "", 0, false
			return "Цепи сломаны · проклятие снято · +2 пепла"
		}
		if k != "hunt free" && k != "hunt bind" || m.Packs[m.PartyPos] != nil {
			return ""
		}
		h.Bound = k == "hunt bind"
		if !h.Bound {
			for _, hero := range m.Party {
				if hero.fit() {
					hero.HP = min(hero.MaxHP, hero.HP+max(1, hero.MaxHP/4))
				}
			}
		}
		h.Stage = showdown
		p := m.hunterPack()
		m.addPack(m.PartyPos, p, RoomArea{})
		m.startCombat(m.PartyPos, p)
		return c.Hunter + " · " + c.Tactic
	}
	var result string
	if k == "hunt melt" {
		m.secureAsh(0, 2)
		result = c.Crown + " · переплавлен · +2 сердца"
	} else {
		s, ok := strings.CutPrefix(k, "hunt wear ")
		i, err := strconv.Atoi(s)
		if !ok || err != nil || i < 0 || i >= len(m.Party) || !m.Party[i].fit() {
			return "Выберите героя в строю"
		}
		wearer := m.Party[i]
		it := &EquipItem{Crown: h.Mark, Bound: h.Bound, Protected: true, Slot: SlotHead, Category: ArmorLight, Material: MetalMaterials[min(3, m.Floor/4)], BaseNameKey: "crown.1", BaseStat: 3 + m.Floor/3, Value: 90 + 5*m.Floor}
		m.identify(it)
		if wearer.Head != nil {
			m.stow(*wearer.Head)
		}
		swapSlot(wearer, SlotHead, it)
		if m.Outing != nil {
			m.Outing.Loot = append(m.Outing.Loot, m.describe(it))
		}
		result = wearer.DisplayName(m.Lang) + " · " + it.DisplayName(m.Lang) + " · " + crownEffect(h.Mark, h.Bound)
	}
	fate := "Душа освобождена"
	if h.Bound {
		fate = "Душа скована"
	}
	m.Chronicle.record(fate + " · " + c.Hunter + " · " + result)
	h.Stage, h.Mark, h.Bound = "", 0, false
	return result
}

func (m *Model) curseBlow(v *Hero, d int) int {
	if m.Hunt.Mark == hunger && v.HP*2 < v.MaxHP || m.Hunt.Mark == thorns && m.Combat.Round%2 == 0 {
		return d * 13 / 10
	}
	return d
}

func (m *Model) hunterHit(a *Monster, v *Hero, d int) {
	if a.Hunter == 0 || d <= 0 || v.IsGuarding {
		return
	}
	switch a.Hunter {
	case hunger:
		a.HP = min(a.MaxHP, a.HP+max(1, d/2))
		m.hpEvent(a, "heal")
	case hoarfrost:
		cost := min(5, v.MP)
		v.spendMP(cost)
		m.emitBattle(a.ID, -1-m.heroIndex(v), "drain", cost)
	}
}

func (m *Model) huntDamage(h *Hero, a *Monster, d int, kind string) int {
	switch m.Hunt.Mark {
	case hoarfrost:
		if m.Combat.Round%2 == 1 && kind == "skill" {
			d = max(1, d*3/4)
		}
	case bastion:
		if a.HP == a.MaxHP {
			d = max(1, d*3/4)
		}
	}
	if a.Hunter == bastion && m.Combat.Pack.LivingCount() > 1 {
		d = max(1, d/2)
	}
	if a.Hunter == thorns && kind == "strike" {
		m.curseStress(h)
	}
	it := h.Head
	if it == nil || it.Crown == 0 {
		return d
	}
	n := curses[it.Crown-1].Magnitude
	if it.Bound {
		n *= 2
	}
	switch it.Crown {
	case hunger:
		h.HP = min(h.MaxHP, h.HP+n)
		m.hpEvent(h, "heal")
	case hoarfrost:
		if kind == "strike" {
			h.MP = min(h.MaxMP, h.MP+n)
		}
	case bastion:
		if a.HP == a.MaxHP {
			d += d * n / 100
		}
	case thorns:
		if kind == "skill" {
			d += d * n / 100
		}
	}
	return d
}

func (m *Model) curseStress(h *Hero) {
	if n := min(6, stressHeartAttack-1-h.Stress); n > 0 {
		m.addStress(h, n)
	}
}

func (m *Model) validHunt() bool {
	validPiece := func(it *EquipItem) bool {
		if it == nil {
			return true
		}
		if it.Crown == 0 {
			return !it.Bound
		}
		return it.Crown > 0 && it.Crown <= len(curses) && it.Slot == SlotHead
	}
	for _, hero := range m.Party {
		if !validPiece(hero.Head) {
			return false
		}
	}
	for _, hero := range m.City.Reserve {
		if hero != nil && !validPiece(hero.Head) {
			return false
		}
	}
	for _, items := range [][]EquipItem{m.Bag, m.Storage} {
		for i := range items {
			if !validPiece(&items[i]) {
				return false
			}
		}
	}
	h := m.Hunt
	if h.Stage == "" {
		return h.Mark == 0 && !h.Bound
	}
	if h.Mark < 1 || h.Mark > len(curses) || m.InTown || m.Training || m.Vigil.Stage != "" || m.Chronicle.Offer != nil || m.Crossing.HuntPaid != (h.Stage == coronet) {
		return false
	}
	switch h.Stage {
	case spoor:
		return !h.Bound
	case crossroadsHunt:
		return !h.Bound && m.Combat == nil && m.Site == ""
	case showdown:
		p := m.Packs[m.PartyPos]
		return m.Combat != nil && m.Combat.Pos == m.PartyPos && p != nil && len(p.Members) == 2 && p.Members[0].Hunter == h.Mark && p.Members[0].Type == curses[h.Mark-1].Form
	case coronet:
		return m.Combat == nil && m.Site == ""
	}
	return false
}
