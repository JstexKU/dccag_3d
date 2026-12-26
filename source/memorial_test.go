package main

import (
	"reflect"
	"testing"
)

func TestMemorialLegacy(t *testing.T) {
	m := cryptFloor(42, 1)
	m.Stats.FallenHeroes = []FallenHeroRecord{
		{FullName: "Ада", Class: ClassMage, Floor: 2, Cause: "Ловушка"},
		{FullName: "Лев", Class: ClassCleric, Floor: 3, Revived: true},
	}
	m.Party[1].IsDowned = true
	rows := m.memorial()
	if len(rows) != 1 || rows[0]["name"] != "Ада" || rows[0]["feats"] != nil {
		t.Fatal(rows)
	}
}

func TestMemorialLoss(t *testing.T) {
	m := pledgeRun(t)
	m.decidePledge("tale 1")
	h, friend := m.Party[1], m.Party[0]
	h.Feats.Kills = 19
	h.Feats.Revives = 2
	h.Weapon = &EquipItem{Slot: SlotWeapon, BaseNameKey: "item.warlock.weapon.2", Material: MaterialTier{Key: "mat.iron", BonusMult: 1}}
	weapon := h.Weapon.DisplayName(m.Lang)
	h.Potions = []*Potion{{Type: PotionHP}}
	h.HP = 1
	bag, store := len(m.Bag), len(m.Storage)
	m.offerBlood(h)
	m.recordFallenHero(h)
	rows := m.memorial()
	if len(rows) != 1 || rows[0]["witness"] != friend.DisplayName(m.Lang) || rows[0]["item"] != weapon || rows[0]["feats"].([]int)[0] != 19 || rows[0]["cause"] == "" {
		t.Fatal(rows)
	}
	if m.Chronicle.Personal != nil || m.Chronicle.Bonds[pair(h, friend)] != 1 {
		t.Fatal("promise treated as betrayal")
	}
	if !h.IsDead || h.Weapon != nil || len(h.Potions) != 0 || len(m.Bag) != bag || len(m.Storage) != store {
		t.Fatal("duplicate loot")
	}
	m.InTown = true
	if m.ExecuteChurchAction(ChurchOffer{Type: ChurchActionStabilize, HeroIdx: 1}) {
		t.Fatal("stale offer")
	}
	m.ExecuteGuildRecruit(GuildRecruitOffer{SlotIdx: 1, Class: ClassMage})
	m.ensureIDs()
	if m.Party[1] == h || !reflect.DeepEqual(rows, m.memorial()) {
		t.Fatal("recruit replaced history")
	}
	path := t.TempDir() + "/save"
	if r := checkpoint(path, "{}", m, stream(42, 0), 42, -1, m.provisions, 1, false, false); r["ok"] != true {
		t.Fatal(r)
	}
	e, err := readExp(path)
	if err != nil || !reflect.DeepEqual(rows, e.World.memorial()) {
		t.Fatal("memorial not saved", err)
	}
}

func TestMemorialChurch(t *testing.T) {
	m := cryptFloor(42, 1)
	m.ManualMode = false
	m.Gold = 1000
	for _, h := range m.Party[1:] {
		h.HP = 0
		h.IsDowned = true
	}
	_, order := m.rescueOrder()
	m.enterTown(RetreatTooFewAlive)
	m.TownPhase = TownPhaseChurch
	m.initChurchScreen()
	m.stepTown()
	m.stepTown()
	if len(m.memorial()) != 3 {
		t.Fatal(m.memorial())
	}
	for _, h := range order[1:] {
		if !h.IsDead || h.HP != 0 {
			t.Fatal("lost hero revived")
		}
	}
}

func TestPartyCardAvailability(t *testing.T) {
	m := cryptFloor(42, 1)
	h := m.Party[1]
	h.HP, h.IsDowned = 0, true
	check := func(dead, downed bool) {
		t.Helper()
		card := m.heroCard(m.Party[1])
		if card["dead"] != dead || card["downed"] != downed {
			t.Fatal(card["dead"], card["downed"])
		}
	}
	check(false, true)
	m.recordFallenHero(h)
	check(true, false)
	if !m.ExecuteGuildRecruit(GuildRecruitOffer{SlotIdx: 1, Class: ClassMage}) {
		t.Fatal("hire")
	}
	check(false, false)
}
