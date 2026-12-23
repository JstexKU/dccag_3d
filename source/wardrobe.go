package main

import "strings"

// Keep the cosmetic channels independent from combat style and translated text.
func wardrobe(h *Hero) []J {
	out := make([]J, 4)
	for i, it := range []*EquipItem{h.Weapon, h.Head, h.Chest, h.Legs} {
		out[i] = J{}
		if it == nil {
			continue
		}
		d := out[i]
		if it.Crown != 0 {
			d["crown"] = it.Crown
			d["bound"] = it.Bound
		}
		d["material"] = strings.TrimPrefix(it.Material.Key, "mat.")
		d["category"] = it.Category
		d["upgrade"] = it.UpgradeLevel
		if it.Prefix != nil {
			d["prefix"] = it.Prefix.Element
		}
		if it.Suffix != nil {
			d["suffix"] = it.Suffix.Effect
		}
		if it.Enchant != nil {
			d["enchant"] = it.Enchant.Kind
			d["level"] = it.Enchant.Level
		}
	}
	return out
}
