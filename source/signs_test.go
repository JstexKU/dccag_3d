package main

import "testing"

func TestRegionalCounters(t *testing.T) {
	if len(regions) != biomeCount || len(gifts) != len(AllRaces) {
		t.Fatal("guide length")
	}
	for i, biome := range biomeTable {
		m, a := combatSample(42)
		m.Floor = i + 1
		h := m.Party[0]
		h.Race, h.Class, h.Weapon = RaceHuman, ClassRogue, nil
		h.MP, h.MaxMP = 10, 30
		m.Combat.Awakened[0] = true
		hit := func() int { return m.regionHit(a, h, 20) }
		strike := func() int { return m.signedHit(h, a, 20, "strike") }
		skill := func() int { return m.signedHit(h, a, 20, "skill") }
		check := func(ok bool) {
			t.Helper()
			if !ok {
				t.Fatal(i+1, biome.Name)
			}
		}
		check(regions[biome.Name].Rule != "")
		switch biome.Name {
		case BiomeCatacombs:
			check(hit() == 25)
			a.ChillWeak = true
			check(hit() == 20)
		case BiomeGrotto:
			hit()
			check(h.MP == 8)
			a.ChilledTurns = 3
			m.tickMonsterStatuses(a)
			hit()
			check(h.MP == 8 && strike() == 26)
		case BiomeInferno:
			hit()
			check(h.Stress > 0)
			old := h.Stress
			h.Race = RaceDragonkin
			hit()
			check(old == h.Stress && skill() == 25)
		case BiomeCrystal:
			check(hit() == 25 && strike() == 10 && hit() == 20)
			a.HP = a.MaxHP
			check(skill() == 20)
		case BiomeDeadwood:
			v := m.Party[1]
			v.HP = 1
			check(m.regionalTarget(a, h) == v)
			a.PoisonTurns = 1
			check(m.regionalTarget(a, h) == h && hit() == 15)
		case BiomeFungal:
			a.HP = 60
			a.PoisonTurns = 3
			a.PoisonDmg = 3
			hit()
			check(a.HP == 63)
			h.Class = ClassMage
			check(strike() == 20+2*(8+h.Level+6) && a.PoisonTurns == 0)
		case BiomeArchives:
			hit()
			strike()
			check(h.MP == 9)
		case BiomeMines:
			hit()
			check(a.Carpace && strike() == 14 && !a.Carpace && strike() == 20)
			hit()
			h.Class = ClassTank
			check(strike() == 20 && !a.Carpace)
		case BiomeSanctuary:
			a.HP = 45
			hit()
			check(a.HP == 51)
			a.ChillWeak = true
			hit()
			check(a.HP == 51)
		case BiomeAstral:
			check(skill() == 27 && strike() == 20 && hit() == 20)
			m.Combat.Round = 2
			check(strike() == 27 && hit() == 24)
		case BiomeAbyss:
			m.Combat.Round = 12
			check(hit() == 32)
			h.Class = ClassWarrior
			a.ChilledTurns = 2
			strike()
			check(hit() == 10 && hit() == 20)
			m.Combat.Round++
			check(hit() == 32)
		default:
			t.Fatal("untested region", i)
		}
	}
}

