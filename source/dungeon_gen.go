package main

import (
	"math"
	"math/rand"
	"sort"
)

func (m *Model) calculateDungeonSize(floor int) (int, int) {
	// Масштабные размеры карты: ширина увеличена в 2 раза (220..440), высота 45..90
	w := 220 + (floor-1)*12
	h := 45 + (floor-1)*3
	if w > 440 {
		w = 440
	}
	if h > 90 {
		h = 90
	}
	return w + wingWidth, h
}

// cloneFloorPacks отделяет изменяемое состояние монстров от снимка этажа.
// PoisonBy намеренно остаётся ссылкой на настоящего героя: опыт за яд
// должен получать тот же герой, а не его копия.
func cloneFloorPacks(packs map[Point]*MonsterPack) map[Point]*MonsterPack {
	out := make(map[Point]*MonsterPack, len(packs))
	for pos, pack := range packs {
		if pack == nil || pack.LivingCount() == 0 {
			continue
		}
		cloned := *pack
		cloned.Members = make([]*Monster, len(pack.Members))
		for i, member := range pack.Members {
			mob := *member
			cloned.Members[i] = &mob
		}
		out[pos] = &cloned
	}
	return out
}

// saveCurrentFloorState сохраняет снимок текущего этажа в память
func (m *Model) saveCurrentFloorState() {
	if m.MapWidth == 0 || m.MapHeight == 0 || len(m.Grid) == 0 {
		return
	}
	if m.VisitedFloors == nil {
		m.VisitedFloors = make(map[int]*FloorState)
	}

	gridCopy := make([][]Tile, m.MapHeight)
	exploredCopy := make([][]bool, m.MapHeight)
	for y := 0; y < m.MapHeight; y++ {
		gridCopy[y] = make([]Tile, m.MapWidth)
		exploredCopy[y] = make([]bool, m.MapWidth)
		copy(gridCopy[y], m.Grid[y])
		copy(exploredCopy[y], m.Explored[y])
	}

	packsCopy := cloneFloorPacks(m.Packs)

	var exitPos, stairsPos Point
	for y := 0; y < m.MapHeight; y++ {
		for x := 0; x < m.MapWidth; x++ {
			if m.Grid[y][x] == TileExit {
				exitPos = Point{x, y}
			} else if m.Grid[y][x] == TileStairs {
				stairsPos = Point{x, y}
			}
		}
	}

	m.VisitedFloors[m.Floor] = &FloorState{
		Floor:   m.Floor,
		Width:   m.MapWidth,
		Height:  m.MapHeight,
		Grid:    gridCopy,
		columns: m.columns, Crossing: m.Crossing,
		Explored:  exploredCopy,
		Surveyed:  append([]bool(nil), m.Surveyed...),
		Packs:     packsCopy,
		ExitPos:   exitPos,
		StairsPos: stairsPos,
	}
}

// restoreFloorState восстанавливает карту и состояние сохранённого этажа
func (m *Model) restoreFloorState(st *FloorState) {
	m.columns = st.columns
	m.Crossing = st.Crossing
	m.Surveyed = append([]bool(nil), st.Surveyed...)
	m.MapWidth = st.Width
	m.MapHeight = st.Height

	m.Grid = make([][]Tile, st.Height)
	m.Explored = make([][]bool, st.Height)
	for y := 0; y < st.Height; y++ {
		m.Grid[y] = make([]Tile, st.Width)
		m.Explored[y] = make([]bool, st.Width)
		copy(m.Grid[y], st.Grid[y])
		copy(m.Explored[y], st.Explored[y])
	}

	m.Packs = cloneFloorPacks(st.Packs)
	m.Combat = nil
}

