package main

import "testing"

func TestPaladinTurns(t *testing.T) {
	for branch := 1; branch <= 2; branch++ {
		found := false
		for seed := int64(1); seed <= 200 && !found; seed++ {
			m, mob := combatSample(seed)
			p := m.Party[0]
			p.Class = ClassPaladin
			p.Level = 2
			p.Specialty = branch
			p.HP = 60
			p.MaxHP = 60
			p.MP = 10
			for _, h := range m.Party[1:] {
				h.HP = 20
				h.MaxHP = 80
				h.Role.CanGuard = false
			}
			p.Role.CanGuard = false
			if branch == 1 {
				mob.Atk = 55
			} else {
				mob.Atk = 1
				for _, h := range m.Party[1:] {
					h.IsDowned = true
				}
			}
			m.executeCombatTurn()
			for _, e := range m.History {
				if e.Kind != p.path() || e.Amount >= 0 {
					continue
				}
				found = true
				if branch == 1 && (p.HP >= 60 || p.HP < 1) || branch == 2 && (p.MP != 8 || mob.HP >= 70 || e.Source != -1) {
					t.Fatal(e)
				}
			}
		}
		if !found {
			t.Fatal("no real turn", branch)
		}
	}
}

func TestPaths(t *testing.T) {
	seen := map[string]bool{}
	for _, job := range AllClasses {
		for b := 1; b <= 2; b++ {
			m, a := combatSample(43)
			h, v := m.Party[0], m.Party[1]
			h.Class = job
			h.Specialty = b
			h.Level = 2
			h.MP = 6
			h.MaxMP = 20
			h.MaxHP = 60
			h.HP = 60
			v.HP = 8
			v.MaxHP = 80
			v.MP = 0
			v.MaxMP = 20
			v.Stress = 40
			v.Affliction = AfflictionParanoid
			a.HP = 24
			a.Affix = AffixVampiric
			name := h.path()
			if seen[name] || name == "" {
				t.Fatal(name)
			}
			seen[name] = true
			t.Run(name, func(t *testing.T) {
				other := *a
				other.ID = 2
				m.Combat.Pack.Members = append(m.Combat.Pack.Members, &other)
				m.beginTrace(m.Combat, TurnOrderEntry{HeroRef: h})
				fail := func(ok bool) {
					t.Helper()
					if !ok {
						t.Fatal(name, m.History)
					}
				}
				switch name {
				case "Хранитель":
					fail(m.shareHit(v, 12) == 8 && h.HP == 56)
				case "Воздаяние":
					m.reaction(h, a, true)
					fail(a.HP < 24 && h.MP == 4)
				case "Бастион":
					fail(m.shareHit(v, 12) == 9 && h.MP == 5)
				case "Таран":
					m.Combat.Charged = true
					m.pathHit(h, a)
					fail(!m.Combat.Charged && h.MP == 4)
					m.Combat.Charged = true
					m.pathHit(h, a)
					fail(m.Combat.Charged)
				case "Дуэлянт":
					m.pathHit(h, a)
					fail(a.HP == 24)
					m.pathHit(h, a)
					fail(a.HP < 24)
				case "Снайпер", "Разрушитель":
					m.pathHit(h, a)
					n := a.Exposed
					fail(n >= 3)
					v.Specialty = 0
					m.pathHit(v, a)
					fail(a.HP == 24-n && a.Exposed == 0)
				case "Охотник":
					m.pathHit(h, a)
					fail(a.HP < 24)
				case "Диверсант":
					m.pathHit(h, a)
					fail(m.slowStrike(a, v, 12) == 8 && !a.Snared)
				case "Ловчий":
					fail(m.slowStrike(a, v, 12) == 8)
				case "Наставник":
					m.pathStart(h)
					fail(v.Stress == 28 && v.Affliction == AfflictionNone)
				case "Шквал":
					m.reaction(h, a, false)
					fail(a.HP < 24)
				case "Мороз":
					m.pathHit(h, a)
					m.tickMonsterStatuses(a)
					fail(a.ChillWeak)
				case "Гроза":
					m.pathHit(h, a)
					fail(other.HP < 24)
				case "Кровавый обет":
					m.pathStart(h)
					fail(h.HP == 57 && h.MP == 10)
				case "Печать тени":
					m.pathHit(h, a)
					m.applyAffixOnHit(a, v, 20)
					fail(a.HP == 24 && !a.Sealed)
				case "Целитель":
					m.pathStart(h)
					fail(v.HP == 14)
				case "Оберег":
					a.Affix = AffixPoison
					m.applyAffixOnHit(a, v, 7)
					fail(v.PoisonTurns == 0 && h.MP == 4)
					m.applyAffixOnHit(a, v, 7)
					fail(v.PoisonTurns > 0)
				case "Марш":
					m.pathStart(h)
					fail(v.MP == 3 && h.MP == 5)
				case "Баллада":
					m.pathVictory()
					fail(v.Stress == 32)
				default:
					t.Fatal(name)
				}
				fail(len(m.History) > 0)
			})
		}
	}
	if len(seen) != 20 {
		t.Fatal(seen)
	}
}

