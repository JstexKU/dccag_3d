package main

import "testing"

func TestCampCostAndSave(t *testing.T) {
	m := cryptFloor(5, 1)
	m.Packs = map[Point]*MonsterPack{}
	m.provisions = 2
	steps := m.Stats.TotalSteps
	m.manualCamp()
	if m.provisions != 2 || m.Stats.TotalSteps != steps {
		t.Fatal("camp outside hearth")
	}
	m.PartyPos = m.Crossing.Fire
	m.Explored[m.PartyPos.Y][m.PartyPos.X] = true
	m.Packs[m.PartyPos] = &MonsterPack{}
	m.manualCamp()
	if m.provisions != 2 || m.Stats.TotalSteps != steps {
		t.Fatal("camp near enemies")
	}
	delete(m.Packs, m.PartyPos)
	h := m.Party[0]
	h.HP = 1
	h.Stress = 80
	m.manualCamp()
	if m.provisions != 1 || m.Stats.TotalSteps != steps+campTurns || h.HP <= 1 || h.Stress >= 80 {
		t.Fatal("paid rest")
	}
	path := t.TempDir() + "/slot"
	if r := checkpoint(path, "{}", m, stream(5, 0), 5, -1, m.provisions, 1, false, false); r["ok"] != true {
		t.Fatal(r)
	}
	e, err := readExp(path)
	if err != nil {
		t.Fatal(err)
	}
	w := &e.World
	w.Stats.TotalSteps += 100
	w.ManualMode = false
	w.Party[0].Stress = 90
	if w.provisions != 1 || w.campBlock() == "" || w.stepCamp() {
		t.Fatal("camp reset")
	}
	w.InTown = true
	w.departFromTown(departurePlan{Floor: 1})
	if len(w.UsedCamps) != 0 || w.provisions != 1 {
		t.Fatal("new outing")
	}
}

func TestCampAuto(t *testing.T) {
	m := cryptFloor(5, 1)
	m.ManualMode = false
	m.Tactics = profile(1)
	m.Packs = map[Point]*MonsterPack{}
	m.PartyPos = m.Crossing.Fire
	m.Party[0].Stress = 88
	m.crossTile(m.PartyPos)
	if m.RestTurnsLeft != 0 || m.stepCamp() {
		t.Fatal("free rest")
	}
	m.provisions = 2
	if !m.stepCamp() || m.provisions != 1 {
		t.Fatal("auto camp")
	}
	for m.stepRest() {
	}
	m.ManualMode = true
	m.manualCamp()
	if m.provisions != 1 || m.Party[0].Stress >= 88 {
		t.Fatal("repeat camp or no recovery")
	}
}

func TestCampBudget(t *testing.T) {
	for _, reserve := range []int{41, 40} {
		m := cryptFloor(5, 1)
		m.ManualMode = false
		m.InTown = true
		m.Gold = 50
		m.Tactics.Reserve = reserve
		m.departFromTown(departurePlan{Floor: 1})
		if m.provisions != 41-reserve || m.Gold != 50-10*m.provisions {
			t.Fatal(reserve, m.provisions, m.Gold)
		}
	}
}

func TestCampDetour(t *testing.T) {
	m := cryptFloor(5, 1)
	m.ManualMode = false
	m.Tactics = profile(1)
	m.Packs = map[Point]*MonsterPack{}
	m.Party[0].Stress = 88
	m.provisions = 1
	for y := range m.Explored {
		clear(m.Explored[y])
	}
	for y, row := range m.Grid {
		for x, tile := range row {
			if tile != TileHearth || x <= wingWidth || row[x-1] != TileFloor {
				continue
			}
			m.PartyPos = Point{x - 1, y}
			m.Explored[y][x-1] = true
			m.Explored[y][x] = true
			if step := m.planMarch(RetreatNone); step != (Point{x, y}) {
				t.Fatal("missed nearby hearth", step)
			}
			m.moveTo(Point{x, y})
			if !m.stepCamp() {
				t.Fatal("did not camp after detour")
			}
			return
		}
	}
	t.Fatal("no field hearth")
}
