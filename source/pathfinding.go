package main

// bfsWorkspace belongs to one game session. It is scratch memory, not a floor
// snapshot or a path cache. Searches are sequential and never retain results
// between calls, so changes to fog, monsters, and tiles are observed immediately.
type bfsWorkspace struct {
	seen  []uint32
	first []int
	risk  []routeDanger
	queue []int
	epoch uint32
}

func (m *Model) beginBFS() *bfsWorkspace {
	n := m.MapWidth * m.MapHeight
	if m.pathScratch == nil {
		m.pathScratch = &bfsWorkspace{}
	}
	w := m.pathScratch
	if len(w.seen) < n {
		w.seen = make([]uint32, n)
		w.first = make([]int, n)
		w.risk = make([]routeDanger, n)
		w.queue = make([]int, 0, n)
		w.epoch = 0
	}
	w.epoch++
	if w.epoch == 0 {
		clear(w.seen)
		w.epoch = 1
	}
	w.queue = w.queue[:0]
	start := m.PartyPos.Y*m.MapWidth + m.PartyPos.X
	w.seen[start] = w.epoch
	w.first[start] = start
	w.risk[start] = 0
	w.queue = append(w.queue, start)
	return w
}

var dungeonBFSDirections = [...]Point{{0, -1}, {0, 1}, {-1, 0}, {1, 0}}

// firstDungeonStep returns the first step of the shortest path. Keeping the
// first step for each discovered cell avoids a separate parent-chain walk.
// All routes stay on explored cells, including emergency routes.
func (m *Model) firstDungeonStep(dirs []Point, normal, avoidMonsters bool, target func(Point, Tile) bool) (Point, bool) {
	path := m.searchDungeon(dirs, routeRules{normal: normal, avoidMonsters: avoidMonsters}, target)
	return path.step, path.distance > 0
}

type routeRules struct {
	normal, avoidMonsters, errand bool
	limit                         int
	danger                        map[Point]routeDanger
	avoidDanger                   bool
}

// A zero distance means that no other cell matched.
type dungeonRoute struct {
	step     Point
	distance int
	risk     routeDanger
}

// The length budget and the restrictions on side errands are independent:
// a detour toward the stairs must still be allowed to reach them.
func (m *Model) searchDungeon(dirs []Point, rules routeRules, target func(Point, Tile) bool) dungeonRoute {
	w := m.beginBFS()
	width, height := m.MapWidth, m.MapHeight
	start := w.queue[0]
	depth, boundary := 0, 1
	for head := 0; head < len(w.queue); head++ {
		if head == boundary {
			depth++
			boundary = len(w.queue)
		}
		idx := w.queue[head]
		x, y := idx%width, idx/width
		if idx != start && target(Point{x, y}, m.Grid[y][x]) {
			first := w.first[idx]
			return dungeonRoute{Point{first % width, first / width}, depth, w.risk[idx]}
		}
		if rules.limit > 0 && depth >= rules.limit {
			continue
		}
		for _, d := range dirs {
			nx, ny := x+d.X, y+d.Y
			if nx < 0 || nx >= width || ny < 0 || ny >= height {
				continue
			}
			next := ny*width + nx
			if w.seen[next] == w.epoch || !m.Explored[ny][nx] || m.Grid[ny][nx] == TileWall {
				continue
			}
			if rules.errand && (m.Grid[ny][nx] == TileTrappedChest || m.Grid[ny][nx] == TileStairs) {
				continue
			}
			var risk routeDanger
			if rules.danger != nil {
				risk = rules.danger[Point{nx, ny}]
			}
			if rules.avoidDanger && risk != 0 {
				continue
			}
			if rules.normal {
				if m.Tactics.SkipTraps && m.Grid[ny][nx] == TileTrappedChest && m.CurrentQuest.Type != QuestOpenChests {
					continue
				}
				if rules.avoidMonsters {
					if _, occupied := m.Packs[Point{nx, ny}]; occupied {
						continue
					}
				}
			}
			w.seen[next] = w.epoch
			w.first[next] = w.first[idx]
			w.risk[next] = w.risk[idx] | risk
			if idx == start {
				w.first[next] = next
			}
			w.queue = append(w.queue, next)
		}
	}
	return dungeonRoute{step: m.PartyPos}
}

// Measure only routes the party can actually plan.
func (m *Model) nearestDungeonDistance(target func(Point, Tile) bool) (int, bool) {
	if target(m.PartyPos, m.Grid[m.PartyPos.Y][m.PartyPos.X]) {
		return 0, true
	}
	w := m.beginBFS()
	width, height := m.MapWidth, m.MapHeight
	for head, distance := 0, 0; head < len(w.queue); distance++ {
		end := len(w.queue)
		for ; head < end; head++ {
			idx := w.queue[head]
			x, y := idx%width, idx/width
			for _, d := range dungeonBFSDirections {
				nx, ny := x+d.X, y+d.Y
				if nx < 0 || nx >= width || ny < 0 || ny >= height {
					continue
				}
				next := ny*width + nx
				if w.seen[next] == w.epoch || !m.Explored[ny][nx] || m.Grid[ny][nx] == TileWall {
					continue
				}
				if target(Point{nx, ny}, m.Grid[ny][nx]) {
					return distance + 1, true
				}
				w.seen[next] = w.epoch
				w.queue = append(w.queue, next)
			}
		}
	}
	return 0, false
}
