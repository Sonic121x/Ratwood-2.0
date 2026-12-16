/mob/living/carbon/human/attempt_parry(datum/intent/intenty, mob/living/attacker)
	var/datum/z121_ai_fight/observer = z121_combat_ai
	var/spent_before = stamina
	var/fatigue_before = last_fatigued
	var/had_bind = observer && has_status_effect(/datum/status_effect/buff/weapon_binded)
	var/glory_bonus = z121_victory_glow_active() ? 5 : 0
	if(!glory_bonus)
		. = ..()
	else
		. = z121_bonus_parry(intenty, attacker, glory_bonus)
	if(observer == z121_combat_ai && !QDELETED(observer))
		observer.observe_rest_defense(spent_before, fatigue_before)
	if(.)
		attacker?.z121_combat_ai?.confirm_attack_outcome(src, "parry")
	var/datum/z121_ai_fight/session = z121_combat_ai
	if(. && session && !had_bind && has_status_effect(/datum/status_effect/buff/weapon_binded))
		// 交缠的反击和战果由 checkdefense 统一确认。
		return
	session?.observe_early_parry(attacker, intenty, .)
	if(. && session && session.enemy == attacker)
		session.counter_ready = TRUE
		session.record_enemy_recovery(intenty)

/mob/living/carbon/human/proc/z121_bonus_parry(datum/intent/intenty, mob/living/attacker, glory_bonus)
	if(!intenty.parriable_intent) // If the intent is unparriable whatsoever just skip all the math
		return FALSE
	if(HAS_TRAIT(src, TRAIT_CHUNKYFINGERS) || HAS_TRAIT(src, TRAIT_NODEF) || !mob_can_parry || !length(held_items))
		return FALSE
	if(pulledby || pulling)
		return FALSE
	if(has_status_effect(/datum/status_effect/debuff/exposed) || has_status_effect(/datum/status_effect/debuff/vulnerable) || has_status_effect(/datum/status_effect/debuff/riposted))
		return FALSE
	if(!can_see_cone(attacker))
		return FALSE
	if(!COOLDOWN_FINISHED(src, last_parry))
		if(!istype(rmb_intent, /datum/rmb_intent/riposte))
			return FALSE
	COOLDOWN_START(src, last_parry, setparrytime)

	var/prob2defend = attacker.mind ? 0 : attacker.defprob
	if(m_intent == MOVE_INTENT_RUN)
		prob2defend = max(prob2defend - 15, 0)

	var/stamina_drained = BASE_PARRY_STAMINA_DRAIN
	var/obj/item/mainhand = get_active_held_item()
	var/mainhand_defense = 0
	var/obj/item/offhand = get_inactive_held_item()
	var/offhand_defense = 0

	var/weapon_parry = FALSE
	var/highest_defense = 0
	var/obj/item/used_weapon = mainhand

	if(istype(offhand, /obj/item/rogueweapon/shield/buckler))
		var/obj/item/rogueweapon/shield/buckler/blocking_buckler = offhand
		blocking_buckler.bucklerskill(src)
	if(istype(mainhand, /obj/item/rogueweapon/shield/buckler))
		var/obj/item/rogueweapon/shield/buckler/blocking_buckler = mainhand
		blocking_buckler.bucklerskill(src)

	if(mainhand?.can_parry)
		mainhand_defense += (get_skill_level(mainhand.associated_skill) * 20)
		mainhand_defense += (mainhand.wdefense_dynamic * 10)
	if(offhand?.can_parry)
		offhand_defense += (get_skill_level(offhand.associated_skill) * 20)
		offhand_defense += (offhand.wdefense_dynamic * 10)

	if(mainhand_defense >= offhand_defense)
		highest_defense += mainhand_defense
	else
		used_weapon = offhand
		highest_defense += offhand_defense

	var/defender_skill = 0
	var/attacker_skill = 0
	var/obj/item/clothing/wrists/roguetown/bracers/unarmed_bracers

	if(highest_defense <= (get_skill_level(/datum/skill/combat/unarmed) * 20))
		defender_skill = get_skill_level(/datum/skill/combat/unarmed)
		var/obj/B = get_item_by_slot(SLOT_WRISTS)
		if(istype(B, /obj/item/clothing/wrists/roguetown/bracers))
			prob2defend += (defender_skill * 35)
			unarmed_bracers = B
		else
			prob2defend += (defender_skill * 10)		// no bracers gonna be butts.
		weapon_parry = FALSE
	else
		if(used_weapon)
			defender_skill = get_skill_level(used_weapon.associated_skill)
		else
			defender_skill = get_skill_level(/datum/skill/combat/unarmed)
		prob2defend += highest_defense
		weapon_parry = TRUE

	if(intenty.masteritem)
		attacker_skill = attacker.get_skill_level(intenty.masteritem.associated_skill)

		if(intenty.sharpness_penalty)
			intenty.masteritem.remove_bintegrity(intenty.sharpness_penalty)

		prob2defend -= (attacker_skill * 20)
		if(!HAS_TRAIT(attacker, TRAIT_FENCERDEXTERITY))	// Yet another Frei related clamp
			if(!has_status_effect(/datum/status_effect/buff/weapon_binded))
				if((intenty.masteritem.wbalance == WBALANCE_SWIFT) && (attacker.STASPD > src.STASPD)) //enemy weapon is quick, so get a bonus based on spddiff
					var/spdmod = ((attacker.STASPD - src.STASPD) * 10)
					var/permod = ((src.STAPER - attacker.STAPER) * 5)
					var/intmod = ((src.STAINT - attacker.STAINT) * 3)
					if(mind)
						if(permod > 0)
							spdmod -= permod
						if(intmod > 0)
							spdmod -= intmod
					var/finalmod = spdmod
					if(mind)
						finalmod = clamp(spdmod, 0, 45)
					prob2defend -= finalmod
	else
		attacker_skill = attacker.get_skill_level(/datum/skill/combat/unarmed)
		prob2defend -= (attacker_skill * 20)

	// --- Weapon binding! ---

	if(has_status_effect(/datum/status_effect/buff/weapon_binded))
		prob2defend += 20
	if(!has_status_effect(/datum/status_effect/buff/weapon_binded) && !has_status_effect(/datum/status_effect/debuff/weapon_binded))
		var/mob/living/carbon/human/HL = src
		if(HL.try_bind(used_weapon, attacker))
			return TRUE	//Tentative, might be better if it only increased parry chance on the initial binding rather than a full block.

	// --- Weapon Binding End! ---

	if(HAS_TRAIT(src, TRAIT_GUIDANCE))
		prob2defend += 20

	if(HAS_TRAIT(attacker, TRAIT_GUIDANCE))
		prob2defend -= 20

	if(HAS_TRAIT(attacker, TRAIT_CURSE_RAVOX))
		prob2defend -= 40

	var/datum/status_effect/debuff/magical_blindness/magic_blind = src.has_status_effect(/datum/status_effect/debuff/magical_blindness)
	if (magic_blind)
		prob2defend -= magic_blind.effect_strength * 5 // 5% parry chance loss per level

	if(ishuman(src))
		var/mob/living/carbon/human/oldie = src
		if(oldie.age == AGE_OLD && !HAS_TRAIT(oldie, TRAIT_MAGEARMOR))//Old martial characters get a bonus to parry. Mages do not, they get unique bonuses already for being old.
			prob2defend += 20

	// parrying while knocked down sucks ass
	if(!(mobility_flags & MOBILITY_STAND) && !has_status_effect(/datum/status_effect/buff/weapon_binded))
		prob2defend *= 0.65

	if(HAS_TRAIT(src, TRAIT_SENTINELOFWITS))
		if(ishuman(src))
			var/mob/living/carbon/human/SH = src
			var/sentinel = SH.calculate_sentinel_bonus()
			prob2defend += sentinel

	if(HAS_TRAIT(attacker, TRAIT_ARMOUR_LIKED))
		if(HAS_TRAIT(attacker, TRAIT_FENCERDEXTERITY))
			prob2defend -= 5

	prob2defend = clamp(prob2defend + glory_bonus, 5, 90)
	if(HAS_TRAIT(attacker, TRAIT_HARDSHELL) && client) //Dwarf-merc specific limitation w/ their armor on in pvp
		prob2defend = clamp(prob2defend, 5, 70)
	if(!check_armor_skill())
		prob2defend = clamp(prob2defend, 5, 75) //Caps your max parry to 75 if using armor you're not trained in. Bad dexerity.
		stamina_drained = stamina_drained + 5 //More stamina usage for not being trained in the armor you're using.

	//Dual Wielding
	var/defender_dualw
	var/extradefroll

	//Dual Wielder defense disadvantage
	if(HAS_TRAIT(src, TRAIT_DUALWIELDER) && (istype(offhand, mainhand) || istype(mainhand, offhand)))
		extradefroll = prob(prob2defend)
		defender_dualw = TRUE

	var/text = "招架判定……[HAS_TRAIT(attacker, TRAIT_DECEIVING_MEEKNESS) ? "???" : prob2defend]%"
	if(defender_dualw)
		text += " 劣势判定，需连续成功两次！[!HAS_TRAIT(attacker, TRAIT_DECEIVING_MEEKNESS) ? "（[(prob2defend / 100) * (prob2defend / 100) * 100]%）" : ""]"

	if(has_status_effect(/datum/status_effect/swingdelay/penalty))
		prob2defend -= 50

	var/parry_status = FALSE
	if(defender_dualw)
		if(prob(prob2defend) && extradefroll)
			parry_status = TRUE
	else
		if(prob(prob2defend))
			parry_status = TRUE

	if(parry_status)
		if(!has_status_effect(/datum/status_effect/buff/weapon_binded))
			if(intenty.masteritem)
				if(intenty.masteritem.wbalance < WBALANCE_NORMAL && attacker.STASTR > src.STASTR) //enemy weapon is heavy, so get a bonus scaling on strdiff
					stamina_drained = stamina_drained + ( intenty.masteritem.wbalance * ((attacker.STASTR - src.STASTR) * (-2)) )
	else
		text += span_warning(" 敌人突破了我的招架！")
	if(src.client?.prefs.showrolls)
		to_chat(src, span_info("[text]"))

	// Failed parry cutoff here
	if(!parry_status)
		if(HAS_TRAIT(src, TRAIT_MAGEARMOR))
			if(magearmor == 0)
				magearmor = 1
				apply_status_effect(/datum/status_effect/buff/magearmor)
				to_chat(src, span_boldwarning("我的法师护甲吸收了这一击，随之消散！"))
				return TRUE
			else
				return FALSE
		if(HAS_TRAIT(src, TRAIT_SCALEARMOR))
			if(scalearmor == 0)
				scalearmor = 1
				apply_status_effect(/datum/status_effect/buff/scalearmor)
				to_chat(src, span_boldwarning("我的鳞片承受了这一击，化解了冲击！"))
				return TRUE
			else
				return FALSE
		else
			return FALSE

	stamina_drained = max(stamina_drained, 5)

	var/exp_multi = 1

	if(!attacker.mind)
		exp_multi = exp_multi/2
	if(istype(attacker.rmb_intent, /datum/rmb_intent/weak))
		exp_multi = exp_multi/2

	var/obj/item/AB = intenty.masteritem
	var/attacker_skill_type

	if(AB)
		attacker_skill_type = AB.associated_skill
	else
		attacker_skill_type = /datum/skill/combat/unarmed

	if(weapon_parry == TRUE)
		if(!do_parry(used_weapon, stamina_drained, attacker)) //show message
			return FALSE
		//only gain experience if attacker and defender aren't using non-combat skills for their weapons
		if(ispath(attacker_skill_type, /datum/skill/combat) && ispath(used_weapon.associated_skill, /datum/skill/combat))
			if ((mobility_flags & MOBILITY_STAND))
				var/skill_target = attacker_skill
				if(!HAS_TRAIT(attacker, TRAIT_GOODTRAINER))
					skill_target -= SKILL_LEVEL_NOVICE
				if(HAS_TRAIT(attacker, TRAIT_BADTRAINER))
					skill_target -= SKILL_LEVEL_NOVICE
				if (can_train_combat_skill(src, used_weapon.associated_skill, skill_target))
					mind.add_sleep_experience(used_weapon.associated_skill, max(round(STAINT*exp_multi), 0), FALSE)

			//attacker skill gain
			if(attacker.mind)
				if ((mobility_flags & MOBILITY_STAND))
					var/skill_target = defender_skill
					if(!HAS_TRAIT(src, TRAIT_GOODTRAINER))
						skill_target -= SKILL_LEVEL_NOVICE
					if(HAS_TRAIT(attacker, TRAIT_BADTRAINER))
						skill_target -= SKILL_LEVEL_NOVICE
					if (can_train_combat_skill(attacker, attacker_skill_type, skill_target))
						attacker.mind.add_sleep_experience(attacker_skill_type, max(round(STAINT*exp_multi), 0), FALSE)

		if(prob(66) && AB)
			if((used_weapon.flags_1 & CONDUCT_1) && (AB.flags_1 & CONDUCT_1))
				fullscreen_redflash("whiteflash")
				attacker.fullscreen_redflash("whiteflash")
				var/datum/effect_system/spark_spread/S = new()
				var/turf/front = get_step(src, dir)
				S.set_up(1, 1, front)
				S.start()
			else
				flash_fullscreen("blackflash2")
		else
			flash_fullscreen("blackflash2")

		var/dam2take = round((get_complex_damage(AB,attacker,used_weapon.blade_dulling)/2),1)
		if(dam2take)
			var/intdam = used_weapon.max_blade_int ? INTEG_PARRY_DECAY : INTEG_PARRY_DECAY_NOSHARP
			var/sharp_loss = SHARPNESS_ONHIT_DECAY
			if(used_weapon == offhand)
				intdam = INTEG_PARRY_DECAY_NOSHARP
			if(istype(attacker.rmb_intent, /datum/rmb_intent/strong))
				sharp_loss += STRONG_SHP_BONUS
				intdam += STRONG_INTG_BONUS

			// Heavy weapons chew through shields — use higher of demolition_mod or intent intdamage_factor
			if(istype(used_weapon, /obj/item/rogueweapon/shield) && intenty)
				var/shield_mult = max(intenty.demolition_mod, intenty.intent_intdamage_factor)
				intdam *= shield_mult

			if(!has_status_effect(/datum/status_effect/buff/weapon_binded))
				used_weapon.take_damage(intdam, BRUTE, used_weapon.d_type)
				used_weapon.remove_bintegrity(sharp_loss, attacker)
			if(mind)
				dodgetime = CLAMP(dodgetime - 2, 0, CLICK_CD_DODGE)
				changeMaxDodge(2)

		return TRUE

	if(weapon_parry == FALSE)
		if(!do_unarmed_parry(stamina_drained, attacker))
			testing("failparry")
			return FALSE
		//only gain experience if attacker isn't using a non-combat skill for their weapon
		if(ispath(attacker_skill_type, /datum/skill/combat))
			if((mobility_flags & MOBILITY_STAND))
				var/skill_target = attacker_skill
				if(!HAS_TRAIT(attacker, TRAIT_GOODTRAINER))
					skill_target -= SKILL_LEVEL_NOVICE
				if(HAS_TRAIT(attacker, TRAIT_BADTRAINER))
					skill_target -= SKILL_LEVEL_NOVICE
				if(can_train_combat_skill(src, /datum/skill/combat/unarmed, skill_target))
					mind?.add_sleep_experience(/datum/skill/combat/unarmed, max(round(STAINT*exp_multi), 0), FALSE)

		if(unarmed_bracers)
			unarmed_bracers.take_damage(INTEG_PARRY_DECAY_NOSHARP, "slash", armor_penetration = 100)
		flash_fullscreen("blackflash2")
		if(mind)
			dodgetime = CLAMP(dodgetime - 2, 0, CLICK_CD_DODGE)
			changeMaxDodge(2)
		return TRUE

