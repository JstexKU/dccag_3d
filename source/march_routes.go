package main

type routeDanger uint8

const (
	threatToWounded routeDanger = 1 << iota
	priorRetreat
)

// Rebuild once per decision. Memory belongs to the pack; the current patrol
// zone must not reveal a pack that has moved back into the fog.
type marchRoutes struct {
	world  *Model
	dirs   []Point
	danger map[Point]routeDanger
}

func (m *Model) marchRoutes(dirs []Point) marchRoutes {
	r := marchRoutes{world: m, dirs: dirs}
	if !m.adaptive() {
		return r
	}
	for pos, pack := range m.Packs {
		if !m.Explored[pos.Y][pos.X] || pack == nil || pack.LivingCount() == 0 {
			continue
		}
		risk := threatToWounded
		if pack.RepelledParty {
			risk = priorRetreat
		} else if m.exposedToPack(pack) == nil {
			continue
		}
		if r.danger == nil {
			r.danger = make(map[Point]routeDanger)
		}
		r.danger[pos] |= risk
		if pack.IsBoss {
			continue
		}
		radius := packSightRadius
		if pack.Chasing {
			radius = packLoseRadius
		}
		for y := max(0, pos.Y-radius); y <= min(m.MapHeight-1, pos.Y+radius); y++ {
			for x := max(0, pos.X-radius); x <= min(m.MapWidth-1, pos.X+radius); x++ {
				p := Point{x, y}
				if m.Explored[y][x] && pack.inArea(p) {
					r.danger[p] |= risk
				}
			}
		}
	}
	return r
}

// Compare against a reachable baseline. No enemy can make an objective
// unreachable just because the party remembers losing to it.
func (r marchRoutes) find(rules routeRules, target func(Point, Tile) bool) (Point, bool) {
	m := r.world
	rules.danger = r.danger
	path := m.searchDungeon(r.dirs, rules, target)
	if path.risk == 0 {
		return path.step, path.distance > 0
	}
	extra := 6
	if m.Tactics.RetreatHPPct >= 50 {
		extra = 12
	} else if m.Tactics.RetreatHPPct <= 20 {
		extra = 2
	}
	if rules.limit == 0 || path.distance+extra < rules.limit {
		rules.limit = path.distance + extra
	}
	rules.avoidDanger = true
	detour := m.searchDungeon(r.dirs, rules, target)
	if detour.distance == 0 || detour.step == path.step {
		return path.step, true
	}
	if path.risk&priorRetreat != 0 {
		m.tell(m.speaker(2), "Обход", "Помню эту стаю. Свернём здесь.", "В прошлый раз пришлось отступить. Есть путь в обход.")
	} else {
		m.tell(m.speaker(2), "Обход", "Раненым туда нельзя. Идём в обход.", "Удар одного из врагов может вывести бойца из строя.")
	}
	return detour.step, true
}

// A remembered pack is still a valid hunt if a living member can give credit.
func (q AutoQuest) hunts(pack *MonsterPack) bool {
	if q.Completed {
		return false
	}
	for _, mob := range pack.Members {
		if mob.IsDead || mob.HP <= 0 {
			continue
		}
		switch q.Type {
		case QuestHuntMonster:
			if q.TargetMob != "" && mob.Type == q.TargetMob {
				return true
			}
		case QuestHuntMiniBoss:
			if pack.IsMiniBoss && mob.ID == 1 {
				return true
			}
		case QuestHuntBoss:
			if mob.Type == MobDragon {
				return true
			}
		case QuestAffixBounty:
			if mob.Affix != "" && mob.Affix != AffixNone {
				return true
			}
		}
	}
	return false
}
