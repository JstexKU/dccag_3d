package main

func (m *Model) executeCombatTurn() {
	if m.Combat == nil {
		return
	}

	if m.Combat.FleeCooldown > 0 {
		m.Combat.FleeCooldown--
	}

	// 1. Победа
	if m.Combat.Pack.LivingCount() == 0 {
		m.addEvent(logHeal, "combat.log.pack_defeated")
		m.afterBattle()
		m.advance("win")
		m.harvestVictory(m.Combat.Pack)
		m.winChronicle()
		m.sealVictory()
		m.lordPrize()
		delete(m.Packs, m.Combat.Pos)

		// Если это была последняя стая на этаже — контракт на зачистку закрывается сразу в бою
		if len(m.Packs) == 0 {
			m.checkQuestProgress(QuestPurgeBiome, "", 1)
		}

		m.PartyPos = m.Combat.Pos
		m.clearCombatStatuses()
		m.Combat = nil
		m.revealFog()
		if !m.isPartyWiped() && !m.huntWin() {
			m.vigilWin()
		}
		return
	}

	// 2. Поражение (все погибли или лежат без сознания)
	if m.isPartyWiped() {
		m.State = StateDefeat
		m.Combat = nil
		m.RestartCountdown = 10
		return
	}

	// Track the cost of a failed escape separately from the attack that follows it.
	// 3–4. Экстренное отступление и побег — решения автопилота; в ручном режиме их принимает игрок (F).
	if !m.ManualMode {
		retreatReason := m.evaluateRetreat()
		if m.shouldForceRetreatFromCombat(retreatReason) {
			m.forceRetreatToTown(retreatReason)
			return
		}

		if m.shouldAttemptFlee() {
			m.beginTrace(m.Combat, m.Combat.TurnQueue[m.Combat.TurnIdx%len(m.Combat.TurnQueue)])
			m.trace.actor = -101
			m.trace.names[-101] = "Побег"
			m.attemptFlee()
			if m.Combat == nil {
				return
			}
		}
	}

	// 5. Обычный ход
	if m.Combat.TurnIdx >= len(m.Combat.TurnQueue) {
		m.Combat.TurnIdx = 0
		m.Combat.Round++
	}
	current := m.Combat.TurnQueue[m.Combat.TurnIdx]
	m.Combat.TurnIdx++
	var escape []BattleEvent
	if m.trace != nil && m.trace.actor == -101 {
		escape = m.trace.events
	}
	m.beginTrace(m.Combat, current)
	m.trace.events = escape
	defer m.finishTrace()
	defer m.finishRite()

	enrageMult := enemyEnrage(m.Combat.Round)
	if m.Combat.Round > 15 {
		m.Stats.EnrageProcs++
	}

	if current.Type == CombatantHero {
		h := current.HeroRef
		if h.IsDead || h.IsDowned {
			return
		}

		if m.Combat.Rite.Second && m.Combat.Charged {
			m.Combat.Rite.Chances++
		}
		// Команда игрока (ручной режим) забирается один раз и сбрасывается.
		var cmd ManualCmd
		mpAtChoice := h.MP
		if m.ManualMode {
			cmd = m.Combat.Cmd
			m.Combat.Cmd = ManualCmd{}
			m.Combat.PotionMenu = false
		}

		// Расовая пассивка: регенерация маны эльфа
		raceMod := GetRaceModifiers(h.Race)
		if raceMod.ManaRegen > 0 && h.MP < h.MaxMP {
			h.MP = min(h.MaxMP, h.MP+raceMod.ManaRegen)
		}

		// Суффикс «Медитации»: мана возвращается каждый ход боя
		if regen := h.manaRegen(); regen > 0 {
			h.MP = min(h.MaxMP, h.MP+regen)
		}

		// Яд и холод от мутантов: отравленный теряет здоровье, скованный может потерять ход.
		if m.tickHeroStatuses(h) {
			return
		}

		m.pathStart(h)
		defer m.pathFollow(h)
		m.checkAndDrinkPotions(h)
		hName := h.DisplayName(m.Lang)

		if h.Affliction == AfflictionParanoid && m.randomSource().Intn(100) < 35 {
			verb := TVerb(m.Lang, h.Gender, "cower")
			m.emitBattle(m.trace.actor, m.trace.actor, "fear", 0)
			m.addEvent(logStress, "combat.log.paranoid", hName, verb)
			return
		}

		var targetMob *Monster
		if m.adaptive() {
			targetMob = m.attackPlan(h)
			cmd = m.partyAction(h, targetMob)
		} else {
			targetMob = m.pickTarget()
		}
		// Do not punish emergency aid or count mana regenerated after input.
		if !m.ManualMode || mpAtChoice >= returnGuardCost {
			m.markOpportunity(h, cmd)
		}
		forceSkill := cmd.Kind == CmdSkill
		useSkills := cmd.Kind != CmdStrike

		switch cmd.Kind {
		case CmdReturnGuard:
			m.returnGuard(h, cmd.Target)
			return
		case CmdRescue:
			h.spendMP(escapeCost)
			m.Combat.Evacuated = true
			if other := m.Party[m.Combat.Marked]; other != h {
				m.Combat.SavedPair = pair(h, other)
				m.rememberRescue(h, other)
			}
			m.emitBattle(m.trace.actor, -1-m.Combat.Marked, "rescue", 0)
			return
		case CmdGuard, CmdCover:
			if cmd.Kind == CmdCover {
				m.Combat.Marked = -1 - m.trace.actor
			}
			m.manualGuard(h)
			m.emitBattle(m.trace.actor, m.trace.actor, "guard", 0)
			return
		case CmdPotion:
			m.manualPotion(h, cmd)
			return
		}
		mpBefore := h.MP

		skillCost := m.skillPrice(h)
		if useSkills && h.MP < skillCost {
			h.Use.ShortMP++
		}

		// ==================== БОЛЬШИЕ И СРЕДНИЕ УМЕНИЯ (10 КЛАССОВ) ====================

		// 1. ТАНК
		if useSkills && h.Class == ClassTank {
			if h.MP >= skillCost && !h.IsGuarding {
				m.paySkill(h, skillCost)
				h.IsGuarding = true
				h.AddBlock()
				h.PullAggro()
				m.checkAndAwardTitle(h)
				m.addEvent(logHeal, "combat.log.tank_stance", hName)
			} else if h.MP >= 6 && targetMob != nil && targetMob.Atk >= 12 && (forceSkill || m.randomSource().Intn(100) < 45) {
				m.paySkill(h, 6)
				bashDmg := h.TotalDef() + 4
				bashDmg = m.signedHit(h, targetMob, bashDmg, "skill")
				h.Feats.DamageDealt += bashDmg
				targetMob.Atk = max(2, targetMob.Atk-3)
				h.AddBlock()
				m.addEvent(logHeal, "combat.log.tank_bash", hName, bashDmg)
				if targetMob.HP <= 0 {
					if h.Race == RaceDemonkin {
						h.MP = min(h.MaxMP, h.MP+3)
					}
					m.onMonsterKilled(h, targetMob)
				}
				return
			}
		}

		// 2. ПАЛАДИН
		if useSkills && h.Class == ClassPaladin {
			woundedAlly := m.triage(h)

			if woundedAlly != nil && h.MP >= skillCost {
				m.paySkill(h, skillCost)
				healAmt := m.paladinHeal(h)
				woundedAlly.HP = min(woundedAlly.MaxHP, woundedAlly.HP+healAmt)
				m.hpEvent(woundedAlly, "heal")
				m.noteHealing(h, woundedAlly)
				woundedAlly.Stress = max(0, woundedAlly.Stress-10)
				h.Feats.HealsGiven += healAmt
				verb := TVerb(m.Lang, h.Gender, "perform")
				m.addEvent(logHeal, "combat.log.paladin_heal", hName, verb, woundedAlly.DisplayName(m.Lang), healAmt)
				m.checkAndAwardTitle(h)
				return
			} else if h.MP >= 6 && targetMob != nil && (forceSkill || m.randomSource().Intn(100) < 50) {
				m.paySkill(h, 6)
				smiteDmg := h.TotalAtk() + (h.TotalDef() / 3) + 3
				smiteDmg = m.signedHit(h, targetMob, smiteDmg, "skill")
				h.Feats.DamageDealt += smiteDmg
				h.IsGuarding = true
				h.AddBlock()
				m.addEvent(logGold, "combat.log.paladin_smite", hName, smiteDmg)
				if targetMob.HP <= 0 {
					if h.Race == RaceDemonkin {
						h.MP = min(h.MaxMP, h.MP+3)
					}
					m.onMonsterKilled(h, targetMob)
				}
				return
			}
		}

		// 3. ВОИН
		if useSkills && h.Class == ClassWarrior {
			if h.MP >= skillCost && !h.IsBerserk {
				m.paySkill(h, skillCost)
				h.IsBerserk = true
				m.addEvent(logFire, "combat.log.warrior_rage", hName)
			} else if h.MP >= 7 && m.Combat.Pack.LivingCount() >= 2 && (forceSkill || m.randomSource().Intn(100) < 55) {
				m.paySkill(h, 7)
				cleaveDmg := h.TotalAtk() + 2
				hitCount := 0
				for _, mob := range m.Combat.Pack.Members {
					if !mob.IsDead && hitCount < 2 {
						h.Feats.DamageDealt += m.signedHit(h, mob, cleaveDmg, "skill")
						if mob.HP <= 0 {
							if h.Race == RaceDemonkin {
								h.MP = min(h.MaxMP, h.MP+3)
							}
							m.onMonsterKilled(h, mob)
						}
						hitCount++
					}
				}
				m.addEvent(logDanger, "combat.log.warrior_cleave", hName, hitCount, cleaveDmg)
				return
			}
		}

		// 4. МОНАХ
		if useSkills && h.Class == ClassMonk {
			if m.Combat.Pack.LivingCount() > 0 && h.MP >= skillCost {
				m.paySkill(h, skillCost)
				h.IsCharged = true
				flurryDmg := (h.TotalAtk() / 2) + 3
				hits := 0
				for _, mob := range m.Combat.Pack.Members {
					if !mob.IsDead && hits < 3 {
						h.Feats.DamageDealt += m.signedHit(h, mob, flurryDmg, "skill")
						if mob.HP <= 0 {
							if h.Race == RaceDemonkin {
								h.MP = min(h.MaxMP, h.MP+3)
							}
							m.onMonsterKilled(h, mob)
						}
						hits++
					}
				}
				m.addEvent(logAccent, "combat.log.monk_flurry", hName, hits, flurryDmg)
				return
			} else if h.MP >= 6 && targetMob != nil {
				m.paySkill(h, 6)
				palmDmg := h.TotalAtk() + 3
				palmDmg = m.signedHit(h, targetMob, palmDmg, "skill")
				h.Feats.DamageDealt += palmDmg
				targetMob.Speed = max(1, targetMob.Speed-4)
				h.AddCCDuration()
				m.addEvent(logFount, "combat.log.monk_palm", hName, palmDmg)
				if targetMob.HP <= 0 {
					if h.Race == RaceDemonkin {
						h.MP = min(h.MaxMP, h.MP+3)
					}
					m.onMonsterKilled(h, targetMob)
				}
				return
			}
		}

		// 5. РАЗБОЙНИК
		if useSkills && h.Class == ClassRogue {
			if h.MP >= skillCost && !h.IsStealthed {
				m.paySkill(h, skillCost)
				h.IsStealthed = true
				h.AddBackstab()
				verb := TVerb(m.Lang, h.Gender, "vanish")
				m.addEvent(logAccent, "combat.log.rogue_stealth", hName, verb)
			} else if h.MP >= 6 && targetMob != nil && targetMob.HP > 20 && (forceSkill || m.randomSource().Intn(100) < 50) {
				m.paySkill(h, 6)
				poisonDmg := h.TotalAtk() + 6
				poisonDmg = m.signedHit(h, targetMob, poisonDmg, "skill")
				h.Feats.DamageDealt += poisonDmg
				m.addEvent(logStress, "combat.log.rogue_poison", hName, poisonDmg)
				if targetMob.HP <= 0 {
					if h.Race == RaceDemonkin {
						h.MP = min(h.MaxMP, h.MP+3)
					}
					m.onMonsterKilled(h, targetMob)
				}
				return
			}
		}

		// 6. СЛЕДОПЫТ
		if useSkills && h.Class == ClassRanger {
			if targetMob != nil && h.MP >= skillCost && targetMob.Atk >= 12 && (forceSkill || m.randomSource().Intn(100) < 60) {
				m.paySkill(h, skillCost)
				trapDmg := 8 + (m.Floor * 2)
				trapDmg = m.signedHit(h, targetMob, trapDmg, "skill")
				h.Feats.DamageDealt += trapDmg
				targetMob.Atk = max(2, targetMob.Atk-5)
				h.AddCCDuration()
				m.addEvent(logAccent, "combat.log.ranger_trap", hName, m.monsterName(targetMob), trapDmg)
				if targetMob.HP <= 0 {
					if h.Race == RaceDemonkin {
						h.MP = min(h.MaxMP, h.MP+3)
					}
					m.onMonsterKilled(h, targetMob)
				}
				return
			} else if h.MP >= 6 && m.Combat.Pack.LivingCount() >= 2 {
				m.paySkill(h, 6)
				volleyDmg := h.TotalAtk() + 1
				for _, mob := range m.Combat.Pack.Members {
					if !mob.IsDead && (mob.Type == MobImp || mob.Type == MobPhantom || mob.Type == MobVoidDemon || mob.Type == MobDryad || mob.Type == MobTomeBook || mob.Type == MobAstralWeaver) {
						h.Feats.DamageDealt += m.signedHit(h, mob, volleyDmg, "skill")
						if mob.HP <= 0 {
							if h.Race == RaceDemonkin {
								h.MP = min(h.MaxMP, h.MP+3)
							}
							m.onMonsterKilled(h, mob)
						}
					}
				}
				m.addEvent(logFire, "combat.log.ranger_volley", hName, volleyDmg)
				return
			}
		}

		// 7. КЛИРИК
		if useSkills && h.Class == ClassCleric {
			var downedAlly *Hero
			for _, ally := range m.Party {
				if ally.IsDowned && !ally.IsDead {
					downedAlly = ally
					break
				}
			}

			if downedAlly != nil && h.MP >= (skillCost+4) && h.ReviveCooldown <= 0 {
				m.paySkill(h, skillCost+4)
				h.ReviveCooldown = 3
				m.rememberRescue(h, downedAlly)
				if m.Combat.RevivedBy == nil {
					m.Combat.RevivedBy = map[rescueLink]bool{}
				}
				m.Combat.RevivedBy[rescueLink{h.RosterID, downedAlly.RosterID}] = true
				downedAlly.IsDowned = false
				reviveHP := max(12, downedAlly.MaxHP/4)
				downedAlly.HP = reviveHP
				m.hpEvent(downedAlly, "revive")
				m.tell(h, "Подъём", downedAlly.DisplayName(m.Lang)+", вставай! Я рядом.", "Возвращаю товарища в строй, пока не поздно.")
				downedAlly.Stress = max(0, downedAlly.Stress-20)
				h.AddRevive()
				m.checkAndAwardTitle(h)
				m.Stats.Resurrections++

				m.Stats.FallenHeroes = append(m.Stats.FallenHeroes, FallenHeroRecord{
					FullName: downedAlly.FullName(m.Lang),
					Class:    downedAlly.Class,
					Cause:    T(m.Lang, "combat.log.cleric_revive_cause"),
					Floor:    m.Floor,
					Revived:  true,
				})

				m.addEvent(logHeal, "combat.log.cleric_revive", hName, downedAlly.DisplayName(m.Lang), reviveHP)
				return
			}

			criticalAlly := m.triage(h)

			if criticalAlly != nil && h.MP >= skillCost && h.Affliction != AfflictionSelfish {
				m.paySkill(h, skillCost)
				hAmt := m.clericHeal(m.Combat.Round, m.randomSource().Intn(8))
				criticalAlly.HP = min(criticalAlly.MaxHP, criticalAlly.HP+hAmt)
				m.hpEvent(criticalAlly, "heal")
				m.noteHealing(h, criticalAlly)
				criticalAlly.Stress = max(0, criticalAlly.Stress-10)
				h.Feats.HealsGiven += hAmt
				verb := TVerb(m.Lang, h.Gender, "heal")
				m.addEvent(logHeal, "combat.log.cleric_heal", hName, verb, criticalAlly.DisplayName(m.Lang), hAmt)
				m.checkAndAwardTitle(h)
				return
			} else if !h.IsAura && h.MP >= (skillCost+6) {
				m.paySkill(h, skillCost)
				h.IsAura = true
				m.addEvent(logFount, "combat.log.cleric_aura", hName)
			} else if h.MP >= 7 && targetMob != nil && (forceSkill || m.randomSource().Intn(100) < 40) {
				m.paySkill(h, 7)
				smiteDmg := h.TotalAtk() + 4
				smiteDmg = m.signedHit(h, targetMob, smiteDmg, "skill")
				h.Feats.DamageDealt += smiteDmg
				if lowest := m.getRandomLivingHero(); lowest != nil && lowest.HP < lowest.MaxHP {
					lowest.HP = min(lowest.MaxHP, lowest.HP+4)
					m.hpEvent(lowest, "heal")
				}
				verb := TVerb(m.Lang, h.Gender, "unleash")
				m.addEvent(logFount, "combat.log.cleric_smite", hName, verb, smiteDmg)
				if targetMob.HP <= 0 {
					if h.Race == RaceDemonkin {
						h.MP = min(h.MaxMP, h.MP+3)
					}
					m.onMonsterKilled(h, targetMob)
				}
				return
			}
		}

		// 8. БАРД
		if useSkills && h.Class == ClassBard {
			hasHighStress := false
			for _, ally := range m.Party {
				if !ally.IsDead && !ally.IsDowned && ally.Stress >= 50 {
					hasHighStress = true
					break
				}
			}

			if hasHighStress && h.MP >= skillCost {
				m.paySkill(h, skillCost)
				for _, ally := range m.Party {
					if !ally.IsDead && !ally.IsDowned {
						ally.Stress = max(0, ally.Stress-15)
						if ally.Stress < 60 {
							ally.Affliction = AfflictionNone
						}
					}
				}
				h.RemoveDot()
				m.cleansePartyStatuses()
				m.addEvent(logPotion, "combat.log.bard_ballad", hName)
				return
			} else if h.MP >= 6 && m.Combat.Pack.LivingCount() >= 2 {
				m.paySkill(h, 6)
				dissonanceDmg := (h.TotalAtk() / 2) + 2
				for _, mob := range m.Combat.Pack.Members {
					if !mob.IsDead {
						h.Feats.DamageDealt += m.signedHit(h, mob, dissonanceDmg, "skill")
						mob.Atk = max(1, mob.Atk-2)
						if mob.HP <= 0 {
							if h.Race == RaceDemonkin {
								h.MP = min(h.MaxMP, h.MP+3)
							}
							m.onMonsterKilled(h, mob)
						}
					}
				}
				m.addEvent(logStress, "combat.log.bard_dissonance", hName, dissonanceDmg)
				return
			}
		}

		// 9. МАГ
		if useSkills && h.Class == ClassMage {
			if m.Combat.HasBarrel && h.MP >= skillCost {
				m.paySkill(h, skillCost)
				m.Combat.HasBarrel = false
				m.Stats.BarrelsBlown++
				// Квест «Огненный шквал»: учёт подрыва бочки
				m.checkQuestProgress(QuestPyromania, "", 1)
				h.AddManaBurst()
				barrelDmg := 22 + (m.Floor * 3)
				m.addEvent(logBarrel, "combat.log.mage_barrel", hName, barrelDmg)
				for _, mob := range m.Combat.Pack.Members {
					if !mob.IsDead {
						h.Feats.DamageDealt += m.signedHit(h, mob, barrelDmg, "skill")
						if mob.HP <= 0 {
							if h.Race == RaceDemonkin {
								h.MP = min(h.MaxMP, h.MP+3)
							}
							m.onMonsterKilled(h, mob)
						}
					}
				}
				m.checkAndAwardTitle(h)
				return
			} else if m.Combat.Pack.LivingCount() >= 2 && h.MP >= skillCost {
				m.paySkill(h, skillCost)
				aoeDmg := h.TotalAtk() + 5
				h.AddManaBurst()
				h.AddCCDuration()
				verb := TVerb(m.Lang, h.Gender, "blanket")
				m.addEvent(logFire, "combat.log.mage_storm", hName, verb, aoeDmg)
				for _, mob := range m.Combat.Pack.Members {
					if !mob.IsDead {
						h.Feats.DamageDealt += m.signedHit(h, mob, aoeDmg, "skill")
						if mob.HP <= 0 {
							if h.Race == RaceDemonkin {
								h.MP = min(h.MaxMP, h.MP+3)
							}
							m.onMonsterKilled(h, mob)
						}
					}
				}
				m.checkAndAwardTitle(h)
				return
			} else if h.MP >= 6 && m.Combat.Pack.LivingCount() >= 2 {
				m.paySkill(h, 6)
				chainDmg := h.TotalAtk() + 3
				hits := 0
				for _, mob := range m.Combat.Pack.Members {
					if !mob.IsDead && hits < 2 {
						h.Feats.DamageDealt += m.signedHit(h, mob, chainDmg, "skill")
						if mob.HP <= 0 {
							if h.Race == RaceDemonkin {
								h.MP = min(h.MaxMP, h.MP+3)
							}
							m.onMonsterKilled(h, mob)
						}
						hits++
					}
				}
				m.addEvent(logAccent, "combat.log.mage_lightning", hName, chainDmg)
				return
			} else {
				if eliteMob := m.Combat.Pack.GetHighestHPFocus(); eliteMob != nil && !m.ManualMode && !m.adaptive() {
					targetMob = eliteMob
				}
			}
		}

		// 10. ЧЕРНОКНИЖНИК
		if useSkills && h.Class == ClassWarlock {
			if h.HP > 15 && h.MP >= skillCost {
				needMana := false
				for _, ally := range m.Party {
					if !ally.IsDead && !ally.IsDowned && ally != h && float64(ally.MP)/float64(ally.MaxMP) <= 0.30 {
						needMana = true
						break
					}
				}

				if needMana {
					m.paySkill(h, skillCost)
					h.loseHP(6)
					m.hpEvent(h, "sacrifice")
					for _, ally := range m.Party {
						if !ally.IsDead && !ally.IsDowned && ally != h {
							ally.MP = min(ally.MaxMP, ally.MP+12)
						}
					}
					h.AddManaBurst()
					m.addEvent(logDanger, "combat.log.warlock_sacrifice", hName)
					return
				}
			}

			if h.MP >= 6 && targetMob != nil {
				m.paySkill(h, 6)
				drainDmg := h.TotalAtk() + 4
				drainDmg = m.signedHit(h, targetMob, drainDmg, "skill")
				healSelf := drainDmg / 2
				h.HP = min(h.MaxHP, h.HP+healSelf)
				m.hpEvent(h, "heal")
				h.Feats.DamageDealt += drainDmg
				m.addEvent(logFire, "combat.log.warlock_drain", hName, drainDmg, healSelf)
				if targetMob.HP <= 0 {
					if h.Race == RaceDemonkin {
						h.MP = min(h.MaxMP, h.MP+3)
					}
					m.onMonsterKilled(h, targetMob)
				}
				return
			}
		}

		if targetMob == nil {
			return
		}

		if cmd.Kind == CmdSkill && h.MP == mpBefore {
			m.addEvent(logSubtle, "ctl.no_skill", hName)
		}

		mobDisplayName := m.monsterName(targetMob)
		for i, member := range m.Party {
			if h == member {
				style, _ := weapon(h)
				m.visualAttack = J{"hero": true, "id": i, "style": style, "enemy": targetMob.ID, "outcome": "hit"}
				break
			}
		}

		if (targetMob.Type == MobSkeleton || targetMob.Type == MobGolem || targetMob.Type == MobGargoyle || targetMob.Type == MobSproutSkeleton || targetMob.Type == MobObsidianBeetle || targetMob.Type == MobFallenCrusader) && m.randomSource().Intn(100) < 25 {
			m.visualAttack["outcome"] = "block"
			m.addEvent(logSubtle, "combat.log.mob_block", mobDisplayName)
			return
		}

		d20 := m.randomSource().Intn(20) + 1
		hitRoll := d20 + (h.TotalAtk() / 3)
		targetAC := 10 + targetMob.Defense
		critThreshold := m.critThreshold(h)
		bonusDmg := 0
		armorPierce := 0

		// Реликвия «Печать Инквизитора»: чистый урон и пробитие брони по демонам, нежити и боссам
		if m.Relic != nil && m.Relic.BaneDmgBonus > 0 {
			isBaneTarget := (m.Combat != nil && m.Combat.Pack != nil && m.Combat.Pack.IsMiniBoss) ||
				targetMob.Type == MobDragon ||
				targetMob.Type == MobSkeleton || targetMob.Type == MobDrowned || targetMob.Type == MobSproutSkeleton ||
				targetMob.Type == MobMinerGhoul || targetMob.Type == MobImp || targetMob.Type == MobVoidDemon ||
				targetMob.Type == MobBloodCultist || targetMob.Type == MobPhantom
			if isBaneTarget {
				bonusDmg += m.Relic.BaneDmgBonus
				armorPierce += targetMob.Defense / 2
			}
		}

		// ==================== МАЛЫЕ НАВЫКИ (3-5 MP) ====================
		minorClass := h.Class
		if !useSkills {
			minorClass = ""
		}
		switch minorClass {
		case ClassMage:
			if h.MP >= 5 {
				m.paySkill(h, 5)
				bonusDmg += 5
				m.addEvent(logFire, "combat.log.fire_arrow", hName)
			}
		case ClassCleric:
			if h.MP >= 4 {
				m.paySkill(h, 4)
				for _, ally := range m.Party {
					if !ally.IsDead && !ally.IsDowned && ally.Stress > 0 {
						ally.Stress = max(0, ally.Stress-6)
						h.RemoveDot()
						m.cleanseStatuses(ally)
						m.addEvent(logFount, "combat.log.blessing", hName, ally.DisplayName(m.Lang))
						break
					}
				}
			}
		case ClassWarrior:
			if h.MP >= 4 && h.MP < skillCost {
				m.paySkill(h, 4)
				bonusDmg += 3
				armorPierce = 3
				m.addEvent(logDanger, "combat.log.crush_strike", hName)
			}
		case ClassRogue:
			if h.MP >= 3 && h.MP < skillCost {
				m.paySkill(h, 3)
				critThreshold = 17
				h.StealLoot()
				m.addEvent(logAccent, "combat.log.quick_cut", hName)
			}
		case ClassTank:
			if h.MP >= 4 {
				m.paySkill(h, 4)
				h.BaseDef += 2
				h.PullAggro()
				m.addEvent(logHeal, "combat.log.taunt", hName)
			}
		case ClassPaladin:
			if h.MP >= 3 {
				m.paySkill(h, 3)
				h.BaseDef += 2
				h.Stress = max(0, h.Stress-4)
				m.addEvent(logHeal, "combat.log.paladin_minor", hName)
			}
		case ClassRanger:
			if h.MP >= 4 {
				m.paySkill(h, 4)
				armorPierce = 4
				bonusDmg += 3
				m.addEvent(logFire, "combat.log.ranger_minor", hName)
			}
		case ClassMonk:
			if h.MP >= 3 {
				m.paySkill(h, 3)
				bonusDmg += 4
				m.addEvent(logAccent, "combat.log.monk_minor", hName)
			}
		case ClassBard:
			if h.MP >= 3 {
				m.paySkill(h, 3)
				for _, ally := range m.Party {
					if !ally.IsDead && !ally.IsDowned && (ally.Class == ClassMage || ally.Class == ClassCleric || ally.Class == ClassWarlock) && ally.MP < ally.MaxMP {
						ally.MP = min(ally.MaxMP, ally.MP+5)
						m.addEvent(logPotion, "combat.log.bard_minor", hName, ally.DisplayName(m.Lang))
						break
					}
				}
			}
		case ClassWarlock:
			if h.MP >= 4 {
				m.paySkill(h, 4)
				armorPierce = 6
				bonusDmg += 2
				m.addEvent(logStress, "combat.log.warlock_minor", hName)
			}
		}

		bonusDmg += h.furyBonus() // суффикс «Ярости»: раненый герой бьёт сильнее
		armorPierce += h.enchantPierce(targetMob)
		isCrit := d20 >= critThreshold || h.IsStealthed
		isFumble := d20 == 1 && !h.IsStealthed

		if isFumble {
			m.visualAttack["outcome"] = "miss"
			verb := TVerb(m.Lang, h.Gender, "miss")
			m.addEvent(logSubtle, "combat.log.fumble", hName, verb)
			return
		}
		if hitRoll < targetAC && !isCrit {
			m.visualAttack["outcome"] = "block"
			m.addEvent(logSubtle, "combat.log.armor_deflect", mobDisplayName, hName)
			return
		}

		effectiveDef := max(0, targetMob.Defense-armorPierce)
		varRand := max(4, h.TotalAtk()/2)
		dmg := h.TotalAtk() + m.randomSource().Intn(varRand) - (effectiveDef / 2) + bonusDmg
		dmg = max(4+(m.Floor/2), dmg)

		if isCrit {
			m.visualAttack["critical"] = true
			dmg = int(float64(dmg) * 1.8)
			h.Feats.CritsLanded++
			h.AddCriticalStrike()
			// Квест «Точечные удары»: учёт критического попадания
			m.checkQuestProgress(QuestCriticalStrikes, "", 1)
			m.checkAndAwardTitle(h)
			m.addEvent(logDanger, "combat.log.crit", d20, hName)
			h.IsStealthed = false
		}

		dmg = m.signedHit(h, targetMob, dmg, "strike")
		h.Feats.DamageDealt += dmg

		lifesteal := raceMod.LifeStealPercent
		if it := h.Weapon; it != nil && it.Suffix != nil && it.Suffix.Effect == SuffVampirism {
			lifesteal += 0.25
		}
		if lifesteal > 0 {
			leechHP := int(float64(dmg) * lifesteal)
			if leechHP > 0 {
				h.HP = min(h.MaxHP, h.HP+leechHP)
				m.hpEvent(h, "leech")
			}
		}

		m.checkAndAwardTitle(h)
		hitVerb := TVerb(m.Lang, h.Gender, "deal")
		m.addEvent(logPlain, "combat.log.hit", hName, hitVerb, dmg, mobDisplayName, targetMob.HP)

		// Зачарование и стихия оружия: пламя, яд, лёд, молния
		m.applyWeaponEffects(h, targetMob, dmg)

		if targetMob.HP <= 0 {
			if h.Race == RaceDemonkin {
				h.MP = min(h.MaxMP, h.MP+3)
			}
			m.onMonsterKilled(h, targetMob)
		}
		return
	}

	if current.Type == CombatantMonster {
		mob := current.MonsterRef
		if mob.IsDead {
			return
		}
		if m.tickMonsterStatuses(mob) {
			m.Combat.Aimer = 0 // яд клинка может убить монстра до его хода
			return
		}

		if mob.Lord != 0 && (m.Combat.Rite.Waking || m.Combat.Rite.Second && m.Combat.Charged && m.Combat.Rite.Chances < m.Combat.Rite.needed()) {
			// Allow two responses even when the phase changes just before the boss acts.
			m.Combat.Rite.Chances = m.Combat.Rite.needed()
			return
		}
		victim := m.strikeTarget(mob)
		if mob.Lord != 0 && m.Combat.Rite.Second && !m.Combat.Charged {
			victim = m.lordTarget(mob)
		}
		victim, charged := m.prepare(mob, victim)
		if charged {
			m.sweep(mob)
			if m.Combat.Evacuated {
				m.emitBattle(mob.ID, -1-m.Combat.Marked, "evade", 0)
				return
			}
		}
		if victim == nil {
			return
		}

		for i, h := range m.Party {
			if victim == h {
				m.visualAttack = J{"hero": false, "id": mob.ID, "style": mobStyle(mob), "victim": i, "outcome": "hit"}
				break
			}
		}
		m.checkAndDrinkPotions(victim)

		mobDisplayName := m.monsterName(mob)
		victimName := victim.DisplayName(m.Lang)
		isRanged := ranged(mob)
		if isRanged {
			m.addEvent(logFire, "combat.log.mob_ranged", mobDisplayName, victimName)
		} else {
			m.addEvent(logSubtle, "combat.log.mob_melee", mobDisplayName, victimName)
		}

		mobRoll := m.randomSource().Intn(20) + 1
		mobHit := mobRoll + (mob.Atk / 3)
		if charged {
			mobHit += 6
		}
		heroAC := 10 + victim.TotalDef()

		if mobRoll == 1 {
			verb := TVerb(m.Lang, victim.Gender, "dodge")
			m.reaction(victim, mob, false)
			m.visualAttack["outcome"] = "dodge"
			m.addEvent(logHeal, "combat.log.dodge", victimName, verb, mobDisplayName)
			return
		}
		if mobHit < heroAC && mobRoll < 18 {
			m.reaction(victim, mob, true)
			m.visualAttack["outcome"] = "block"
			m.addEvent(logSubtle, "combat.log.armor_deflect", victimName, mobDisplayName)
			return
		}

		rawDmg := m.Combat.Pack.ordinaryDamage(mob, victim)

		if mobRoll >= 18 {
			m.visualAttack["critical"] = true
			rawDmg = int(float64(rawDmg) * 2.0)
			critStress := 35
			// Реликвия «Шепчущий Череп»: повышенный стресс при получении крита
			if m.Relic != nil && m.Relic.CritStressRisk > 0 {
				critStress += m.Relic.CritStressRisk
			}
			m.addStress(victim, critStress)
			m.addEvent(logDanger, "combat.log.mob_crit", mobDisplayName, victimName)
		}

		inDmg := m.scaleEnemyHit(rawDmg, enrageMult)
		if charged {
			inDmg = m.special(mob, victim, inDmg)
		}

		inDmg = m.regionHit(mob, victim, inDmg)
		inDmg = m.slowStrike(mob, victim, inDmg)
		inDmg = m.curseBlow(victim, inDmg)
		inDmg = m.shareHit(victim, m.sealDefend(victim, inDmg))
		actualHero := victim
		guarded := false
		var dealtDmg int

		if !isRanged {
			actualHero, dealtDmg, guarded = m.ApplyDamage(victim, inDmg)
		} else {
			inDmg = m.protectedDamage(victim, inDmg)
			victim.loseHP(inDmg)
			dealtDmg = inDmg
		}

		m.hpEvent(actualHero, "strike")
		m.impact(actualHero, mob.Type, dealtDmg)
		actualHeroName := actualHero.DisplayName(m.Lang)
		if guarded {
			for i, h := range m.Party {
				if h == actualHero {
					m.visualAttack["victim"] = i
					m.visualAttack["outcome"] = "guarded"
					break
				}
			}
		}

		if guarded {
			verb := TVerb(m.Lang, actualHero.Gender, "shield")
			m.addEvent(logHeal, "combat.log.tank_guard", actualHeroName, verb, victimName, mobDisplayName, dealtDmg)
			// Квест «Несокрушимый оплот»: прикрытие соратника щитом
			m.checkQuestProgress(QuestBreakArmor, "", 1)
		} else {
			// Квест «Несокрушимый оплот»: удар принят в защитную стойку
			if victim.IsGuarding {
				m.checkQuestProgress(QuestBreakArmor, "", 1)
			}
			m.addEvent(logDanger, "combat.log.mob_hit", mobDisplayName, dealtDmg, actualHeroName)
		}

		// Эффекты аспекта монстра: яд, холод, вампиризм
		m.hunterHit(mob, actualHero, dealtDmg)
		m.applyAffixOnHit(mob, actualHero, dealtDmg)

		// Драконит: огненное возмездие
		actualRaceMod := GetRaceModifiers(actualHero.Race)
		if actualRaceMod.RetaliateFire > 0 && !isRanged {
			m.injure(mob, actualRaceMod.RetaliateFire)
			m.hpEvent(mob, "retaliate")
			if mob.HP <= 0 {
				m.onMonsterKilled(actualHero, mob)
			}
		}

		actualHero.Feats.DamageTaken += dealtDmg
		m.addStress(actualHero, 12)

		if actualHero.HP <= 0 {
			// Реликвия «Эссенция Феникса»: чудесное спасение 1 раз за поход
			if m.Relic != nil && m.Relic.PhoenixCharged {
				m.Relic.PhoenixCharged = false
				actualHero.HP = max(15, actualHero.MaxHP*35/100)
				m.hpEvent(actualHero, "heal")
				actualHero.Stress = max(0, actualHero.Stress-40)
				actualHero.Affliction = AfflictionNone
				actualHero.Feats.NearDeathEscapes++
				m.addTextLog(logGold, "🔥 [Phoenix] "+actualHeroName+" rises from the ashes! Death avoided!")
			} else {
				actualHero.HP = 0
				m.hpEvent(actualHero, "skill")
				actualHero.IsDowned = true
				actualHero.IsGuarding = false
				actualHero.IsBerserk = false
				actualHero.IsStealthed = false
				actualHero.IsCharged = false
				actualHero.IsAura = false
				actualHero.DeathCauseCode = "combat.log.death_cause_mob"
				actualHero.CauseOfDeath = T(m.Lang, "combat.log.death_cause_mob", mobDisplayName)

				verb := TVerb(m.Lang, actualHero.Gender, "fell_unconscious")
				m.addEvent(logDanger, "combat.log.hero_downed", actualHeroName, verb, mobDisplayName)
				m.onLeaderDowned(actualHero)
				for _, ally := range m.Party {
					if !ally.IsDead && !ally.IsDowned {
						m.addStress(ally, 18)
					}
				}
			}
		} else {
			if float64(actualHero.HP)/float64(actualHero.MaxHP) <= 0.20 {
				actualHero.Feats.NearDeathEscapes++
			}
			m.checkAndAwardTitle(actualHero)
		}
	}
}

