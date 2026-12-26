package main

import "slices"

// The field guide is sent once. Biome order always follows the generator.
type regionSign struct{ Name, Rule, Counter, Hint, Tint string }

var regions = map[BiomeType]regionSign{
	BiomeCatacombs: {"Последний звон", "Последний враг в стае наносит на 25% больше урона.", "Оставьте слабого врага напоследок. Холод гасит ярость.", "Одиночка +25%  ·  охладите", "efad67"},
	BiomeGrotto:    {"Чёрный прилив", "Удары врагов отнимают 2 маны. Холод останавливает утечку.", "Бейте охлаждённые цели. Они получают на 30% больше урона.", "Холод даёт +30% к урону", "64d9d4"},
	BiomeInferno:   {"Горящий шлак", "За каждый удар врага жертва получает ещё 5 стресса.", "Дракониты не боятся жара. Огонь наносит на 25% больше.", "Огонь +25%  ·  стресс +5", "ff8158"},
	BiomeCrystal:   {"Стеклянный панцирь", "Пока у врага полное здоровье, он бьёт на 25% сильнее.", "Первый обычный удар теряет половину силы. Откройте бой навыком.", "Начните с атакующего навыка", "9cceff"},
	BiomeDeadwood:  {"Запах крови", "Стая выслеживает героев с менее чем половиной здоровья.", "Яд сбивает след. Отравленный враг теряет 25% силы удара.", "Раненые в опасности  ·  яд", "aaca77"},
	BiomeFungal:    {"Споровый симбиоз", "Поражённый ядом враг лечится на 5% здоровья при атаке.", "Сожгите споры. Взрыв яда здесь наносит двойной добавочный урон.", "Сжигайте яд  ·  взрыв ×2", "d2de71"},
	BiomeArchives:  {"Цена чернил", "Попадание врага отнимает ещё 3 маны у жертвы.", "Обычные удары по врагам возвращают по 2 маны.", "Обычный удар даёт 2 маны", "e6bb85"},
	BiomeMines:     {"Живая руда", "После каждого попадания враг восстанавливает панцирь.", "Панцирь гасит 30% урона одного удара. Дробящий удар пробивает его.", "Дробите отросшую броню", "f4a35c"},
	BiomeSanctuary: {"Кровавая десятина", "Каждое попадание лечит врага на треть силы его удара.", "Холод и яд оскверняют жертву и не дают исцелиться.", "Яд или холод против лечения", "ff8694"},
	BiomeAstral:    {"Две луны", "Нечётный раунд усиливает навыки на 35%, чётный — обычные удары.", "В чётные раунды враги тоже сильнее на 20%. Готовьте защиту.", "Нечётный навык  ·  чётный удар", "c3adff"},
	BiomeAbyss:     {"Двенадцатый час", "Каждый раунд после первого враги получают +10% урона, до +60%.", "Комбо прерывает отсчёт для всей стаи до начала следующего раунда.", "Сбивайте ярость комбо", "ff7483"},
}

type gift struct{ Name, Effect string }

var gifts = map[RaceType]gift{
	RaceHuman:     {"Клич", "Весь отряд восстанавливает 3 маны."},
	RaceElf:       {"Иней", "Охлаждает цель на 3 её хода."},
	RaceBeastman:  {"Змеиный зуб", "Яд на 3 хода, урон равен 2 плюс уровень героя."},
	RaceOlongr:    {"Каменная воля", "Вдвое ослабляет следующий удар цели. Дробление."},
	RaceDwarf:     {"Кузнец", "Наносит ещё 5 урона. Дробление."},
	RaceDemonkin:  {"Жатва", "Восстанавливает 6 здоровья. Огонь."},
	RaceDragonkin: {"Дыхание", "Обжигает всю стаю на 3 урона без добивания. Огонь."},
}

