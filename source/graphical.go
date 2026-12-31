package main

import (
	"bufio"
	"encoding/json"
	"math/rand"
	"os"
	"strconv"
	"strings"
)

type J = map[string]any

func main() {
	saveEnabled = false
	var m Model
	var seed int64 = 42
	goal := -1
	drafting := true
	// Draft edits replace whole heroes. Keep the original slots, item IDs
	// and random stream so cancelling also restores the next roll.
	var original []*Hero
	var originalSerial int
	var originalDraws int64
	scan := bufio.NewScanner(os.Stdin)
	enc := json.NewEncoder(os.Stdout)
	nextPackID := 0
	var drawsSource *draws
	path := ""
	if len(os.Args) == 3 && os.Args[1] == "--campaign" {
		path = os.Args[2]
	}
	rotate := false
	for scan.Scan() {
		k := scan.Text()
		var loaded *expedition
		if path != "" {
			if k == "status" || k == "resume" {
				e, status := recoverExp(path)
				if k == "status" || e == nil || e.World.State != StatePlaying {
					enc.Encode(status)
					continue
				}
				loaded = e
				m = e.World
				original = nil
				m.placeCrypts()
				if len(m.Surveyed) == 0 {
					m.revealFog()
				}
				goal = e.Goal
				nextPackID = e.Next
				seed = e.Seed
				drafting = e.Draft
				drawsSource = stream(seed, e.Draws)
				m.random = rand.New(drawsSource)
				rotate = true
			}
			if strings.HasPrefix(k, "save ") && drawsSource != nil {
				reply := checkpoint(path, k[5:], m, drawsSource, seed, goal, m.provisions, nextPackID, drafting, rotate)
				if reply["ok"] == true {
					rotate = true
				}
				enc.Encode(reply)
				continue
			}
		}
		if strings.HasPrefix(k, "cityview ") {
			enc.Encode(m.cityView(k, m.provisions))
			continue
		}
		if k == "chronicle" {
			enc.Encode(m.chronicleView())
			continue
		}
		if k == "metrics" {
			enc.Encode(m.outingMetrics())
			continue
		}
		if k == "atlas" {
			enc.Encode(m.atlas())
			continue
		}
		if k == "codex" {
			enc.Encode(fieldGuide())
			continue
		}
		if strings.HasPrefix(k, "sample ") {
			floor, _ := strconv.Atoi(k[7:])
			enc.Encode(sampleCrossing(clampInt(floor, 1, 11)))
			continue
		}
		if strings.HasPrefix(k, "pilot ") {
			m.confirmQuest = 0
			enc.Encode(m.pilot(k))
			continue
		}
		if k != "enter" && k != "tick" {
			m.confirmQuest = 0
		}
		if k == "bag list" || strings.HasPrefix(k, "bag try ") {
			enc.Encode(m.inventory(k))
			continue
		}
		actor := m.actor()
		m.visualAttack = nil
		m.hallEvent = ""
		m.trace = nil
		before := m.Gold
		result := ""
		manualRest := false
		if k != "tick" && loaded == nil && !strings.HasPrefix(k, "path ") && !strings.HasPrefix(k, "bag ") && !strings.HasPrefix(k, "attune ") && !strings.HasPrefix(k, "seal ") {
			goal = -1
		}
		if strings.HasPrefix(k, "new") {
			seed, _ = strconv.ParseInt(strings.TrimPrefix(k, "new"), 10, 64)
			if seed == 0 {
				seed = 42
			}
			drawsSource = stream(seed, 0)
			rotate = false
			legacy, tactics := inheritProfile(path)
			m = initialModelWithRNG(rand.New(drawsSource), legacy, nil)
			m.Tactics = tactics
			nextPackID = 0
			m.State = StatePlaying
			m.InTown = true
			drafting = true
			original = nil
			goal = -1
			m.TownWalking = true
			m.TownPhase = TownPhaseDepart
			m.TownPos = m.Town.Buildings[m.Town.Gate].Front
		} else if loaded == nil && m.State == StatePlaying {
			switch {
			case k == "continue" && m.Journey.Summary:
				m.Journey.Summary = false
			case m.Journey.Summary:
				result = "Enter · продолжить"
			case m.pledgePending() && k != "m":
				result = m.decidePledge(k)
			case m.Hunt.pending() || strings.HasPrefix(k, "hunt "):
				result = m.chooseHunt(k, seed)
			case m.Chronicle.Offer != nil && k != "m":
				result = m.decideEncounter(k)
			case !drafting && strings.HasPrefix(k, "seal "):
				result = m.wearSeal(k)
			case !drafting && strings.HasPrefix(k, "attune "):
				result = m.attune(k)
			case m.Site != "" && k != "m":
				result = m.chooseSite(k)
			case m.Vigil.pending() && k != "m":
				result = m.chooseBell(k)
			case !drafting && strings.HasPrefix(k, "deal "):
				result = m.trade(k, &m.provisions)
			case !drafting && strings.HasPrefix(k, "path "):
				result = m.pickPath(k)
			case !drafting && strings.HasPrefix(k, "bag "):
				result = m.changeGear(k)
			case drafting && k == "edit begin" && original == nil:
				original = append([]*Hero(nil), m.Party...)
				originalSerial, originalDraws = m.City.Serial, drawsSource.N
			case drafting && k == "edit cancel" && original != nil:
				m.Party, m.City.Serial = original, originalSerial
				drawsSource = stream(seed, originalDraws)
				m.random = rand.New(drawsSource)
				original = nil
			case drafting && k == "edit accept":
				original = nil
			case drafting && k == "edit random":
				m.Party = buildStartingPartyWithRNG(m.randomSource(), m.Legacy.SmithyLevel, nil)
				m.Party[0].IsLeader = true
			case drafting && strings.HasPrefix(k, "edit "):
				m.editMember(k)
			case k == "city" && m.InTown:
				original = nil
				drafting = false
				m.ManualMode = true
			case k == "go" && m.InTown:
				original = nil
				drafting = false
				m.departFromTown(m.planDeparture())
			case k == "route1" || k == "route2":
				result = m.chooseApproach(k)
			case k == "m":
				m.handover()
			case k == "use" || k == "offer":
				result = m.interact(k == "offer")
			case k == "rescue":
				result = m.rescue()
			case k == "partner":
				m.orderPartnerGuard()
			case k == "cover":
				m.coverMarked()
			case strings.HasPrefix(k, "focus "):
				if id, err := strconv.Atoi(k[6:]); err == nil {
					m.focusEnemy(id)
				}
			case m.InTown && m.ManualMode:
				if m.TownVisit {
					if strings.HasPrefix(k, "order:") {
						if idx, err := strconv.Atoi(k[6:]); err == nil {
							result = m.confirmOrder(&m.provisions, idx)
						}
					} else if m.TownPhase == TownPhaseGuild && k != "back" {
						result = m.boardKey(k, &goal)
					} else if k == "stock" && m.TownPhase == TownPhaseTavern {
						if m.buyRation() {
							result = "Провизия добавлена в рюкзак"
						} else {
							result = "Нужно 10 золота и место в рюкзаке"
						}
					} else {
						m.visitKey(k)
						if k == "enter" && m.InTown {
							if before == m.Gold {
								result = "Нет изменений · проверьте золото и условия"
							} else {
								result = "Готово · золото " + strconv.Itoa(before) + " → " + strconv.Itoa(m.Gold)
							}
						}
					}
				} else if strings.HasPrefix(k, "walk") || k == "tick" {
					m.walkToService(k, &goal)
				} else {
					m.performTownWalkAction(manualActionForKey(k))
				}
			case k == "tick":
				m.advanceAutomaticTick(m.TickGen)
			case !m.InTown:
				before := m.provisions
				if k == "c" && m.manualDungeon() && m.Combat == nil {
					result = m.campBlock()
				}
				m.performManualAction(manualActionForKey(k))
				manualRest = k == "c" && m.provisions < before
				if manualRest {
					result = "Привал · −1 провизия"
				}
			}
		}
		m.ensureIDs()
		if loaded == nil && !drafting && (k == "tick" || k == "left" || k == "right" || k == "up" || k == "down") {
			if m.Hunt.Stage == "" {
				m.meet(seed)
			}
		}
		if !drafting && loaded == nil {
			m.applyPlans()
		}
		if m.State == StateDefeat && m.Hunt.Stage != "" {
			m.quitHunt()
		}
		if m.State == StateDefeat && m.Vigil.Stage != "" {
			m.endVigil()
		}
		m.trackOuting(loaded != nil, m.provisions)
		p := m.PartyPos
		var grid []string
		var survey []string
		for y := p.Y - 15; y <= p.Y+15; y++ {
			var row strings.Builder
			for x := p.X - 24; x <= p.X+24; x++ {
				if ch := m.mapMark(Point{x, y}); ch != '#' && ch != '|' {
					row.WriteRune(ch)
				} else {
					row.WriteByte(' ')
				}
			}
			survey = append(survey, row.String())
		}
		var party, mobs []J
		sightings := map[string]J{}
		for y := p.Y - 7; y <= p.Y+7; y++ {
			row := ""
			for x := p.X - 12; x <= p.X+12; x++ {
				ch := " "
				if y >= 0 && y < m.MapHeight && x >= 0 && x < m.MapWidth && m.Surveyed[y*m.MapWidth+x] {
					ch = string(m.mapMark(Point{x, y}))
					if a := m.Packs[Point{x, y}]; ch == "!" {
						ch = "!"
						for _, enemy := range a.Members {
							if !enemy.IsDead && enemy.HP > 0 {
								if a.visualID == 0 {
									nextPackID++
									a.visualID = nextPackID
								}
								sightings[strconv.Itoa((y-p.Y+7)*25+x-p.X+12)] = J{"pack": a.visualID, "chasing": a.Chasing, "type": enemy.Type, "aspect": enemy.Affix, "count": a.LivingCount()}
								break
							}
						}
					}
				}
				row += ch
			}
			grid = append(grid, row)
		}
		for _, h := range m.Party {
			party = append(party, m.heroCard(h))
		}
		carriers, passengers := m.rescueOrder()
		for rank, h := range passengers {
			card := party[m.heroIndex(h)]
			card["rescueRank"] = rank
			card["noCarrier"] = !m.InTown && rank >= carriers
		}
		round := 0
		if c := m.Combat; c != nil {
			round = c.Round
			for _, a := range c.Pack.Members {
				if !a.IsDead && a.HP > 0 {
					mobs = append(mobs, J{"combo": comboFor(m.pendingHero(), a), "state": monsterState(a), "aspect": a.Affix, "level": a.Level, "type": a.form(), "hunter": a.Hunter, "lord": a.Lord, "black": a.Lord != 0 && c.Rite.Black, "fallen": c.Rite.Fallen, "second": a.Lord != 0 && c.Rite.Second, "style": mobStyle(a), "id": a.ID, "name": a.title(m.Lang), "hp": a.HP, "max": a.MaxHP, "target": a == m.pickTarget()})
				}
			}
		}
		msg := ""
		if len(m.Logs) > 0 {
			msg = m.Logs[len(m.Logs)-1].text()
		}
		if m.InTown {
			msg = []string{"Рынок", "Магистрат", "Храм", "Таверна", "Гильдия", "Кузница", "Дубильня", "Алхимик", "Врата подземелья"}[m.TownPhase]
		}
		venue := ""
		if m.InTown {
			e := m.TownEst
			k := []string{"", "", e.ChurchKey, e.TavernKey, e.GuildKey, e.SmithyKey, e.TanneryKey, e.AlchemistKey, ""}[m.TownPhase]
			if k != "" {
				venue = T(m.Lang, k)
			}
		}
		q := m.CurrentQuest
		if m.visualAttack != nil {
			actor = m.visualAttack
		} else if actor != nil && actor["hero"] == false {
			actor = nil
		}
		var service J
		if m.InTown && m.TownVisit && !m.ManualMode {
			service = J{"before": m.entryGold, "rows": m.receipts, "leaving": m.TownLeaving, "summary": m.autoSummary()}
		}
		reply := J{"orders": m.orderRows(&m.provisions), "sharedPotions": m.reserveCards(), "camp": m.campHint(), "manualRest": manualRest, "rest": m.RestTurnsLeft, "service": service, "food": m.provisions, "quest": T(m.Lang, q.TitleKey), "done": q.Completed, "reward": q.RewardGold, "count": q.Current, "required": q.TargetCount, "sightings": sightings, "venue": venue, "actor": actor, "result": result, "tx": m.TownPos.X, "ty": m.TownPos.Y, "goal": goal, "visit": m.TownVisit, "shop": m.shop(), "phase": m.TownPhase, "survey": survey, "seed": seed, "grid": grid, "x": p.X, "y": p.Y, "party": party, "enemies": mobs, "combat": m.Combat != nil, "round": round, "waiting": m.awaitingCommand(), "town": m.InTown, "floor": m.Floor, "gold": m.Gold, "manual": m.ManualMode, "dead": m.State == StateDefeat, "log": msg, "steps": m.Stats.TotalSteps}
		if m.hallEvent != "" {
			reply["hallEvent"] = m.hallEvent
		}
		if m.InTown && m.TownVisit {
			// Presentation only, in TownPhase order. Zero entries have no magistrate offer.
			reply["hallRanks"] = [9]int{2: m.Legacy.ChurchLevel, 3: m.Legacy.TavernLevel, 5: m.Legacy.SmithyLevel, 6: m.Legacy.TanneryLevel}
			if m.TownPhase == TownPhaseDepart {
				reply["gateReady"] = !m.ManualMode || m.GateState.Mode == gateModeFloors || m.GateState.Cursor == 0
			}
		}
		if a := m.manualPartner(); a != nil {
			reply["partner"] = a.DisplayName(m.Lang)
		}
		if m.awaitingCommand() && m.Combat.PotionMenu {
			for i, h := range m.Party {
				if h == m.Combat.PotionTo {
					reply["beltTarget"] = i
				}
			}
		}
		reply["hunt"] = m.huntView(seed)
		reply["voice"] = m.fieldVoice()
		reply["vigil"] = m.vigilInfo()
		reply["near"] = m.surroundings()
		reply["wards"] = m.Crossing.Wards
		reply["site"] = m.siteView()
		reply["tale"] = m.taleView()
		reply["promise"] = m.promise()
		reply["memory"] = ""
		if n := len(m.Chronicle.Entries); n > 0 {
			reply["memory"] = m.Chronicle.Entries[n-1]
		}
		reply["shroud"] = m.Shroud
		reply["city"] = m.cityState()
		reply["crossing"] = m.approachInfo()
		m.announceStrike()
		reply["danger"] = m.dangerView()
		reply["journey"] = m.progressView()
		if m.InTown && !m.TownVisit {
			reply["formation"] = m.Town.formation(m.TownPos)
		}
		reply["warehouse"] = len(m.Storage)
		reply["reports"] = m.LastOuting != nil
		if loaded != nil {
			reply["view"] = json.RawMessage(loaded.View)
			reply["draft"] = drafting
			reply["actor"] = nil
		}
		reply["queue"] = m.initiative()
		reply["sequence"] = m.ActionNo
		reply["history"] = m.History
		if m.trace != nil && len(m.trace.events) > 0 {
			reply["events"] = m.trace.events
		}
		enc.Encode(reply)
	}
}

