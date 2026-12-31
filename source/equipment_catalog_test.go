package main

import (
	"encoding/json"
	"fmt"
	"math/rand"
	"os"
	"testing"
)

// Exercise the actual market and workshop generators, not the translated name list.
// Empty slots deliberately remove the comparison filter from the market.
func TestEquipmentCatalog(t *testing.T) {
	m := cryptFloor(42, 1)
	m.InTown = true
	m.Gold = 100000
	rows := []J{}
	for _, class := range AllClasses {
		h := createHeroWithRNG(rand.New(rand.NewSource(42)), class, 1, 0)
		m.Party[0] = h
		h.Weapon, h.Chest, h.Head, h.Legs = nil, nil, nil, nil
		offers := map[string]EquipItem{}
		for floor := 1; floor <= 12; floor++ {
			m.Floor = floor
			for _, offer := range m.GenerateMarketOffers() {
				if offer.HeroIdx == 0 {
					offers[offer.Item.BaseNameKey] = offer.Item
				}
			}
		}
		craft := map[string][]string{}
		for land := range harvests {
			for _, tab := range []int{2, 3} {
				m.City.Stock[land] = Goods{Ore: 100, Relics: 100}
				for _, row := range m.cityOffers(desk{Tab: tab, Land: land}, 0) {
					if row.Lock != "" {
						t.Fatal(row.Lock)
					}
					before := h.gearItems()
					row.apply()
					changed := 0
					for i, it := range h.gearItems() {
						if it == before[i] {
							continue
						}
						changed++
						if !it.Protected || !fits(it, h) || it.Paid != row.Cost {
							t.Fatal(it.BaseNameKey)
						}
						key := it.BaseNameKey
						sample, ok := offers[key]
						if !ok || it.Category != sample.Category {
							t.Fatalf("market mismatch %s", key)
						}
						if row.Preview["forms"].([]int)[i] != m.heroCard(h)["forms"].([]int)[i] {
							t.Fatal(key)
						}
						label := fmt.Sprint(land + 1)
						if it.Slot == SlotWeapon && it.UpgradeLevel == 2 {
							label += "★"
						}
						craft[key] = append(craft[key], label)
					}
					if changed != 1 {
						t.Fatal(row.Title)
					}
				}
			}
		}
		for index, slot := range []EquipSlot{SlotWeapon, SlotHead, SlotChest, SlotLegs} {
			for form := 1; form <= 4; form++ {
				key := fmt.Sprintf("item.%s.%s.%d", class, slot, form)
				it, ok := offers[key]
				if !ok || len(craft[key]) == 0 || it.Slot != slot || !fits(&it, h) || T(LangRU, key) == key {
					t.Fatal(key)
				}
				h.SetItemInSlot(slot, &it)
				card := m.heroCard(h)
				if card["forms"].([]int)[index] != form {
					t.Fatal(key)
				}
				rows = append(rows, J{"key": key, "name": T(LangRU, key), "job": class, "title": T(LangRU, "class."+string(class)+".name"), "slot": slot, "form": form, "part": wardrobe(h)[index], "skin": card["skin"], "lands": craft[key]})
			}
		}
	}
	if path := os.Getenv("DCCAG_EQUIPMENT_CATALOG"); path != "" {
		data, err := json.Marshal(rows)
		if err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(path, data, 0644); err != nil {
			t.Fatal(err)
		}
	}
}

func TestGearProgression(t *testing.T) {
	m := cryptFloor(42, 1)
	h := m.Party[0]
	m.Party = []*Hero{h}
	old := h.Weapon
	if !h.GainExp(h.NextLevelExp()) || h.Weapon != old {
		t.Fatal("level alone replaced gear")
	}
	old.Protected = false
	better := *old
	better.Instance = 0
	better.BaseStat += 50
	m.equipOrBag(better)
	if h.Weapon == old || h.Weapon.TotalStat() <= old.TotalStat() {
		t.Fatal("missed loot upgrade")
	}
	h.Weapon.Protected = true
	keep := h.Weapon
	better.BaseStat += 50
	m.equipOrBag(better)
	if h.Weapon != keep {
		t.Fatal("protected slot changed")
	}
}
