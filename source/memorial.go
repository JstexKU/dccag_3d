package main

import "fmt"

// Only historical values belong here. No references to live gear or party slots.
type Tribute struct {
	Level                          int
	Race, Keepsake, Witness, Words string
	Feats                          HeroHeroics
}

func (m *Model) tribute(h *Hero) *Tribute {
	t := &Tribute{Level: h.Level, Race: h.RaceName(m.Lang), Feats: h.Feats}
	for _, it := range h.gearItems() {
		if it != nil {
			t.Keepsake = it.DisplayName(m.Lang)
			break
		}
	}
	best := -1
	for _, ally := range m.Party {
		if ally == h || !ally.fit() {
			continue
		}
		k := pair(h, ally)
		rank := m.Chronicle.Bonds[k]
		score := 10 + rank*2
		words := []string{"Я помню каждого, кого мы не сумели спасти.", "В следующем походе мне будет не хватать твоего голоса.", "У огня мы оставим для тебя место.", "Дальше пойдём без тебя. Имя твоё запомним."}[disposition(ally)]
		if rank < 0 {
			words = "Жаль, что мы так и не успели помириться."
		}
		if rank > 0 {
			words = "Мне больше не с кем так держать строй."
		}
		if memory := m.Chronicle.Memories[k]; memory != nil {
			score += min(5, memory.Wins)
			j := bondSide(k, ally.RosterID)
			switch {
			case memory.Saved[j] > 0:
				score += 20
				words = "Я живу благодаря тебе. Этого я не забуду."
			case memory.Saved[1-j] > 0:
				score += 12
				words = "Тогда удалось тебя вытащить. Сегодня не хватило сил."
			case memory.Fear > 0:
				words = "Мы вместе прошли через страх. Теперь придётся идти дальше."
			case memory.Wins > 0 && rank >= 0:
				words = fmt.Sprintf("Помню, как мы сражались плечом к плечу. Наших побед — %d.", memory.Wins)
			}
		}
		if m.promised(h, ally) || m.promised(ally, h) {
			score += 50
			words = "Между нами осталось невыполненное обещание."
		}
		if score > best {
			best = score
			t.Witness = ally.DisplayName(m.Lang)
			t.Words = words
		}
	}
	return t
}

func (m *Model) memorial() []J {
	rows := []J{}
	for i := len(m.Stats.FallenHeroes) - 1; i >= 0; i-- {
		f := m.Stats.FallenHeroes[i]
		if f.Revived {
			continue
		}
		row := J{"name": f.FullName, "role": T(m.Lang, "class."+string(f.Class)+".name"), "floor": f.Floor, "cause": f.Cause}
		if t := f.Tribute; t != nil {
			row["level"], row["race"] = t.Level, t.Race
			row["item"], row["witness"], row["words"] = t.Keepsake, t.Witness, t.Words
			r := t.Feats
			row["feats"] = []int{r.Kills, r.BossKills, r.Blocks, r.HealsGiven, r.Revives, r.SecretsRevealed}
		}
		rows = append(rows, row)
	}
	return rows
}
