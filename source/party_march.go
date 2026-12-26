package main

// Pick a speaker with a reason to take the lead. A dead or downed
// member cannot volunteer the party for a detour.
func (m *Model) speaker(role int) *Hero {
	var best *Hero
	bestScore := -1000
	for _, h := range m.Party {
		if !h.fit() {
			continue
		}
		score := -h.Stress / 10
		if disposition(h) == role {
			score += 12
		}
		if score > bestScore {
			best, bestScore = h, score
		}
	}
	return best
}

func (m *Model) needsSupplies() bool {
	thirsty := 0
	for _, h := range m.Party {
		if !h.fit() {
			continue
		}
		if h.HP*2 <= h.MaxHP {
			return true
		}
		if h.MaxMP > 0 && h.MP*4 <= h.MaxMP {
			thirsty++
		}
	}
	return thirsty >= 2
}

func (m *Model) lookingForChest() bool {
	j := m.Journey
	return m.CurrentQuest.Type == QuestOpenChests && !m.CurrentQuest.Completed ||
		j.Kind != 0 && !j.ready() && jobs[j.Kind].goals[j.Stage].event == "chest"
}

// Keep a choice once committed. Returning from a rest or finding loot
// halfway through the detour shouldn't send the party back to the fork.
func (m *Model) expeditionRoute() (bool, int, string, string) {
	if m.Crossing.Found {
		return true, 3, "Печать снята. Выходим к залу.", "За костром есть путь к основному залу."
	}
	if m.needsSupplies() {
		return true, 0, "Пойдём в обход. Побережём силы.", "Есть тяжелораненый или двое почти без маны."
	}
	for _, h := range m.Party {
		if h.fit() && h.Stress >= 70 {
			return true, 2, "Нервы на пределе. Обойдём печать.", "На прямой дороге каждый получит ещё 12 стресса."
		}
	}
	if !m.bagFull() && m.lookingForChest() {
		return true, 3, "Нам нужен сундук. Проверим тайник.", "Тайник у костра поможет выполнить поручение."
	}
	if m.Tactics.SkipTraps || m.Tactics.RetreatHPPct >= 50 {
		return true, 2, "Лучше в обход. Впереди печать.", "Безопасный путь длиннее, зато без лишнего стресса."
	}
	if m.Tactics.RetreatHPPct >= 35 && !m.bagFull() && !m.Crossing.Passed {
		return true, 3, "Вижу дым. Осмотрим тайник у костра.", "В рюкзаке есть место. У костра можно снять печать."
	}
	return false, 3, "Все на ногах. Идём напрямик.", "Короткий путь через печать стоит 12 стресса."
}

func (m *Model) restOpportunity() bool {
	if m.provisions == 0 || m.RestTurnsLeft > 0 {
		return false
	}
	return !m.shouldSeekFountain(m.evaluateHealingUrgency()) && m.wantsCamp()
}

func (m *Model) wantsCamp() bool {
	// A prudent party rests as soon as the corridor is safe. A bolder one
	// waits for a severe wound, several drained casters or real exhaustion.
	if m.Tactics.RetreatHPPct >= 50 || m.needsSupplies() {
		return true
	}
	for _, h := range m.Party {
		if h.fit() && h.Stress >= 80 {
			return true
		}
	}
	return m.Tactics.RetreatHPPct > 20 && m.Stats.TotalSteps-m.PilotCamp >= 45
}

func (m *Model) safeToAttemptTrap() bool {
	specialist := false
	for _, h := range m.Party {
		if !h.fit() || h.HP <= 21 || h.Stress >= 70 {
			return false
		}
		if h.Class == ClassRogue || h.Class == ClassRanger {
			specialist = true
		}
	}
	return specialist
}

