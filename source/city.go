package main

import (
	"fmt"
	"math/rand"
	"slices"
	"strconv"
	"strings"
)

// Stores belong to the current campaign. The cargo of a new expedition is
// kept apart from the warehouse until the party actually returns.
type CityLedger struct {
	Stock, Cargo             [biomeCount]Goods
	Reserve                  []*Hero
	Bought                   [len(companions)]bool
	Revision, Visits, Serial int
	Bounty                   Contract
	Rumor, Elixir, Omen      int // one-based indices, zero means absent
	NightPrize               bool
	CharityUsed              bool
}

type Goods struct{ Ore, Relics, Wins int }
type Contract struct{ Land, Need, Done, Price int }

type harvest struct {
	Name, Trophy string
	Spell        EnchantKind
}

var harvests = [biomeCount]harvest{
	{"Костяной уголь", "Печать хранителя", EnchantFrost},
	{"Морской янтарь", "Око утопленника", EnchantLightning},
	{"Жар-руда", "Сердце саламандры", EnchantFire},
	{"Лунное стекло", "Призма эха", EnchantPiercing},
	{"Морёный корень", "Семя дриады", EnchantPoison},
	{"Грибной шёлк", "Желчь василиска", EnchantFire},
	{"Живые чернила", "Лист запретной книги", EnchantLightning},
	{"Обсидиан", "Клык тролля", EnchantPiercing},
	{"Кровавое серебро", "Нимб отступника", EnchantFrost},
	{"Звёздная пыль", "Нить времени", EnchantPoison},
	{"Чёрный эфир", "Осколок трона", EnchantFire},
}

func (m *Model) harvestVictory(pack *MonsterPack) {
	if m.Training || m.InTown || m.isPartyWiped() {
		return
	}
	i := biomeIndex(m.Floor)
	c := &m.City
	g := &c.Cargo[i]
	g.Wins++
	g.Ore += 2
	if pack.IsBoss || pack.IsMiniBoss || (c.Stock[i].Wins+g.Wins-1)%3 == 0 {
		g.Relics++
	}
	if c.Rumor == i+1 {
		g.Relics++
		c.Rumor = 0
	}
	if c.NightPrize {
		g.Relics++
		c.NightPrize = false
	}
	if b := &c.Bounty; b.Land == i+1 && b.Done < b.Need {
		b.Done++
	}
}

func (m *Model) bankSpoils() {
	c := &m.City
	for i, v := range c.Cargo {
		g := &c.Stock[i]
		g.Ore += v.Ore
		g.Relics += v.Relics
		g.Wins += v.Wins
	}
	c.Cargo = [biomeCount]Goods{}
	c.Visits++
	c.Elixir = 0
	c.Omen = 0
	c.NightPrize = false
	c.Revision++
}

func (m *Model) cityState() J {
	c := &m.City
	i := biomeIndex(max(1, m.Floor))
	return J{"ready": c.Bounty.Land > 0 && c.Bounty.Land <= biomeCount && c.Bounty.Done == c.Bounty.Need && c.Stock[c.Bounty.Land-1].Relics > 0, "material": harvests[i].Name, "cargo": c.Cargo[i], "bounty": c.Bounty, "elixir": c.Elixir, "rumor": c.Rumor, "omen": c.Omen, "revision": c.Revision}
}
func (m *Model) countered() bool { return m.City.Elixir > 0 && m.City.Elixir == biomeIndex(m.Floor)+1 }

// Trait changes are applied exactly once, before the recruit enters the roster.
// Rotating this list or looking at a model cannot consume a campaign RNG roll.
type companion struct {
	Name                    string
	Race                    RaceType
	Job                     HeroClass
	Sex                     Gender
	Virtue, Flaw            string
	Atk, Def, Speed, HP, MP int
}

var companions = [...]companion{
	{"Сивер", RaceDwarf, ClassTank, GenderMale, "Стойкий · +4 защиты", "Медлительный · −2 скорости", 0, 4, -2, 0, 0},
	{"Мирра", RaceElf, ClassRanger, GenderFemale, "Чуткая · +4 скорости", "Хрупкая · −7 здоровья", 0, 0, 4, -7, 0},
	{"Ратша", RaceBeastman, ClassRogue, GenderFemale, "Дерзкая · +4 атаки", "Беспечная · −2 защиты", 4, -2, 0, 0, 0},
	{"Эрвен", RaceHuman, ClassCleric, GenderMale, "Верующий · +14 маны", "Кроткий · −2 атаки", -2, 0, 0, 0, 14},
	{"Скол", RaceOlongr, ClassMonk, GenderMale, "Упрямый · +14 здоровья", "Рассеянный · −5 маны", 0, 0, 0, 14, -5},
	{"Найра", RaceDemonkin, ClassWarlock, GenderFemale, "Неистовая · +5 атаки", "Истощённая · −9 здоровья", 5, 0, 0, -9, 0},
	{"Астор", RaceDragonkin, ClassMage, GenderMale, "Зоркий · +3 скорости", "Вспыльчивый · −6 маны", 0, 0, 3, 0, -6},
}

