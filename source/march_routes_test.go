package main

import (
	"math/rand"
	"strings"
	"testing"
)

// Two corridors to the stairs. The lower corridor crosses a patrol room.
// The upper one costs four extra steps.
func patrolFloor() (Model, *MonsterPack) {
	m := cryptFloor(42, 1)
	m.ManualMode = false
	m.CurrentQuest = AutoQuest{}
	m.Tactics = DefaultTactics()
	m.Crossing.Passed = true
	m.MapWidth, m.MapHeight = 7, 4
	m.Grid = make([][]Tile, 4)
	m.Explored = make([][]bool, 4)
	for y := range m.Grid {
		m.Grid[y] = make([]Tile, 7)
		m.Explored[y] = make([]bool, 7)
		for x := range m.Grid[y] {
			m.Grid[y][x] = TileFloor
			if y == 1 && x > 0 && x < 6 || y == 3 && x != 3 {
				m.Grid[y][x] = TileWall
			}
			m.Explored[y][x] = true
		}
	}
	m.PartyPos = Point{0, 2}
	m.Grid[2][6] = TileStairs
	p := &MonsterPack{Members: []*Monster{{HP: 50, Atk: 5}}, Home: Point{3, 3}, Area: RoomArea{2, 2, 3, 2}, RepelledParty: true}
	m.Packs = map[Point]*MonsterPack{p.Home: p}
	return m, p
}

func TestRememberedPatrol(t *testing.T) {
	m, p := patrolFloor()
	check := func(want Point) {
		t.Helper()
		if got := m.findNextStep(); got != want {
			t.Fatal(got, want)
		}
	}
	direct, around := Point{1, 2}, Point{0, 1}
	check(around)
	if len(m.FieldNotes) != 1 || !strings.Contains(m.FieldNotes[0].Line, "Помню") {
		t.Fatal(m.FieldNotes)
	}
	m.Tactics = profile(2)
	check(direct)
	m.Tactics = profile(0)
	check(around)
	m.Tactics.ClassicPilot = true
	check(direct)
	m.Tactics = DefaultTactics()
	m.Grid[0][3] = TileWall
	check(direct)
	m.Grid[0][3] = TileFloor
	m.Grid[2][6] = TileChest
	m.CurrentQuest = AutoQuest{Type: QuestOpenChests}
	if step, ok := m.marchRoutes(dungeonBFSDirections[:]).nearbyErrand(); !ok || step != direct {
		t.Fatal("errand exceeded eight steps", step, ok)
	}
	m.Grid[2][6] = TileStairs
	m.CurrentQuest = AutoQuest{}
	m.Explored[3][3] = false
	check(direct)
	m.Explored[3][3] = true
	p.IsBoss = true
	check(direct)
	p.IsBoss = false
	p.Members[0].IsDead = true
	check(direct)
}

func TestPatrolMovementAndRecovery(t *testing.T) {
	m, p := patrolFloor()
	p.RepelledParty = false
	p.Members[0].Atk = 50
	h := m.Party[0]
	h.MaxHP, h.HP = 100, 20
	if step := m.findNextStep(); step != (Point{0, 1}) || m.PilotWithdraw {
		t.Fatal(step, m.PilotWithdraw)
	}
	h.HP = h.MaxHP
	if len(m.marchRoutes(nil).danger) != 0 {
		t.Fatal("risk persisted after healing")
	}
	p.RepelledParty = true
	p.Area = RoomArea{0, 0, 7, 4}
	m.movePack(p.Home, Point{6, 0}, p)
	risk := m.marchRoutes(nil).danger
	if risk[Point{0, 2}] != 0 || risk[Point{6, 0}] != priorRetreat {
		t.Fatal("stale patrol zone")
	}
	p.Chasing = true
	if m.marchRoutes(nil).danger[Point{0, 2}] != priorRetreat {
		t.Fatal("missed pursuit")
	}
}

func TestRetreatMemorySaved(t *testing.T) {
	d := stream(91, 0)
	m := initialModelWithRNG(rand.New(d), TownLegacy{}, nil)
	m.State = StatePlaying
	m.InTown = false
	for pos, p := range m.Packs {
		m.startCombat(pos, p)
		m.forceRetreatToTown(RetreatLowHP)
		if !p.RepelledParty || !m.InTown {
			t.Fatal("missing retreat")
		}
		path := t.TempDir() + "/patrol"
		if r := checkpoint(path, "{}", m, d, 91, -1, 0, 0, false, false); r["ok"] != true {
			t.Fatal(r)
		}
		e, err := readExp(path)
		if err != nil {
			t.Fatal(err)
		}
		w := &e.World
		st := w.VisitedFloors[m.Floor]
		w.restoreFloorState(st)
		if !w.Packs[pos].RepelledParty {
			t.Fatal("lost prior encounter")
		}
		w.Packs[pos].RepelledParty = false
		if !st.Packs[pos].RepelledParty {
			t.Fatal("snapshot mutated")
		}
		return
	}
	t.Fatal("no pack")
}

func TestRememberedHunt(t *testing.T) {
	m, p := patrolFloor()
	for _, h := range m.Party {
		h.Weapon, h.Head, h.Chest, h.Legs = &EquipItem{}, &EquipItem{}, &EquipItem{}, &EquipItem{}
	}
	p.Members[0].Type = MobGoblin
	m.CurrentQuest = AutoQuest{Type: QuestHuntMonster, TargetMob: MobGoblin, TargetCount: 1}
	if step := m.findNextStep(); step != (Point{1, 2}) {
		t.Fatal("skipped contract", step)
	}
	m.CurrentQuest.TargetMob = MobRat
	if step := m.findNextStep(); step != (Point{0, 1}) {
		t.Fatal("unnecessary fight", step)
	}
	m.CurrentQuest.Type = QuestPurgeBiome
	if step := m.findNextStep(); step != (Point{1, 2}) {
		t.Fatal("skipped purge", step)
	}
}
