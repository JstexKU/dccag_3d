package main

import (
	"math/rand"
	"testing"
)

func TestStreetFormation(t *testing.T) {
	town := generateTownWithRNG(rand.New(rand.NewSource(42)))
	checked := 0
	for y, row := range town.Cells {
		for x, c := range row {
			if c.Block || c.Door {
				continue
			}
			at := Point{x, y}
			line := town.formation(at)
			seen := map[Point]bool{}
			for i, p := range line {
				if !town.walkable(p) || town.doorAt(p) >= 0 || seen[p] || i > 0 && manhattan(line[i-1], p) != 1 {
					t.Fatal(at, line)
				}
				seen[p] = true
			}
			checked++
		}
	}
	t.Log("road cells", checked)
	for _, src := range town.Buildings {
		for _, dest := range town.Buildings {
			p := src.Front
			for steps := 0; p != dest.Door; steps++ {
				next, ok := town.pathStep(p, dest.Door)
				if steps > 160 || !ok || manhattan(p, next) != 1 || !town.walkable(next) {
					t.Fatal(src, dest, p)
				}
				p = next
			}
		}
	}
}
func TestAutoStreets(t *testing.T) {
	for phase := TownPhaseSellLoot; phase <= TownPhaseDepart; phase++ {
		m := pilotWorld()
		m.leaveBuilding(false)
		m.TownPhase = phase
		m.TownWalking = true
		for n := 0; n < 150 && !m.TownVisit; n++ {
			last := m.TownPos
			m.stepTownMap()
			if manhattan(last, m.TownPos) > 1 || !m.Town.walkable(m.TownPos) {
				t.Fatal("jump", phase)
			}
		}
		if !m.TownVisit || m.TownPhase != phase {
			t.Fatal(phase)
		}
		for n := 0; n < 100 && m.TownVisit; n++ {
			m.stepTownMap()
		}
		if m.TownVisit {
			t.Fatal("stuck", phase)
		}
	}
}
