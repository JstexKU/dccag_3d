package main

import (
	"bytes"
	"crypto/sha256"
	"encoding/gob"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"math/rand"
	"os"
	"path/filepath"
	"runtime"
	"slices"
	"time"
)

// Count underlying draws, including rejection sampling. The simulation never calls Rand.Read.
type draws struct {
	rand.Source
	N int64
}

func (d *draws) Int63() int64 { d.N++; return d.Source.Int63() }
func stream(seed, n int64) *draws {
	d := &draws{rand.NewSource(seed), 0}
	for d.N < n {
		d.Int63()
	}
	return d
}

type linkSet struct {
	Queue                 []int
	Focus, Potion, Target int
}
type expedition struct {
	Version                 int
	Stamp                   string
	Seed, Draws             int64
	Goal, Food, Next, Entry int
	Draft                   bool
	View                    []byte
	World                   Model
	Columns                 map[Point]bool
	Floors                  map[int]map[Point]bool
	PackIDs                 map[Point]int
	Poison                  map[Point][]int
	Links                   linkSet
	Receipts                []J
}

func init() { gob.Register(J{}) }
func (e *expedition) capture() {
	m := &e.World
	e.Entry = m.entryGold
	e.Receipts = m.receipts
	e.Columns = m.columns
	e.Floors = map[int]map[Point]bool{}
	for i, f := range m.VisitedFloors {
		e.Floors[i] = f.columns
	}
	e.PackIDs = map[Point]int{}
	e.Poison = map[Point][]int{}
	for pos, p := range m.Packs {
		e.PackIDs[pos] = p.visualID
		for _, mob := range p.Members {
			e.Poison[pos] = append(e.Poison[pos], slices.Index(m.Party, mob.PoisonBy))
		}
	}
	if c := m.Combat; c != nil {
		e.Links.Focus = slices.Index(c.Pack.Members, c.Focus)
		e.Links.Potion = slices.Index(m.Party, c.PotionTo)
		e.Links.Target = slices.Index(m.Party, c.Cmd.Target)
		for _, t := range c.TurnQueue {
			i := slices.Index(m.Party, t.HeroRef)
			if t.Type == CombatantMonster {
				i = slices.Index(c.Pack.Members, t.MonsterRef)
			}
			e.Links.Queue = append(e.Links.Queue, i)
		}
	}
	// Freeze already localized log entries without serializing interface arguments.
	m.Logs = slices.Clone(m.Logs)
	for i, l := range m.Logs {
		m.Logs[i].Raw = l.text()
		m.Logs[i].Key = ""
		m.Logs[i].Args = nil
	}
}

var invalid = errors.New("invalid campaign")

func ref[T any](ls []*T, i int) *T {
	if i < 0 {
		return nil
	}
	return ls[i]
}

