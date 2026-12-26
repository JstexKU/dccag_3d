package main

func (m *Model) evaluateRetreat() RetreatReason {

	living := 0
	curHP, maxHP := 0, 0
	totalPotions := 0
	totalStress := 0
	for _, h := range m.Party {
		if h.IsDead || h.IsDowned {
			continue
		}
		living++
		curHP += h.HP
		maxHP += h.MaxHP
		totalPotions += len(h.Potions)
		totalStress += h.Stress
	}

	if living <= m.Tactics.RetreatMinAlive {
		return RetreatTooFewAlive
	}
	if maxHP > 0 && float64(curHP)/float64(maxHP) < float64(m.Tactics.RetreatHPPct)/100 {
		return RetreatLowHP
	}
	if living > 0 {
		avgStress := totalStress / living
		if totalPotions == 0 && avgStress >= 100 {
			return RetreatNoResources
		}
	}

	// A wager can postpone routine errands, never an emergency.
	if m.Vigil.Stage != bellOath && m.Vigil.Stage != bellFight {
		if m.bagFull() {
			return RetreatBagFull
		}
		if m.CurrentQuest.Completed {
			return RetreatQuestDone
		}
	}
	// A march order must never trigger the paid emergency escape in combat.
	if m.adaptive() && m.PilotWithdraw && m.Combat == nil {
		return RetreatLowHP
	}
	if m.Training && m.trainingFinished() {
		return RetreatTrainingDone
	}

	return RetreatNone
}

func (m *Model) evaluateHealingUrgency() HealingUrgency {
	living := 0
	criticalCount := 0
	lowCount := 0
	needsMP := 0
	totalStress := 0

	for _, h := range m.Party {
		if h.IsDead || h.IsDowned {
			continue
		}
		living++
		hpPct := float64(h.HP) / float64(h.MaxHP)
		mpPct := 0.0
		if h.MaxMP > 0 {
			mpPct = float64(h.MP) / float64(h.MaxMP)
		}

		if hpPct <= 0.25 || h.Stress >= 160 {
			criticalCount++
		} else if hpPct <= 0.50 || h.Stress >= 100 {
			lowCount++
		}

		if mpPct <= 0.30 {
			switch h.Class {
			case ClassMage, ClassCleric, ClassWarlock, ClassBard, ClassPaladin:
				needsMP++
			}
		}
		totalStress += h.Stress
	}
	if living == 0 {
		return HealingNone
	}
	avgStress := totalStress / living

	switch {
	case criticalCount >= 2 || avgStress >= 130:
		return HealingCritical
	case criticalCount >= 1 || lowCount >= 2 || avgStress >= 80:
		return HealingUrgent
	case lowCount >= 1 || needsMP >= 2 || avgStress >= 50:
		return HealingOptional
	default:
		return HealingNone
	}
}

// distanceToNearest оценивает расстояние только до известных (разведанных) клеток
func (m *Model) distanceToNearest(cond func(Point, Tile) bool) (int, bool) {
	return m.nearestDungeonDistance(cond)
}

func (m *Model) shouldSeekFountain(urgency HealingUrgency) bool {
	if urgency == HealingNone {
		return false
	}
	dist, found := m.distanceToNearest(func(p Point, t Tile) bool {
		return t == TileFountain
	})
	if !found {
		return false
	}
	switch urgency {
	case HealingCritical:
		return true
	case HealingUrgent:
		return dist <= 25
	case HealingOptional:
		return dist <= 10
	}
	return false
}

func (m *Model) isMonsterNearby() bool { return m.monstersNear(m.PartyPos) }

func (m *Model) monstersNear(pos Point) bool {
	for y := pos.Y - 3; y <= pos.Y+3; y++ {
		for x := pos.X - 3; x <= pos.X+3; x++ {
			if x < 0 || x >= m.MapWidth || y < 0 || y >= m.MapHeight {
				continue
			}
			if m.Explored[y][x] {
				if _, hasPack := m.Packs[Point{x, y}]; hasPack {
					return true
				}
			}
		}
	}
	return false
}

