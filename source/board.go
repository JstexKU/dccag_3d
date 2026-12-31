package main

import "fmt"

// The guild board uses the same counters and completion events as the automatic expedition.
func (m *Model) board() []AutoQuest {
	f := max(m.Floor, 1)
	return []AutoQuest{
		{Type: QuestFlawlessFight, TitleKey: "quest.flawless.title", DescKey: "quest.flawless.desc", TargetCount: 2, RewardGold: 60 + f*10},
		{Type: QuestOpenChests, TitleKey: "quest.chest.title", DescKey: "quest.chest.desc", TargetCount: 2, RewardGold: 70 + f*10},
		{Type: QuestReachFloor, TitleKey: "quest.floor.title", DescKey: "quest.floor.desc", TargetCount: f + 1, RewardGold: 90 + f*10},
	}
}
func (m *Model) ordinaryRows() []J {
	if m.CurrentQuest.Completed {
		return []J{{"name": "Получить награду · " + T(m.Lang, m.CurrentQuest.TitleKey), "cost": -m.CurrentQuest.RewardGold}}
	}
	rows := []J{}
	for i, q := range m.board() {
		name := []string{"2 победы · у каждого осталось не менее 20% здоровья", "Открыть два сундука", fmt.Sprintf("Дойти до этажа %d", q.TargetCount)}[i]
		rows = append(rows, J{"name": name, "cost": -q.RewardGold})
	}
	return rows
}
func (m *Model) boardRows() []J { return append(m.ordinaryRows(), m.Journey.rows()...) }
func (m *Model) boardKey(k string, goal *int) string {
	idx := &m.GuildState.Cursor
	n := len(m.boardRows()) + len(m.GuildState.Offers)
	switch k {
	case "up":
		*idx = (*idx + n - 1) % n
	case "down":
		*idx = (*idx + 1) % n
	case "enter":
		if *idx >= len(m.boardRows()) {
			offer := m.GuildState.Offers[*idx-len(m.boardRows())]
			if !m.ExecuteGuildRecruit(offer) {
				return "Недостаточно золота"
			}
			m.initGuildScreen()
			return "Новобранец в строю"
		}
		if base := len(m.ordinaryRows()); *idx >= base {
			return m.journeyKey(*idx - base)
		}
		if m.CurrentQuest.Completed {
			reward := m.CurrentQuest.RewardGold
			m.Gold += reward
			m.Stats.TotalGoldEarned += reward
			m.Stats.QuestsCompleted++
			m.CurrentQuest = generateAutoQuestWithRNG(m.randomSource(), max(1, m.Floor))
			*idx = 0
			return fmt.Sprintf("Получено %d золота. Выберите следующий контракт", reward)
		}
		chosen := m.board()[*idx]
		if chosen.Type != m.CurrentQuest.Type || chosen.TargetCount != m.CurrentQuest.TargetCount || chosen.RewardGold != m.CurrentQuest.RewardGold {
			if !m.Tactics.AllowReplace && m.CurrentQuest.TitleKey != "" && m.confirmQuest != *idx+1 {
				m.confirmQuest = *idx + 1
				return "Заменить контракт и потерять прогресс? Повторите Enter для подтверждения"
			}
			m.confirmQuest = 0
			m.CurrentQuest = chosen
		}
		m.hallEvent = "contract"
		m.leaveBuilding(false)
		*goal = m.Town.Gate
		return "Контракт принят · идём к Вратам"
	}
	return ""
}
func equipment(h *Hero) []int {
	var out []int
	for _, item := range []*EquipItem{h.Weapon, h.Head, h.Chest, h.Legs} {
		v := -1
		if item != nil {
			v = item.UpgradeLevel + 10*max(0, item.Material.BonusMult-1)
		}
		out = append(out, v)
	}
	return out
}
