package main

import (
	"fmt"
	"strings"
)

// The four crypts belong to the floor snapshot. Until the breach their
// volume is solid rock, even to the pathfinder and roaming packs.
type undercroft struct {
	Door, Axis              Point
	Found, Open, Taken, Lit bool
}

func (u undercroft) cell(depth, side int) Point {
	return Point{u.Door.X + depth*u.Axis.X - side*u.Axis.Y, u.Door.Y + depth*u.Axis.Y + side*u.Axis.X}
}

func (m *Model) fitCrypt(start, axis Point) (undercroft, bool) {
	u := undercroft{Door: Point{start.X + axis.X, start.Y + axis.Y}, Axis: axis}
	if m.Grid[start.Y][start.X] != TileFloor {
		return u, false
	}
	// Leave a collar of unbroken stone to prevent a second entrance.
	for depth := 0; depth <= 4; depth++ {
		for side := -2; side <= 2; side++ {
			p := u.cell(depth, side)
			if p.X < 0 || p.Y < 0 || p.X >= m.MapWidth || p.Y >= m.MapHeight || m.Grid[p.Y][p.X] != TileWall || m.columns[p] || p == m.Crossing.Cache {
				return u, false
			}
		}
	}
	return u, true
}

func (m *Model) placeCrypts() {
	c := &m.Crossing
	if c.Fork.X == 0 || c.Crypts[0].Door.X != 0 {
		return
	}
	dir := signOf(c.Offset)
	// Look behind the entry arch first. At a map edge use the bend by the fire.
	u, ok := m.fitCrypt(Point{4, c.Fork.Y - 2*dir}, Point{0, -dir})
	if !ok {
		u, ok = m.fitCrypt(Point{4, c.Fire.Y}, Point{0, dir})
	}
	if !ok {
		return
	}
	c.Crypts[0] = u
	// No RNG draws here. Installing crypts in an old campaign must not
	// reroll combat, loot or the next floor.
	for n := 1; n <= 3; n++ {
		left := wingWidth + 6 + (n-1)*(m.MapWidth-wingWidth)/3
		right := wingWidth - 6 + n*(m.MapWidth-wingWidth)/3
		if left >= right {
			continue
		}
	candidates:
		for i := 0; i < right-left; i++ {
			x := left + (i+(right-left)/2)%(right-left)
			for j := 1; j < m.MapHeight-1; j++ {
				y := 1 + (j+c.Fork.Y+n*7)%(m.MapHeight-2)
				if m.Grid[y][x] != TileFloor {
					continue
				}
				for _, axis := range dungeonBFSDirections {
					if v, fits := m.fitCrypt(Point{x, y}, axis); fits {
						c.Crypts[n] = v
						break candidates
					}
				}
			}
		}
	}
}

// Supercover line of sight. A single corner may be seen around but two
// touching walls block the diagonal. The wall itself is visible.
func (m *Model) clearRay(a, b Point) bool {
	dx, dy := absInt(b.X-a.X), absInt(b.Y-a.Y)
	sx, sy := signOf(b.X-a.X), signOf(b.Y-a.Y)
	for i, j := 0, 0; i < dx || j < dy; {
		d := (1+2*i)*dy - (1+2*j)*dx
		if d == 0 && m.Grid[a.Y][a.X+sx] == TileWall && m.Grid[a.Y+sy][a.X] == TileWall {
			return false
		}
		if d <= 0 {
			a.X += sx
			i++
		}
		if d >= 0 {
			a.Y += sy
			j++
		}
		if a != b && m.Grid[a.Y][a.X] == TileWall {
			return false
		}
	}
	return true
}

func (m *Model) visibleNow(p Point) bool {
	dx, dy := m.PartyPos.X-p.X, m.PartyPos.Y-p.Y
	return dx*dx+dy*dy <= 36 && m.clearRay(m.PartyPos, p)
}

// Retain the already drawn chart when importing versions before 0.50.
func (m *Model) importSurvey() {
	if len(m.Surveyed) == m.MapWidth*m.MapHeight {
		return
	}
	m.Surveyed = make([]bool, m.MapWidth*m.MapHeight)
	for y, row := range m.Explored {
		copy(m.Surveyed[y*m.MapWidth:], row)
	}
}

func (m *Model) mapMark(p Point) rune {
	if p.Y < 0 || p.Y >= m.MapHeight || p.X < 0 || p.X >= m.MapWidth || !m.Surveyed[p.Y*m.MapWidth+p.X] {
		return ' '
	}
	if a := m.Packs[p]; a != nil && a.LivingCount() > 0 && m.visibleNow(p) {
		return '!'
	}
	for _, u := range m.Crossing.Crypts {
		if !u.Found {
			continue
		}
		if !u.Open && p == u.Door {
			return '%'
		}
		if u.Open && p == u.cell(2, 0) {
			if u.Lit {
				return 'i'
			}
			if u.Taken {
				return 'v'
			}
			return 'V'
		}
	}
	if m.columns[p] {
		return '|'
	}
	return rune(m.Grid[p.Y][p.X])
}

