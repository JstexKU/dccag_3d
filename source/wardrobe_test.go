package main

import "testing"

func TestWardrobe(t *testing.T) {
	h := &Hero{Weapon: &EquipItem{Material: MetalMaterials[3], Prefix: &Prefixes[1], Suffix: &Suffixes[3], Enchant: &Enchant{Kind: EnchantFire, Level: 3}, UpgradeLevel: 5}, Chest: &EquipItem{Material: ClothMaterials[3]}}
	w := wardrobe(h)
	if w[0]["material"] != "adamant" || w[0]["prefix"] != ElemPoison || w[0]["enchant"] != EnchantFire || w[0]["level"] != 3 || w[0]["suffix"] != SuffTitan || w[0]["upgrade"] != 5 || len(w[1]) != 0 || w[2]["material"] != "void_cloth" || len(w[3]) != 0 {
		t.Fatal(w)
	}
}
