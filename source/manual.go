package main

import "slices"

// ============================================================
// РУЧНОЕ УПРАВЛЕНИЕ (клавиша M)
// ============================================================
//
// В ручном режиме игрок сам ведёт отряд по подземелью (стрелки) и отдаёт
// команду каждому герою в его ход. Автопилот при этом не принимает решений
// об отступлении и побеге, а зелья в бою пьёт только по команде игрока.
// Город по-прежнему проходится автоматически.
//
// Команды в бою:
//   A       — простой удар по выбранной цели (без навыков и расхода маны)
//   Space   — навык класса (шансовые условия навыков отключены; если ничего не
//             подходит — обычный удар с пометкой в журнале)
//   D       — защитная стойка: герой принимает удар на себя и переводит дух
//   P       — зелье (1-9 — номер, ←/→ — кому)
//   F       — попытка побега (уже была в игре)
//   ←/→     — выбор цели среди живых врагов

type ManualCmdKind int

const (
	CmdNone ManualCmdKind = iota
	CmdSkill
	CmdStrike
	CmdGuard
	CmdPotion
	CmdRescue
	CmdCover
	CmdReturnGuard
)

// ManualCmd — команда игрока для героя, чей ход наступил.
type ManualCmd struct {
	Kind      ManualCmdKind
	PotionIdx int
	Target    *Hero // кому достанется зелье (nil — самому себе)
}

// manualDungeon — ручной режим активен и отряд сейчас в подземелье.
func (m *Model) manualDungeon() bool {
	return m.ManualMode && m.State == StatePlaying && !m.InTown
}

// pendingHero возвращает живого героя, чей ход следующий в бою (или nil).
// Победа, поражение и ходы монстров/павших обрабатываются обычным step().
func (m *Model) pendingHero() *Hero {
	c := m.Combat
	if c == nil || len(c.TurnQueue) == 0 || c.Pack.LivingCount() == 0 || m.isPartyWiped() {
		return nil
	}
	idx := c.TurnIdx
	if idx >= len(c.TurnQueue) {
		idx = 0
	}
	e := c.TurnQueue[idx]
	if e.Type == CombatantHero && e.HeroRef != nil && e.HeroRef.fit() {
		return e.HeroRef
	}
	return nil
}

// awaitingCommand — игра ждёт команду игрока для очередного героя.
func (m *Model) awaitingCommand() bool {
	return m.manualDungeon() && m.Combat != nil && m.Combat.Cmd.Kind == CmdNone && m.pendingHero() != nil
}

// pickTarget выбирает цель одиночных умений: фокус игрока в ручном режиме,
// в автоматическом режиме показывает намерение следующего героя.
func (m *Model) pickTarget() *Monster {
	c := m.Combat
	if m.ManualMode && c.Focus != nil && !c.Focus.IsDead {
		return c.Focus
	}
	if m.adaptive() {
		if h := m.pendingHero(); h != nil {
			return m.attackPlan(h)
		}
	}
	return c.Pack.GetLowestHPFocus()
}

func (m *Model) livingMobs() []*Monster {
	var out []*Monster
	if m.Combat == nil {
		return out
	}
	for _, mob := range m.Combat.Pack.Members {
		if !mob.IsDead {
			out = append(out, mob)
		}
	}
	return out
}

// cycleFocus переключает цель среди живых врагов (dir = +1 / -1).
func (m *Model) cycleFocus(dir int) {
	mobs := m.livingMobs()
	if len(mobs) == 0 {
		return
	}
	cur := m.pickTarget()
	idx := 0
	for i, mob := range mobs {
		if mob == cur {
			idx = i
			break
		}
	}
	idx = (idx + dir + len(mobs)) % len(mobs)
	m.Combat.Focus = mobs[idx]
}

// cyclePotionTarget переключает получателя зелья среди живых героев.
func (m *Model) cyclePotionTarget(dir int) {
	c := m.Combat
	var living []*Hero
	for _, h := range m.Party {
		if h.fit() {
			living = append(living, h)
		}
	}
	if len(living) == 0 {
		return
	}
	idx := 0
	for i, h := range living {
		if h == c.PotionTo {
			idx = i
			break
		}
	}
	c.PotionTo = living[(idx+dir+len(living))%len(living)]
}

// manualGuard — защитная стойка: герой переводит дух и принимает удары на себя.
func (m *Model) manualGuard(h *Hero) {
	h.IsGuarding = true
	h.AddBlock()
	h.MP = min(h.MaxMP, h.MP+3)
	h.Stress = max(0, h.Stress-2)
	m.addEvent(logHeal, "ctl.guard", h.DisplayName(m.Lang))
}

