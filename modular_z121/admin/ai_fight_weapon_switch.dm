// 一个决策只收或取一件。旧武器必须有自己的空挂位，不把地面、容器或另一只手当作临时仓库。
#define Z121_WEAPON_MOUNTS list(SLOT_BELT_L, SLOT_BELT_R, SLOT_BACK_L, SLOT_BACK_R)

/datum/z121_weapon_switch
	var/obj/item/rogueweapon/wanted
	var/obj/item/rogueweapon/previous
	var/obj/item/partner
	var/hand
	var/slot
	var/home_slot
	var/stowing = FALSE
	var/restoring = FALSE
	var/finisher = FALSE
	var/committing = FALSE
	var/interrupted = FALSE
	var/pair_key
	var/revision
	var/observed_form
	var/npc_profiled = FALSE
	var/mob/living/target
	var/turf/origin
	var/open_until
	var/due
	var/expires

/datum/z121_ai_fight
	var/datum/z121_weapon_switch/weapon_switch
	var/next_weapon_check = 0
	var/list/rejected_weapon_switches

/datum/z121_ai_fight/proc/cancel_weapon_switch(completed = FALSE)
	if(weapon_switch)
		if(weapon_switch.finisher)
			finisher_event(completed ? "终结换装完成" : "终结换装中断")
		// 已收起旧件却未拔出新件时，下一次安全空档应可重新取武器。
		var/empty = !completed && !weapon_switch.stowing && (weapon_switch.previous || weapon_switch.restoring)
		weapon_switch = null
		next_weapon_check = world.time + (empty ? 1 SECONDS : 4 SECONDS)

// 失能与清醒切换时旧估价失效。原生读条尚未返回时只作废请求，不能就地改写正在取的物品。
/datum/z121_ai_fight/proc/refresh_finisher_switch()
	var/datum/z121_weapon_switch/change = weapon_switch
	if(!change || change.restoring || !ishuman(enemy))
		return
	if(change.committing)
		change.interrupted = TRUE
		return
	recover_stowed_weapon(change)

// 预选不能调用 mob_can_equip / put_in_hand_check。即使是试拿，银器也可能触发原生伤害。
/datum/z121_ai_fight/proc/mount_weapon_safe(obj/item/rogueweapon/weapon, stowing = FALSE)
	if(!istype(weapon) || QDELETED(weapon) || weapon.loc != fighter || (duel && !(weapon in duel.issued)))
		return FALSE
	if(weapon.is_tool || weapon.twohands_required || istype(weapon, /obj/item/rogueweapon/shield) || istype(weapon, /obj/item/rogueweapon/scabbard) || istype(weapon, /obj/item/rogueweapon/light_spear))
		return FALSE
	if(weapon.anchored || weapon.throwing || weapon.w_class >= WEIGHT_CLASS_GIGANTIC || (weapon.resistance_flags & ON_FIRE) || weapon.acid_level > 20)
		return FALSE
	if(!weapon.allow_self_unequip || !(weapon.interaction_flags_item & INTERACT_ITEM_ATTACK_HAND_PICKUP) || (weapon.item_flags & (ABSTRACT|NOBLUDGEON|DROPDEL)))
		return FALSE
	if(HAS_TRAIT(weapon, TRAIT_NODROP) || HAS_TRAIT(weapon, TRAIT_NO_SELF_UNEQUIP) || weapon.GetComponent(/datum/component/martyrweapon) || weapon.GetComponent(/datum/component/cursed_item))
		return FALSE
	if(HAS_TRAIT(fighter, TRAIT_CHUNKYFINGERS) || HAS_TRAIT(fighter, TRAIT_GNARLYDIGITS) || HAS_TRAIT(fighter, TRAIT_WEAPONLESS) || HAS_TRAIT(fighter, TRAIT_PACIFISM))
		return FALSE
	if((weapon.is_silver || weapon.smeltresult == /obj/item/ingot/silver) && HAS_TRAIT(fighter, TRAIT_SILVER_WEAK))
		return FALSE
	if(istype(weapon, /obj/item/rogueweapon/hammer) && HAS_TRAIT(fighter, TRAIT_CURSE_MALUM))
		return FALSE
	return (stowing && weapon.obj_broken) || weapon.z121_recoverable_weapon()