func (m *Model) heroCard(h *Hero) J {
	w, label := weapon(h)
	skin := w
	if h.Weapon != nil {
		switch h.Weapon.BaseNameKey {
		case "item.warlock.weapon.2", "item.warlock.weapon.4":
			skin = "book"
		case "item.warlock.weapon.3":
			skin = "dagger"
		case "item.tank.weapon.3", "item.paladin.weapon.3":
			skin = "mace"
		}
	}
	items := []string{label, "—", "—", "—"}
	forms := make([]int, 4)
	durability := [4]int{-1, -1, -1, -1}
	for i, piece := range []*EquipItem{h.Weapon, h.Head, h.Chest, h.Legs} {
		if piece != nil {
			durability[i] = 100 - piece.Wear
			key := piece.BaseNameKey
			forms[i], _ = strconv.Atoi(key[strings.LastIndexByte(key, '.')+1:])
		}
	}
	for i, piece := range []*EquipItem{h.Head, h.Chest, h.Legs} {
		if piece != nil {
			items[i+1] = piece.DisplayName(m.Lang)
		}
	}
	return J{"dead": h.IsDead, "downed": h.IsDowned, "injury": h.Injury.Kind, "injuryText": h.injuryText(), "durability": durability, "guard": h.IsGuarding, "persona": h.nature(), "reservePct": h.reservePercent(), "roster": h.RosterID, "paths": h.pathCards(), "path": h.Specialty, "planned": h.Planned, "tuition": h.tuition(), "guild": m.canRetrain(), "state": m.heroStatus(h), "cost": m.skillPrice(h), "wardrobe": wardrobe(h), "forms": forms, "items": items, "gear": equipment(h), "xp": h.Exp, "need": h.NextLevelExp(), "supplies": m.supplyCard(h), "potions": len(h.Potions), "skin": skin, "style": w, "weapon": label, "sex": h.Gender, "class": h.Class, "lineage": h.RaceName(m.Lang), "name": h.DisplayName(m.Lang), "role": T(m.Lang, "class."+string(h.Class)+".name"), "race": h.Race, "hp": h.HP, "max": h.MaxHP, "mp": h.MP, "mana": h.MaxMP, "level": h.Level, "stress": h.Stress, "active": m.pendingHero() == h}
}