// Requested only when opening the map. Never send an unexplored tile.
func (m *Model) atlas() J {
	if m.InTown || m.Combat != nil || m.State != StatePlaying {
		return J{}
	}
	rows := make([]string, m.MapHeight)
	for y := range rows {
		var row strings.Builder
		for x := 0; x < m.MapWidth; x++ {
			row.WriteRune(m.mapMark(Point{x, y}))
		}
		rows[y] = row.String()
	}
	return J{"rows": rows}
}

type interaction struct {
	kind string
	pos  Point
	room *undercroft
}

func (m *Model) nearby() interaction {
	if !m.manualDungeon() || m.Combat != nil || m.Training || m.RestTurnsLeft > 0 || m.Site != "" || m.Vigil.pending() || m.Journey.Summary || m.Chronicle.Offer != nil {
		return interaction{}
	}
	pos := m.PartyPos
	for i := range m.Crossing.Crypts {
		u := &m.Crossing.Crypts[i]
		if !u.Found || u.Taken {
			continue
		}
		if !u.Open {
			if pos == u.cell(-1, 0) {
				return interaction{"wall", u.Door, u}
			}
		} else if p := u.cell(2, 0); absInt(p.X-pos.X)+absInt(p.Y-pos.Y) <= 1 {
			return interaction{"votive", p, u}
		}
	}
	for _, d := range dungeonBFSDirections {
		p := Point{pos.X + d.X, pos.Y + d.Y}
		if p.X >= 0 && p.X < m.MapWidth && p.Y >= 0 && p.Y < m.MapHeight && m.Grid[p.Y][p.X] == TileBarrel {
			return interaction{"keg", p, nil}
		}
	}
	return interaction{}
}

// The blast cannot award a kill, bypass a fight or strike through masonry.
func (m *Model) blast(p Point, ignite bool) int {
	hits := 0
	for at, pack := range m.Packs {
		if chebyshev(p, at) > 3 || !m.clearRay(p, at) || !m.visibleNow(at) {
			continue
		}
		for _, a := range pack.Members {
			if !a.IsDead && a.HP > 1 {
				hits++
				if ignite {
					a.HP = max(1, a.HP-max(1, a.MaxHP/3))
				}
			}
		}
	}
	return hits
}

func (m *Model) surroundings() J {
	a := m.nearby()
	if a.kind == "" {
		return nil
	}
	view := J{"kind": a.kind, "dx": a.pos.X - m.PartyPos.X, "dy": a.pos.Y - m.PartyPos.Y}
	if a.kind == "keg" {
		view["hits"] = m.blast(a.pos, false)
	}
	if a.kind == "votive" {
		view["prize"] = harvests[biomeIndex(m.Floor)].Trophy
	}
	return view
}

func (m *Model) interact(quiet bool) string {
	a := m.nearby()
	u := a.room
	switch a.kind {
	case "wall":
		if quiet {
			if m.Vigil.Ash < 1 {
				return "Для тихого прохода нужен 1 пепел"
			}
			m.Vigil.Ash--
		} else {
			for _, h := range m.Party {
				if h.fit() {
					m.addStress(h, min(6, max(0, stressHeartAttack-1-h.Stress)))
				}
			}
		}
		u.Open = true
		m.Grid[u.Door.Y][u.Door.X] = TileFloor
		for z := 1; z <= 3; z++ {
			for x := -1; x <= 1; x++ {
				p := u.cell(z, x)
				m.Grid[p.Y][p.X] = TileFloor
			}
		}
		m.revealFog()
		m.checkQuestProgress(QuestSecrets, "", 1)
		if quiet {
			return "Пепел поглотил звук · проход открыт"
		}
		return "За кладкой мерцает огонь · стресс +6"
	case "votive":
		u.Taken = true
		if quiet {
			u.Lit = true
			m.Crossing.Wards++
			return "Огонь дозора · поглотит одну боковую волну владыки на этом этаже"
		}
		i := biomeIndex(m.Floor)
		m.City.Cargo[i].Ore += 2
		m.City.Cargo[i].Relics++
		return harvests[i].Trophy + " и " + harvests[i].Name + " ×2 · донесите добычу до города"
	case "keg":
		if quiet {
			m.Grid[a.pos.Y][a.pos.X] = TileFloor
			m.secureAsh(1, 0)
			return "Бочка разобрана · +1 пепел"
		}
		hits := m.blast(a.pos, true)
		if hits == 0 {
			return "В радиусе взрыва нет врагов"
		}
		m.walkOnBarrel(a.pos)
		return fmt.Sprintf("Грохот пороха · ранено врагов: %d", hits)
	}
	return ""
}