// Shared by resolution and the pilot. No rolls, critical hits or special effects.
func (pack *MonsterPack) ordinaryDamage(mob *Monster, victim *Hero) int {
	rawDmg := affixRawDamage(mob, victim.TotalDef())
	rawDmg = victim.resistAffixDamage(mob, rawDmg) // «Пылающая» броня против огненных
	if mob.ChillWeak {
		rawDmg = rawDmg * (100 - chillDamagePenalty) / 100 // холод клинка ослабляет удар
	}
	if victim.IsGuarding {
		blockMult := 0.60
		// Дварфы блокируют 55% урона
		if victim.Race == RaceDwarf {
			blockMult = 0.45
		}
		rawDmg = int(float64(rawDmg) * blockMult)
	}

	livingCount := pack.LivingCount()
	if livingCount >= 6 {
		rawDmg = int(float64(rawDmg) * 0.85)
	} else if livingCount >= 4 {
		rawDmg = int(float64(rawDmg) * 0.92)
	}

	return rawDmg
}

func (m *Model) scaleEnemyHit(rawDmg int, enrageMult float64) int {
	floorScale := 1.0 + float64(m.Floor)*0.015
	enemyMod := 1.0
	if m.Relic != nil {
		enemyMod = m.Relic.TotalEnemyMod()
	}
	return max(5, int(float64(rawDmg)*enemyMod*enrageMult*floorScale))
}

func enemyEnrage(round int) float64 {
	return 1 + float64(max(0, round-15))*0.15
}

func (m *Model) paladinHeal(h *Hero) int {
	return 14 + 2*m.Floor + h.TotalDef()/2
}

func (m *Model) clericHeal(round, roll int) int {
	n := 12 + 2*m.Floor + roll
	if round > 15 {
		n /= 2
	}
	return n
}