func (m *Model) newCompanion(n int) *Hero {
	spec := companions[n]
	h := buildHeroWithRNG(rand.New(rand.NewSource(int64(8100+n))), spec.Job, spec.Race, "", spec.Sex, max(1, m.MaxFloor), m.Legacy.SmithyLevel)
	h.CustomName = spec.Name
	h.Recruit = n + 1
	h.RosterID = 10 + n
	h.BaseAtk += spec.Atk
	h.BaseDef += spec.Def
	h.Speed += spec.Speed
	h.MaxHP += spec.HP
	h.HP = h.MaxHP
	h.MaxMP += spec.MP
	h.MP = h.MaxMP
	return h
}
func (h *Hero) nature() string {
	if h.Recruit < 1 || h.Recruit > len(companions) {
		return ""
	}
	p := companions[h.Recruit-1]
	return p.Virtue + "    /    " + p.Flaw
}

type cityOffer struct {
	Title, Text, Detail, Lock string
	Cost                      int
	Preview                   J
	apply                     func() string
}
type desk struct{ Tab, Hero, Land, Minutes int }

func (q desk) phase() int {
	if q.Minutes < 300 || q.Minutes >= 1140 {
		return 2
	}
	if q.Minutes >= 1020 {
		return 1
	}
	return 0
}

var venues = [...]TownPhase{TownPhaseTavern, TownPhaseTavern, TownPhaseSmithy, TownPhaseTannery, TownPhaseAlchemist, TownPhaseSellLoot, TownPhaseDepart}