func (m *Model) initDungeonForFloor(floor int) {
	if floor > m.MaxFloor {
		m.MaxFloor = floor // самый глубокий достигнутый этаж
	}
	if m.VisitedFloors == nil {
		m.VisitedFloors = make(map[int]*FloorState)
	}

	// 1. Если этаж уже посещался — загружаем его сохранённое состояние
	if saved, exists := m.VisitedFloors[floor]; exists && saved != nil {
		m.restoreFloorState(saved)
		m.placeCrypts()
		// Если отряд возвращается на этаж — безопасно ставим его на свободный пол около выхода
		if saved.ExitPos.X > 0 && saved.ExitPos.Y > 0 {
			placed := false
			dirs := []Point{{1, 0}, {0, 1}, {-1, 0}, {0, -1}}
			for _, d := range dirs {
				np := Point{saved.ExitPos.X + d.X, saved.ExitPos.Y + d.Y}
				if np.X >= 0 && np.X < m.MapWidth && np.Y >= 0 && np.Y < m.MapHeight && m.Grid[np.Y][np.X] == TileFloor {
					if _, occupied := m.Packs[np]; occupied {
						continue
					}
					m.PartyPos = np
					placed = true
					break
				}
			}
			if !placed {
				m.PartyPos = saved.ExitPos
			}
		}

		// Если активен режим тренировки — гарантированно заселяем этаж монстрами и обновляем снимок
		if m.Training {
			m.repopulateTrainingFloor()
			m.saveCurrentFloorState()
		}

		m.revealFog()
		return
	}

	// 2. Иначе генерируем новый масштабный этаж
	w, h := m.calculateDungeonSize(floor)
	m.MapWidth = w
	m.MapHeight = h
	m.Grid = make([][]Tile, h)
	m.Explored = make([][]bool, h)
	for y := 0; y < h; y++ {
		m.Grid[y] = make([]Tile, w)
		m.Explored[y] = make([]bool, w)
	}
	m.generateDungeon()
	m.revealFog()

	// Сохраняем свежесгенерированный этаж в кэш
	m.saveCurrentFloorState()
}

func (m *Model) generateDungeon() {
	m.generateDungeonWithRNG(m.randomSource())
}

