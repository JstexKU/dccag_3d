package main

import (
	"fmt"
	"math/rand"
	"testing"
)

func TestItemLifecycle(t *testing.T) {
	d := stream(42, 0)
	m := initialModelWithRNG(rand.New(d), TownLegacy{}, nil)
	m.State = StatePlaying
	m.ManualMode = true
	m.InTown = true
	m.Gold = 1000
	a, b := m.Party[0], m.Party[1]
	b.Class = a.Class
	fire := *a.Weapon
	fire.Enchant = &Enchant{Kind: EnchantFire, Level: 1}
	frost := fire
	frost.Enchant = &Enchant{Kind: EnchantFrost, Level: 1}
	b.Weapon = &fire
	m.ensureIDs()
	fireID := b.Weapon.Instance
	old := a.Weapon.Instance
	if !m.ExecuteMarketBuy(MarketOffer{HeroIdx: 0, Slot: SlotWeapon, Item: frost, Cost: 40}) {
		t.Fatal("purchase")
	}
	m.ensureIDs()
	iceID := a.Weapon.Instance
	if iceID == fireID || iceID == old || m.Gold != 960 || a.Weapon.resale() > 40 {
		t.Fatal("purchase price or ID")
	}
	act := func(op string, i, id int) { m.changeGear(fmt.Sprintf("bag %s %d %d", op, i, id)) }
	act("equip", 2, iceID)
	if a.Weapon.Instance != iceID {
		t.Fatal("profession bypass")
	}
	act("equip", 1, iceID)
	if a.Weapon.Enchant.Kind != EnchantFire || b.Weapon.Enchant.Kind != EnchantFrost {
		t.Fatal("transfer")
	}
	if !m.ExecuteSmithyUpgrade(UpgradeOffer{HeroIdx: 1, Slot: SlotWeapon, Cost: 25, ItemName: "test"}) {
		t.Fatal("smithy")
	}
	act("lock", 0, old)
	if m.ExecuteMarketSellLoot(0) || m.ExecuteMarketSellAll() != 0 || m.saleIndex() != -1 {
		t.Fatal("protected sale")
	}
	act("move", 0, old)
	path := t.TempDir() + "/gear"
	if r := checkpoint(path, "{}", m, d, 42, -1, 0, 0, false, false); r["ok"] != true {
		t.Fatal(r)
	}
	e, _ := recoverExp(path)
	if e == nil {
		t.Fatal("load")
	}
	m = e.World
	it := m.Party[1].Weapon
	if it.Instance != iceID || it.Enchant.Kind != EnchantFrost || it.UpgradeLevel != frost.UpgradeLevel+1 || m.Gold != 935 || m.Party[0].Weapon.Instance != fireID || !m.Storage[0].Protected {
		t.Fatal("restore")
	}
	if wardrobe(m.Party[1])[0]["enchant"] != EnchantFrost {
		t.Fatal("wardrobe")
	}
	act("lock", 0, old)
	price := m.Storage[0].resale()
	act("sell", 0, old)
	act("sell", 0, old)
	if len(m.Storage) != 0 || m.Gold != 935+price {
		t.Fatal("duplicate sell")
	}
}
func TestFullPack(t *testing.T) {
	m := initialModelWithRNG(rand.New(rand.NewSource(42)), TownLegacy{}, nil)
	m.State = StatePlaying
	m.InTown = false
	m.trackOuting(false, 2)
	item := *m.Party[0].Weapon
	item.Protected = true
	for !m.bagFull() {
		m.Bag = append(m.Bag, item)
	}
	m.Party[0].Weapon.Protected = true
	item.Protected = false
	item.BaseStat = 3000
	m.equipOrBag(item)
	if len(m.Storage) != 1 || m.Storage[0].BaseStat != 3000 || !m.Party[0].Weapon.Protected {
		t.Fatal("overflow")
	}
	m.Stats.TotalGoldEarned += 40
	m.Gold += 23
	m.InTown = true
	m.trackOuting(false, 1)
	if o := m.LastOuting; o.Net != 23 || o.Cost != 17 || o.Used != 1 || len(o.Loot) != 1 {
		t.Fatal(o)
	}
	m.ManualMode = false
	m.TownPhase = TownPhaseSellLoot
	m.stepTown()
	if m.TownPhase == TownPhaseSellLoot || !m.bagFull() {
		t.Fatal("auto sell stalled")
	}
}
