package main

import "testing"

func TestKnownRouteAroundFog(t *testing.T) {
	m := Model{MapWidth: 3, MapHeight: 2, PartyPos: Point{0, 0},
		Grid:     [][]Tile{{TileFloor, TileFloor, TileExit}, {TileFloor, TileFloor, TileFloor}},
		Explored: [][]bool{{true, false, true}, {true, true, true}}}
	exit := func(_ Point, tile Tile) bool { return tile == TileExit }
	for _, hidden := range []Tile{TileFloor, TileWall, TileExit} {
		m.Grid[0][1] = hidden
		if d, ok := m.nearestDungeonDistance(exit); !ok || d != 4 {
			t.Fatal(hidden, d, ok)
		}
		if p, ok := m.findEmergencyStep(TileExit); !ok || p != (Point{0, 1}) {
			t.Fatal(hidden, p, ok)
		}
	}
	m.Grid[0][1] = TileFloor
	m.Explored[0][1] = true
	if d, ok := m.nearestDungeonDistance(exit); !ok || d != 2 {
		t.Fatal(d, ok)
	}
}

func TestFogDoesNotSteerPilot(t *testing.T) {
	for _, classic := range []bool{false, true} {
		for _, hidden := range []Tile{TileWall, TileStairs, TileFloor} {
			m := cryptFloor(42, 1)
			m.ManualMode = false
			m.Tactics.ClassicPilot = classic
			m.Crossing.Passed = true
			m.CurrentQuest = AutoQuest{Type: QuestPurgeBiome}
			m.Packs = map[Point]*MonsterPack{}
			m.MapWidth, m.MapHeight = 7, 1
			m.PartyPos = Point{3, 0}
			m.Grid = [][]Tile{{hidden, TileFloor, TileFloor, TileFloor, TileFloor, TileFloor, TileWall}}
			m.Explored = [][]bool{{false, true, true, true, true, true, false}}
			if hidden == TileFloor {
				m.Packs[Point{0, 0}] = &MonsterPack{Members: []*Monster{{}}}
			}
			if m.explorationRatio() != 5.0/7 {
				t.Fatal(m.explorationRatio())
			}
			if p := m.findNextStep(); p != (Point{4, 0}) {
				t.Fatal(classic, hidden, p)
			}
			// Emergency search uses left before right, regardless of hidden stairs.
			m.Grid[0][0], m.Grid[0][6] = TileWall, hidden
			if p, ok := m.findEmergencyStep(TileStairs); !ok || p != (Point{2, 0}) {
				t.Fatal(hidden, p, ok)
			}
			m.Grid[0][0], m.Grid[0][6] = hidden, TileWall
			m.Training = true
			m.MaxFloor = 20
			if m.trainingFinished() {
				t.Fatal("unexplored route", hidden)
			}
			m.Explored[0][0], m.Explored[0][6] = true, true
			if m.trainingFinished() != (hidden != TileFloor) {
				t.Fatal("known pack", hidden)
			}
			if pack := m.Packs[Point{0, 0}]; pack != nil {
				pack.Members[0].IsDead = true
				if !m.trainingFinished() {
					t.Fatal("defeated pack")
				}
			}
		}
	}
}
