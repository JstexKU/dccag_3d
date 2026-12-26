package main

import (
	"fmt"
	"strings"
)

type Decision struct {
	Phase          int
	Title, Reason  string
	Delta, Balance int
	Skipped        bool
}

func profile(i int) Tactics {
	t := DefaultTactics()
	switch i {
	case 0:
		t.RetreatHPPct, t.RetreatMinAlive, t.FleeHPPct, t.PotionHPPct = 55, 3, 40, 65
		t.SkipTraps, t.SkipAltars, t.GambleEvents, t.TrainingGap = true, true, false, 1
	case 2:
		t.RetreatHPPct, t.RetreatMinAlive, t.FleeHPPct, t.PotionHPPct = 20, 1, 10, 20
		t.DisableTraining, t.TrainingGap = true, 4
	}
	return t
}

// Combat profiles deliberately preserve spending and contract permissions.
func (m *Model) pilot(k string) J {
	t := &m.Tactics
	var op string
	var i, dir int
	n, _ := fmt.Sscanf(k, "pilot %s %d %d", &op, &i, &dir)
	if m.State == StatePlaying {
		if op == "instinct" && n == 2 && (i == 0 || i == 1) {
			t.ClassicPilot = i == 0
			if t.ClassicPilot {
				m.PilotWithdraw = false
			}
		}
		if op == "profile" && n == 2 && i >= 0 && i < 3 {
			p := profile(i)
			for j := 0; j < tacticsCount; j++ {
				t.setValue(j, p.value(j))
			}
		}
		if op == "adjust" && n == 3 && (dir == 1 || dir == -1) {
			switch i {
			case 9:
				t.Reserve = clampInt(t.Reserve+dir*10, 0, 10000)
			case 10:
				t.PurchaseLimit = clampInt(t.PurchaseLimit+dir, 0, 100)
			case 11:
				t.AllowReplace = !t.AllowReplace
			default:
				t.adjust(i, dir)
			}
		}
	}
	active := -1
	combat := *t
	combat.ClassicPilot = false
	combat.Reserve, combat.PurchaseLimit, combat.AllowReplace = 0, 0, false
	for j := 0; j < 3; j++ {
		if combat == profile(j) {
			active = j
		}
	}
	rows := []J{}
	for j, r := range tacticRanges {
		v := fmt.Sprint(t.value(j))
		if r.isPct {
			v += "%"
		}
		if r.isBool {
			v = []string{"Нет", "Да"}[t.value(j)]
		}
		rows = append(rows, J{"label": T(m.Lang, r.labelKey), "value": v, "hint": T(m.Lang, r.descKey)})
	}
	cap := fmt.Sprint(t.PurchaseLimit)
	if t.PurchaseLimit == 0 {
		cap = "Без лимита"
	}
	rows = append(rows, J{"label": "Резерв золота", "value": fmt.Sprint(t.Reserve), "hint": "Автопилот сохраняет эту сумму в городе и у странствующего торговца. Ручные покупки свободны."},
		J{"label": "Платных покупок в городе", "value": cap, "hint": "За одно возвращение в город. Продажи и бесплатные услуги не учитываются. Ноль снимает лимит."},
		J{"label": "Заменять контракт без подтверждения", "value": []string{"Нет", "Да"}[boolToInt(t.AllowReplace)], "hint": "Если выключено, подтвердите другой контракт повторным нажатием Enter в гильдии."})
	return J{"rows": rows, "history": m.Decisions, "notes": m.FieldNotes, "crossing": m.approachInfo(), "voice": m.fieldVoice(), "instinct": !t.ClassicPilot, "profile": active, "spent": m.AutoPurchases, "free": max(0, m.Gold-t.Reserve)}
}

func (m *Model) decision(phase int, title, why string, delta, balance int, skip bool) {
	d := Decision{phase, title, why, delta, balance, skip}
	m.Decisions = append(m.Decisions, d)
	if len(m.Decisions) > 80 {
		m.Decisions = m.Decisions[1:]
	}
	if m.TownVisit && m.InTown && !m.ManualMode {
		m.receipts = append(m.receipts, J{"title": title, "delta": delta, "why": why, "skip": skip})
	}
}
func (m *Model) denied(cost int) string {
	if cost <= 0 {
		return ""
	}
	if m.InTown && m.Tactics.PurchaseLimit > 0 && m.AutoPurchases >= m.Tactics.PurchaseLimit {
		return fmt.Sprintf("Лимит покупок за возвращение исчерпан · %d", m.AutoPurchases)
	}
	if cost > m.Gold {
		return fmt.Sprintf("Нужно %d зол., есть %d", cost, m.Gold)
	}
	if m.Gold-cost < m.Tactics.Reserve {
		return fmt.Sprintf("После оплаты %d − %d = %d, резерв %d", m.Gold, cost, m.Gold-cost, m.Tactics.Reserve)
	}
	return ""
}