func TestFirstBlowAndChains(t *testing.T) {
	for _, r := range AllRaces {
		m, a := combatSample(42)
		h := m.Party[0]
		h.Race = r
		h.HP = 10
		h.MP = 0
		h.MaxMP = 20
		h.Weapon = nil
		if gifts[r].Name == "" {
			t.Fatal("missing gift", r)
		}
		m.signedHit(h, a, 5, "strike")
		switch r {
		case RaceDwarf:
			if a.HP != 60 {
				t.Fatal("hammer")
			}
		case RaceDragonkin:
			if a.HP != 62 {
				t.Fatal("breath")
			}
		case RaceHuman:
			if h.MP != 3 {
				t.Fatal("cry")
			}
		case RaceDemonkin:
			if h.HP != 16 {
				t.Fatal("harvest")
			}
		case RaceOlongr:
			if !a.Dulled {
				t.Fatal("stone")
			}
		case RaceBeastman, RaceElf:
			ally := m.Party[1]
			ally.Race = RaceHuman
			ally.Class = ClassWarrior
			ally.Weapon = nil
			expected := "shatter"
			if r == RaceBeastman {
				ally.Class = ClassMage
				expected = "blast"
			}
			if comboFor(ally, a) != expected {
				t.Fatal("missing preview", r)
			}
			m.beginTrace(m.Combat, TurnOrderEntry{Type: CombatantHero, HeroRef: ally})
			m.signedHit(ally, a, 4, "skill")
			if comboFor(ally, a) != "" || m.History[len(m.History)-1].Kind != expected || a.PoisonBy != nil {
				t.Fatal("chain not consumed", r)
			}
		}
		b := &Monster{HP: 50}
		m.signedHit(h, b, 5, "skill")
		if b.HP != 45 || b.Dulled || b.PoisonTurns != 0 || b.ChilledTurns != 0 || (r == RaceHuman && h.MP != 3) || (r == RaceDemonkin && h.HP != 16) {
			t.Fatal("double activation", r)
		}
	}
}

func TestSiteTransactions(t *testing.T) {
	m, _ := combatSample(42)
	m.Combat = nil
	m.Packs = nil
	m.InTown = false
	p := m.PartyPos
	open := func(tile Tile) {
		m.Grid[p.Y][p.X] = tile
		m.discoverSite(p)
		if m.Site == "" {
			t.Fatal("site missing")
		}
		m.chooseSite("tick")
		m.chooseSite("site 9")
		if m.Grid[p.Y][p.X] != tile || m.Site == "" {
			t.Fatal("accepted invalid command")
		}
	}
	open(TileAltar)
	m.chooseSite("site 3")
	if m.Site == "" || m.Shroud != 0 {
		t.Fatal("unpaid shroud")
	}
	m.chooseSite("offer 0")
	h := m.Party[0]
	h.HP = 15
	m.chooseSite("site 2")
	if h.HP != 15 || m.Site == "" {
		t.Fatal("lethal sacrifice")
	}
	h.HP = 30
	atk := h.BaseAtk
	m.chooseSite("site 2")
	m.chooseSite("site 2")
	if h.HP != 15 || h.BaseAtk != atk+3 || m.Stats.AltarsUsed != 1 {
		t.Fatal("blood price")
	}
	open(TileAltar)
	h.Stress = 18
	m.chooseSite("site 1")
	if h.Stress != 6 {
		t.Fatal("prayer")
	}
	open(TileCoffer)
	m.chooseSite("site 2")
	open(TileAltar)
	m.chooseSite("site 3")
	if m.Shroud != 3 || m.Vigil.Ash != 0 {
		t.Fatal("shroud")
	}
	open(TileTrappedChest)
	m.chooseSite("site 3")
	if m.Site == "" {
		t.Fatal("unpaid disarm")
	}
	m.Vigil.Ash = 1
	m.chooseSite("site 3")
	if m.Vigil.Ash != 0 || m.Stats.TrapsDisarmed != 1 || m.Grid[p.Y][p.X] != TileFloor {
		t.Fatal("trap")
	}
	open(TileTrappedChest)
	m.CurrentQuest = AutoQuest{Type: QuestDisarmTraps, TargetCount: 2}
	m.chooseSite("site 1")
	if m.CurrentQuest.Current != 1 || m.Stats.TrapsDisarmed != 2 {
		t.Fatal("safe disarm")
	}
	open(TileCoffer)
	m.Bag = make([]EquipItem, m.currentBagCapacity())
	m.chooseSite("site 1")
	if m.Site == "" {
		t.Fatal("lost cache")
	}
	m.ManualMode = false
	m.chooseSite("tick")
	if m.Site != "" || m.Vigil.Ash != 2 {
		t.Fatal("full bag autopilot")
	}
}
