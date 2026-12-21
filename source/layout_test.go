package main

import "testing"

func TestReachable(t *testing.T) {
	for seed := 1; seed <= 100; seed++ {
		m := initialModelWithRNG(newSessionRNG(int64(seed)), TownLegacy{}, nil)
		for f := 1; f <= 11; f++ {
			m.VisitedFloors = nil
			m.Floor = f
			m.CurrentQuest = AutoQuest{Type: QuestFindRelic, TargetCount: 1}
			m.initDungeonForFloor(f)
			if len(m.columns)%4 != 0 {
				t.Fatal("incomplete colonnade")
			}
			for p := range m.columns {
				for dy := -1; dy <= 1; dy++ {
					for dx := -1; dx <= 1; dx++ {
						if (m.Grid[p.Y+dy][p.X+dx] == TileWall) != (dx == 0 && dy == 0) {
							t.Fatalf("seed %d floor %d blocked pillar %v", seed, f, p)
						}
					}
				}
			}
			q := []Point{m.PartyPos}
			seen := map[Point]bool{m.PartyPos: true}
			for i := 0; i < len(q); i++ {
				for _, d := range []Point{{1, 0}, {-1, 0}, {0, 1}, {0, -1}} {
					p := Point{q[i].X + d.X, q[i].Y + d.Y}
					if !seen[p] && m.Grid[p.Y][p.X] != TileWall {
						seen[p] = true
						q = append(q, p)
					}
				}
			}
			if !seen[m.Crossing.Fire] || !seen[m.Crossing.Join] {
				t.Fatalf("missing camp or junction %d/%d", seed, f)
			}
			targets := map[Tile]int{}
			exit, stairs := 0, 0
			for y, row := range m.Grid {
				for x, v := range row {
					if v != TileWall && !seen[Point{x, y}] {
						t.Fatalf("seed %d floor %d disconnected %v", seed, f, Point{x, y})
					}
					targets[v]++
					if v == TileExit {
						exit++
					}
					if v == TileStairs {
						stairs++
					}
				}
			}
			for _, tile := range []Tile{TileRelic, TileFountain, TileAltar, TileLore, TileChest, TileTrappedChest, TileBarrel, TileSeal, TileHearth} {
				if targets[tile] == 0 {
					t.Fatalf("missing %c %d/%d", tile, seed, f)
				}
			}
			if exit != 1 || stairs != 1 {
				t.Fatalf("seed %d floor %d exits %d stairs %d", seed, f, exit, stairs)
			}
			for p := range m.Packs {
				if !seen[p] {
					t.Fatal("unreachable pack", seed, f, p, m.Grid[p.Y][p.X])
				}
			}
		}
	}
}