// Keep only the first rejected candidate per decision, then allow cheaper alternatives.
func (m *Model) allows(cost int, label string) bool {
	why := m.denied(cost)
	if why == "" {
		return true
	}
	if !m.rejected {
		m.decision(int(m.TownPhase), "Пропуск · "+label, why, 0, m.Gold, true)
		m.rejected = true
	}
	return false
}
func (m *Model) autoVisitAction() {
	if m.TownPhase == TownPhaseGuild && m.Journey.ready() {
		city := m.Gold >= m.Tactics.Reserve+150
		beforePay := m.Gold
		note := m.collectJourney(city)
		m.decision(int(m.TownPhase), "Поручение Корвина", note, m.Gold-beforePay, m.Gold, false)
	}
	phase, before := m.TownPhase, m.Gold
	m.rejected = false
	reward := 0
	if phase == TownPhaseGuild && m.CurrentQuest.Completed {
		reward = m.CurrentQuest.RewardGold
	}
	if reward > 0 {
		m.decision(int(phase), "Награда за контракт", "Задание выполнено", reward, before+reward, false)
	}
	alchemy := m.AlchemistState.Offers
	m.stepTown()
	delta := m.Gold - before - reward
	if delta < 0 {
		m.AutoPurchases++
	}
	if m.TownPhase == phase {
		why := [...]string{"Вещь без защиты", "Развиваем здание с низким уровнем", "Ранение или высокий стресс", "Восполнение здоровья и маны", "Свободное место в отряде", "Доступное улучшение оружия", "Расширение сумки или усиление брони", "Снабжение и усиление отряда", "Спуск"}[phase]
		switch phase {
		case TownPhaseSmithy:
			if m.SmithyState.ChosenIdx == -1 {
				why = "Износ снижал основную характеристику предмета"
			}
		case TownPhaseTavern:
			if m.TavernState.ChosenIdx == 1 {
				why = "Доступный ночлег до 40% сил"
			} else {
				why = "Полное восстановление здоровья и маны"
			}
		case TownPhaseGuild:
			if delta == 0 {
				why = "Бесплатное пополнение отряда"
			}
		case TownPhaseTannery:
			if m.TanneryState.ChosenIdx == 999 {
				why = "Больше места для добычи"
			} else {
				why = "Самое доступное улучшение брони"
			}
		case TownPhaseAlchemist:
			if idx := m.AlchemistState.ChosenIdx; idx == -1 {
				why = "Общий запас для экстренной помощи"
			} else if idx >= 0 && idx < len(alchemy) {
				switch alchemy[idx].Type {
				case AlchemistActionMutation:
					why = "У бойца меньше всего мутаций"
				case AlchemistActionPotion:
					why = supplyReason(m.Party[alchemy[idx].HeroIdx], alchemy[idx].PotType)
				case AlchemistActionElixir:
					why = "Ускоряем обучение отстающего бойца"
				}
			}
		}
		title := m.autoSummary()
		if strings.TrimSpace(title) != "" {
			m.decision(int(phase), title, why, delta, m.Gold, false)
		}
	} else if !m.rejected && reward == 0 && len(m.receipts) == 0 {
		why := "Нет подходящих предложений в бюджете"
		if phase == TownPhaseSellLoot {
			why = "Нет вещей без защиты для продажи"
		}
		m.decision(int(phase), "Без покупок", why, 0, m.Gold, true)
	}
}

// On a handover leave a completed service behind, even if M is pressed twice.
func (m *Model) handover() {
	if m.InTown && m.TownVisit {
		phase := m.TownPhase
		done := m.TownLeaving || m.Gold != m.entryGold
		for _, row := range m.receipts {
			if row["skip"] != true {
				done = true
			}
		}
		m.leaveBuilding(false)
		if done && phase != TownPhaseDepart {
			m.TownPhase = m.nextWorthPhase(townNextPhase(phase))
		}
	}
	m.changeManualMode()
}