func parseDesk(k string) (desk, bool) {
	f := strings.Fields(k)
	if len(f) < 5 {
		return desk{}, false
	}
	var a [4]int
	for i := range a {
		v, err := strconv.Atoi(f[i+1])
		if err != nil || v < 0 {
			return desk{}, false
		}
		a[i] = v
	}
	return desk{a[0], a[1], a[2], a[3]}, a[0] < len(venues) && a[1] < partySize && a[2] < biomeCount && a[3] < 1440
}
func (m *Model) demand() int {
	return (m.City.Visits / 2) % clampInt(m.MaxFloor, 1, biomeCount)
}
func (m *Model) cityView(k string, food int) J {
	q, ok := parseDesk(k)
	if !ok || len(m.Party) != partySize {
		return J{}
	}
	rows := m.cityOffers(q, food)
	return J{"rows": rows, "stock": m.City.Stock, "cargo": m.City.Cargo, "need": m.demand(), "venue": venues[q.Tab], "materials": harvests, "before": statsFor(m.Party[q.Hero])}
}
func (m *Model) trade(k string, food *int) string {
	q, ok := parseDesk(k)
	f := strings.Fields(k)
	if !ok || len(f) != 7 || m.State != StatePlaying || !m.ManualMode || !m.InTown || !m.TownVisit || m.TownLeaving || m.TownPhase != venues[q.Tab] || len(m.Party) != partySize {
		return "Посетите нужную лавку вручную"
	}
	idx, e := strconv.Atoi(f[5])
	version, e2 := strconv.Atoi(f[6])
	if e != nil || e2 != nil || version != m.City.Revision {
		return "Предложение изменилось"
	}
	rows := m.cityOffers(q, *food)
	if idx < 0 || idx >= len(rows) {
		return "Выберите предложение"
	}
	row := rows[idx]
	if row.Lock != "" {
		return row.Lock
	}
	if row.Cost > m.Gold {
		return "Недостаточно золота"
	}
	m.Gold -= row.Cost
	result := row.apply()
	if q.Tab == 6 && q.phase() == 0 {
		(*food)++
	}
	m.City.Revision++
	m.ensureIDs()
	// Rebuild local offers if the transaction changed the party, stock or gold.
	if m.TownPhase != TownPhaseDepart {
		m.initTownScreen(m.TownPhase)
	}
	return result
}
func (m *Model) preview(h *Hero) J {
	card := m.heroCard(h)
	card["stats"] = statsFor(h)
	return card
}
func (m *Model) cityOffers(q desk, food int) []cityOffer {
	c := &m.City
	h := m.Party[q.Hero]
	i := q.Land
	g := &c.Stock[i]
	rows := []cityOffer{}
	add := func(title, text, detail string, cost int, lock string, hero *Hero, apply func() string) {
		row := cityOffer{Title: title, Text: text, Detail: detail, Cost: cost, Lock: lock, apply: apply}
		if hero != nil {
			row.Preview = m.preview(hero)
		}
		rows = append(rows, row)
	}
	switch q.Tab {
	case 0:
		lock := ""
		if h.IsLeader || q.Hero == 0 {
			lock = "Первый слот закреплён за командиром"
		}
		if !h.fit() {
			lock = "Сначала обратитесь в храм или гильдию"
		}
		for offset := 0; offset < len(companions) && len(rows) < 3; offset++ {
			n := (c.Visits*2 + offset) % len(companions)
			if c.Bought[n] {
				continue
			}
			candidate := m.newCompanion(n)
			spec := companions[n]
			cost := 30 + 3*(max(1, m.MaxFloor)-1)
			if q.phase() == 1 {
				cost -= 8
			}
			add(spec.Name+"  ·  "+T(m.Lang, "class."+string(candidate.Class)+".name"), spec.Virtue, spec.Flaw, cost, lock, candidate, func() string {
				c.Reserve = append(c.Reserve, h)
				c.Bought[n] = true
				m.Party[q.Hero] = candidate
				return spec.Name + " в отряде. " + h.DisplayName(m.Lang) + " ждёт в таверне."
			})
		}
		for n, ally := range c.Reserve {
			add(ally.DisplayName(m.Lang)+"  ·  Резерв", ally.RaceName(m.Lang)+" · "+ally.ShortClass(m.Lang), fmt.Sprintf("Ур. %d · В резерве %d%% ходов · Вернуть в строй", ally.Level, ally.reservePercent()), 0, lock, ally, func() string {
				c.Reserve[n], m.Party[q.Hero] = h, ally
				return ally.DisplayName(m.Lang) + " снова в отряде"
			})
		}
	case 1:
		b := &c.Bounty
		if b.Land == 0 {
			for n := 1; n <= 2; n++ {
				need := 1 + 2*(n-1)
				pay := 24 + 8*i + 28*(n-1)
				title := []string{"Долг могильщика", "Охота до рассвета"}[n-1]
				add(title, fmt.Sprintf("Победить в боях · %d. Сдать 1 трофей.", need), fmt.Sprintf("Награда · %d золота и %d пепла", pay, n), 0, "", nil, func() string {
					*b = Contract{Land: i + 1, Need: need, Price: pay}
					return "Контракт заключён. Вернитесь с трофеем."
				})
			}
		} else {
			lock := ""
			if b.Land != i+1 {
				lock = fmt.Sprintf("Выберите землю №%d", b.Land)
			} else if b.Done < b.Need {
				lock = "Нужно больше побед по контракту"
			} else if g.Relics < 1 {
				lock = "Нужен трофей с этой земли"
			}
			add("Сдать трофей", fmt.Sprintf("Земля №%d · Победы %d / %d", b.Land, b.Done, b.Need), fmt.Sprintf("Награда · %d золота и %d пепла", b.Price, (b.Need+1)/2), 0, lock, nil, func() string {
				g.Relics--
				m.receiveCoins(b.Price)
				m.secureAsh((b.Need+1)/2, 0)
				*b = Contract{}
				return "Заказ исполнен. Награда получена."
			})
			add("Расторгнуть договор", "Можно взять другой заказ у Марты.", "Прогресс охоты будет потерян.", 0, "", nil, func() string { *b = Contract{}; return "Заказ отменён" })
		}
		lock := ""
		if c.Rumor != 0 {
			lock = fmt.Sprintf("Уже куплен слух о земле №%d", c.Rumor)
		}
		add("Купить слух", harvests[i].Trophy+" · ещё один трофей", "После следующей победы в этой земле", 9, lock, nil, func() string { c.Rumor = i + 1; return "Смотритель выдал тайную тропу" })
	case 2, 3:
		slots := []EquipSlot{SlotWeapon}
		if q.Tab == 3 {
			slots = []EquipSlot{SlotChest, SlotHead, SlotLegs}
		}
		for _, slot := range slots {
			for rank := 1; rank <= 2; rank++ {
				if q.Tab == 3 && rank == 2 {
					continue
				}
				it := m.forgeItem(h, slot, i, rank)
				old := h.GetItemInSlot(slot)
				show := *h
				swapSlot(&show, slot, &it)
				price := 15 + 10*rank + 4*i
				if q.phase() == 0 {
					price -= 5
				}
				lock := ""
				if !h.fit() {
					lock = "Нужен герой в строю"
				} else if rank > 1 && c.Bounty.Land == i+1 && g.Relics == 1 {
					lock = "Последний трофей отложен под заказ"
				} else if g.Ore < 2*rank || g.Relics < rank-1 {
					lock = "Мало материалов на складе"
				}
				line := fmt.Sprintf("%s ×%d", harvests[i].Name, 2*rank)
				if rank == 2 {
					line += " · трофей ×1"
				}
				label := T(m.Lang, "slot."+string(slot))
				if slot == SlotWeapon {
					label = []string{"Оружие дозора", "Оружие реликвария"}[rank-1]
				}
				add(label, line, it.DisplayName(m.Lang), price, lock, &show, func() string {
					g.Ore -= 2 * rank
					g.Relics -= rank - 1
					if old != nil {
						m.Storage = append(m.Storage, *old)
					}
					it.Paid = price
					swapSlot(h, slot, &it)
					return "Вещь надета. Прежняя на складе."
				})
			}
		}
	case 4:
		lock := ""
		if c.Elixir != 0 {
			lock = fmt.Sprintf("Уже сварено для земли №%d", c.Elixir)
		} else if g.Ore < 1 {
			lock = "Нужно сырьё этой земли"
		}
		add("Настой против скверны", harvests[i].Name+" ×1 · до возвращения", "−25% урона от попаданий и защита от местных атак", 12, lock, nil, func() string {
			g.Ore--
			c.Elixir = i + 1
			return "Настой действует в выбранной земле"
		})
		healLock := ""
		if g.Ore < 1 {
			healLock = "Нужно сырьё этой земли"
		}
		add("Масло спокойствия", harvests[i].Name+" ×1", "До −25 стресса у всех героев в строю", 6, healLock, nil, func() string {
			g.Ore--
			for _, a := range m.Party {
				if a.fit() {
					a.Stress = max(0, a.Stress-25)
				}
			}
			return "Отряд отдохнул"
		})
	case 5:
		for _, rare := range []bool{false, true} {
			name, base, count := harvests[i].Name, 5+i, g.Ore
			if rare {
				name, base, count = harvests[i].Trophy, 14+2*i, g.Relics
			}
			factor := 1
			if i == m.demand() {
				factor++
			}
			if q.phase() == 2 {
				factor++
			}
			pay := base * factor
			lock := ""
			if count == 0 {
				lock = "На складе нет этого товара"
			}
			if rare && c.Bounty.Land == i+1 && count == 1 {
				lock = "Последний трофей отложен под заказ"
			}
			add(name, fmt.Sprintf("В запасе %d · цена ×%d", count, factor), fmt.Sprintf("Продать одну штуку за %d золота", pay), 0, lock, nil, func() string {
				if rare {
					g.Relics--
				} else {
					g.Ore--
				}
				m.receiveCoins(pay)
				return fmt.Sprintf("Продано · +%d золота", pay)
			})
		}
	case 6:
		lock := ""
		if c.Omen > 0 {
			lock = "Подготовка уже завершена"
		} else if q.phase() == 0 && food >= 8 {
			lock = "Запас еды полон"
		}
		add([]string{"Дневной обоз", "Дозор сумерек", "Ночной промысел"}[q.phase()],
			[]string{"Провизия для привала · +1", "Первые три удара врагов вдвое слабее", "Первая победа принесёт ещё один трофей"}[q.phase()],
			"Один дар перед вылазкой · N меняет время", 0, lock, nil, func() string {
				c.Omen = q.phase() + 1
				if c.Omen == 2 {
					m.Shroud += 3
				}
				if c.Omen == 3 {
					c.NightPrize = true
				}
				return "Дар принят. Выйдите к привратнику."
			})
	}
	return rows
}
func (m *Model) receiveCoins(n int) {
	m.Gold += n
	m.Stats.TotalGoldEarned += n
	m.checkQuestProgress(QuestCollectGold, "", n)
}

func (m *Model) forgeItem(h *Hero, slot EquipSlot, land, rank int) EquipItem {
	rng := rand.New(rand.NewSource(int64(9300 + land*47 + rank*311 + len(slot)*13)))
	item := generateItemForClassSlotWithRNG(rng, h.Class, slot, land+1)
	tier := min(3, 1+land/4+rank-1)
	for _, table := range [][]MaterialTier{MetalMaterials, ClothMaterials, MageWeaponMaterials, LeatherMaterials} {
		if slices.Contains(table, item.Material) {
			item.Material = table[tier]
			break
		}
	}
	item.Prefix = nil
	item.Suffix = nil
	item.UpgradeLevel = rank
	item.Protected = true
	if slot == SlotWeapon {
		item.Enchant = &Enchant{Kind: harvests[land].Spell, Level: rank}
	} else {
		item.StressRes += 5 + land
	}
	return item
}
