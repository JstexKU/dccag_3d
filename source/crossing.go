package main

import "fmt"

const (
	wingWidth       = 26
	TileSeal   Tile = 'S'
	TileHearth Tile = 'H'
	TileCoffer Tile = 'K'
)

// The approach is isolated from random passages and has a single join to the main floor.
type Crossing struct {
	HuntPaid                      bool
	Crypts                        [4]undercroft
	Wards                         int
	Fork, Seal, Fire, Cache, Join Point
	Offset                        int
	Selected                      int
	PilotChoice                   int
	Passed, Found                 bool
}

func (m *Model) buildApproach(old Point) {
	b := biomeIndex(m.Floor)
	dy := 6 + (old.X+b)%4
	if old.Y > m.MapHeight/2 {
		dy = -dy
	}
	y := old.Y
	mid := 11 + (b+old.Y)%3
	c := Crossing{Fork: Point{4, y}, Seal: Point{9, y}, Join: Point{20, y}, Fire: Point{mid, y + dy}, Cache: Point{mid, y + dy + 3*signOf(dy)}, Offset: dy}
	m.Crossing = c
	// Connect at the first floor cell on this row. Never cut into a pillar or through a room wall.
	for x := 2; x <= old.X; x++ {
		if x >= wingWidth && m.Grid[y][x] != TileWall {
			break
		}
		m.Grid[y][x] = TileFloor
	}
	for _, x := range []int{4, 20} {
		for z := min(y, y+dy); z <= max(y, y+dy); z++ {
			m.Grid[z][x] = TileFloor
		}
	}
	for x := 4; x <= 20; x++ {
		m.Grid[y+dy][x] = TileFloor
	}
	// A recessed camp with a hidden compartment, and a distinct antechamber at the seal.
	for _, p := range []Point{c.Fire, c.Seal, c.Fork, c.Join} {
		for v := -2; v <= 2; v++ {
			for u := -2; u <= 2; u++ {
				open := absInt(u)+absInt(v) <= 3
				if p == c.Fork || p == c.Join {
					open = absInt(u)+absInt(v) <= 2
				}
				if p == c.Seal {
					open = u != 0 && absInt(v) <= 1
				}
				if p == c.Fire && b == 6 {
					open = true
				}
				if open && !(p == c.Seal && u == 0) {
					m.Grid[p.Y+v][p.X+u] = TileFloor
				}
			}
		}
	}
	m.Grid[c.Fire.Y][mid] = TileHearth
	m.Grid[y][c.Join.X+1] = TileAltar
	m.Grid[c.Seal.Y][c.Seal.X] = TileSeal
	m.Grid[y][3] = m.Grid[old.Y][old.X]
	m.Grid[old.Y][old.X] = TileFloor
	m.PartyPos = c.Fork
}
func signOf(i int) int {
	if i < 0 {
		return -1
	}
	return 1
}

