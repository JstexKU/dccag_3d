package main

import "fmt"

const (
	campTurns   = 8
	rationPrice = 10
)

type campSite struct {
	Floor int
	Pos   Point
}

func (m *Model) buyRation() bool {
	if !m.InTown || m.Gold < rationPrice || m.provisions >= 8 {
		return false
	}
	m.Gold -= rationPrice
	m.provisions++
	m.recordSpend("spend.provisions", rationPrice)
	return true
}

func (m *Model) atHearth() bool {
	p := m.PartyPos
	return !m.InTown && p.Y >= 0 && p.Y < len(m.Grid) && p.X >= 0 && p.X < len(m.Grid[p.Y]) && m.Grid[p.Y][p.X] == TileHearth
}

func (m *Model) campBlock() string {
	switch {
	case !m.atHearth():
		return "Привал только у костра"
	case m.Combat != nil || m.isMonsterNearby():
		return "Рядом враги"
	case m.RestTurnsLeft > 0 || m.UsedCamps[campSite{m.Floor, m.PartyPos}]:
		return "Здесь уже отдыхали в этой вылазке"
	case m.provisions <= 0:
		return "Нет провизии · купите в таверне или на рынке"
	}
	return ""
}

func (m *Model) campHint() string {
	if !m.atHearth() {
		return ""
	}
	if why := m.campBlock(); why != "" {
		return why
	}
	return fmt.Sprintf("Привал · 1 паёк из %d", m.provisions)
}

// Оба режима оплачивают отдых до первого хода, даже если его прервёт стая.
func (m *Model) startCamp() {
	if m.UsedCamps == nil {
		m.UsedCamps = make(map[campSite]bool)
	}
	m.UsedCamps[campSite{m.Floor, m.PartyPos}] = true
	m.provisions--
	m.RestTurnsLeft = campTurns
	m.addEvent(logHeal, fmt.Sprintf("dungeon.log.rest.%s.%d", getBiome(m.Floor).Name, m.randomSource().Intn(4)+1))
}

// Распределяем бонус сытного привала по ходам без потерь при округлении.
func campBonus(maximum, left int) int {
	bonus := max(1, maximum/4)
	return bonus*(left+1)/campTurns - bonus*left/campTurns
}

func (m *Model) manualCamp() {
	if m.campBlock() != "" {
		return
	}
	m.startCamp()
	for m.RestTurnsLeft > 0 {
		m.fieldStep()
		m.stepRest()
	}
}