func fieldGuide() J {
	var rules []regionSign
	for _, b := range biomeTable {
		rules = append(rules, regions[b.Name])
	}
	rows := []J{}
	for _, race := range AllRaces {
		h := Hero{Race: race}
		rows = append(rows, J{"id": race, "title": h.RaceName(LangRU), "gift": gifts[race]})
	}
	return J{"lords": regalia{}.lordView(), "regions": rules, "races": rows}
}

func fireBlow(h *Hero) bool {
	if h.Race == RaceDemonkin || h.Race == RaceDragonkin || h.Class == ClassMage || h.Class == ClassWarlock {
		return true
	}
	for _, e := range h.weaponEffects() {
		if e.Kind == EnchantFire {
			return true
		}
	}
	return false
}
func crushBlow(h *Hero) bool {
	return h.Race == RaceDwarf || h.Race == RaceOlongr || h.Class == ClassWarrior || h.Class == ClassTank || h.Class == ClassMonk
}

func comboFor(h *Hero, a *Monster) string {
	if h == nil {
		return ""
	}
	if a.PoisonTurns > 0 && fireBlow(h) {
		return "blast"
	}
	if a.ChilledTurns > 0 && crushBlow(h) {
		return "shatter"
	}
	return ""
}

// Trigger only once per hero per battle, even for an area attack. Keep kills
// and experience in the original attack handlers, including the primary target.
func (m *Model) awaken(h *Hero, a *Monster) int {
	c := m.Combat
	i := slices.Index(m.Party, h)
	if i < 0 || i >= len(c.Awakened) || c.Awakened[i] {
		return 0
	}
	c.Awakened[i] = true
	switch h.Race {
	case RaceHuman:
		for _, ally := range m.Party {
			if !ally.IsDead {
				ally.MP = min(ally.MaxMP, ally.MP+3)
			}
		}
	case RaceElf:
		a.ChilledTurns = max(3, a.ChilledTurns)
	case RaceBeastman:
		a.PoisonTurns = max(3, a.PoisonTurns)
		if a.PoisonDmg <= 2+h.Level {
			a.PoisonDmg, a.PoisonBy = 2+h.Level, h
		}
	case RaceOlongr:
		a.Dulled = true
	case RaceDwarf:
		return 5
	case RaceDemonkin:
		h.HP = min(h.MaxHP, h.HP+6)
		m.hpEvent(h, "leech")
	case RaceDragonkin:
		for _, enemy := range c.Pack.Members {
			if !enemy.IsDead && enemy.HP > 1 {
				m.injure(enemy, min(enemy.HP-1, 3))
				m.hpEvent(enemy, "breath")
			}
		}
	}
	return 0
}

func (m *Model) signedHit(h *Hero, a *Monster, dmg int, kind string) int {
	c := m.Combat
	b := getBiome(m.Floor).Name
	switch b {
	case BiomeGrotto:
		if a.ChilledTurns > 0 {
			dmg = dmg * 13 / 10
		}
	case BiomeInferno:
		if fireBlow(h) {
			dmg = dmg * 5 / 4
		}
	case BiomeCrystal:
		if a.HP == a.MaxHP && kind == "strike" {
			dmg = max(1, dmg/2)
		}
	case BiomeArchives:
		if kind == "strike" {
			h.MP = min(h.MaxMP, h.MP+2)
		}
	case BiomeMines:
		if a.Carpace && !crushBlow(h) {
			dmg = max(1, dmg*7/10)
		}
		a.Carpace = false
	case BiomeAstral:
		if (c.Round%2 == 1) == (kind == "skill") {
			dmg = dmg * 135 / 100
		}
	}
	// Consume a previous mark before placing this hero's own mark.
	combo := comboFor(h, a)
	originalKind := kind
	switch combo {
	case "blast":
		bonus := 8 + h.Level + 2*a.PoisonDmg
		if b == BiomeFungal {
			bonus *= 2
		}
		dmg += bonus
		a.PoisonTurns, a.PoisonDmg, a.PoisonBy = 0, 0, nil
	case "shatter":
		dmg += 10 + h.Level
		a.ChilledTurns = 0
		a.Dulled = true
	}
	if combo != "" {
		if combo == "blast" {
			m.tell(h, "Взрыв", "Отойдите! Поджигаю яд!", "Цель — "+a.title(m.Lang)+". Огонь взрывает яд.")
		} else {
			m.tell(h, "Раскол", "Лёд трещит. Бью по трещине!", "Цель — "+a.title(m.Lang)+". Дробящий удар разбивает лёд.")
		}
		kind = combo
		if b == BiomeAbyss {
			c.EclipseRound = c.Round
		}
	}
	dmg = m.omenAttack(h, a, dmg, originalKind, combo)
	dmg += m.awaken(h, a)
	dmg = m.huntDamage(h, a, dmg, originalKind)
	dmg = m.injure(a, m.sealAttack(a, dmg, originalKind, combo))
	if dmg > 0 {
		m.strikeWard(a, h, combo)
	}
	m.hpEvent(a, kind)
	return dmg
}