/mob/living/carbon/human/do_dodge(mob/living/attacker, turf/turfy)
	var/datum/z121_ai_fight/session = z121_combat_ai
	if(session && isturf(attacker?.loc) && attacker == session.enemy && !fixedeye && turfy && get_dist(src, turfy) == 1)
		turfy = session.dodge_step(turfy)
	var/glory_bonus = z121_victory_glow_active() ? 5 : 0
	var/spatial_bonus = has_status_effect(/datum/status_effect/buff/z121_spatial_blur) ? 15 : 0
	if(!glory_bonus && !spatial_bonus)
		return ..(attacker, turfy)
	if(dodge_sanity)
		return FALSE
	if(stamina >= max_stamina) // Out of stamina? Out of dodge
		return FALSE
	var/obj/item/IL
	var/ourskill = 0
	var/theirskill = 0
	var/drained = 8
	var/drained_npc = 5
	var/obj/item/attacking_item = attacker?.used_intent?.masteritem

	var/mob/living/carbon/human/human_dodger
	if(ishuman(src))
		human_dodger = src
		IL = human_dodger.get_active_held_item()
		if(IL && IL?.associated_skill)
			ourskill = get_skill_level(IL.associated_skill)
		else
			ourskill = get_skill_level(/datum/skill/combat/unarmed)

	var/prob2defend = attacker.defprob
	var/is_in_cone = can_see_cone(src)
	if(!is_in_cone)
		changeNext_def(CLAMP(dodgetime + 2, 0, CLICK_CD_DODGE))
		changeMaxDodge(-2)
	var/has_trait = human_dodger?.check_dodge_skill()
	if(human_dodger?.check_dodge_skill())
		prob2defend += (STASPD * 15)
	else
		prob2defend += (STASPD * 10)
	prob2defend -= (attacker.STASPD * 10)

	if(attacking_item)
		if(attacking_item.wbalance == WBALANCE_SWIFT && attacker.STASPD > STASPD) //nme weapon is quick, so they get a bonus based on spddiff
			prob2defend = prob2defend - ( attacking_item.wbalance * ((attacker.STASPD - STASPD) * 10) )
		if(attacking_item.wbalance == WBALANCE_HEAVY && STASPD > attacker.STASPD) //nme weapon is slow, so its easier to dodge if we're faster
			prob2defend = prob2defend + ( attacking_item.wbalance * ((attacker.STASPD - STASPD) * 10) )
		prob2defend = prob2defend - (attacker.get_skill_level(attacking_item.associated_skill) * 10)

	if(!human_dodger)
		prob2defend = clamp(prob2defend + glory_bonus, 5, 90)
		if(client?.prefs.showrolls)
			to_chat(src, span_info("闪避判定……[prob2defend]%"))
		if(!prob(prob2defend))
			return FALSE

	if(human_dodger)
		if(!human_dodger?.check_armor_skill() || human_dodger?.legcuffed)
			human_dodger.Knockdown(1)
			human_dodger.drop_all_held_items()
			return FALSE
		if(attacking_item) //the enemy attacked us with a weapon
			if(!attacking_item.associated_skill) //the enemy weapon doesn't have a skill because its improvised, so penalty to attack
				prob2defend = prob2defend + 10
			else
				prob2defend = prob2defend + (human_dodger.get_skill_level(attacking_item.associated_skill) * 10)
		else //the enemy attacked us unarmed or is nonhuman
			if(attacker?.used_intent?.unarmed)
				prob2defend = prob2defend - (attacker.get_skill_level(/datum/skill/combat/unarmed) * 10)
				prob2defend = prob2defend + (human_dodger.get_skill_level(/datum/skill/combat/unarmed) * 10)
				if(!glory_bonus && attacker.STASPD > STASPD)
					prob2defend -= (attacker.STASPD - STASPD) * 10

		var/ignore_DE_bonus = FALSE

		if(HAS_TRAIT(src, TRAIT_GUIDANCE))
			prob2defend += 20
			drained -= 5

		if(HAS_TRAIT(attacker, TRAIT_GUIDANCE))
			prob2defend -= 20
			ignore_DE_bonus = TRUE

		if(HAS_TRAIT(attacker, TRAIT_CURSE_RAVOX))
			prob2defend -= 40
			ignore_DE_bonus = TRUE

		var/datum/status_effect/debuff/magical_blindness/magic_blind = human_dodger.has_status_effect(/datum/status_effect/debuff/magical_blindness)
		if (magic_blind)
			prob2defend -= magic_blind.effect_strength * 5 // 5% dodge chance loss per level

		// dodging while knocked down sucks ass
		if(!(mobility_flags & MOBILITY_STAND))
			prob2defend *= 0.25
			ignore_DE_bonus = TRUE

		if(HAS_TRAIT(human_dodger, TRAIT_SENTINELOFWITS))
			var/sentinel = human_dodger.calculate_sentinel_bonus()
			prob2defend += sentinel

		if(HAS_TRAIT(attacker, TRAIT_ARMOUR_LIKED))
			if(HAS_TRAIT(attacker, TRAIT_FENCERDEXTERITY))
				prob2defend -= 10
				ignore_DE_bonus = TRUE

		if(!is_in_cone || (!glory_bonus && STASPD <= 9))
			ignore_DE_bonus = TRUE
		if(attacking_item && IL)	//Skilldiff applies extra stamloss, tentative
			var/skill_difference = attacker.get_skill_level(attacking_item.associated_skill) - human_dodger.get_skill_level(IL.associated_skill)
			drained += skill_difference * (glory_bonus ? 1 : 2)

			if(istype(attacker.rmb_intent, /datum/rmb_intent/swift) && attacking_item.wbalance != WBALANCE_HEAVY)
				if(glory_bonus)
					drained += 3
				else if(dodgetime <= CLICK_CD_FAST)
					drained += abs(round((CLICK_CD_HEAVY - dodgetime) / 2))

		if(has_trait && human_dodger.mind && !ignore_DE_bonus && (!glory_bonus || STASPD > 10))
			prob2defend = 90	//We cap it out if we have Dodge Expert as a Player.

		if(dodgetime <= CLICK_CD_DODGE && !ignore_DE_bonus && has_trait && human_dodger.mind)

			var/mainh = get_active_held_item()
			var/offh = get_inactive_held_item()
			if(istype(mainh, /obj/item/rogueweapon/shield) || istype(offh, /obj/item/rogueweapon/shield))	//why do I have to pre-empt the worst of you
				max_dodge = MAX_DODGE_FLOOR
				changeNext_def(CLICK_CD_DODGE)
		prob2defend = clamp(prob2defend + max_dodge + glory_bonus + spatial_bonus, 5, 90 + max_dodge)

		if(glory_bonus)
			if(!z121_roll_glory_dodge(attacker, prob2defend))
				return FALSE
		else if(!z121_roll_ordinary_dodge(attacker, prob2defend))
			return FALSE
		if(!attacker?.mind) // For NPC, reduce the drained to 5 stamina
			drained = drained_npc
		if(!human_dodger.stamina_add(max(drained,5)))
			to_chat(src, span_warning("我太累了，无法闪避！"))
			return FALSE

	// Should only show success cause it terminates earlier otherwise
	if(client)
		log_combat(src, attacker, "dodged", null, defense_log_note(attacker))
	dodge_sanity = TRUE
	playsound(src, 'sound/combat/dodge.ogg', 100, FALSE)
	throw_at(turfy, 1, 2, src, FALSE)
	if(drained > 0)
		visible_message(span_warning("<b>[src]</b>躲开了[attacker]的攻击！"))
	else
		visible_message(span_warning("<b>[src]</b>轻松躲开了[attacker]的攻击！"))
	if(get_dist(src, attacker) <= attacker.used_intent?.reach)	//We are still in range of the attacker's weapon post-dodge
		var/probclip = 50
		var/obj/item/IS = get_active_held_item()
		var/obj/item/IU = attacker.get_active_held_item()
		if(IS)
			if(IS.wlength > WLENGTH_NORMAL)
				probclip += (IS.wlength - WLENGTH_NORMAL) * 10	//if wlength isn't standardised this might skyrocket it to >100%
			else
				probclip -= (WLENGTH_NORMAL - IS.wlength) * 10
		var/dist = (attacker.used_intent?.reach - get_dist(src, attacker)) - 1 //-1 because we already are in range and triggered this check to begin with.
		if(dist > 0)
			probclip += dist * 10
		if(STALUC != attacker.STALUC)
			var/lucmod = STALUC - attacker.STALUC
			probclip += lucmod * 10
		if(prob(probclip) && IS && IU)
			var/intdam = IS.max_blade_int ? INTEG_PARRY_DECAY : INTEG_PARRY_DECAY_NOSHARP
			var/sharp_loss = SHARPNESS_ONHIT_DECAY
			if(istype(attacker.rmb_intent, /datum/rmb_intent/strong))
				sharp_loss += STRONG_SHP_BONUS
				intdam += STRONG_INTG_BONUS

			IS.take_damage(intdam, BRUTE, IU.d_type)
			IS.remove_bintegrity(sharp_loss, src)

			attacker.visible_message(span_warning("<b>[attacker]</b>擦中了[src]的武器！"))
			playsound(attacker, 'sound/misc/weapon_clip.ogg', 100)

	var/ignore_penalty = FALSE
	if(fixedeye && goodluck(5))
		ignore_penalty = TRUE
	if(!ignore_penalty)
		var/max_mod = 0
		max_mod = ourskill - theirskill
		changeNext_def(clamp(dodgetime + 1, 0, CLICK_CD_DODGE))
		changeMaxDodge(-1 + ((max_mod < 0) ? max_mod : 0))

	dodge_sanity = FALSE
	return TRUE

