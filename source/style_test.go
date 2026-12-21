package main

import (
	"encoding/json"
	"os"
	"regexp"
	"testing"
)

func TestBestiaryStyles(t *testing.T) {
	data, err := os.ReadFile("../game/main.gd")
	if err != nil {
		t.Fatal(err)
	}
	read := func(name string) []string {
		match := regexp.MustCompile("(?m)^const " + name + "=(.*)$").FindSubmatch(data)
		var list []string
		if len(match) != 2 || json.Unmarshal(match[1], &list) != nil || len(list) != 38 {
			t.Fatal(name)
		}
		return list
	}
	styles := read("STYLES")
	seen := map[string]bool{}
	for i, key := range read("SPECIES") {
		actual := mobStyle(&Monster{Type: MonsterType(key)})
		if seen[key] || actual != styles[i] {
			t.Errorf("%s: battle %s, book %s", key, actual, styles[i])
		}
		seen[key] = true
	}
}
