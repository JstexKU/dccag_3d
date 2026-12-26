package main

import "fmt"

func (m *Model) legendAt(o *crossroads) legend {
	s := legends[o.Land]
	if o.Rare != "" {
		if o.Rare == "stars" {
			s.Title = "Слепой звездочёт"
			s.Line1 = "Он достаёт из глазницы крохотную звезду."
			s.Line2 = "Внутри видна дорога в другую землю."
			s.Take = "Забрать звезду"
			s.Spare = "Разделить видение"
		} else {
			s.Title = "Пряха имён"
			s.Line1 = "Старуха тянет нить сквозь два жетона."
			s.Line2 = "«Чья жизнь станет дороже твоей?»"
			s.Take = "Обрезать нить"
			s.Spare = "Завязать узел"
		}
	}
	if o.Rare == "" && m.trustOf(o) < 0 {
		s.Title = "Пепел ссоры"
		s.Line1 = "Кто-то вырезал на камне два ваших имени."
		s.Line2 = "Между ними ещё тлеет старая обида."
		s.Take = "Присвоить дар камня"
		s.Spare = "Признать свою вину"
	} else if m.sharedBurden(o) {
		s.Title = "Два сердца"
		s.Line1 = "Вы оба слышите один и тот же стук."
		s.Line2 = "Древний замок откроется только для двоих."
		s.Take = "Разделить бремя"
		s.Spare = "Сберечь братство"
	}
	return s
}

func (m *Model) taleView() J {
	if m.pledgePending() {
		return m.pledgeView()
	}
	c := &m.Chronicle
	o := c.Offer
	if o == nil {
		return J{}
	}
	a, b := m.Party[o.Speaker], m.Party[o.Partner]
	s := m.legendAt(o)
	item := legends[o.Prize]
	price := "Доверие −1"
	rank := m.trustOf(o)
	gain := fmt.Sprintf("Доверие +%d", min(2-rank, m.accord(o)))
	if o.Rare != "" {
		price = "Без разлада"
	}
	if rank == 2 {
		gain = "Братство сохранится"
	}
	if rank == -2 && o.Rare == "" {
		price = "Вражда останется"
	}
	if rank < 0 && o.Rare == "" {
		gain = "Примирение до +1"
	}
	trial := burdens[o.Trial] + " до победы"
	if m.sharedBurden(o) {
		trial = "Без проклятия. Оба должны выстоять."
	}
	if c.Collection[o.Prize] {
		item.Name = "Повторная находка"
		item.Power = "Вместо второй копии вы получите 3 пепла."
	}
	return J{"name": s.Title, "line1": s.Line1, "line2": s.Line2, "take": s.Take, "spare": s.Spare, "rare": o.Rare, "speaker": o.Speaker, "partner": o.Partner, "trust": trust(c.Bonds[pair(a, b)]), "price": price, "gain": gain, "prize": o.Prize, "item": item.Name, "power": item.Power, "trial": trial, "gift": dispositions[disposition(b)].Gift, "trait": dispositions[disposition(b)].Name, "auto": 2}
}

func (m *Model) chronicleView() J {
	c := &m.Chronicle
	items := []J{}
	bonds := []J{}
	for i, l := range legends {
		items = append(items, J{"name": l.Name, "power": l.Power, "owned": c.Collection[i]})
	}
	for i, h := range m.Party {
		for j := i + 1; j < len(m.Party); j++ {
			n := c.Bonds[pair(h, m.Party[j])]
			row := J{"left": i, "right": j, "label": trust(n), "rank": n}
			p := pair(h, m.Party[j])
			if memory := c.Memories[p]; memory != nil {
				k := bondSide(p, h.RosterID)
				row["history"] = fmt.Sprintf("Побед %d   ·   Испытаний страхом %d   ·   Конфликтов %d", memory.Wins, memory.Fear, memory.Conflicts)
				row["rescues"] = []int{memory.Saved[k], memory.Saved[1-k]}
				row["ready"] = []bool{memory.Ready[k], memory.Ready[1-k]}
			}
			bonds = append(bonds, row)
		}
	}
	return J{"memorial": m.memorial(), "lords": m.Regalia.lordView(), "seal": m.Regalia.Seal, "items": items, "worn": c.Worn, "bonds": bonds, "entries": c.Entries, "vow": m.promise()}
}

func (m *Model) validChronicle() bool {
	if m.Chronicle.Personal != nil {
		i, j := m.pledgePair()
		if i < 0 || j < 0 || i == j || m.InTown || !m.owesGuard(m.Party[i], m.Party[j]) || m.pledgePending() && (m.Combat != nil || m.Chronicle.Offer != nil) {
			return false
		}
	}
	c := &m.Chronicle
	if c.Worn < 0 || c.Worn > biomeCount || c.Worn > 0 && !c.Collection[c.Worn-1] || len(c.Entries) > 20 {
		return false
	}
	for _, n := range c.Bonds {
		if n < -2 || n > 2 {
			return false
		}
	}
	if c.Offer != nil && (c.Vow != nil || m.Combat != nil || m.Site != "" || m.Vigil.pending()) {
		return false
	}
	if c.Vow == nil && c.Choice != 0 || c.Vow != nil && c.Choice != 1 && c.Choice != 2 {
		return false
	}
	for _, o := range []*crossroads{c.Offer, c.Vow} {
		if o == nil {
			continue
		}
		if m.InTown || o.Speaker == o.Partner || o.Speaker < 0 || o.Speaker >= len(m.Party) || o.Partner < 0 || o.Partner >= len(m.Party) || o.Land < 0 || o.Land >= biomeCount || o.Prize < 0 || o.Prize >= biomeCount || o.Trial < 0 || o.Trial >= len(burdens) {
			return false
		}
	}
	return true
}
