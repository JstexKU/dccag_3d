package main

import (
	"fmt"
)

// Only owned items have an identity. Offers and preview copies never allocate one.
func (m *Model) identify(it *EquipItem) {
	if it != nil && it.Instance == 0 {
		m.NextItem++
		it.Instance = m.NextItem
	}
}
func (m *Model) ensureIDs() {
	for _, h := range m.Party {
		if h.RosterID == 0 {
			m.City.Serial++
			h.RosterID = 100 + m.City.Serial
		}
		for _, it := range h.gearItems() {
			m.identify(it)
		}
	}
	for i := range m.Bag {
		m.identify(&m.Bag[i])
	}
	for i := range m.Storage {
		m.identify(&m.Storage[i])
	}
}
func (m *Model) saleIndex() int {
	for i := len(m.Bag) - 1; i >= 0; i-- {
		if !m.Bag[i].Protected {
			return i
		}
	}
	return -1
}
func (m *Model) stow(it EquipItem) {
	if !m.bagFull() {
		m.Bag = append(m.Bag, it)
		return
	}
	m.Storage = append(m.Storage, it)
	m.addEvent(logSubtle, "dungeon.log.bag_full", it.DisplayName(m.Lang))
}
func fits(it *EquipItem, h *Hero) bool {
	return it == nil || it.AllowedClass == "" || it.AllowedClass == h.Class
}

type Outing struct {
	OutingMetrics
	Ash, Hearts, LostAsh, Salvaged                          int
	Start, Earned, Food, Floor, XP, Income, Cost, Net, Used int
	Partial, Lost                                           bool
	Loot, Health                                            []string
}

func (m *Model) trackOuting(resuming bool, food int) {
	if m.Outing == nil && !m.InTown && m.State == StatePlaying {
		m.Outing = &Outing{Start: m.Gold, Earned: m.Stats.TotalGoldEarned, Food: food, Partial: resuming}
	}
	o := m.Outing
	if o == nil {
		return
	}
	o.Floor = max(o.Floor, m.Floor)
	o.Net = m.Gold - o.Start
	o.Income = max(o.Net, m.Stats.TotalGoldEarned-o.Earned)
	o.Cost = o.Income - o.Net
	o.Used = max(0, o.Food-food)
	if !m.InTown && m.State == StatePlaying {
		return
	}
	o.Lost = m.State == StateDefeat
	for _, h := range m.Party {
		status := fmt.Sprintf("%d / %d HP    ·    стресс %d", h.HP, h.MaxHP, h.Stress)
		if h.IsDead {
			status = "Погиб"
		} else if h.IsDowned {
			status = "Без сознания"
		}
		o.Health = append(o.Health, h.DisplayName(m.Lang)+"     "+status)
	}
	m.LastOuting = o
	m.Outing = nil
}
func (m *Model) describe(it *EquipItem) string {
	if it == nil {
		return "Свободно"
	}
	return fmt.Sprintf("#%d  %s", it.Instance, it.DisplayName(m.Lang))
}

const carried = -1
const stored = -2

type owned struct {
	it           *EquipItem
	owner, index int
}