// Gob copies pointers. Reconnect combatants to the actual live party and pack.
func (e *expedition) restore() (err error) {
	defer func() {
		if recover() != nil {
			err = invalid
		}
	}()
	m := &e.World
	m.provisions = min(8, max(0, e.Food))
	if e.Version != 1 || e.Draws < 0 || e.Draws > 500000000 || !json.Valid(e.View) || len(m.Party) != 5 || m.Town == nil || len(m.Grid) != m.MapHeight || m.Floor < 1 {
		return invalid
	}
	for _, h := range m.Party {
		if h == nil || h.Specialty < 0 || h.Specialty > 2 || h.Planned < 0 || h.Planned > 2 || h.Retrains < 0 || (h.Specialty != 0 && (h.Planned != 0 || h.Level < pathLevel)) {
			return invalid
		}
	}
	if m.Regalia.Seal < 0 || m.Regalia.Seal > biomeCount || m.Regalia.Seal > 0 && m.Regalia.Crowns[m.Regalia.Seal-1] <= 0 || !m.validChronicle() || !m.validHunt() {
		return invalid
	}
	m.Town.openSquares()
	m.entryGold = e.Entry
	m.receipts = e.Receipts
	m.columns = e.Columns
	for i, f := range m.VisitedFloors {
		f.columns = e.Floors[i]
	}
	for pos, p := range m.Packs {
		p.visualID = e.PackIDs[pos]
		for i, mob := range p.Members {
			if mob.Hunter != 0 && (m.Hunt.Stage != showdown || mob.Hunter != m.Hunt.Mark || i != 0 || mob.ID != 1 || pos != m.PartyPos) {
				return invalid
			}
			mob.PoisonBy = ref(m.Party, e.Poison[pos][i])
		}
	}
	if c := m.Combat; c != nil {
		c.Pack = m.Packs[c.Pos]
		for _, a := range c.Pack.Members {
			if a.Lord != 0 && (a.ID != 1 || a.Lord != biomeIndex(m.Floor)+1 || m.Vigil.Stage != bellFight) {
				return invalid
			}
		}
		c.Focus = ref(c.Pack.Members, e.Links.Focus)
		c.PotionTo = ref(m.Party, e.Links.Potion)
		c.Cmd.Target = ref(m.Party, e.Links.Target)
		for i := range c.TurnQueue {
			t := &c.TurnQueue[i]
			idx := e.Links.Queue[i]
			if t.Type == CombatantMonster {
				t.MonsterRef = c.Pack.Members[idx]
			} else {
				t.HeroRef = m.Party[idx]
			}
		}
	}
	return nil
}
func (e *expedition) summary(backup bool) J {
	m := e.World
	return J{"ok": true, "available": m.State == StatePlaying, "backup": backup, "stamp": e.Stamp, "seed": e.Seed, "town": m.InTown, "floor": m.Floor, "draft": e.Draft, "gold": m.Gold, "leader": m.Party[0].DisplayName(m.Lang), "combat": m.Combat != nil}
}
func readExp(path string) (*expedition, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	b, err := io.ReadAll(io.LimitReader(f, 64<<20))
	if err != nil || len(b) <= 32 || sha256.Sum256(b[32:]) != [32]byte(b[:32]) {
		return nil, invalid
	}
	var e expedition
	if err = gob.NewDecoder(bytes.NewReader(b[32:])).Decode(&e); err != nil {
		return nil, err
	}
	if err = e.restore(); err != nil {
		return nil, err
	}
	return &e, nil
}
func recoverExp(path string) (*expedition, J) {
	e, err := readExp(path)
	if err == nil {
		return e, e.summary(false)
	}
	e, second := readExp(path + ".bak")
	if second == nil {
		return e, e.summary(true)
	}
	if os.IsNotExist(err) && os.IsNotExist(second) {
		return nil, J{"ok": true, "available": false}
	}
	return nil, J{"ok": false, "available": false, "error": "Не удалось прочитать сохранение и резервную копию"}
}
func (e *expedition) write(path string, rotate bool) error {
	e.capture()
	var b bytes.Buffer
	if err := gob.NewEncoder(&b).Encode(e); err != nil {
		return err
	}
	h := sha256.Sum256(b.Bytes())
	dir := filepath.Dir(path)
	if err := os.MkdirAll(dir, 0700); err != nil {
		return err
	}
	f, err := os.CreateTemp(dir, ".exp-*")
	if err != nil {
		return err
	}
	tmp := f.Name()
	defer os.Remove(tmp)
	_, err = f.Write(h[:])
	if err == nil {
		_, err = f.Write(b.Bytes())
	}
	if err == nil {
		err = f.Sync()
	}
	if closeErr := f.Close(); err == nil {
		err = closeErr
	}
	if err != nil {
		return err
	}
	if _, err = readExp(tmp); err != nil {
		return fmt.Errorf("verify: %w", err)
	}
	if rotate {
		if _, err = readExp(path); err == nil {
			if err = os.Link(path, tmp+".prev"); err != nil {
				return err
			}
			defer os.Remove(tmp + ".prev")
			if err = os.Rename(tmp+".prev", path+".bak"); err != nil {
				return err
			}
		}
	}
	if err = os.Rename(tmp, path); err != nil {
		return err
	}
	if e.World.State == StateDefeat || !rotate {
		os.Remove(path + ".bak")
	}
	// Windows cannot flush a read-only directory handle. The new save
	// has already been flushed, closed and verified before the rename.
	if runtime.GOOS == "windows" {
		return nil
	}
	folder, err := os.Open(dir)
	if err != nil {
		return err
	}
	defer folder.Close()
	return folder.Sync()
}
func checkpoint(path string, view string, m Model, d *draws, seed int64, goal, food, next int, draft, rotate bool) J {
	e := expedition{Version: 1, Stamp: time.Now().Format("02.01.2006 15:04"), World: m, Seed: seed, Draws: d.N, Goal: goal, Food: food, Next: next, Draft: draft, View: []byte(view)}
	if err := e.write(path, rotate); err != nil {
		return J{"ok": false, "error": err.Error()}
	}
	return e.summary(false)
}

// A replacement draft retains permanent city upgrades. Only defeat grants the
// end-of-run contribution. Re-rolling a draft must not print treasury gold.
func inheritProfile(path string) (TownLegacy, Tactics) {
	if path != "" {
		if old, _ := recoverExp(path); old != nil {
			legacy := old.World.Legacy
			if old.World.State == StateDefeat {
				legacy = legacyAfterRun(old.World)
			}
			return legacy.sanitized(), old.World.Tactics.Clamped()
		}
	}
	return TownLegacy{}, DefaultTactics()
}