/datum/z121_ai_fight/proc/weapon_home_slot(obj/item/rogueweapon/weapon)
	if(!mount_weapon_safe(weapon, TRUE))
		return
	for(var/slot in Z121_WEAPON_MOUNTS)
		if(!fighter.get_item_by_slot(slot) && fighter.can_equip(weapon, slot, TRUE, TRUE))
			return slot

/datum/z121_ai_fight/proc/has_weapon_backup()
	if(!species_tactics_enabled())
		return FALSE
	for(var/slot in Z121_WEAPON_MOUNTS)
		if(!mount_weapon_safe(fighter.get_item_by_slot(slot)))
			continue
		for(var/hand in 1 to 2)
			var/obj/item/other = fighter.get_item_for_held_index(3 - hand)
			if(!fighter.has_hand_for_held_index(hand, TRUE) || fighter.check_arm_grabbed(hand) || other?.wielded)
				continue
			var/obj/item/held = fighter.get_item_for_held_index(hand)
			if(!held || weapon_home_slot(held))
				return TRUE
		break
	return FALSE

// 装备前仅读取意图路径，不实例化招式或修改武器。沿用本轮装备防护、种族证据和护位判断。
// 只比较主要部位和有明确收益的颅骨、咽喉，换好武器后仍由完整的选招流程复核。
/datum/z121_ai_fight/proc/mount_attack_value(obj/item/rogueweapon/weapon, datum/intent/option, list/cache, guarded, power, require_gain, finisher = FALSE, penalized = FALSE)
	var/blade = initial(option.blade_class)
	var/datum/z121_npc_matchup/npc = npc_matchup(cache)
	if(npc && isanimal(enemy))
		var/ward = construct_policy == /mob/living/simple_animal/hostile/boss/lich
		// 挂在腰背的武器尚未实际换握，按候选握法的基础力值核对门槛。
		var/weight = npc.animal_factor(weapon, power / max(0.01, initial(option.damfactor)), ward)
		var/barding = animal_armor_rating(blade)
		if(barding && (blade in ARMOR_DR_PIERCE_TYPES))
			weight /= 1 + 0.2 * barding
		else if(barding && ((blade in ARMOR_DR_TYPES) || weapon.armor_penetration < barding))
			weight *= 0.1
		return weight
	if(!ishuman(enemy))
		var/modifier = species_attack_factor(weapon, blade, BODY_ZONE_CHEST)
		return (require_gain && modifier <= 1) ? 0 : modifier
	var/can_cut = species_can_cut(weapon, blade, power)
	var/kind = initial(option.item_d_type)
	var/pen = penalized ? PEN_NONE : initial(option.penfactor)
	var/list/ratings = cache[kind]
	if(!ratings)
		ratings = zone_armor_ratings(kind, cache, kind, FALSE)
		cache[kind] = ratings
	var/list/loss = cache["loss_[kind]"]
	var/list/barriers = cache["barriers_[kind]"]
	var/datum/component/silverbless/blessing = npc?.silver_weak && weapon.is_silver ? weapon.GetComponent(/datum/component/silverbless) : null
	var/accuracy
	if(finisher)
		var/level = weapon.associated_skill ? fighter.get_skill_level(weapon.associated_skill) : 0
		accuracy = aim_accuracy_bonus(level, weapon, null, FALSE) + initial(option.accuracy_modifier)
		if(weapon.wlength == WLENGTH_SHORT)
			accuracy += ACC_SHORT_WEAPON_BONUS
		switch(blade)
			if(BCLASS_CUT)
				accuracy += ACC_CUT_BONUS
			if(BCLASS_STAB)
				accuracy += ACC_STAB_BONUS
			if(BCLASS_PICK)
				accuracy += ACC_PICK_BONUS
	var/best = 0
	var/static/list/regions = list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, BODY_ZONE_PRECISE_SKULL, BODY_ZONE_PRECISE_NECK)
	for(var/zone in regions)
		var/rating = ratings[zone]
		if(isnull(rating) || check_zone(zone) == guarded || !posture_allows_zone(zone, weapon))
			continue
		var/through = rating ? 0 : 1
		if(rating)
			if(kind in ARMOR_DR_PIERCE_TYPES)
				through = 1 / (1 + 0.2 * rating)
			else if((kind in ARMOR_DBLOCK_TYPES) && pen >= rating)
				through = kind == "piercing" ? (pen == rating ? PEN_PASSTHROUGH_PROJ_EQUAL : PEN_PASSTHROUGH_PROJ_MORE) : PEN_PASSTHROUGH_MINIMUM + pen * PEN_PASSTHROUGH_RATIO
		// 原生完全挡下时不会进入斩首流程。只为穿透后能兑现的收益收起手中武器。
		if(finisher && !through)
			// 没有攻击武器时仍可先拔出能破甲的备件，不能因为全身覆甲而一直空手。
			if(!require_gain && !npc?.immune)
				best = max(best, 0.01 * min(1, loss[zone] * initial(option.intent_intdamage_factor)))
			continue
		var/crit_eligible = !rating || blade == BCLASS_PICK
		var/weight = finisher ? finisher_body_weight(zone, blade, can_cut, crit_eligible) : 1
		var/value
		if(npc)
			var/direct = through * npc.direct_weight(zone, weapon.damtype, power * through) * weight
			if(weapon.is_silver && npc.silver_weak)
				direct *= 1.25
			var/extra = npc.secondary_value(zone, blade, power, through, weapon, null, FALSE, !!blessing?.is_blessed)
			var/wear = !through && !npc.immune ? 0.12 * loss[zone] * initial(option.intent_intdamage_factor) * breakthrough_weight(barriers[zone], pen, null, TRUE) : 0
			value = direct + extra + wear
		else
			var/modifier = species_attack_factor(weapon, blade, zone, crit_eligible, can_cut)
			// 正常交锋仍需明确的种族收益，失能追击也比较普通人形的实伤。
			if(!finisher && require_gain && (!through || modifier <= 1))
				continue
			value = through ? through * modifier * weight : 0.12 * min(2, loss[zone] * initial(option.intent_intdamage_factor))
		if(finisher)
			var/precise_blunt = zone != check_zone(zone) && (blade == BCLASS_BLUNT || blade == BCLASS_SMASH)
			var/chance = aim_hit_chance(zone, accuracy - (precise_blunt ? ACC_BLUNT_PRECISE_PENALTY : 0))
			value *= chance / 100 * finisher_penalty(weapon, option, zone)
		else if(zone == BODY_ZONE_PRECISE_SKULL || zone == BODY_ZONE_PRECISE_NECK)
			value *= 0.7
		best = max(best, value)
	return best

