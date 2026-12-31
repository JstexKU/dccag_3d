package main

import "testing"

func TestHallEventsFollowTransactions(t *testing.T) {
	m := cryptFloor(42, 1)
	m.InTown = true
	m.Gold = 0
	if m.ExecuteTavernRest(TavernOffer{Cost: 40}) || m.hallEvent != "" {
		t.Fatal("unpaid lodging")
	}
	m.Gold = 120
	for _, offer := range []TavernOffer{{Cost: 40}, {Cost: 40, IsLuxury: true}} {
		want := "hayloft"
		if offer.IsLuxury {
			want = "room"
		}
		if !m.ExecuteTavernRest(offer) || m.hallEvent != want {
			t.Fatal("lodging type", m.hallEvent)
		}
	}
	m.hallEvent = ""
	h := m.Party[1]
	h.IsDead = true
	offer := ChurchOffer{Type: ChurchActionStabilize, HeroIdx: 1, Cost: 1}
	if m.ExecuteChurchAction(offer) || m.hallEvent != "" {
		t.Fatal("dead hero")
	}
	h.IsDead = false
	h.IsDowned = true
	if !m.ExecuteChurchAction(offer) || m.hallEvent != "stabilize" || h.IsDowned {
		t.Fatal("stabilization")
	}
	h.Stress = 80
	offer.Type = ChurchActionCleanse
	if !m.ExecuteChurchAction(offer) || m.hallEvent != "cleanse" || h.Stress != 20 {
		t.Fatal("cleansing")
	}
}
