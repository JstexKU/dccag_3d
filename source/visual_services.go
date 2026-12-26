package main

import (
	"fmt"
	"strconv"
	"strings"
)

var places = []string{"Рынок", "Магистрат", "Храм", "Таверна", "Гильдия", "Кузница", "Дубильня", "Алхимик", "Врата"}

func weapon(h *Hero) (string, string) {
	if h.Weapon == nil {
		return "fist", "Без оружия"
	}
	it := h.Weapon
	k := it.BaseNameKey
	kind := "blade"
	switch {
	case strings.Contains(k, "ranger"):
		kind = "bow"
	case strings.Contains(k, "rogue") || k == "item.warlock.weapon.3":
		kind = "knives"
	case strings.Contains(k, "mage") || strings.Contains(k, "warlock"):
		kind = "spell"
	case strings.Contains(k, "cleric") || k == "item.tank.weapon.3" || k == "item.paladin.weapon.3":
		kind = "hammer"
	case k == "item.warrior.weapon.3":
		kind = "axe"
	case k == "item.bard.weapon.2":
		kind = "song"
	case strings.Contains(k, "bard"):
		kind = "thrust"
	case strings.Contains(k, "monk"):
		kind = "fist"
		if k != "item.monk.weapon.1" {
			kind = "claw"
		}
	}
	return kind, it.DisplayName(LangRU)
}
func mobStyle(a *Monster) string {
	switch a.Type {
	case MobImp, MobPhantom, MobVoidDemon, MobDragon, MobDryad, MobShadowInquisitor, MobTomeBook, MobBloodCultist, MobAstralWeaver, MobArchiveKeeper, MobChronoPhantom, MobMiniBoneblight:
		return "spell"
	case MobSkeleton, MobDeathKnight, MobSproutSkeleton, MobFallenCrusader:
		return "blade"
	case MobGoblin, MobMiniStalker:
		return "knives"
	case MobOrc, MobMinerGhoul, MobMiniExecutioner, MobMiniReaver:
		return "axe"
	case MobGolem, MobBlightEnt, MobMiniColossus, MobDeepTroll:
		return "hammer"
	case MobRat, MobLizard, MobSalamander, MobScrollMimic, MobToxicBasil, MobEssenceDevour:
		return "bite"
	}
	return "claw"
}
func (m *Model) actor() J {
	c := m.Combat
	if c == nil || len(c.TurnQueue) == 0 {
		return nil
	}
	e := c.TurnQueue[c.TurnIdx%len(c.TurnQueue)]
	if e.HeroRef != nil {
		for i, h := range m.Party {
			if h == e.HeroRef {
				w, _ := weapon(h)
				return J{"hero": true, "id": i, "style": w}
			}
		}
	} else if a := e.MonsterRef; a != nil {
		return J{"hero": false, "id": a.ID, "style": mobStyle(a)}
	}
	return nil
}
func (m *Model) visitKey(k string) {
	if k == "back" {
		paid := m.Gold != m.entryGold
		m.leaveBuilding(false)
		if paid && m.TownPhase != TownPhaseDepart {
			m.TownPhase = townNextPhase(m.TownPhase)
		}
		return
	}
	switch m.TownPhase {
	case TownPhaseSellLoot:
		m.handleMarketKey(k)
	case TownPhaseMagistrate:
		m.handleMagistrateKey(k)
	case TownPhaseChurch:
		m.handleChurchKey(k)
	case TownPhaseTavern:
		if k == "enter" {
			if m.ExecuteTavernRest(m.TavernState.Offers[m.TavernState.Cursor]) {
				m.initTavernScreen()
			}
		} else {
			m.handleTavernKey(k)
		}
	case TownPhaseGuild:
		m.handleGuildKey(k)
	case TownPhaseSmithy:
		m.handleSmithyKey(k)
	case TownPhaseTannery:
		m.handleTanneryKey(k)
	case TownPhaseAlchemist:
		m.handleAlchemistKey(k)
	case TownPhaseDepart:
		if k == "left" {
			k = "esc"
		}
		if len(m.GateState.Floors) == 0 && (k == "down" || k == "up") {
			return
		}
		m.handleGateKey(k)
	}
}
func (m *Model) shop() J {
	rows := []J{}
	sel := 0
	title := places[m.TownPhase]
	add := func(name string, cost int) { rows = append(rows, J{"name": name, "cost": cost}) }
	hero := func(i int) string {
		if i < 0 || i >= len(m.Party) {
			return ""
		}
		return m.Party[i].DisplayName(m.Lang)
	}
	if m.TownVisit {
		switch m.TownPhase {
		case TownPhaseSellLoot:
			st := m.MarketState
			if st.Section == MarketSectionShop {
				title += " · Покупка"
				sel = st.ShopIdx
				for _, o := range st.Offers {
					add(hero(o.HeroIdx)+" · "+o.Item.DisplayName(m.Lang), o.Cost)
				}
			} else {
				title += " · Продажа"
				sel = st.LootIdx
				sum := 0
				for _, o := range m.Bag {
					if o.Protected {
						add("Защита · "+o.DisplayName(m.Lang), 0)
						continue
					}
					add(o.DisplayName(m.Lang), -o.resale())
					sum += o.resale()
				}
				add("Продать всё без защиты", -sum)
			}
		case TownPhaseMagistrate:
			sel = m.MagistrateState.Cursor
			for _, o := range m.MagistrateState.Offers {
				add(T(m.Lang, o.NameKey), o.Cost)
			}
		case TownPhaseChurch:
			sel = m.ChurchState.Cursor
			for _, o := range m.ChurchState.Offers {
				add(o.HeroName+" · "+o.Desc, o.Cost)
			}
		case TownPhaseTavern:
			sel = m.TavernState.Cursor
			for _, o := range m.TavernState.Offers {
				name := "Сеновал · восстановить до 40% HP и MP"
				if o.IsLuxury {
					name = "Комната · полностью восстановить HP и MP"
				}
				add(name, o.Cost)
			}
		case TownPhaseGuild:
			sel = m.GuildState.Cursor
			if m.ManualMode {
				rows = m.boardRows()
				title = "Гильдия · контракты и найм"
			}
			for _, o := range m.GuildState.Offers {
				add(fmt.Sprintf("Место %d · %s", o.SlotIdx+1, T(m.Lang, "class."+string(o.Class)+".name")), o.Cost)
			}
		case TownPhaseSmithy, TownPhaseTannery:
			st := m.SmithyState
			if m.TownPhase == TownPhaseTannery {
				st = m.TanneryState
				if m.BagLevel < len(bagUpgrades)-1 {
					b := bagUpgrades[m.BagLevel+1]
					add(fmt.Sprintf("Сумка · %d мест", b.Capacity), b.Cost)
				}
			}
			sel = st.Cursor
			for _, o := range st.Offers {
				name := o.ItemName
				if o.Enchant {
					name = "Чары · " + enchantLabel(m.Lang, o.EnchantKind)
				}
				add(hero(o.HeroIdx)+" · "+name, o.Cost)
			}
		case TownPhaseAlchemist:
			sel = m.AlchemistState.Cursor
			for _, o := range m.AlchemistState.Offers {
				if o.Type == AlchemistActionPotion {
					p := createPotion(o.PotType, SizeSmall, m.Floor)
					add(m.alchemistOfferHeroName(o)+" · "+getPotionName(p, m.Lang), o.Cost)
					rows[len(rows)-1]["kind"] = o.PotType
				} else {
					add(m.alchemistOfferHeroName(o)+" · "+m.alchemistOfferTitle(o), o.Cost)
				}
			}
		case TownPhaseDepart:
			gate := m.GateState
			sel = gate.Cursor
			if gate.Mode == gateModeFloors {
				sel = gate.FloorCursor
				title = "Учебный спуск · ← назад"
				for _, f := range gate.Floors {
					add(fmt.Sprintf("Этаж %d · ур. %d · исследовано %d%% · стай %d", f.Floor, f.RecLevel, f.Explored, f.Packs), 0)
				}
			} else {
				add(fmt.Sprintf("Продолжить спуск · этаж %d", max(1, m.MaxFloor)), 0)
				if len(gate.Floors) > 0 {
					add("Выбрать пройденный этаж для тренировки", 0)
				}
			}
		}
	}
	return J{"title": title, "rows": rows, "sel": sel}
}
func (m *Model) walkToService(k string, goal *int) {
	if strings.HasPrefix(k, "walk") {
		n, err := strconv.Atoi(k[4:])
		if err == nil && n >= 0 && n <= len(m.Town.Buildings) {
			*goal = n
		}
	}
	if *goal < 0 {
		return
	}
	d := Point{45, 54}
	if *goal < len(m.Town.Buildings) {
		d = m.Town.Buildings[*goal].Door
	}
	p, ok := m.Town.pathStep(m.TownPos, d)
	if !ok {
		*goal = -1
		return
	}
	m.townManualMove(p.X-m.TownPos.X, p.Y-m.TownPos.Y)
	if m.TownVisit || m.TownPos == d {
		*goal = -1
	}
}

