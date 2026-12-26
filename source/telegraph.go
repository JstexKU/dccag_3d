package main

import "math/bits"

// Only an ordinary foe whose turn is next declares a target. The declaration
// uses the normal aggro roll once and survives pauses, menu input and saves.
func (m *Model) announceStrike() {
	c := m.Combat
	if c == nil || len(c.TurnQueue) == 0 || c.Aimer != 0 || m.isPartyWiped() {
		return
	}
	e := c.TurnQueue[c.TurnIdx%len(c.TurnQueue)]
	a := e.MonsterRef
	if a == nil || a.IsDead || a.HP <= 0 || c.telegraphs(a) {
		return
	}
	target := m.regionalTarget(a, m.SelectTarget())
	for i, h := range m.Party {
		if h == target {
			c.Aimer = a.ID
			c.Aim = i
			return
		}
	}
}

func (m *Model) strikeTarget(a *Monster) *Hero {
	c := m.Combat
	if c.Aimer == a.ID && c.Aimer > 0 {
		c.Aimer = 0
		if c.Aim >= 0 && c.Aim < len(m.Party) && m.Party[c.Aim].fit() {
			return m.Party[c.Aim]
		}
	}
	return m.regionalTarget(a, m.SelectTarget())
}

func (c *ActiveCombat) telegraphs(a *Monster) bool {
	return a.ID == 1 && threats[a.Type] != "" && (c.Pack.IsMiniBoss || c.Pack.IsBoss)
}

// Neighbours of each of the five fixed positions, in order of distance.
// The threatened ground is frozen at wind-up, even if the boss changes phase.
var nearSeats = [5][4]int{{3, 1, 4, 2}, {4, 2, 0, 3}, {1, 4, 0, 3}, {0, 4, 1, 2}, {1, 3, 2, 0}}

type pattern struct {
	name, effect string
	count        int
}

var waves = map[MonsterType]pattern{
	MobMiniExecutioner: {"Коса Палача", "Рассечение", 1},
	MobMiniReaver:      {"Пепельная буря", "Жар и потеря маны", 2},
	MobMiniColossus:    {"Обвал", "Удар по флангу", 1},
	MobMiniBoneblight:  {"Мёртвый хор", "Потеря маны", 2},
	MobMiniStalker:     {"Голод тени", "Похищение здоровья", 1},
	MobDragon:          {"Огненный веер", "Пламя и потеря маны", 2},
}

func (m *Model) chargeGround(a *Monster, i int) {
	c := m.Combat
	c.Flanks = 0
	c.Evacuated = false
	c.Raging = a.HP*2 <= a.MaxHP || c.Rite.Second
	n := waves[a.Type].count
	if a.Lord != 0 && c.Rite.Second {
		c.Rite.Hands = 0
		c.Rite.Chances = 0
		c.Rite.Broken = false
		n = lords[a.Lord-1].Radius + 1
	} else if c.Raging {
		n++
	}
	for _, slot := range nearSeats[i] {
		if !m.Party[slot].fit() {
			continue
		}
		c.Flanks |= 1 << slot
		n--
		if n == 0 {
			break
		}
	}
}

// A glancing wave cannot down an ally. Guarding stops it entirely.
// Resolve this separately from the main blow, which may miss or be evaded.
func (m *Model) sweep(a *Monster) {
	c := m.Combat
	// A broken wave or an entirely guarded flank costs no ward.
	protected := false
	for i, h := range m.Party {
		if c.Flanks&(1<<i) == 0 || i == c.Marked || !h.fit() {
			continue
		}
		if !protected && a.Lord != 0 && m.Crossing.Wards > 0 && !h.IsGuarding {
			m.Crossing.Wards--
			protected = true
		}
		if protected || h.IsGuarding {
			m.emitBattle(a.ID, -1-i, "shield", 0)
			continue
		}
		damage := max(2, h.MaxHP/12)
		mana, stress := 0, 0
		if a.Lord != 0 && c.Rite.Second {
			damage, mana, stress = m.lordWave(a, i, h)
		} else {
			switch a.Type {
			case MobMiniReaver:
				mana = 3
			case MobMiniColossus:
				damage += max(1, h.TotalDef()/6)
			case MobMiniBoneblight:
				mana = 6
				damage = 0
			case MobDragon:
				damage += 2
				mana = 4
			}
		}
		if m.countered() {
			damage = damage * 3 / 4
			mana = 0
			stress = 0
		}
		if stress > 0 {
			if n := min(stress, stressHeartAttack-1-h.Stress); n > 0 {
				m.addStress(h, n)
			}
		}
		damage = min(damage, max(0, h.HP-1))
		if mana > 0 {
			h.spendMP(min(h.MP,mana))
			m.emitBattle(a.ID, -1-i, "drain", 0)
		}
		if damage > 0 {
			h.loseHP(damage)
			h.Feats.DamageTaken += damage
			m.hpEvent(h, "wave")
			if a.Lord == willow && c.Rite.Second {
				a.HP = min(a.MaxHP, a.HP+damage/2)
				m.hpEvent(a, "leech")
			} else if a.Type == MobMiniStalker && !c.Rite.Second {
				a.HP = min(a.MaxHP, a.HP+damage)
				m.hpEvent(a, "leech")
			}
		}
	}
}

const escapeCost = 5

func (m *Model) canRescue() bool {
	if !m.awaitingCommand() || m.Combat.PotionMenu || m.Combat.Evacuated || m.warning() == "" || m.Vigil.Candle {
		return false
	}
	h := m.pendingHero()
	return h.fit() && h.MP >= escapeCost && m.Party[m.Combat.Marked].fit()
}

func (m *Model) rescue() string {
	if !m.canRescue() {
		return "Отвод недоступен"
	}
	m.Combat.Cmd = ManualCmd{Kind: CmdRescue}
	m.commitManualAction()
	return ""
}

func (m *Model) dangerView() J {
	c := m.Combat
	if c == nil || c.Pack.LivingCount() == 0 {
		return J{}
	}
	if m.warning() != "" {
		for _, a := range c.Pack.Members {
			if a.ID != 1 || a.IsDead {
				continue
			}
			w := waves[a.Type]
			if a.Lord != 0 && c.Rite.Second {
				l := lords[a.Lord-1]
				w.name, w.effect = l.Spell, l.Effect
			}
			return J{"lord": a.Lord, "need": c.Rite.needed(), "hits": bits.OnesCount(c.Rite.Hands), "broken": c.Rite.Broken, "name": w.name, "effect": w.effect, "rage": c.Raging, "main": c.Marked, "flanks": c.Flanks &^ (1 << c.Marked), "safe": c.Evacuated, "canMove": m.canRescue(), "attacker": a.ID}
		}
	}
	if c.Aimer > 0 {
		return J{"aim": c.Aim, "attacker": c.Aimer}
	}
	return J{}
}
