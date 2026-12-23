package main

import (
	"fmt"
	"slices"
	"strconv"
	"strings"
)

// Hold the simulation on the original tile. It is consumed only upon payment.
// All offers are reproducible without rolling the campaign RNG during preview.
func (m *Model) discoverSite(at Point) bool {
	switch m.Grid[at.Y][at.X] {
	case TileAltar:
		m.Site = "altar"
		m.Offering = -1
	case TileCoffer:
		m.Site = "cache"
	case TileTrappedChest:
		m.Site = "trap"
	}
	return false // moveTo still places the party on the tile and reveals fog.
}
func (m *Model) bloodOffer() (*Hero, int) {
	var target *Hero
	for i, h := range m.Party {
		if i == m.Offering && h.fit() {
			target = h
			break
		}
		if h.fit() && (target == nil || h.HP > target.HP) {
			target = h
		}
	}
	if target == nil {
		return nil, 0
	}
	return target, max(15, target.HP*35/100)
}
func (m *Model) siteView() J {
	if m.Site == "" {
		return J{}
	}
	v := J{"kind": m.Site, "auto": 1, "full": m.bagFull(), "chance": 45 + m.disarmBonus()*5, "name": "—", "cost": 0, "hp": 0}
	if h, cost := m.bloodOffer(); h != nil {
		v["slot"] = slices.Index(m.Party, h)
		v["name"], v["cost"], v["hp"] = h.DisplayName(m.Lang), cost, h.HP
	}
	choice, line := m.sitePlan()
	v["auto"] = choice
	if m.adaptive() {
		v["plan"] = line
	}
	return v
}
func (m *Model) chooseSite(cmd string) string {
	if m.Site == "" || m.InTown || m.Combat != nil || m.State != StatePlaying {
		return ""
	}
	if m.Site == "altar" && strings.HasPrefix(cmd, "offer ") {
		i, err := strconv.Atoi(cmd[6:])
		if err != nil || i < 0 || i >= len(m.Party) || !m.Party[i].fit() {
			return "Этот герой не может принести жертву"
		}
		m.Offering = i
		return ""
	}
	if cmd == "tick" && !m.ManualMode {
		choice, line := m.sitePlan()
		cmd = fmt.Sprintf("site %d", choice)
		why := "Жертва не нужна. Молитва снимает до 12 стресса."
		switch m.Site {
		case "cache":
			why = []string{"", "В рюкзаке есть место для добычи.", "Нет места для вещей. Пепел не занимает ячейку.", "Вода восстановит до 20% здоровья и маны."}[choice]
		case "trap":
			why = "Обезвреживаем ловушку без риска для отряда."
			if choice == 2 {
				why = "Есть специалист и запас здоровья. Шанс успеха 60%."
			}
		}
		m.tell(m.speaker(3), "Находка", line, why)
	}
	if cmd != "site 1" && cmd != "site 2" && cmd != "site 3" {
		return ""
	}
	at := m.PartyPos
	result := ""
	switch m.Site {
	case "altar":
		switch cmd {
		case "site 2":
			h, cost := m.bloodOffer()
			if h == nil || h.HP <= cost {
				return "Некому принести жертву без риска гибели"
			}
			m.offerBlood(h)
			result = fmt.Sprintf("%s · +3 к атаке навсегда · −%d здоровья", h.DisplayName(m.Lang), cost)
		default:
			if cmd == "site 3" {
				if m.Vigil.Ash < 2 {
					return "Нужно 2 пепла"
				}
				m.Vigil.Ash -= 2
				m.Shroud += 3
				result = "Покров · три удара врагов ослаблены вдвое"
			} else {
				for _, h := range m.Party {
					if h.fit() {
						h.Stress = max(0, h.Stress-12)
					}
				}
				result = "Молитва · у отряда снято до 12 стресса"
			}
			m.Stats.AltarsUsed++
			m.checkQuestProgress(QuestUseAltar, "", 1)
		}
	case "trap":
		if cmd == "site 1" {
			m.Stats.TrapsDisarmed++
			m.checkQuestProgress(QuestDisarmTraps, "", 1)
			result = "Ловушка обезврежена · добыча осталась под камнем"
		} else {
			if m.bagFull() {
				return "В сумке нет места"
			}
			safe := cmd == "site 3"
			if safe {
				if m.Vigil.Ash < 1 {
					return "Нужна горсть пепла"
				}
				m.Vigil.Ash--
			}
			before := m.Gold
			m.openTrap(safe)
			if m.Gold > before {
				result = fmt.Sprintf("Замок поддался · предмет и %d золота", m.Gold-before)
			} else {
				result = "Ловушка сработала · осколки ранили отряд"
			}
		}
	case "cache":
		switch cmd {
		case "site 1":
			if m.bagFull() {
				return "В сумке нет места"
			}
			before := m.Gold
			m.walkOnChest(at)
			result = fmt.Sprintf("Тайник · предмет и %d золота", m.Gold-before)
		case "site 2":
			m.secureAsh(2, 0)
			result = "Прах смотрителя · +2 пепла"
		case "site 3":
			for _, h := range m.Party {
				if h.fit() {
					h.HP = min(h.MaxHP, h.HP+max(1, h.MaxHP/5))
					h.MP = min(h.MaxMP, h.MP+max(1, h.MaxMP/5))
				}
			}
			result = "Живая вода · отряд восстановил здоровье и ману"
		}
	default:
		return ""
	}
	m.Grid[at.Y][at.X] = TileFloor
	m.Site = ""
	if m.isPartyWiped() {
		m.State = StateDefeat
	} else {
		m.stepPacks()
	}
	return result
}