func (m *Model) possessions() []owned {
	var res []owned
	for i := range m.Bag {
		res = append(res, owned{&m.Bag[i], carried, i})
	}
	for i, h := range m.Party {
		for j, it := range h.gearItems() {
			if it != nil {
				res = append(res, owned{it, i, j})
			}
		}
	}
	for i := range m.Storage {
		res = append(res, owned{&m.Storage[i], stored, i})
	}
	return res
}
func (m *Model) selection(k string) (string, int, owned) {
	var op string
	var i, id int
	if n, _ := fmt.Sscanf(k, "bag %s %d %d", &op, &i, &id); n == 3 && i >= 0 && i < len(m.Party) && id > 0 {
		for _, x := range m.possessions() {
			if x.it.Instance == id {
				return op, i, x
			}
		}
	}
	return "", 0, owned{}
}
func (m *Model) reject(i int, x owned) string {
	h := m.Party[i]
	if x.owner == i {
		return "Уже надето"
	}
	if x.owner == stored && !m.InTown {
		return "Склад доступен в городе"
	}
	if h.IsDead || h.IsDowned {
		return "Герой недоступен"
	}
	if !fits(x.it, h) {
		return "Не подходит профессии"
	}
	if x.owner >= 0 {
		other := m.Party[x.owner]
		if other.IsDead || other.IsDowned || !fits(h.GetItemInSlot(x.it.Slot), other) {
			return "Обмен недоступен"
		}
	}
	return ""
}
func statsFor(h *Hero) []int {
	v := []int{h.TotalAtk(), h.TotalDef(), h.TotalSpeed(), h.MaxHP, h.MaxMP, 0, 0, 0}
	for _, it := range h.gearItems() {
		if it != nil {
			v[5] += it.CritBonus
			v[6] += it.BlockBonus
			v[7] += it.StressRes
		}
	}
	return v
}
func (m *Model) inventory(k string) J {
	if k == "bag list" {
		rows := []J{}
		for _, x := range m.possessions() {
			it := x.it
			role := "Любая"
			if it.AllowedClass != "" {
				role = T(m.Lang, "class."+string(it.AllowedClass)+".name")
			}
			magic := ""
			if it.Enchant != nil {
				magic = T(m.Lang, "enchant."+string(it.Enchant.Kind)) + " " + fmt.Sprint(it.Enchant.Level)
			}
			rows = append(rows, J{"durability": 100 - it.Wear, "legend": crownEffect(it.Crown, it.Bound), "id": it.Instance, "title": m.describe(it), "owner": x.owner, "role": role, "slot": T(m.Lang, "slot."+string(it.Slot)), "mat": T(m.Lang, it.Material.Key), "value": it.resale(), "lock": it.Protected, "magic": magic, "rare": it.Crown != 0 || it.Prefix != nil || it.Suffix != nil, "plus": it.UpgradeLevel > 0})
		}
		return J{"rows": rows, "used": len(m.Bag), "cap": m.currentBagCapacity(), "last": m.LastOuting}
	}
	_, i, x := m.selection(k)
	if x.it == nil {
		return J{}
	}
	h := m.Party[i]
	p := *h
	reason := m.reject(i, x)
	if reason == "" {
		swapSlot(&p, x.it.Slot, x.it)
	}
	return J{"why": reason, "wear": m.describe(h.GetItemInSlot(x.it.Slot)), "before": statsFor(h), "after": statsFor(&p), "hero": m.heroCard(&p)}
}
func swapSlot(h *Hero, slot EquipSlot, it *EquipItem) {
	hp, mp := h.HP, h.MP
	h.SetItemInSlot(slot, it)
	h.HP = min(h.HP, hp)
	h.MP = min(h.MP, mp)
}
func (m *Model) changeGear(k string) string {
	op, i, x := m.selection(k)
	if x.it == nil || m.Combat != nil || m.State != StatePlaying {
		return "Недоступно"
	}
	if x.owner == stored && !m.InTown {
		return "Склад в городе"
	}
	if op == "lock" {
		x.it.Protected = !x.it.Protected
		if x.it.Protected {
			return "Защита включена"
		}
		return "Защита снята"
	}
	if m.InTown && m.TownVisit {
		return "Сначала выйдите из здания"
	}
	switch op {
	case "salvage":
		return m.salvage(x)
	case "sell":
		if !m.InTown || x.owner >= 0 || x.it.Protected {
			return "Продажа недоступна"
		}
		price := x.it.resale()
		if x.owner == stored {
			m.Bag = append(m.Bag, *x.it)
			m.Storage = append(m.Storage[:x.index], m.Storage[x.index+1:]...)
			x.index = len(m.Bag) - 1
		}
		if m.ExecuteMarketSellLoot(x.index) {
			return fmt.Sprintf("Продано за %d зол.", price)
		}
	case "move":
		if !m.InTown || x.owner >= 0 {
			return "Склад недоступен"
		}
		if x.owner == stored {
			if m.bagFull() {
				return "Рюкзак полон"
			}
			m.Bag = append(m.Bag, *x.it)
			m.Storage = append(m.Storage[:x.index], m.Storage[x.index+1:]...)
			return "В рюкзаке"
		}
		m.Storage = append(m.Storage, *x.it)
		m.Bag = append(m.Bag[:x.index], m.Bag[x.index+1:]...)
		return "На складе"
	case "equip":
		if reason := m.reject(i, x); reason != "" {
			return reason
		}
		h := m.Party[i]
		next := *x.it
		old := h.GetItemInSlot(next.Slot)
		if x.owner >= 0 {
			swapSlot(m.Party[x.owner], next.Slot, old)
		} else if old != nil {
			*x.it = *old
		} else {
			items := &m.Bag
			if x.owner == stored {
				items = &m.Storage
			}
			*items = append((*items)[:x.index], (*items)[x.index+1:]...)
		}
		swapSlot(h, next.Slot, &next)
		return "Надето · " + h.DisplayName(m.Lang)
	}
	return "Нет изменений"
}

func (it EquipItem) resale() int {
	if it.Protected {
		return 0
	}
	if it.Paid > 0 {
		return min(it.Paid, it.Value*2)
	}
	return it.Value * 2
}
