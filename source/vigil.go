package main

import "fmt"

// The wager is separate from secured resources. It can never debit old loot.
// The zero value also represents a campaign loaded from 0.43.
type Vigil struct {
	Ash, Hearts  int
	Candle, Seen bool
	Stage        string
	Remaining    int
}

const (
	bellFound = "bell"
	bellFight = "hunt"
	bellWon   = "spoils"
	bellOath  = "oath"
)

func (v Vigil) pending() bool { return v.Stage == bellFound || v.Stage == bellWon }

func (v Vigil) stake() int {
	switch v.Stage {
	case bellFound, bellFight:
		return 2
	case bellWon, bellOath:
		return 6
	}
	return 0
}

func (m *Model) secureAsh(ash, hearts int) {
	m.Vigil.Ash += ash
	m.Vigil.Hearts += hearts
	if o := m.Outing; o != nil {
		o.Ash += ash
		o.Hearts += hearts
	}
}

func (m *Model) vigilWin() {
	v := &m.Vigil
	switch v.Stage {
	case bellFight:
		v.Stage = bellWon
	case bellOath:
		v.Remaining--
		if v.Remaining == 0 {
			m.secureAsh(12, 2)
			v.Stage = ""
			m.addEvent(logGold, "vigil.oath")
		}
	case "":
		if !v.Seen && getBiome(m.Floor).Name == BiomeCatacombs && !m.Training {
			v.Seen = true
			v.Stage = bellFound
		}
	}
}

// A summoned encounter belongs to the expedition. Never leave a second,
// farmable boss on the restored floor when the party escapes.
func (m *Model) endVigil() {
	v := &m.Vigil
	if v.Stage == bellFight {
		delete(m.Packs, m.PartyPos)
	}
	if o := m.Outing; o != nil {
		o.LostAsh += v.stake()
	}
	v.Stage = ""
	v.Remaining = 0
}

func (m *Model) bellDefault() int {
	if m.Vigil.Stage == bellFound && m.Tactics.RetreatHPPct <= 20 && m.evaluateRetreat() == RetreatNone {
		for _, h := range m.Party {
			if !h.fit() || h.HP*4 < h.MaxHP*3 {
				return 1
			}
		}
		return 2
	}
	return 1
}

func (m *Model) vigilInfo() J {
	v := m.Vigil
	return J{"ash": v.Ash, "hearts": v.Hearts, "stage": v.Stage, "stake": v.stake(), "remaining": v.Remaining, "candle": v.Candle, "auto": m.bellDefault(), "used": len(m.Bag), "cap": m.currentBagCapacity()}
}

func (m *Model) chooseBell(cmd string) string {
	v := &m.Vigil
	if !v.pending() || m.Combat != nil || m.InTown || m.State != StatePlaying {
		return ""
	}
	switch cmd {
	case "tick":
		if m.ManualMode {
			return ""
		}
		return m.chooseBell(fmt.Sprintf("bell %d", m.bellDefault()))
	case "bell 1", "bell 3":
		ash := v.stake()
		hearts := 0
		if v.Stage == bellWon {
			hearts = 1
		}
		m.secureAsh(ash, hearts)
		v.Stage = ""
		if cmd == "bell 3" {
			// An explicit evacuation lets the player spend the haul before
			// the pilot can sell items and march back out of the gate.
			m.ManualMode = true
			m.enterTown(RetreatNone)
		}
		return fmt.Sprintf("Добыча сохранена   ·   Пепел +%d   ·   Сердца +%d", ash, hearts)
	case "bell 2":
		if v.Stage == bellWon {
			v.Stage = bellOath
			v.Remaining = 2
			return "Клятва принята. Выиграйте два боя до возвращения."
		}
		if m.Packs[m.PartyPos] != nil {
			return "Путь к колоколу преграждён"
		}
		// First-floor variant of the executioner. The existing charged
		// attack, protection, interrupt and loot rules all apply.
		p := spawnMonsterPackWithRNG(m.randomSource(), true, m.Floor)
		p.Members = p.Members[:2]
		boss := p.Members[0]
		boss.HP = boss.MaxHP * 3 / 4
		boss.MaxHP = boss.HP
		boss.Atk = boss.Atk * 4 / 5
		boss.Speed = 30
		m.addPack(m.PartyPos, p, RoomArea{})
		v.Stage = bellFight
		m.startCombat(m.PartyPos, p)
		return "Палач услышал звон. Защитите отмеченного героя."
	}
	return "Выберите судьбу колокола"
}

// Only unpacked items can be dismantled, never equipped or protected ones.
func (m *Model) salvage(x owned) string {
	if x.owner != carried || x.it.Protected || m.TownVisit {
		return "Разбор недоступен"
	}
	m.Bag = append(m.Bag[:x.index], m.Bag[x.index+1:]...)
	m.secureAsh(1, 0)
	if m.Outing != nil {
		m.Outing.Salvaged++
	}
	return "Предмет разобран   ·   Пепел +1"
}

// Cover costs the acting hero's entire turn. Reuse normal guard resolution
// so interruption, damage reduction and turn order stay consistent.
func (m *Model) coverMarked() {
	if !m.awaitingCommand() || m.Combat.PotionMenu || m.warning() == "" {
		return
	}
	h := m.pendingHero()
	if !h.fit() {
		return
	}
	for i, ally := range m.Party {
		if h == ally {
			m.Combat.Marked = i
			m.performManualAction(actionInput{kind: actionGuard})
			return
		}
	}
}

func (m *Model) focusEnemy(id int) {
	if !m.awaitingCommand() || m.Combat.PotionMenu {
		return
	}
	for _, mob := range m.Combat.Pack.Members {
		if !mob.IsDead && mob.ID == id {
			m.Combat.Focus = mob
			return
		}
	}
}
