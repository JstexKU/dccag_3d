package main

import "testing"

func cryptFloor(seed int64, floor int) Model {
	m := initialModelWithRNG(newSessionRNG(seed), TownLegacy{}, nil)
	m.VisitedFloors = nil
	m.Floor = floor
	m.initDungeonForFloor(floor)
	m.State = StatePlaying
	m.ManualMode = true
	m.InTown = false
	return m
}

func TestCryptLayouts(t *testing.T) {
	for floor := 1; floor <= 11; floor++ {
		for seed := int64(1); seed <= 25; seed++ {
			m := cryptFloor(seed, floor)
			for i, u := range m.Crossing.Crypts {
				if u.Door.X == 0 {
					t.Fatal("missing", seed, floor, i)
				}
				m.PartyPos = u.cell(-1, 0)
				m.revealFog()
				if m.mapMark(u.Door) != '%' || m.mapMark(u.cell(2, 0)) != ' ' || m.nearby().kind != "wall" {
					t.Fatal(seed, floor, i, "discovery")
				}
				if len(m.interact(true)) == 0 || m.Crossing.Crypts[i].Open {
					t.Fatal("free breach")
				}
				m.Vigil.Ash = 1
				m.interact(true)
				if m.Vigil.Ash != 0 || m.mapMark(u.cell(2, 0)) != 'V' {
					t.Fatal("blocked", i, seed, floor)
				}
				for _, step := range []Point{u.Door, u.cell(1, 0)} {
					if manhattan(m.PartyPos, step) != 1 || m.Grid[step.Y][step.X] != TileFloor {
						t.Fatal("inaccessible")
					}
					m.moveTo(step)
				}
				if m.nearby().kind != "votive" || m.interact(i%2 == 0) == "" || m.interact(false) != "" {
					t.Fatal("one choice", i)
				}
				for z := 0; z <= 4; z++ {
					for _, off := range []int{-2, 2} {
						if p := u.cell(z, off); m.Grid[p.Y][p.X] != TileWall {
							t.Fatal("shortcut")
						}
					}
				}
			}
			m.saveCurrentFloorState()
			m.Crossing = Crossing{}
			m.restoreFloorState(m.VisitedFloors[floor])
			if m.Crossing.Wards != 2 || m.City.Cargo[floor-1] != (Goods{Ore: 4, Relics: 2}) {
				t.Fatal("lost reward", floor, seed)
			}
			for _, u := range m.Crossing.Crypts {
				if !u.Taken || !u.Open || !u.Found || m.mapMark(u.cell(2, 0)) == 'V' {
					t.Fatal("duplicated reward")
				}
			}
		}
	}
}

func TestKegAndCover(t *testing.T) {
	m := cryptFloor(42, 1)
	p := Point{5, m.PartyPos.Y}
	m.Grid[p.Y][p.X] = TileBarrel
	m.Packs = make(map[Point]*MonsterPack)
	q := Point{6, m.PartyPos.Y}
	a := &Monster{HP: 30, MaxHP: 30}
	m.Packs[q] = &MonsterPack{Members: []*Monster{a}}
	m.Grid[p.Y][p.X] = TileWall
	if m.mapMark(q) == '!' || m.clearRay(m.PartyPos, q) {
		t.Fatal("saw through wall")
	}
	m.Grid[p.Y][p.X] = TileBarrel
	if m.mapMark(q) != '!' || m.nearby().kind != "keg" || m.blast(p, false) != 1 {
		t.Fatal("no preview", m.PartyPos, m.nearby(), m.blast(p, false))
	}
	m.ManualMode = false
	if m.interact(true) != "" || m.Vigil.Ash != 0 || a.HP != 30 {
		t.Fatal("passive interaction")
	}
	m.ManualMode = true
	m.interact(false)
	if a.HP != 20 || m.Stats.BarrelsBlown != 1 || m.interact(false) != "" {
		t.Fatal("explosion")
	}
	m.Grid[p.Y][p.X] = TileBarrel
	m.interact(true)
	if m.Vigil.Ash != 1 || m.Stats.BarrelsBlown != 1 || a.HP != 20 || m.interact(true) != "" {
		t.Fatal("dismantle")
	}
}

func TestVotiveWards(t *testing.T) {
	for i := 1; i <= 11; i++ {
		m, lord := summon(t, i)
		m.Crossing.Wards = 1
		c := m.Combat
		c.Marked = 0
		c.Flanks = 0
		m.sweep(lord)
		c.Flanks = 6
		c.Rite.Second = true
		m.Party[1].IsGuarding = true
		m.Party[2].IsGuarding = true
		m.sweep(lord)
		if m.Crossing.Wards != 1 {
			t.Fatal("wasted ward", i)
		}
		m.Party[1].IsGuarding = false
		m.Party[2].IsGuarding = false
		h := m.Party[2]
		hp, mp, stress := h.HP, h.MP, h.Stress
		m.sweep(lord)
		if m.Crossing.Wards != 0 || h.HP != hp || h.MP != mp || h.Stress != stress {
			t.Fatal("leaking wave", i)
		}
		m.sweep(lord)
		if h.HP >= hp {
			t.Fatal("infinite protection", i)
		}
	}
}