func (m *Model) hasUndergearedHeroes() bool {
	for _, h := range m.Party {
		if h.IsDead || h.IsDowned {
			continue
		}
		if h.Weapon == nil || h.Head == nil || h.Chest == nil || h.Legs == nil {
			return true
		}
	}
	return false
}

func (m *Model) findEmergencyStep(targetTile Tile) (Point, bool) {
	dirs := dungeonBFSDirections[:]
	if step, ok := m.firstDungeonStep(dirs, false, false, func(_ Point, t Tile) bool {
		return t == targetTile
	}); ok {
		return step, true
	}
	return m.firstDungeonStep(dirs, false, false, m.isFrontier)
}

// Незнакомая клетка за границей разведки может оказаться и стеной.
func (m *Model) isFrontier(p Point, _ Tile) bool {
	for _, d := range dungeonBFSDirections {
		x, y := p.X+d.X, p.Y+d.Y
		if x >= 0 && x < m.MapWidth && y >= 0 && y < m.MapHeight && !m.Explored[y][x] {
			return true
		}
	}
	return false
}

// Оценка для автопилота по площади карты, включая открытые стены.
// Условия задания на топографию проверяются отдельно при спуске.
func (m *Model) explorationRatio() float64 {
	area := m.MapWidth * m.MapHeight
	if area == 0 {
		return 1
	}
	known := 0
	for _, row := range m.Explored {
		for _, seen := range row {
			if seen {
				known++
			}
		}
	}
	return float64(known) / float64(area)
}

// lastTravelDirection uses the previous distinct adjacent position, not the
// last proposed destination (normally equal to PartyPos).
func (m *Model) lastTravelDirection() Point {
	seenCurrent := false
	for i := len(m.PathHistory) - 1; i >= 0; i-- {
		p := m.PathHistory[i]
		if p == m.PartyPos {
			seenCurrent = true
			continue
		}
		if !seenCurrent {
			continue
		}
		dx, dy := m.PartyPos.X-p.X, m.PartyPos.Y-p.Y
		if absInt(dx)+absInt(dy) == 1 {
			return Point{dx, dy}
		}
		break
	}
	return Point{1, 0}
}

func (m *Model) findNextStep() Point {
	retreatReason := m.evaluateRetreat()
	next := m.planMarch(retreatReason)
	if retreatReason == RetreatNone && m.adaptive() && m.Packs[next] != nil {
		return m.screenEncounter(next)
	}
	return next
}