/datum/z121_ai_fight/proc/mount_weapon_score(obj/item/rogueweapon/weapon, spare, list/cache, guarded, reserve, require_gain = FALSE, finisher_hand)
	if(!istype(weapon) || weapon.obj_broken || istype(weapon, /obj/item/rogueweapon/shield))
		return 0
	if(finisher_hand && (!weapon.force || weapon.damtype == STAMINA || (weapon.item_flags & (ABSTRACT|NOBLUDGEON))))
		return 0
	var/best = 0
	var/level = weapon.associated_skill ? fighter.get_skill_level(weapon.associated_skill) : 0
	var/distance = min(2, max(1, get_dist(fighter, enemy)))
	var/held = finisher_hand && fighter.get_item_for_held_index(finisher_hand) == weapon
	for(var/grip in 0 to ((spare && !finisher_hand) ? 1 : 0))
		var/list/intents = grip ? weapon.gripped_intents : weapon.possible_item_intents
		var/power = grip ? (weapon.force_wielded || weapon.force) : weapon.get_altgrip_base_value("force", weapon.force)
		// 终结时手中武器按实际握法，挂载件只按拔出时的单握，不预支后续换握的收益。
		if(held)
			intents = weapon.altgripped ? weapon.get_altgrip_intents() : (weapon.wielded ? weapon.gripped_intents : weapon.possible_item_intents)
			power = weapon.force_dynamic
		for(var/datum/intent/option as anything in intents)
			if(!ispath(option, /datum/intent) || initial(option.no_attack) || initial(option.tranged) || initial(option.tshield) || ispath(option, /datum/intent/effect))
				continue
			if(!spare && !initial(option.allow_offhand))
				continue
			// 只评估基础出招负担。实际握法、姿态与双持追加在取出后按原流程复核。
			var/cost = initial(option.releasedrain) + initial(option.misscost) + initial(option.chargedrain)
			if((require_gain || finisher_hand) && !can_spend_stamina(cost, reserve))
				continue
			var/delay = estimate_attack_clickcd(initial(option.clickcd), fighter.rmb_intent?.type) + initial(option.chargetime)
			if(initial(option.swingdelay_type))
				delay += initial(option.swingdelay)
			var/damage = power * initial(option.damfactor)
			var/penalized = FALSE
			if(finisher_hand)
				delay = max(delay, dummy_level?.attack_interval)
				damage = weapon_strike_power(weapon, finisher_hand, power, held && weapon.wielded, initial(option.damfactor), initial(option.min_intent_damage), initial(option.max_intent_damage))
				var/optimal = initial(option.effective_range)
				if(optimal && (enemy.mobility_flags & MOBILITY_STAND))
					var/rule = initial(option.effective_range_type)
					penalized = (rule == EFF_RANGE_EXACT && distance != optimal) || (rule == EFF_RANGE_ABOVE && distance < optimal) || (rule == EFF_RANGE_BELOW && distance > optimal)
					if(penalized)
						damage *= 0.5
			var/score = damage * CLICK_CD_MELEE / max(CLICK_CD_FAST, delay) * attack_stamina_weight(cost, reserve)
			if(initial(option.reach) < distance)
				score *= 0.85
			if(weapon.sharpness && weapon.max_blade_int && weapon.blade_int <= weapon.max_blade_int * SHARPNESS_TIER2_THRESHOLD && !(initial(option.item_d_type) in ARMOR_DR_TYPES))
				if(finisher_hand)
					continue
				score *= 0.5
			best = max(best, score * mount_attack_value(weapon, option, cache, guarded, damage, require_gain, !!finisher_hand, penalized))
	return best * (1 + level * 0.1)