func TestPathChoices(t *testing.T) {
	m, _ := combatSample(42)
	h := m.Party[0]
	h.Level = 1
	m.pickPath("path 0 2 0")
	if h.Planned != 0 {
		t.Fatal("combat")
	}
	m.Combat = nil
	m.pickPath("path 0 2 0")
	m.applyPlans()
	if h.Specialty != 0 || h.Planned != 2 {
		t.Fatal("early")
	}
	m.pickPath("path 0 0 0")
	h.Level = 2
	m.applyPlans()
	if h.Specialty != 0 {
		t.Fatal("deferred")
	}
	m.pickPath("path 0 1 0")
	m.pickPath("path 0 2 0")
	if h.Specialty != 1 {
		t.Fatal("outside guild")
	}
	m.InTown = true
	m.TownVisit = true
	m.TownPhase = TownPhaseGuild
	m.Gold = 49
	m.pickPath("path 0 2 0")
	m.pickPath("path 0 1 50")
	if h.Specialty != 2 || h.Retrains != 1 || m.Gold != 49 {
		t.Fatal("free/insufficient")
	}
	m.Gold = 51
	for _, cmd := range []string{"path 0 1 0", "path 0 1 50", "path 0 1 50"} {
		m.pickPath(cmd)
	}
	if h.Specialty != 1 || m.Gold != 1 || h.Retrains != 2 {
		t.Fatal("double charge")
	}
	path := t.TempDir() + "/save"
	m.Party[1].Planned = 2
	r := checkpoint(path, "{}", m, stream(42, 0), 42, -1, 0, 0, false, false)
	e, _ := recoverExp(path)
	if e == nil || e.World.Party[0].Specialty != 1 || e.World.Party[0].Retrains != 2 || e.World.Party[1].Planned != 2 {
		t.Fatal(r)
	}
}

// Exercise the entire turn dispatcher (including hit rolls, intent, trace and kills).
func TestEveryPathInTurn(t *testing.T) {
	for _, job := range AllClasses {
		for b := 1; b <= 2; b++ {
			name := paths[job][b-1].Name
			t.Run(name, func(t *testing.T) {
				for seed := int64(1); seed <= 300; seed++ {
					m, a := combatSample(seed)
					h, v := m.Party[0], m.Party[1]
					h.Class = job
					h.Specialty = b
					h.Level = 2
					h.MP = 10
					h.MaxMP = 40
					h.HP = 60
					h.MaxHP = 60
					v.HP = 20
					v.MaxHP = 100
					v.MP = 0
					v.MaxMP = 30
					v.Stress = 40
					v.Affliction = AfflictionParanoid
					for _, member := range m.Party {
						member.Role.CanGuard = false
					}
					c := m.Combat
					a.HP = 200
					a.MaxHP = 1000
					a.Atk = 42
					a.Affix = AffixVampiric
					switch name {
					case "Воздаяние", "Шквал":
						a.Atk = 1
						for _, ally := range m.Party[1:] {
							ally.IsDowned = true
						}
					case "Бастион", "Хранитель", "Ловчий", "Оберег":
						a.Affix = AffixPoison
					default:
						c.TurnIdx = 1
						c.Cmd.Kind = CmdStrike
						c.Focus = a
						if name == "Таран" {
							c.Charged = true
							c.Pack.IsMiniBoss = true
						}
						if name == "Баллада" {
							a.HP = 1
						}
						if name == "Дуэлянт" {
							c.LastVictim[0] = a.ID + 1
						}
						if name == "Гроза" {
							other := *a
							other.ID = 2
							c.Pack.Members = append(c.Pack.Members, &other)
						}
					}
					m.executeCombatTurn()
					for _, ev := range m.History {
						if ev.Kind == name {
							return
						}
					}
				}
				t.Fatal("no proc recorded")
			})
		}
	}
}