func (m *Model) crossTile(p Point) {
	c := &m.Crossing
	if c.Fork.X == 0 {
		return
	}
	if p.X >= c.Join.X && p.Y == c.Join.Y {
		c.Passed = true
	}
	if p == c.Seal && m.Grid[p.Y][p.X] == TileSeal {
		m.Grid[p.Y][p.X] = TileFloor
		for _, h := range m.Party {
			m.addStress(h, 12)
		}
		m.addEvent(logDanger, "wing.broken")
	}
	if p == c.Fire && !c.Found {
		c.Found = true
		m.checkQuestProgress(QuestSecrets, "", 1)
		m.Grid[c.Seal.Y][c.Seal.X] = TileFloor
		m.Grid[c.Cache.Y][c.Cache.X] = TileCoffer
		m.addEvent(logHeal, "wing.secret")
	}
}
func (m *Model) safeWay() bool {
	c := m.Crossing
	if c.Selected == 0 && m.adaptive() {
		if c.PilotChoice != 0 && m.PartyPos != c.Fork {
			return c.PilotChoice == 2
		}
		safe, _, _, _ := m.expeditionRoute()
		return safe
	}
	return c.Selected == 2 || (c.Selected == 0 && (m.Tactics.SkipTraps || m.Tactics.RetreatHPPct >= 35))
}
func (m *Model) approachStep() (Point, bool) {
	c, p := m.Crossing, m.PartyPos
	if c.Fork.X == 0 || c.Passed || p.X > c.Join.X {
		return p, false
	}
	if m.adaptive() && c.Selected == 0 && p == c.Fork {
		safe, role, line, why := m.expeditionRoute()
		m.Crossing.PilotChoice = 1 + boolToInt(safe)
		m.tell(m.speaker(role), "Маршрут", line, why)
	}
	// Follow a sequence of orthogonal legs. Side rooms stay optional in manual mode.
	target := c.Join
	if m.safeWay() {
		switch {
		case !c.Found && p.X <= c.Fork.X:
			target = Point{c.Fork.X, c.Fire.Y}
			if p == target {
				target = c.Fire
			}
		case !c.Found:
			target = c.Fire
		case m.Explored[c.Cache.Y][c.Cache.X] && m.Grid[c.Cache.Y][c.Cache.X] == TileCoffer && !m.bagFull():
			target = c.Cache
		case p.X < c.Join.X:
			target = Point{c.Join.X, c.Fire.Y}
		}
	}
	// The fork signposts distant waypoints. Follow the known part of each leg.
	for !m.Explored[target.Y][target.X] {
		if target.X != p.X {
			target.X -= signOf(target.X - p.X)
		} else if target.Y != p.Y {
			target.Y -= signOf(target.Y - p.Y)
		} else {
			return p, false
		}
	}
	return m.firstDungeonStep(dungeonBFSDirections[:], false, false, func(q Point, _ Tile) bool { return q == target })
}
func (m *Model) approachInfo() J {
	c := m.Crossing
	if c.Fork.X == 0 || m.InTown || m.Combat != nil || m.PartyPos.X > c.Join.X {
		return nil
	}
	title := [...]string{"Склепы хранителей", "Затонувший причал", "Зольный жёлоб", "Призма эха", "Корневой мост", "Споровый круг", "Галерея переплётчиков", "Старый штрек", "Клуатр", "Звёздный неф", "Багровый двор"}[biomeIndex(m.Floor)]
	line := "Печать снята"
	if m.Grid[c.Seal.Y][c.Seal.X] == TileSeal {
		line = "Печать · +12 стресса"
	}
	if c.Found {
		line = "Тайник открыт"
	}
	if c.Passed && m.PartyPos != c.Fire {
		return nil
	}
	return J{"name": title, "safe": m.safeWay(), "side": signOf(c.Offset), "status": line, "atFire": m.PartyPos == c.Fire, "length": 16 + absInt(c.Offset)*2, "choice": m.PartyPos == c.Fork}
}
func (m *Model) chooseApproach(k string) string {
	c := &m.Crossing
	if c.Fork.X == 0 || m.InTown || m.Combat != nil || m.PartyPos != c.Fork || c.Passed || m.ManualMode {
		return ""
	}
	if k == "route1" {
		c.Selected = 1
	} else {
		c.Selected = 2
	}
	return fmt.Sprintf("Маршрут %d выбран", c.Selected)
}

// Reserve reachable locations for missing interactables after random room dressing.
func (m *Model) completeObjectives() {
	needed := []Tile{TileLore, TileFountain, TileAltar, TileBarrel, TileChest, TileTrappedChest}
	if m.CurrentQuest.Type == QuestFindRelic {
		needed = append(needed, TileRelic)
	}
	counts := map[Tile]int{}
	var candidates []Point
	for y, row := range m.Grid {
		for x, v := range row {
			counts[v]++
			if x >= wingWidth && v == TileFloor && m.Packs[Point{x, y}] == nil && m.Grid[y-1][x] == TileWall {
				candidates = append(candidates, Point{x, y})
			}
		}
	}
	for _, t := range needed {
		want := 1
		if (t == TileBarrel && m.CurrentQuest.Type == QuestPyromania) || (t == TileChest && m.CurrentQuest.Type == QuestOpenChests) || (t == TileTrappedChest && (m.CurrentQuest.Type == QuestDisarmTraps || m.CurrentQuest.Type == QuestSecrets)) {
			want = max(want, m.CurrentQuest.TargetCount-m.CurrentQuest.Current)
		}
		for counts[t] < want && len(candidates) > 0 {
			i := len(candidates) / 2
			p := candidates[i]
			candidates = append(candidates[:i], candidates[i+1:]...)
			m.Grid[p.Y][p.X] = t
			counts[t]++
		}
	}
}

// Generate a view with an independent stream. Gallery visits cannot alter a run.
func sampleCrossing(floor int) J {
	m := Model{Floor: floor, random: newSessionRNG(int64(3800 + floor))}
	m.initDungeonForFloor(floor)
	p := m.Crossing.Fire
	m.Grid[m.Crossing.Cache.Y][p.X] = TileCoffer
	grid := []string{}
	for y := p.Y - 7; y <= p.Y+7; y++ {
		row := ""
		for x := p.X - 12; x <= p.X+12; x++ {
			if x < 0 || y < 0 || y >= m.MapHeight {
				row += " "
				continue
			}
			row += string(m.Grid[y][x])
		}
		grid = append(grid, row)
	}
	return J{"x": p.X, "y": p.Y, "grid": grid}
}