func (m *Model) regionalTarget(a *Monster, chosen *Hero) *Hero {
	if m.countered() || getBiome(m.Floor).Name != BiomeDeadwood || a.PoisonTurns > 0 {
		return chosen
	}
	for _, h := range m.Party {
		if !h.fit() || h.IsStealthed || h.HP*2 >= h.MaxHP {
			continue
		}
		if chosen == nil || h.HP*chosen.MaxHP < chosen.HP*h.MaxHP {
			chosen = h
		}
	}
	return chosen
}

// This runs only on a connected attack, after evasion and before damage sharing.
func (m *Model) regionHit(a *Monster, h *Hero, dmg int) int {
	c := m.Combat
	heal := 0
	if m.countered() {
		dmg = max(1, dmg*3/4)
	} else {
		switch getBiome(m.Floor).Name {
		case BiomeCatacombs:
			if c.Pack.LivingCount() == 1 && !a.ChillWeak {
				dmg = dmg * 5 / 4
			}
		case BiomeGrotto:
			if !a.ChillWeak {
				h.spendMP(min(h.MP,2))
			}
		case BiomeInferno:
			if h.Race != RaceDragonkin {
				m.addStress(h, 5)
			}
		case BiomeCrystal:
			if a.HP == a.MaxHP {
				dmg = dmg * 5 / 4
			}
		case BiomeDeadwood:
			if a.PoisonTurns > 0 {
				dmg = dmg * 3 / 4
			}
		case BiomeFungal:
			if a.PoisonTurns > 0 {
				heal = max(1, a.MaxHP/20)
			}
		case BiomeArchives:
			h.spendMP(min(h.MP,3))
		case BiomeMines:
			a.Carpace = true
		case BiomeSanctuary:
			if !a.ChillWeak && a.PoisonTurns == 0 {
				heal = dmg / 3
			}
		case BiomeAstral:
			if c.Round%2 == 0 {
				dmg = dmg * 6 / 5
			}
		case BiomeAbyss:
			if c.EclipseRound != c.Round {
				dmg = dmg * (10 + clampInt(c.Round-1, 0, 6)) / 10
			}
		}
	}
	if heal > 0 {
		a.HP = min(a.MaxHP, a.HP+heal)
		m.hpEvent(a, "heal")
	}
	if a.Dulled {
		a.Dulled = false
		dmg = max(1, dmg/2)
	}
	if m.Shroud > 0 {
		m.Shroud--
		dmg = max(1, dmg/2)
	}
	return m.omenHit(h, dmg)
}

func monsterState(a *Monster) string {
	var flags []string
	if a.Dulled {
		flags = append(flags, "Слабость")
	}
	if a.Carpace {
		flags = append(flags, "Панцирь")
	}
	return status(a.PoisonTurns, a.ChilledTurns, flags...)
}
