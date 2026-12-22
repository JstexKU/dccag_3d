package main

import "testing"

func TestBranches(t *testing.T) {
	for _, floor := range []int{1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11} {
		for seed := 1; seed <= 100; seed++ {
			m := initialModelWithRNG(newSessionRNG(int64(seed)), TownLegacy{}, nil)
			m.VisitedFloors = nil
			m.CurrentQuest = AutoQuest{Type: QuestFindRelic, TargetCount: 1}
			m.Floor = floor
			m.initDungeonForFloor(floor)
			m.State = StatePlaying
			m.ManualMode = false
			m.InTown = false
			c := m.Crossing
			if m.Grid[c.Fire.Y][c.Fire.X] != TileHearth || m.Grid[c.Cache.Y][c.Cache.X] != TileWall {
				t.Fatal("unsealed cache")
			}
			for _, choice := range []int{1, 2} {
				m.restoreFloorState(m.VisitedFloors[floor])
				m.PartyPos = c.Fork
				m.Crossing.Selected = choice
				n := 0
				for !m.Crossing.Passed && n < 60 {
					p, ok := m.approachStep()
					if !ok || manhattan(p, m.PartyPos) != 1 || m.Grid[p.Y][p.X] == TileWall {
						t.Fatal(seed, floor, choice, p, m.PartyPos)
					}
					m.moveTo(p)
					if m.Site != "" {
						if m.Site != "cache" || p != c.Cache || choice != 2 {
							t.Fatal("unexpected site", p, m.Site)
						}
						m.chooseSite("tick")
						if m.Site != "" || m.Grid[p.Y][p.X] != TileFloor {
							t.Fatal("cache not resolved")
						}
					}
					n++
				}
				if !m.Crossing.Passed || m.Crossing.Found != (choice == 2) || m.Grid[c.Seal.Y][c.Seal.X] != TileFloor || (choice == 1 && n != 16) || (choice == 2 && n != 22+2*absInt(c.Offset)) {
					t.Fatal(seed, floor, choice, n, m.Crossing)
				}
			}
		}
		t.Log("100 pairs passed", floor)
	}
}