// manualPotion — герой тратит ход на зелье из пояса или резерва отряда.
func (m *Model) manualPotion(h *Hero, cmd ManualCmd) {
	if m.potionAt(h, cmd.PotionIdx) == nil {
		m.addEvent(logSubtle, "ctl.potion_none", h.DisplayName(m.Lang))
		return
	}
	target := cmd.Target
	if target == nil || !target.fit() {
		target = h
	}
	m.drinkPotion(h, target, cmd.PotionIdx)
}

func (m *Model) potionPower(p *Potion) int {
	if m.Relic != nil && m.Relic.PotionPotency > 1 {
		return int(float64(p.Power) * m.Relic.PotionPotency)
	}
	return p.Power
}

// drinkPotion применяет зелье номер idx из пояса user к герою target.
func (m *Model) drinkPotion(user, target *Hero, idx int) {
	p := m.potionAt(user, idx)
	if p == nil {
		return
	}
	if idx < len(user.Potions) {
		user.Potions = slices.Delete(user.Potions, idx, idx+1)
	} else {
		i := idx - len(user.Potions)
		if m.Outing != nil {
			m.Outing.Shared++
		}
		m.PotionReserve = slices.Delete(m.PotionReserve, i, i+1)
	}
	m.applyPotion(user, target, p)
}

func (m *Model) applyPotion(user, target *Hero, p *Potion) {
	user.usedPotion(p.Type)
	if o := m.Outing; o != nil {
		switch p.Type {
		case PotionHP:
			o.Healing++
		case PotionMP:
			o.Mana++
		case PotionStress:
			o.Calming++
		}
	}

	pName := getPotionName(*p, m.Lang)
	tName := target.DisplayName(m.Lang)
	if target != user {
		m.addEvent(logPotion, "ctl.potion_give", user.DisplayName(m.Lang), pName, tName)
	}

	power := m.potionPower(p)
	beforeMP, beforeStress := target.MP, target.Stress

	switch p.Type {
	case PotionHP:
		target.HP = min(target.MaxHP, target.HP+target.recoveryHP(power))
		m.hpEvent(target, "potion")
		verb := TVerb(m.Lang, target.Gender, "drink")
		m.addEvent(logPotion, "dungeon.log.potion_hp", tName, verb, pName, target.recoveryHP(power))
	case PotionMP:
		target.MP = min(target.MaxMP, target.MP+power)
		m.potionEffect(user, target, "mana_potion", target.MP-beforeMP)
		verb := TVerb(m.Lang, target.Gender, "drink")
		m.addEvent(logPotion, "dungeon.log.potion_mp", tName, verb, pName, power)
	case PotionStress:
		target.calm(power)
		m.potionEffect(user, target, "calm", target.Stress-beforeStress)
		verb := TVerb(m.Lang, target.Gender, "take")
		m.addEvent(logPotion, "dungeon.log.potion_stress", tName, verb, pName, power)
	}
}

// manualMove — один шаг отряда в соседнюю клетку.
func (m *Model) manualMove(dx, dy int) {
	if m.State != StatePlaying || m.InTown || m.Combat != nil {
		return
	}
	next := Point{X: m.PartyPos.X + dx, Y: m.PartyPos.Y + dy}
	if next.Y < 0 || next.Y >= len(m.Grid) || next.X < 0 || next.X >= len(m.Grid[next.Y]) {
		return
	}
	if m.Grid[next.Y][next.X] == TileWall {
		return
	}

	m.RestTurnsLeft = 0
	m.fieldStep()
	for _, h := range m.Party {
		m.checkAndDrinkPotions(h)
	}
	m.moveTo(next)
	m.stepPacks()

	if m.isPartyWiped() {
		m.State = StateDefeat
		m.RestartCountdown = 10
	}
}

// manualLeave — возвращение в город; возможно только на клетке выхода.
func (m *Model) manualLeave() {
	if m.Combat != nil || m.InTown {
		return
	}
	if m.Grid[m.PartyPos.Y][m.PartyPos.X] != TileExit {
		m.addEvent(logSubtle, "ctl.not_on_exit")
		return
	}
	m.enterTown(RetreatNone)
}

// changeManualMode changes gameplay state and returns the next timer delay.
func (m *Model) changeManualMode() int {
	m.ManualMode = !m.ManualMode
	m.PathHistory = []Point{}
	m.LoopDetectCount = 0
	m.PilotWithdraw = false
	if m.Combat != nil {
		m.Combat.Cmd = ManualCmd{}
		m.Combat.PotionMenu = false
		if !m.ManualMode {
			m.Combat.Focus = nil
		}
	}
	if m.ManualMode {
		m.RestTurnsLeft = 0
		m.addEvent(logAccent, "ctl.mode_manual")
	} else {
		m.addEvent(logAccent, "ctl.mode_auto")
	}
	m.AutoMode = true
	return m.tickDelay()
}