func (m *Model) generateDungeonWithRNG(random *rand.Rand) {
	m.Surveyed = make([]bool, m.MapWidth*m.MapHeight)
	m.columns = make(map[Point]bool)
	m.Packs = make(map[Point]*MonsterPack)
	m.Combat = nil
	for y := 0; y < m.MapHeight; y++ {
		for x := 0; x < m.MapWidth; x++ {
			m.Grid[y][x] = TileWall
			m.Explored[y][x] = false
		}
	}

	type Rect struct {
		X, Y, W, H int
		Shape      int // зал, грот, колоннада, трансепт, каверна, ротонда
	}
	rooms := []Rect{}

	// Плотность комнат под увеличенный масштаб карты
	attempts := ((m.MapWidth - wingWidth) * m.MapHeight) / 36
	if attempts < 28 {
		attempts = 28
	}

	overlaps := func(r1, r2 Rect) bool {
		pad := 2
		return !(r1.X+r1.W+pad < r2.X || r2.X+r2.W+pad < r1.X ||
			r1.Y+r1.H+pad < r2.Y || r2.Y+r2.H+pad < r1.Y)
	}

	for i := 0; i < attempts; i++ {
		rw := random.Intn(9) + 7
		rh := random.Intn(5) + 5
		if m.MapWidth-rw-3 <= 1 || m.MapHeight-rh-3 <= 1 {
			continue
		}
		rx := random.Intn(m.MapWidth-wingWidth-rw-3) + 2 + wingWidth
		ry := random.Intn(m.MapHeight-rh-3) + 2
		cand := Rect{X: rx, Y: ry, W: rw, H: rh, Shape: random.Intn(6)}
		if cand.Shape < 4 && cand.Shape != 2 {
			cand.Shape = 6 + biomeIndex(m.Floor)
		}

		collision := false
		for _, ex := range rooms {
			if overlaps(cand, ex) {
				collision = true
				break
			}
		}
		if collision {
			continue
		}

		rooms = append(rooms, cand)

		// Вырезаем комнату заданной геометрии
		cx, cy := rw/2, rh/2
		for v := 0; v < rh; v++ {
			for u := 0; u < rw; u++ {
				dx, dy := math.Abs(float64(u-cx))/float64(cx), math.Abs(float64(v-cy))/float64(cy)
				open := true
				switch cand.Shape {
				case 6: // crypts, paired burial recesses along the nave
					open = dy <= .58 || dx <= .3 || (u%3 == 1 && dx < .92)
				case 7: // tidal pools
					open = dx*dx+dy*dy <= 1.12+.18*math.Sin(float64(u+rx))
				case 8: // slag channels
					open = dy <= .36 || math.Abs(dx-dy) < .48
				case 9: // faceted chambers
					open = dx+dy <= 1.38 && dx <= .94
				case 10: // bifurcating roots
					open = dx*dx+dy*dy < 1.17+.28*math.Cos(float64(v*3+ry)) || absInt(u-cx) == 1
				case 11: // double lobes
					open = math.Pow((dx-.46)/.56, 2)+dy*dy <= 1.14
				case 13: // parallel mine drifts and cross cuts
					open = dy <= .34 || dx < .28 || (v == 1 || v == rh-2) || u%5 == 1
				case 14: // cloister and courtyard
					open = dx+dy < 1.22 || u == 0 || v == 0 || u == rw-1 || v == rh-1
				case 15: // star transept
					open = math.Abs(dx-dy) < .39 || dy <= .29 || dx < .25
				case 16: // throne and flanking stairs
					open = dy < .55 || (u >= 2 && u < rw-2 && dx < .78) || (u == 1 || u == rw-2)
				case 12: // transverse stacks, central gallery and two outer aisles
					open = !(u%3 == 2 && u > 0 && u < rw-1 && v > 0 && v < rh-1 && v != cy)
				case 0:
					open = dx+dy <= 1.68
				case 1:
					open = dx*dx+dy*dy <= 1.08
				case 2:
					open = true // columns are placed after passages are cut
				case 3:
					open = dx <= .52 || dy <= .51
				case 4:
					open = dx*dx+dy*dy < 1.09+.24*math.Sin(float64(rx+u*2+v))
				case 5:
					open = dx+dy <= 1.52
				}
				if open || u == cx || v == cy {
					m.Grid[ry+v][rx+u] = TileFloor
				}
			}
		}
	}

	if len(rooms) == 0 {
		return
	}

	carveWideCorridor := func(x1, y1, x2, y2 int) {
		// A swept path with a continuous two-tile core, wider landings and uneven banks.
		dx, dy := float64(x2-x1), float64(y2-y1)
		length := math.Hypot(dx, dy)
		if length == 0 {
			return
		}
		bend := math.Min(4, length*.24) * math.Sin(float64(x1+y2))
		steps := int(length*4) + 1
		px := x1
		for i := 0; i <= steps; i++ {
			t := float64(i) / float64(steps)
			wave := bend*math.Sin(math.Pi*t) + .52*math.Sin(math.Pi*4*t)
			x := x1 + int(math.Round(dx*t-wave*dy/length))
			y := y1 + int(math.Round(dy*t+wave*dx/length))
			x = clampInt(x, wingWidth, m.MapWidth-2)
			y = clampInt(y, 1, m.MapHeight-2)
			// Join diagonal samples by an orthogonal step even at a clipped bank.
			if px >= wingWidth && px < m.MapWidth-1 && y > 0 && y < m.MapHeight-1 {
				m.Grid[y][px] = TileFloor
			}
			px = x
			for a := -1; a <= 1; a++ {
				for b := -1; b <= 1; b++ {
					if (a < 0 || b < 0) && (a*b != 0 || math.Sin(t*13+float64(x1)) < .18) {
						continue
					}
					if x+a >= wingWidth && y+b > 0 && x+a < m.MapWidth-1 && y+b < m.MapHeight-1 {
						m.Grid[y+b][x+a] = TileFloor
					}
				}
			}
		}
	}

	// 3. Построение связного графа с петлями и развилками (MST + loopback)
	type Edge struct {
		u, v int
		dist int
	}
	var allEdges []Edge
	for i := 0; i < len(rooms); i++ {
		c1 := Point{rooms[i].X + rooms[i].W/2, rooms[i].Y + rooms[i].H/2}
		for j := i + 1; j < len(rooms); j++ {
			c2 := Point{rooms[j].X + rooms[j].W/2, rooms[j].Y + rooms[j].H/2}
			dx := c1.X - c2.X
			dy := c1.Y - c2.Y
			d := dx*dx + dy*dy
			allEdges = append(allEdges, Edge{i, j, d})
		}
	}

	sort.Slice(allEdges, func(i, j int) bool {
		return allEdges[i].dist < allEdges[j].dist
	})

	parent := make([]int, len(rooms))
	for i := range parent {
		parent[i] = i
	}
	var find func(int) int
	find = func(i int) int {
		if parent[i] == i {
			return i
		}
		parent[i] = find(parent[i])
		return parent[i]
	}
	union := func(i, j int) bool {
		rootI, rootJ := find(i), find(j)
		if rootI != rootJ {
			parent[rootI] = rootJ
			return true
		}
		return false
	}

	var connectedEdges []Edge
	for _, e := range allEdges {
		if union(e.u, e.v) {
			connectedEdges = append(connectedEdges, e)
		}
	}

	extraLoops := len(rooms) / 4
	addedLoops := 0
	for _, e := range allEdges {
		if addedLoops >= extraLoops {
			break
		}
		alreadyConnected := false
		for _, ce := range connectedEdges {
			if (ce.u == e.u && ce.v == e.v) || (ce.u == e.v && ce.v == e.u) {
				alreadyConnected = true
				break
			}
		}
		// Порог поднят с 800 до 2500 с учётом удвоенной ширины карты
		if !alreadyConnected && e.dist < 2500 {
			connectedEdges = append(connectedEdges, e)
			addedLoops++
		}
	}

	for _, e := range connectedEdges {
		r1, r2 := rooms[e.u], rooms[e.v]
		x1, y1 := r1.X+r1.W/2, r1.Y+r1.H/2
		x2, y2 := r2.X+r2.W/2, r2.Y+r2.H/2
		carveWideCorridor(x1, y1, x2, y2)
	}

	// Four isolated, symmetric supports. The outer aisle and both axes stay clear.
	for _, r := range rooms {
		if r.Shape != 2 || r.H < 6 {
			continue
		}
		for _, sx := range []int{-1, 1} {
			for _, sy := range []int{-1, 1} {
				p := Point{r.X + r.W/2 + sx*max(2, r.W/2-2), r.Y + r.H/2 + sy*max(1, r.H/2-2)}
				m.Grid[p.Y][p.X] = TileWall
				m.columns[p] = true
			}
		}
	}
	start := Point{rooms[0].X + rooms[0].W/2, rooms[0].Y + rooms[0].H/2}
	queue := []Point{start}
	seen := make([]bool, m.MapWidth*m.MapHeight)
	seen[start.Y*m.MapWidth+start.X] = true
	for i := 0; i < len(queue); i++ {
		for _, d := range []Point{{1, 0}, {-1, 0}, {0, 1}, {0, -1}} {
			p := Point{queue[i].X + d.X, queue[i].Y + d.Y}
			idx := p.Y*m.MapWidth + p.X
			if !seen[idx] && m.Grid[p.Y][p.X] == TileFloor {
				seen[idx] = true
				queue = append(queue, p)
			}
		}
	}
	for y, row := range m.Grid {
		for x := range row {
			if !seen[y*m.MapWidth+x] {
				row[x] = TileWall
			}
		}
	}
	// 4. Расстановка входа, выхода и лестницы
	for i := 1; i < len(rooms); i++ {
		if rooms[i].X < rooms[0].X {
			rooms[0], rooms[i] = rooms[i], rooms[0]
		}
	}
	exitRoom := rooms[0]
	exitPos := Point{exitRoom.X + exitRoom.W/2, exitRoom.Y + exitRoom.H/2}
	if m.CurrentQuest.Type == QuestEscapeTrap && !m.CurrentQuest.Completed {
		m.Grid[exitPos.Y][exitPos.X] = TileFloor
	} else {
		m.Grid[exitPos.Y][exitPos.X] = TileExit
	}

	m.PartyPos = Point{exitPos.X + 1, exitPos.Y}
	if m.PartyPos.X >= m.MapWidth || m.Grid[m.PartyPos.Y][m.PartyPos.X] == TileWall {
		m.PartyPos = exitPos
	}
	m.Grid[m.PartyPos.Y][m.PartyPos.X] = TileFloor

	endRoom := rooms[len(rooms)-1]
	stairsPos := Point{endRoom.X + endRoom.W/2, endRoom.Y + endRoom.H/2}
	m.Grid[stairsPos.Y][stairsPos.X] = TileStairs

	relicSpawned := false
	loreSpawned := false
	biome := getBiome(m.Floor)

	// 5. Плотное и многослойное наполнение комнат (монстры, тайники, бочки, алтари, фолианты)
	for i := 1; i < len(rooms); i++ {
		r := rooms[i]
		isBossRoom := (m.Floor%10 == 0 && i == len(rooms)-1)
		center := Point{r.X + r.W/2, r.Y + r.H/2}
		area := RoomArea{X: r.X, Y: r.Y, W: r.W, H: r.H}

		// А. Спавн монстров: в каждой комнате есть пак, в больших — шанс на второй
		if isBossRoom {
			m.addPack(center, spawnMonsterPackWithRNG(random, true, m.Floor), area)
		} else {
			m.addPack(center, spawnMonsterPackWithRNG(random, false, m.Floor), area)

			if (r.W >= 10 || r.H >= 7) && random.Intn(100) < 45 {
				secondPos := Point{r.X + 2, r.Y + r.H - 2}
				if m.Grid[secondPos.Y][secondPos.X] == TileFloor && secondPos != center {
					m.addPack(secondPos, spawnMonsterPackWithRNG(random, false, m.Floor), area)
				}
			}
		}

		// Б. Точки расстановки интерактивных объектов
		spawnPoints := []Point{
			{r.X + 1, r.Y + 1},
			{r.X + r.W - 2, r.Y + 1},
			{r.X + 1, r.H + r.Y - 2},
			{r.X + r.W - 2, r.H + r.Y - 2},
		}

		// Реликвия для квеста или редкая находка
		if !relicSpawned && (m.CurrentQuest.Type == QuestFindRelic || random.Intn(14) == 0) {
			p := spawnPoints[0]
			if m.Grid[p.Y][p.X] == TileFloor {
				m.Grid[p.Y][p.X] = TileRelic
				relicSpawned = true
				spawnPoints = spawnPoints[1:]
			}
		}

		// Книжная полка / пюпитр с фолиантом (TileLore)
		loreChance := 35
		if biome.Name == BiomeArchives {
			loreChance = 90
		}
		if (!loreSpawned && random.Intn(100) < loreChance) || (biome.Name == BiomeArchives && random.Intn(100) < 40) {
			if len(spawnPoints) > 0 {
				p := spawnPoints[0]
				if m.Grid[p.Y][p.X] == TileFloor {
					m.Grid[p.Y][p.X] = TileLore
					loreSpawned = true
					spawnPoints = spawnPoints[1:]
				}
			}
		}

		// Тематическая специализация зала
		roomTheme := random.Intn(14)

		for idx, pt := range spawnPoints {
			if pt.X <= 0 || pt.X >= m.MapWidth-1 || pt.Y <= 0 || pt.Y >= m.MapHeight-1 {
				continue
			}
			if m.Grid[pt.Y][pt.X] != TileFloor || pt == center {
				continue
			}

			switch roomTheme {
			case 0, 1, 2, 3: // Сокровищница: связка сундуков и ловушек
				if idx == 0 {
					m.Grid[pt.Y][pt.X] = TileChest
				} else if idx == 1 {
					if random.Intn(100) < 50 {
						m.Grid[pt.Y][pt.X] = TileTrappedChest
					} else {
						m.Grid[pt.Y][pt.X] = TileChest
					}
				} else if idx == 2 && random.Intn(100) < 45 {
					m.Grid[pt.Y][pt.X] = TileBarrel
				}

			case 4, 5: // Святилище: Фонтан или Алтарь + бочки со смолой
				if idx == 0 {
					if random.Intn(100) < 60 {
						m.Grid[pt.Y][pt.X] = TileFountain
					} else {
						m.Grid[pt.Y][pt.X] = TileAltar
					}
				} else if idx == 1 {
					m.Grid[pt.Y][pt.X] = TileBarrel
				} else if idx == 2 && random.Intn(100) < 50 {
					m.Grid[pt.Y][pt.X] = TileChest
				}

			case 6, 7: // Зал событий (?) + сундук
				if idx == 0 {
					m.Grid[pt.Y][pt.X] = TileEvent
				} else if idx == 1 {
					m.Grid[pt.Y][pt.X] = TileChest
				} else if idx == 2 && random.Intn(100) < 50 {
					m.Grid[pt.Y][pt.X] = TileBarrel
				}

			case 8, 9: // Зал летописей и архивов: книжные полки и сундуки
				if idx == 0 {
					m.Grid[pt.Y][pt.X] = TileLore
					loreSpawned = true
				} else if idx == 1 {
					m.Grid[pt.Y][pt.X] = TileChest
				} else if idx == 2 && random.Intn(100) < 45 {
					m.Grid[pt.Y][pt.X] = TileBarrel
				}

			default: // Боевой зал: регулярный сундук, ловушка, бочки или фолиант
				roll := random.Intn(11)
				switch {
				case roll <= 3:
					m.Grid[pt.Y][pt.X] = TileChest
				case roll == 4:
					m.Grid[pt.Y][pt.X] = TileTrappedChest
				case roll == 5 || roll == 6:
					m.Grid[pt.Y][pt.X] = TileBarrel
				case roll == 7:
					m.Grid[pt.Y][pt.X] = TileEvent
				case roll == 8:
					m.Grid[pt.Y][pt.X] = TileLore
					loreSpawned = true
				}
			}
		}
	}
	m.buildApproach(exitPos)
	m.completeObjectives()
	m.placeCrypts()
	// По одному костру в комнатах средней и дальней части этажа.
	for _, target := range []int{m.MapWidth / 3, 2 * m.MapWidth / 3} {
		best := Point{}
		distance := m.MapWidth / 6
		for _, room := range rooms[1:] {
			for _, x := range []int{room.X + 1, room.X + room.W - 2} {
				dx := absInt(x - target)
				if dx >= distance {
					continue
				}
				for y := room.Y + 1; y < room.Y+room.H-1; y++ {
					p := Point{x, y}
					if m.Grid[y][x] != TileFloor || m.Grid[y][x-1] != TileFloor || m.Grid[y][x+1] != TileFloor || m.Packs[p] != nil {
						continue
					}
					best, distance = p, dx
					break
				}
			}
		}
		if best.X > 0 {
			m.Grid[best.Y][best.X] = TileHearth
		}
	}
}

