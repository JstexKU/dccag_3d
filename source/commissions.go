package main

import "fmt"

// Manual orders are quoted again on confirmation, never priced by the client.
type commission struct {
	name    string
	cost    int
	execute func() bool
	kind    PotionType
	prepaid bool
}

func (m *Model) commissions(food *int) []commission {
	var orders []commission
	add := func(name string, cost int, apply func() bool) {
		orders = append(orders, commission{name: name, cost: cost, execute: apply})
	}
	if !m.InTown || !m.ManualMode || !m.TownVisit {
		return nil
	}
	party := []*Hero{}
	for _, h := range m.Party {
		if !h.IsDead && !h.IsDowned {
			party = append(party, h)
		}
	}
	switch m.TownPhase {
	case TownPhaseSellLoot:
		if *food <= 5 {
			add("Дорожная корзина · 3 провизии", 27, func() bool { *food += 3; return true })
		}
	case TownPhaseMagistrate:
		l := m.Legacy
		for _, row := range []string{fmt.Sprintf("Вложено в город · %d зол.", l.TotalInvested), fmt.Sprintf("Кузница · ур. %d     Дубильня · ур. %d", l.SmithyLevel, l.TanneryLevel), fmt.Sprintf("Храм · ур. %d     Таверна · ур. %d", l.ChurchLevel, l.TavernLevel), fmt.Sprintf("Сумка · %d из %d мест занято", len(m.Bag), m.currentBagCapacity())} {
			add(row, 0, nil)
		}
	case TownPhaseChurch:
		for _, h := range party {
			if h.Injury.Kind != "" {
				orders = append(orders, commission{name: h.DisplayName(m.Lang) + " · " + h.injuryText(), cost: treatmentPrice, prepaid: true, execute: func() bool { return m.treat(h) }})
			}
		}
		for _, h := range party {
			hero := h
			hp, mp := min(20, h.MaxHP-h.HP), min(12, h.MaxMP-h.MP)
			if hp > 0 || mp > 0 {
				add(fmt.Sprintf("Купель · %s · +%d HP, +%d MP", h.DisplayName(m.Lang), hp, mp), 8, func() bool { hero.HP += hp; hero.MP += mp; m.initChurchScreen(); return true })
			}
		}
	case TownPhaseTavern:
		for _, h := range party {
			if m.canRestFree(h) {
				add("Бесплатный отдых · "+h.DisplayName(m.Lang)+" · снять травму", 0, func() bool { return m.restFree(h) })
			}
		}
		for _, h := range party {
			hero := h
			if h.Stress > 0 {
				add(fmt.Sprintf("Медовый чай · %s · −%d стресса", h.DisplayName(m.Lang), min(18, h.Stress)), 9, func() bool { hero.Stress = max(0, hero.Stress-18); return true })
			}
		}
		if !m.Vigil.Candle {
			cost := 15
			label := "Чёрная свеча · отменяет следующий удар по метке"
			if m.Vigil.Ash >= 2 {
				cost = 0
				label += " · 2 пепла"
			}
			add(label, cost, func() bool {
				if cost == 0 {
					m.Vigil.Ash -= 2
				}
				m.Vigil.Candle = true
				return true
			})
		}
	case TownPhaseGuild:
		high := 0
		for _, h := range party {
			high = max(high, h.Level)
		}
		for _, h := range party {
			hero := h
			if h.Level < high {
				xp := min(45, h.NextLevelExp()-h.Exp)
				add(fmt.Sprintf("Наставник · %s · +%d опыта", h.DisplayName(m.Lang), xp), 22, func() bool { hero.GainExp(xp); m.initGuildScreen(); return true })
			}
		}
	case TownPhaseSmithy, TownPhaseTannery:
		smith := m.TownPhase == TownPhaseSmithy
		if smith {
			orders = append(orders, m.repairOrders()...)
		}
		if smith && m.Vigil.Hearts > 0 && m.Vigil.Ash >= 3 {
			for _, h := range party {
				weapon := h.Weapon
				if weapon == nil || weapon.UpgradeLevel >= maxUpgradeLevel {
					continue
				}
				add("Клеймо · "+h.DisplayName(m.Lang)+" · оружие +1 за сердце и 3 пепла", 0, func() bool {
					m.Vigil.Ash -= 3
					m.Vigil.Hearts--
					weapon.UpgradeLevel++
					m.initSmithyScreen()
					return true
				})
			}
		}
		var choices []UpgradeOffer
		if smith {
			choices = m.GenerateSmithyOffers()
		} else {
			choices = m.GenerateTanneryOffers()
		}
		for i, h := range m.Party {
			batch := []UpgradeOffer{}
			total := 0
			for _, o := range choices {
				if !o.Enchant && o.HeroIdx == i {
					batch = append(batch, o)
					total += o.Cost
				}
			}
			if len(batch) > 0 {
				add(fmt.Sprintf("Усилить комплект · %s · %d предм.", h.DisplayName(m.Lang), len(batch)), total, func() bool {
					for _, o := range batch {
						if smith {
							m.ExecuteSmithyUpgrade(o)
						} else {
							m.ExecuteTanneryUpgrade(o)
						}
					}
					if smith {
						m.initSmithyScreen()
					} else {
						m.initTanneryScreen()
					}
					return true
				})
			}
		}
	case TownPhaseAlchemist:
		for _, o := range m.GenerateAlchemistOffers() {
			if o.Type != AlchemistActionPotion {
				continue
			}
			for _, typ := range []PotionType{PotionHP, PotionMP, PotionStress} {
				if o.PotType == typ {
					continue
				}
				order := o
				order.PotType = typ
				p := createPotion(typ, SizeSmall, m.Floor)
				order.Cost = p.Cost
				order.ItemTitle = getPotionName(p, m.Lang)
				add(order.HeroName+" · "+order.ItemTitle, p.Cost, func() bool { ok := m.ExecuteAlchemistOffer(order); m.initAlchemistScreen(); return ok })
				orders[len(orders)-1].kind = typ
			}
		}
		for _, t := range supplyTypes {
			if m.hasReserve(t) {
				continue
			}
			p := createPotion(t, SizeSmall, m.Floor)
			add("Резерв отряда · "+potionLabel(t), p.Cost, func() bool { return m.buyReserve(t) })
			orders[len(orders)-1].kind = t
		}
		for _, h := range party {
			if len(h.Potions) > 0 {
				add("Распределить зелья отряда", 0, func() bool { m.distributePotions(); m.initAlchemistScreen(); return true })
				break
			}
		}
	case TownPhaseDepart:
		add(fmt.Sprintf("Глубина · этаж %d     Провизия · %d/8", max(1, m.MaxFloor), *food), 0, nil)
		for _, h := range party {
			add(fmt.Sprintf("%s · ур. %d · HP %d/%d · зелий %d", h.DisplayName(m.Lang), h.Level, h.HP, h.MaxHP, len(h.Potions)), 0, nil)
		}
	}
	return orders
}
func (m *Model) orderRows(food *int) []J {
	rows := []J{}
	for _, o := range m.commissions(food) {
		rows = append(rows, J{"name": o.name, "cost": o.cost, "kind": o.kind, "info": o.execute == nil})
	}
	return rows
}
func (m *Model) confirmOrder(food *int, index int) string {
	list := m.commissions(food)
	if index < 0 || index >= len(list) || list[index].execute == nil {
		return "Нет доступного заказа"
	}
	o := list[index]
	if m.Gold < o.cost {
		return "Недостаточно золота"
	}
	if !o.execute() {
		return "Услуга сейчас недоступна"
	}
	// Workshops and the alchemist use the original transaction functions.
	if key, ok := map[TownPhase]string{TownPhaseSellLoot: spendMerchant, TownPhaseChurch: spendChurch, TownPhaseTavern: spendTavernInn, TownPhaseGuild: spendRecruit}[m.TownPhase]; ok && !o.prepaid {
		m.Gold -= o.cost
		m.recordSpend(key, o.cost)
	}
	if o.cost == 0 {
		return o.name + " · готово"
	}
	return fmt.Sprintf("%s · потрачено %d зол.", o.name, o.cost)
}