// Character changes are allowed only before the first departure.
func (m *Model) editMember(k string) {
	var n int
	var field string
	if _, err := fmt.Sscanf(k, "edit %d %s", &n, &field); err != nil || n < 0 || n >= len(m.Party) {
		return
	}
	h := m.Party[n]
	race, gender, job := h.Race, h.Gender, h.Class
	switch field {
	case "race":
		for i, r := range AllRaces {
			if r == race {
				race = AllRaces[(i+1)%len(AllRaces)]
				break
			}
		}
	case "class":
		for i, c := range AllClasses {
			if c == job {
				job = AllClasses[(i+1)%len(AllClasses)]
				break
			}
		}
	case "gender":
		gender = 1 - gender
	default:
		return
	}
	r := m.randomSource()
	name := h.NameKey
	if field != "class" {
		name = getRandomHeroNameWithRNG(r, race, gender).NameKey
	}
	m.Party[n] = buildHeroWithRNG(r, job, race, name, gender, 1, m.Legacy.SmithyLevel)
	m.Party[n].IsLeader = h.IsLeader
}

func (m *Model) autoSummary() string {
	return [...]string{m.MarketState.ActionSummary, m.MagistrateState.ActionSummary, m.ChurchState.ActionSummary, m.TavernState.ActionSummary, m.GuildState.ActionSummary, m.SmithyState.ActionSummary, m.TanneryState.ActionSummary, m.AlchemistState.ActionSummary, m.GateState.ActionSummary}[m.TownPhase]
}