func (m *Model) sitePlan() (int, string) {
	switch m.Site {
	case "cache":
		if m.bagFull() {
			return 2, "Полный рюкзак. Берём пепел."
		}
		if m.adaptive() && m.needsSupplies() {
			return 3, "Надо восстановить силы. Берём воду."
		}
		return 1, "Есть место. Забираем добычу."
	case "trap":
		if m.adaptive() && !m.Tactics.SkipTraps && !m.bagFull() && m.Tactics.GambleEvents &&
			m.Tactics.RetreatHPPct <= 20 && m.safeToAttemptTrap() && !m.partyNeedsRest() &&
			!m.needsSupplies() && m.evaluateRetreat() == RetreatNone &&
			(m.CurrentQuest.Type != QuestDisarmTraps || m.CurrentQuest.Completed) {
			return 2, "Вижу пружину. Рискну достать добычу."
		}
		return 1, "Снимем ловушку. Добыча того не стоит."
	case "altar":
		return 1, "Тише. Помолимся за тех, кто остался."
	}
	return 1, ""
}

func (m *Model) returnCall(reason RetreatReason) {
	if !m.adaptive() {
		return
	}
	line, why := "Все к выходу!", "Сил для новой схватки слишком мало."
	switch reason {
	case RetreatQuestDone:
		line, why = "Дело сделано. Пора за наградой.", "Контракт выполнен. Возвращаемся в город."
	case RetreatTrainingDone:
		line, why = "Хватит на сегодня. Домой!", "Тренировка окончена."
	case RetreatBagFull:
		line, why = "Ещё один трофей не унесём. Назад!", "Рюкзак полон. Несём добычу в город."
	case RetreatNoResources:
		line, why = "Зелья кончились. Возвращаемся.", "Высокий стресс, а припасов больше нет."
	case RetreatTooFewAlive:
		line, why = "Нас слишком мало. Уходим!", "Не хватает бойцов в строю."
	}
	m.tell(m.speaker(2), "Отход", line, why)
}

// In sight of a contract goal, finish the job instead of picking an
// unrelated fight. The ordinary explorer takes over beyond eight steps.
func (r marchRoutes) nearbyErrand() (Point, bool) {
	m := r.world
	var goal Tile
	var line string
	switch {
	case m.lookingForChest():
		goal, line = TileChest, "Вон сундук. Проверим, пока тихо."
	case m.CurrentQuest.Completed:
		return m.PartyPos, false
	case m.CurrentQuest.Type == QuestFindRelic:
		goal, line = TileRelic, "Вижу реликвию. Идём за ней!"
	case m.CurrentQuest.Type == QuestUseFountain:
		goal, line = TileFountain, "Источник рядом. Заглянем к нему."
	case m.CurrentQuest.Type == QuestUseAltar && !m.Tactics.SkipAltars:
		goal, line = TileAltar, "До алтаря рукой подать. За мной!"
	default:
		return m.PartyPos, false
	}
	step, ok := r.find(routeRules{normal: true, avoidMonsters: true, errand: true, limit: 8}, func(_ Point, t Tile) bool { return t == goal })
	if ok {
		m.tell(m.speaker(3), "Поручение", line, "Цель в пределах восьми шагов. Путь свободен.")
	}
	return step, ok
}

// Only reconsider an actual encounter. Commit to the exit so a moving pack
// cannot lure the party straight back on the next step.
func (m *Model) screenEncounter(next Point) Point {
	if m.CurrentQuest.Type == QuestEscapeTrap && !m.CurrentQuest.Completed ||
		m.Vigil.Stage == bellOath || m.Vigil.Stage == bellFight {
		return next
	}
	pack := m.Packs[next]
	if h := m.exposedToPack(pack); h != nil {
		step := m.PartyPos
		if m.Grid[step.Y][step.X] != TileExit {
			var ok bool
			step, ok = m.firstDungeonStep(dungeonBFSDirections[:], true, true, func(_ Point, t Tile) bool { return t == TileExit })
			if !ok {
				return next
			}
		}
		m.PilotWithdraw = true
		m.tell(m.speaker(2), "Отход", "Прикройте отход к выходу!", h.DisplayName(m.Lang)+" может упасть от одного удара. Путь назад свободен.")
		return step
	}
	return next
}

func (m *Model) exposedToPack(pack *MonsterPack) *Hero {
	for _, h := range m.Party {
		if !h.fit() || h.HP*100 > h.MaxHP*m.Tactics.FleeHPPct {
			continue
		}
		for _, mob := range pack.Members {
			if mob.IsDead || mob.HP <= 0 || m.scaleEnemyHit(pack.ordinaryDamage(mob, h), 1) < h.HP {
				continue
			}
			return h
		}
	}
	return nil
}