// 单独获得空间模糊时保留普通闪避的双持惩罚和先祖重掷。
/mob/living/carbon/human/proc/z121_roll_ordinary_dodge(mob/living/attacker, chance)
	var/dualwield_penalty = HAS_TRAIT(src, TRAIT_DUALWIELDER) && can_dualwield(get_active_held_item(), get_inactive_held_item())
	if(dualwield_penalty)
		chance = max(chance - 5, 0)
	if(client?.prefs.showrolls)
		to_chat(src, span_info("闪避判定……[guarded_roll(chance, attacker)]%[dualwield_penalty ? " (-5%)" : ""]"))
	if(has_status_effect(/datum/status_effect/swingdelay/penalty))
		chance -= 50
	return prob(chance) || ancestor_reroll(chance)

/mob/living/carbon/human/proc/z121_roll_glory_dodge(mob/living/attacker, prob2defend)
	//------------Dual Wielding Checks------------
	var/attacker_dualw
	var/defender_dualw
	var/extraattroll
	var/extradefroll
	var/mainhand = get_active_held_item()
	var/offhand	= get_inactive_held_item()

	//Dual Wielder defense disadvantage
	if(mainhand && offhand)
		if(HAS_TRAIT(src, TRAIT_DUALWIELDER) && istype(offhand, mainhand))
			extradefroll = prob(prob2defend)
			defender_dualw = TRUE

	//dual-wielder attack advantage
	var/obj/item/mainh = attacker.get_active_held_item()
	var/obj/item/offh = attacker.get_inactive_held_item()
	if(mainh && offh && HAS_TRAIT(attacker, TRAIT_DUALWIELDER))
		if(istype(mainh, offh))
			extraattroll = prob(prob2defend)
			attacker_dualw = TRUE
	//----------Dual Wielding check end---------

	var/attacker_feedback
	if(attacker.client?.prefs.showrolls && (attacker_dualw || defender_dualw))
		attacker_feedback = "以优势发动攻击。（[100 - ((prob2defend / 100) * (prob2defend / 100) * 100)]%）"

	if(client?.prefs.showrolls)
		var/text = "闪避判定……[prob2defend]%"
		if((defender_dualw || attacker_dualw))
			if(defender_dualw && attacker_dualw)
				text += " 双方的双持效果相互抵消！"
			else//If we're defending against or as a dual wielder, we roll disadv. But if we're both dual wielding it cancels out.
				text += " 劣势判定，需连续成功两次！（[(prob2defend / 100) * (prob2defend / 100) * 100]%）"
		to_chat(src, span_info("[text]"))

	if(src.has_status_effect(/datum/status_effect/swingdelay/penalty))
		prob2defend -= 50

	var/dodge_status = FALSE
	if((!defender_dualw && !attacker_dualw) || (defender_dualw && attacker_dualw)) //They cancel each other out
		if(attacker_feedback)
			attacker_feedback = "优势被抵消了！"
		if(prob(prob2defend))
			dodge_status = TRUE
	else if(attacker_dualw)
		if(prob(prob2defend) && extraattroll)
			dodge_status = TRUE
	else if(defender_dualw)
		if(prob(prob2defend) && extradefroll)
			dodge_status = TRUE

	if(attacker_feedback)
		to_chat(attacker, span_info("[attacker_feedback]"))
	return dodge_status
