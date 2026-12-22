package main

import (
	"fmt"
	"testing"
)

func citySample(tab int) Model {
	m, _ := combatSample(42)
	m.InTown, m.TownVisit = true, true
	m.TownPhase = venues[tab]
	m.Combat = nil
	m.Gold = 1000
	m.ensureIDs()
	return m
}

func TestHireAndResume(t *testing.T) {
	m := citySample(0)
	food := 0
	h := m.Party[1]
	gold, weapon := m.Gold, h.Weapon
	for _, cmd := range []string{"deal 0 0 0 1090 0 0", "deal 0 1 11 1090 0 0", "deal 2 1 0 1090 0 0", "deal 0 1 0 1090 3 0", "deal 0 1 0 1440 0 0", "deal 0 1 0 -12 0 0"} {
		m.trade(cmd, &food)
		if m.City.Revision != 0 || m.Gold != gold {
			t.Fatal(cmd)
		}
	}
	offer := m.cityOffers(desk{0, 1, 0, 1090}, food)[0]
	if offer.Cost != 22 || offer.Preview["roster"] != 10 {
		t.Fatal(offer)
	}
	m.trade("deal 0 1 0 1090 0 0", &food)
	ally := m.Party[1]
	if ally == h || ally.Recruit != 1 || ally.nature() == "" || m.City.Reserve[0] != h || m.Gold != gold-22 {
		t.Fatal("hire")
	}
	m.trade("deal 0 1 0 1090 0 0", &food)
	if m.Gold != gold-22 || len(m.City.Reserve) != 1 {
		t.Fatal("stale transaction")
	}
	m.trade("deal 0 1 0 1090 3 1", &food)
	if m.Party[1] != h || h.Weapon != weapon || m.City.Reserve[0] != ally || m.Gold != gold-22 {
		t.Fatal("bench")
	}
	for i := 1; i < 7; i++ {
		m.trade(fmt.Sprintf("deal 0 1 0 550 0 %d", m.City.Revision), &food)
	}
	if len(m.City.Reserve) != 7 {
		t.Fatal("seventh hire")
	}
	for i, h := range m.City.Reserve {
		if h == m.Party[1] || h.RosterID == m.Party[1].RosterID {
			t.Fatal(i)
		}
	}
	if len(m.cityOffers(desk{0, 1, 0, 500}, 0)) != 7 {
		t.Fatal("no free rotations")
	}
}

func TestForgeAndTailor(t *testing.T) {
	for i := 0; i < biomeCount; i++ {
		for _, tab := range []int{2, 3} {
			m := citySample(tab)
			m.City.Stock[i] = Goods{Ore: 10, Relics: 1}
			h := m.Party[1]
			rows := m.cityOffers(desk{tab, 1, i, 500}, 0)
			for n, row := range rows {
				slot := SlotWeapon
				if tab == 3 {
					slot = []EquipSlot{SlotChest, SlotHead, SlotLegs}[n]
				}
				before := h.GetItemInSlot(slot)
				if row.Lock != "" || row.Preview == nil {
					t.Fatal(i, tab, n)
				}
				gold, storage := m.Gold, len(m.Storage)
				msg := m.trade(fmt.Sprintf("deal %d 1 %d 500 %d %d", tab, i, n, m.City.Revision), new(int))
				item := h.GetItemInSlot(slot)
				if item == nil || item == before || item.Instance <= 0 || !item.Protected || m.Gold != gold-row.Cost || !fits(item, h) {
					t.Fatal(i, tab, n, msg)
				}
				if before != nil && (len(m.Storage) != storage+1 || m.Storage[storage].Instance != before.Instance) {
					t.Fatal("storage")
				}
				if tab == 2 && (item.Enchant == nil || item.Enchant.Kind != harvests[i].Spell || item.UpgradeLevel != n+1) {
					t.Fatal("weapon", i, n)
				}
				if tab == 3 && item.StressRes < 5+i {
					t.Fatal("tailor", i, n)
				}
			}
			if m.City.Stock[i].Ore != 4 || m.City.Stock[i].Relics != tab-2 {
				t.Fatal("wrong costs", i, tab)
			}
		}
	}
}

func TestCityLoop(t *testing.T) {
	for i := 0; i < biomeCount; i++ {
		m := citySample(1)
		m.Floor = i + 1
		food := 0
		deal := func(tab, n, minutes int) {
			m.TownPhase = venues[tab]
			version := m.City.Revision
			msg := m.trade(fmt.Sprintf("deal %d 1 %d %d %d %d", tab, i, minutes, n, version), &food)
			if m.City.Revision == version {
				t.Fatal("rejected", tab, i, msg)
			}
		}
		deal(1, 1, 500)
		deal(1, 2, 500)
		deal(6, 0, 1380)
		m.InTown = false
		pack := &MonsterPack{}
		m.Training = true
		m.harvestVictory(pack)
		if m.City.Cargo[i] != (Goods{}) || m.City.Bounty.Done != 0 {
			t.Fatal("training paid")
		}
		m.Training = false
		for n := 0; n < 3; n++ {
			m.harvestVictory(pack)
		}
		if m.City.Cargo[i] != (Goods{6, 3, 3}) || m.City.Stock[i] != (Goods{}) || m.City.Bounty.Done != 3 {
			t.Fatal("cargo", m.City)
		}
		m.InTown = true
		m.bankSpoils()
		if m.City.Stock[i] != (Goods{6, 3, 3}) || m.City.Cargo[i] != (Goods{}) || m.City.Omen != 0 {
			t.Fatal("bank")
		}
		gold := m.Gold
		price := m.City.Bounty.Price
		deal(1, 0, 500)
		if m.Gold != gold+price || m.City.Stock[i].Relics != 2 || m.City.Bounty.Land != 0 || m.Vigil.Ash != 2 {
			t.Fatal("payout", i)
		}
		deal(4, 0, 500)
		if !m.countered() {
			t.Fatal("brew", i)
		}
		m.Floor++
		if m.countered() {
			t.Fatal("wrong biome", i)
		}
		m.bankSpoils()
		if m.City.Elixir != 0 {
			t.Fatal("expired")
		}
		m.MaxFloor = 11
		m.City.Visits = i * 2
		gold = m.Gold
		deal(5, 1, 1380)
		if m.Gold != gold+(14+i*2)*3 || m.City.Stock[i].Relics != 1 {
			t.Fatal("market", i)
		}
		deal(1, 0, 600)
		if m.cityOffers(desk{5, 1, i, 600}, 0)[1].Lock == "" || m.cityOffers(desk{2, 1, i, 600}, 0)[1].Lock == "" {
			t.Fatal("reserved relic", i)
		}
	}
}

func TestGiftsAndCounters(t *testing.T) {
	for _, minutes := range []int{500, 1086, 1310} {
		m := citySample(6)
		food := 1
		m.trade(fmt.Sprintf("deal 6 1 0 %d 0 0", minutes), &food)
		m.trade("deal 6 1 0 600 0 1", &food)
		if m.City.Revision != 1 || minutes == 500 && food != 2 || minutes == 1086 && m.Shroud != 3 || minutes == 1310 && !m.City.NightPrize {
			t.Fatal(minutes)
		}
	}
	m, a := combatSample(42)
	for i := 1; i <= biomeCount; i++ {
		m.Floor = i
		m.City.Elixir = i
		if m.regionHit(a, m.Party[0], 40) != 30 {
			t.Fatal(i)
		}
	}
}