func (m *Model) revealFog() {
	m.importSurvey()
	radius := 6
	for y := m.PartyPos.Y - radius; y <= m.PartyPos.Y+radius; y++ {
		for x := m.PartyPos.X - radius; x <= m.PartyPos.X+radius; x++ {
			if x >= 0 && x < m.MapWidth && y >= 0 && y < m.MapHeight {
				// Keep the autopilot's original search radius independent of the
				// player's chart. A change to steering would alter seeded campaigns.
				dx, dy := x-m.PartyPos.X, y-m.PartyPos.Y
				if dx*dx+dy*dy > radius*radius {
					continue
				}
				m.Explored[y][x] = true
				if !m.clearRay(m.PartyPos, Point{x, y}) {
					continue
				}
				m.Surveyed[y*m.MapWidth+x] = true
				if m.Grid[y][x] == TileWall {
					continue
				}
				// Draw the masonry lining the visible corridor, never what lies beyond.
				for _, d := range dungeonBFSDirections {
					a, b := x+d.X, y+d.Y
					if a >= 0 && b >= 0 && a < m.MapWidth && b < m.MapHeight && m.Grid[b][a] == TileWall {
						m.Surveyed[b*m.MapWidth+a] = true
					}
				}
			}
		}
	}
	for i := range m.Crossing.Crypts {
		u := &m.Crossing.Crypts[i]
		if u.Door.X != 0 && !u.Found && chebyshev(u.Door, m.PartyPos) <= 3 && m.visibleNow(u.Door) {
			u.Found = true
		}
	}
}