/datum/z121_ai_fight/proc/choose_weapon_switch(opening, finisher = FALSE)
	var/list/cache = turn_ratings()
	var/guarded = visible_shield_zone()
	var/reserve = defense_reserve(opening)
	var/benchmark = 0
	for(var/hand in 1 to 2)
		if(fighter.has_hand_for_held_index(hand, TRUE) && !fighter.check_arm_grabbed(hand))
			benchmark = max(benchmark, mount_weapon_score(fighter.get_item_for_held_index(hand), free_pickup_hand(3 - hand), cache, guarded, reserve, finisher, finisher ? hand : null))
	// 按一段连续交锋分摊一次收拔时间，换装后仍须有明显优势。
	var/best = benchmark * 1.1
	var/require_gain = benchmark > 0 || (finisher && !needs_first_weapon())
	var/cadence = max(SSfastprocess.wait, dummy_level?.decision_interval)
	var/horizon = finisher ? 2 * max(CLICK_CD_MELEE, dummy_level?.attack_interval) : 12 SECONDS
	var/datum/z121_weapon_switch/choice
	for(var/hand in list(fighter.active_hand_index, fighter.get_inactive_hand_index()))
		if(!fighter.has_hand_for_held_index(hand, TRUE) || fighter.check_arm_grabbed(hand) || counter_hand_ready_at(hand) > world.time)
			continue
		var/obj/item/rogueweapon/previous = fighter.get_item_for_held_index(hand)
		var/obj/item/partner = fighter.get_item_for_held_index(3 - hand)
		if(partner && (partner.wielded || (partner.item_flags & ABSTRACT)))
			continue
		var/home = previous ? weapon_home_slot(previous) : null
		if(previous && !home)
			continue
		var/spare = free_pickup_hand(3 - hand)
		var/stow_delay = previous?.equip_delay_self ? minone(previous.equip_delay_self - fighter.STASPD) : 0
		for(var/slot in Z121_WEAPON_MOUNTS)
			var/obj/item/rogueweapon/weapon = fighter.get_item_by_slot(slot)
			if(!mount_weapon_safe(weapon))
				continue
			var/key = "[REF(weapon)]|[slot]|[REF(previous)]|[home]|[hand]|[REF(partner)]|[control_revision]"
			if(rejected_weapon_switches?[key])
				continue
			var/draw_delay = weapon.unequip_delay_self ? minone(weapon.unequip_delay_self - fighter.STASPD) : 0
			var/delay = (stow_delay + draw_delay) * fighter.do_after_coefficent() + (previous ? cadence : 0)
			// 不假定失能会持续整场。换手和取出各占一拍，按接下来的两击比较。
			if(finisher)
				delay += (hand == fighter.active_hand_index ? 1 : 2) * cadence
			if(!pickup_window(fighter.loc, opening, FALSE, delay))
				continue
			var/score = mount_weapon_score(weapon, spare, cache, guarded, reserve, require_gain, finisher ? hand : null) / (1 + delay / horizon)
			if(score <= best)
				continue
			best = score
			choice = new
			choice.pair_key = key
			choice.wanted = weapon
			choice.slot = slot
			choice.hand = hand
			choice.partner = partner
			choice.previous = previous
			choice.home_slot = home
			choice.stowing = !!previous
			choice.finisher = finisher
			choice.target = enemy
			choice.revision = control_revision
			choice.observed_form = construct_revision
			choice.npc_profiled = can_profile_npc()
			choice.expires = world.time + delay + 3 SECONDS
	if(choice && !finisher && benchmark && hand_ready())
		var/distance = get_dist(fighter, enemy)
		if(distance <= pressure_reach())
			// 只读预选，不改写本拍最终出招的复盘记录。
			var/list/quick = rank_attack_intents(fighter.possible_a_intents, fighter.get_active_held_item(), distance, FALSE, opening, reserve, enemy_hand_may_answer(), cache, require_contact = TRUE, immediate_only = TRUE)
			for(var/list/strike as anything in quick)
				if(strike["score"] > 0 && counter_strike_reliable(strike))
					return
	return choice