func (m *Model) planMarch(retreatReason RetreatReason) Point {
	retreat := retreatReason != RetreatNone
	urgency := m.evaluateHealingUrgency()
	seekingFountain := m.shouldSeekFountain(urgency)
	forceDeeper := (m.CurrentQuest.Type == QuestEscapeTrap) && !m.CurrentQuest.Completed
	bagFull := len(m.Bag) >= m.currentBagCapacity()
	needsGear := m.hasUndergearedHeroes()

	// Вычисляем вектор последнего шага для сохранения инерции (чтобы не вихлять по коридорам)
	lastDir := m.lastTravelDirection()

	baseDirs := []Point{{0, -1}, {0, 1}, {-1, 0}, {1, 0}}
	var ordered [4]Point
	searchDirs := append(ordered[:0], lastDir)
	for _, d := range baseDirs {
		if d != lastDir && (d.X != -lastDir.X || d.Y != -lastDir.Y) {
			searchDirs = append(searchDirs, d)
		}
	}
	searchDirs = append(searchDirs, Point{-lastDir.X, -lastDir.Y})

	routes := m.marchRoutes(searchDirs)
	findPath := func(avoidMonsters bool, targetCondition func(Point, Tile) bool) (Point, bool) {
		return routes.find(routeRules{normal: true, avoidMonsters: avoidMonsters}, targetCondition)
	}

	// 1. Отступление к выходу при критическом уроне/стрессе/полной сумке
	if retreat && !forceDeeper {
		m.returnCall(retreatReason)
		step, found := findPath(true, func(p Point, t Tile) bool {
			return m.Explored[p.Y][p.X] && t == TileExit
		})
		if found {
			return step
		}
		step, found = findPath(false, func(p Point, t Tile) bool {
			return m.Explored[p.Y][p.X] && t == TileExit
		})
		if found {
			return step
		}
	}

	if next, ok := m.approachStep(); ok {
		return next
	}
	// 2. Срочный поиск источника исцеления
	if seekingFountain {
		step, found := findPath(true, func(p Point, t Tile) bool {
			return m.Explored[p.Y][p.X] && t == TileFountain
		})
		if found {
			m.tell(m.speaker(0), "Источник", "К воде! Там залечим раны.", "Видим источник и путь к нему в обход врагов.")
			return step
		}
	}

	if m.adaptive() && !forceDeeper && !retreat && !bagFull && !seekingFountain && m.Hunt.Stage == "" && m.Vigil.Stage == "" {
		if m.provisions > 0 && m.partyNeedsRest() && m.wantsCamp() {
			if step, ok := routes.find(routeRules{normal: true, avoidMonsters: true, errand: true, limit: 8}, func(p Point, t Tile) bool {
				return t == TileHearth && m.Explored[p.Y][p.X] && !m.UsedCamps[campSite{m.Floor, p}] && !m.monstersNear(p)
			}); ok {
				return step
			}
		}
		if step, ok := routes.nearbyErrand(); ok {
			return step
		}
	}

	// 3. Поиск открытого снаряжения при его дефиците
	if needsGear && !bagFull {
		step, found := findPath(true, func(p Point, t Tile) bool {
			if !m.Explored[p.Y][p.X] {
				return false
			}
			return t == TileChest || t == TileTrappedChest || t == TileRelic || t == TileEvent
		})
		if found {
			return step
		}
	}

	// 4. Поиск открытых интерактивных объектов (сундуки, алтари, бочки, литература, монстры)
	// ВАЖНО: Лестницы ЗДЕСЬ НЕТ. Отряд не пойдет на лестницу, пока исследует этаж.
	isLootOrTarget := func(p Point, t Tile) bool {
		if !m.Explored[p.Y][p.X] {
			return false
		}

		hasPurgeQuest := (m.CurrentQuest.Type == QuestPurgeBiome && !m.CurrentQuest.Completed)

		// Монстров бьем, если открыты (при зачистке или тренировке — обязательно)
		if pack := m.Packs[p]; pack != nil {
			return hasPurgeQuest || m.Training || (!needsGear && (routes.danger[p] == 0 || m.CurrentQuest.hunts(pack)))
		}

		if seekingFountain && t == TileAltar {
			return false
		}

		if (t == TileChest || t == TileTrappedChest) && bagFull {
			return false
		}

		if t == TileTrappedChest && m.Tactics.SkipTraps && m.CurrentQuest.Type != QuestOpenChests {
			return false
		}
		if t == TileAltar && m.Tactics.SkipAltars && (m.CurrentQuest.Type != QuestUseAltar || m.CurrentQuest.Completed) {
			return false
		}

		return t == TileChest || t == TileAltar || t == TileFountain || t == TileTrappedChest || t == TileBarrel || t == TileRelic || t == TileEvent || t == TileLore
	}

	if needsGear {
		if step, found := findPath(true, isLootOrTarget); found {
			return step
		}
	}
	if step, found := findPath(false, isLootOrTarget); found {
		return step
	}

	// 5. РЕЖИМ ИССЛЕДОВАТЕЛЯ (Frontier Exploration):
	purge := m.CurrentQuest.Type == QuestPurgeBiome && !m.CurrentQuest.Completed
	training := m.isAutoTraining()
	exploreFirst := !forceDeeper && !bagFull && (purge || training || m.explorationRatio() < 0.65)
	explore := func() (Point, bool) {
		if step, ok := findPath(true, m.isFrontier); ok {
			return step, true
		}
		return findPath(false, m.isFrontier)
	}
	if exploreFirst {
		if step, ok := explore(); ok {
			return step
		}
	}

	// Оставшиеся стаи проверяет сама лестница при попытке спуска.
	leaveTile := TileStairs
	if training {
		leaveTile = TileExit
	}
	if step, ok := findPath(false, func(_ Point, t Tile) bool { return t == leaveTile }); ok {
		return step
	}
	if !exploreFirst {
		if step, ok := explore(); ok {
			return step
		}
	}
	return m.PartyPos
}