// 不在读条中再次调用 pickup_blocker()。原生做事标记此时属于本次换装。
/datum/z121_ai_fight/proc/weapon_switch_valid(datum/z121_weapon_switch/change)
	if(QDELETED(src) || !change || change.interrupted || weapon_switch != change || change.revision != control_revision || enemy != change.target || !has_control() || !fighter.cmode)
		return FALSE
	if(!change.restoring && change.observed_form != construct_revision)
		return FALSE
	if(!change.restoring && change.npc_profiled && !profile_eligible(live = TRUE))
		return FALSE
	if(fighter.loc != change.origin || fighter.active_hand_index != change.hand || fighter.get_inactive_held_item() != change.partner || change.partner?.wielded)
		return FALSE
	if(!fighter.has_hand_for_held_index(change.hand, TRUE) || fighter.check_arm_grabbed(change.hand) || counter_hand_ready_at(change.hand) > world.time)
		return FALSE
	if(!mount_weapon_safe(change.wanted) || fighter.get_item_by_slot(change.slot) != change.wanted)
		return FALSE
	if(change.stowing)
		if(!mount_weapon_safe(change.previous, TRUE) || fighter.get_active_held_item() != change.previous || !fighter.can_equip(change.previous, change.home_slot, TRUE, TRUE))
			return FALSE
	else if(fighter.get_active_held_item())
		return FALSE
	if(fighter.incapacitated() || fighter.restrained() || fighter.pulling || fighter.pulledby || fighter.notransform || fighter.lying || fighter.resting || !(fighter.mobility_flags & MOBILITY_PICKUP) || !(fighter.mobility_flags & MOBILITY_STAND))
		return FALSE
	if(attack_unresolved() || weapon_before_shield || offhand_reply_active || prepared_guard || fighter.atkreleasing || fighter.is_swinging() || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	if(evading || moving || warned_turfs[fighter.loc] || other_trap_on(fighter.loc) || burning_tiles[fighter.loc] || length(spell_threats))
		return FALSE
	if(is_searching() || !can_observe_enemy() || enemy_attack_pending() || live_cast_cue(enemy))
		return FALSE
	if(!change.restoring && !weapon_switch_window(change.finisher))
		return FALSE
	var/remaining = max(0, change.due - world.time)
	// 忙于收拔时 last_seen_tile 可能尚未更新，不能按照起手时的距离完成换装。
	var/opening = max(0, min(change.open_until, enemy_opening_until) - world.time)
	if(!targeting_disabled() && get_dist(fighter, enemy) <= max(1, visible_enemy_reach()) && opening <= remaining + SSfastprocess.wait)
		return FALSE
	return pickup_window(fighter.loc, opening, FALSE, remaining)

// 只给本次 attack_ui 请求增加原生读条的 extra_checks。完成瞬间再次核对，避免读条期间
// 槽位、持有者或空手发生变化后，原生 put_in_active_hand 失败把装备落到地上。
/datum/z121_ai_fight/proc/weapon_switch_delay(datum/z121_weapon_switch/change, obj/item/weapon, delay)
	if(!weapon_switch_valid(change))
		return FALSE
	if(!delay)
		return TRUE
	if(change.stowing && delay > 10)
		fighter.visible_message(span_smallnotice("[fighter]开始穿戴[weapon]..."), span_smallnotice("我开始穿戴[weapon]..."))
	else if(!change.stowing && delay >= 10)
		fighter.visible_message(span_smallnotice("[fighter]开始脱下[weapon]……"), span_smallnotice("我开始脱下[weapon]……"))
	var/datum/callback/check = CALLBACK(src, PROC_REF(weapon_switch_valid), change)
	delay = minone(delay - fighter.STASPD)
	var/completed = weapon.edelay_type ? move_after(fighter, delay, target = fighter, extra_checks = check) : do_after(fighter, delay, target = fighter, extra_checks = check)
	if(!completed || QDELETED(src) || !weapon_switch_valid(change))
		return FALSE
	refresh_warnings(observe_only = TRUE)
	return weapon_switch_valid(change)

/datum/species/equip_delay_self_check(obj/item/I, mob/living/carbon/human/H, bypass_equip_delay_self)
	var/datum/z121_weapon_switch/change = H?.z121_combat_ai?.weapon_switch
	if(!bypass_equip_delay_self && change?.committing && change.stowing && change.previous == I)
		var/allowed = H.z121_combat_ai.weapon_switch_delay(change, I, I.equip_delay_self)
		change.interrupted = !allowed
		return allowed
	return ..()

/obj/item/rogueweapon/allow_attack_hand_drop(mob/user)
	var/datum/z121_weapon_switch/change = user?.z121_combat_ai?.weapon_switch
	if(change?.committing && !change.stowing && change.wanted == src)
		var/allowed = user.z121_combat_ai.weapon_switch_delay(change, src, unequip_delay_self)
		change.interrupted = !allowed
		return allowed
	return ..()

// 只有当前会话仍能控制这具身体、旧件仍在原先收好的挂位时，下一拍才可以尝试取回一次。
/datum/z121_ai_fight/proc/recover_stowed_weapon(datum/z121_weapon_switch/change, keep_restore = FALSE)
	var/obj/item/rogueweapon/previous = change.restoring ? change.wanted : change.previous
	if(change.stowing || (change.restoring && !keep_restore) || change.revision != control_revision || manual_equipment || QDELETED(fighter))
		cancel_weapon_switch()
		return
	if(!mount_weapon_safe(previous) || fighter.get_item_by_slot(change.home_slot) != previous || !free_pickup_hand(change.hand) || fighter.get_item_for_held_index(3 - change.hand) != change.partner)
		cancel_weapon_switch()
		return
	if(change.restoring && !change.committing)
		return
	// 失联也可能发生在拔刀读条中。换用独立请求，使旧回调失效，不能把它正在拿的物品换成原件。
	var/datum/z121_weapon_switch/restore = new
	restore.restoring = TRUE
	restore.wanted = previous
	restore.slot = change.home_slot
	restore.home_slot = change.home_slot
	restore.hand = change.hand
	restore.partner = change.partner
	restore.target = enemy
	restore.revision = change.revision
	restore.expires = change.restoring ? change.expires : world.time + 5 SECONDS
	weapon_switch = restore
	if(change.finisher)
		finisher_event("终结换装中断", "已收起旧件，等待安全取回")
	if(!change.restoring)
		dummy_record?.weapon_change("换武器中断", previous, "等待安全时取回原件")

// 清醒敌人即使尚未贴身也会打断终结换装。回取旧件仍由 pickup_window 单独核实安全性。
/datum/z121_ai_fight/proc/weapon_switch_window(finisher)
	// 短时免伤不会因换用斩首或种族克制武器而消失。已收起的旧件仍可按原流程取回。
	if(spell_direct_protected(enemy))
		return FALSE
	if(!duel && (has_secondary_threat() || (finisher && group_visible_count)))
		return FALSE
	if(finisher != (ishuman(enemy) && targeting_disabled()))
		return FALSE
	return !finisher || (duel || permitted_foe(primary_foe, enemy))

/datum/z121_ai_fight/proc/try_weapon_switch(opening, no_attack = FALSE)
	if(!species_tactics_enabled() || !has_control())
		return FALSE
	var/datum/z121_weapon_switch/change = weapon_switch
	if(!change)
		if(world.time < next_weapon_check || is_searching())
			return FALSE
		var/finisher = ishuman(enemy) && targeting_disabled()
		if(!finisher && !construct_policy && !no_attack && !needs_first_weapon() && !can_profile_npc())
			return FALSE
		if((finisher && recovering_stamina) || !weapon_switch_window(finisher))
			return FALSE
		// 终结时若恰逢上一击的冷却，第一拍可行动时仍需比较，不能把每次复查都错开一击。
		if(!finisher)
			next_weapon_check = world.time + 1 SECONDS
		if(attack_unresolved() || enemy_attack_pending() || pickup_blocker())
			return FALSE
		next_weapon_check = world.time + 1 SECONDS
		if(!has_weapon_backup() || save_hand_for_recovery() || !can_observe_enemy())
			return FALSE
		change = choose_weapon_switch(opening, finisher)
		if(!change)
			return FALSE
		if(finisher)
			finisher_event("选择终结换装", change.previous ? "收起旧件后换用腰背武器" : "空手取用腰背武器")
		weapon_switch = change
	if(change.committing)
		return TRUE
	if(change.revision != control_revision || change.target != enemy || is_searching() || fighter.get_item_for_held_index(3 - change.hand) != change.partner || fighter.get_item_for_held_index(change.hand) != (change.stowing ? change.previous : null))
		cancel_weapon_switch()
		return !fighter.a_intent
	if(!change.restoring && !weapon_switch_window(change.finisher))
		recover_stowed_weapon(change)
		return !fighter.a_intent
	if(world.time >= change.expires || (change.stowing && !mount_weapon_safe(change.previous, TRUE)) || !mount_weapon_safe(change.wanted) || fighter.get_item_by_slot(change.slot) != change.wanted)
		recover_stowed_weapon(change)
		return !fighter.a_intent
	// 收起武器到取物之间可能没有任何徒手意图，此时不能让后续选招读取空意图。
	if(pickup_blocker() || attack_unresolved() || enemy_attack_pending() || counter_hand_ready_at(change.hand) > world.time)
		return !fighter.a_intent
	if(fighter.active_hand_index != change.hand)
		if(!fighter.swap_hand(change.hand))
			cancel_weapon_switch()
			return !fighter.a_intent
		if(QDELETED(src) || weapon_switch != change || !has_control())
			return TRUE
		hands_changed = TRUE
		interrupt_counter_setup("换武器")
		return TRUE
	change.origin = fighter.loc
	change.open_until = world.time + opening
	var/delay = change.stowing ? change.previous.equip_delay_self : change.wanted.unequip_delay_self
	change.due = world.time + (delay ? minone(delay - fighter.STASPD) * fighter.do_after_coefficent() : 0)
	if(!weapon_switch_valid(change))
		if(!change.restoring)
			recover_stowed_weapon(change)
		return !fighter.a_intent
	interrupt_counter_setup("换武器")
	change.committing = TRUE
	change.interrupted = FALSE
	fighter.attack_ui(change.stowing ? change.home_slot : change.slot)
	change.committing = FALSE
	if(QDELETED(src) || weapon_switch != change || !has_control())
		return TRUE
	clear_turn_cache()
	hands_changed = TRUE
	needs_backup_hand = TRUE
	if(change.stowing)
		if(!change.previous || fighter.get_item_by_slot(change.home_slot) != change.previous || fighter.get_active_held_item())
			if(!change.interrupted)
				LAZYSET(rejected_weapon_switches, change.pair_key, TRUE)
			cancel_weapon_switch()
			return TRUE
		forget_starting_grip()
		dummy_record?.weapon_change("收起武器", change.previous, "腾出持械手")
		change.stowing = FALSE
		return TRUE
	// 原生 attack_ui 取物分支即使成功也返回 0，只接受实际手位上的原物。
	if(!change.wanted || fighter.get_active_held_item() != change.wanted)
		// 读条被危险打断可稍后重试，装备本身拒绝则不重复收起同一件旧武器。
		if(!change.interrupted && !change.restoring)
			LAZYSET(rejected_weapon_switches, change.pair_key, TRUE)
		recover_stowed_weapon(change)
		return TRUE
	forget_starting_grip()
	watch_grip()
	dummy_record?.weapon_change(change.restoring ? "取回原武器" : "换用挂载武器", change.wanted, change.hand == 1 ? "左手" : "右手")
	cancel_weapon_switch(completed = TRUE)
	return TRUE

#undef Z121_WEAPON_MOUNTS
