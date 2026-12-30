/mob/living/carbon/human
	/// Only set while the character is wrapped in their wings.
	var/datum/action/avali_stasis/avali_stasis
	var/avali_stasis_ready = 0

/mob/living/carbon/human/incapacitated(ignore_restraints = FALSE, ignore_grab = TRUE, check_immobilized = FALSE, ignore_stasis = FALSE)
	if(avali_stasis && !ignore_stasis)
		return TRUE
	return ..()

/mob/living/carbon/human/check_click_intercept(params, A)
	if(avali_stasis && !istype(A, /atom/movable/screen))
		var/list/modifiers = params2list(params)
		if(modifiers["shift"] && !modifiers["ctrl"] && !modifiers["alt"] && !modifiers["right"] && !modifiers["middle"])
			return ..()
		return TRUE
	return ..()

/datum/action/avali_stasis
	name = "羽翼休眠"
	desc = "以羽翼护住自己，原地休眠二十秒。每秒恢复一点物理或烧伤损伤，另可缓解一处轻伤。累计受伤二十点时中断。再次点击可收翼，结束后需休息五分钟。"
	button_icon = 'modular_z121/species/avali/icons/effects.dmi'
	button_icon_state = "rest"
	var/healing_timer
	var/ticks
	var/damage_taken
	var/datum/wound/chosen_wound
	var/last_whp
	var/last_bleeding
	var/mutable_appearance/feathers

/datum/action/avali_stasis/Trigger(trigger_flags)
	if(!..())
		return FALSE
	var/mob/living/carbon/human/H = owner
	if(!istype(H) || !istype(H.dna?.species, /datum/species/avali))
		return FALSE
	if(H.avali_stasis == src)
		finish(H)
		return TRUE
	if(H.incapacitated() || H.IsSleeping() || HAS_TRAIT(H, TRAIT_DEATHCOMA) || !isturf(H.loc) || z121_sling_blocks_ability(H))
		return FALSE
	if(world.time < H.avali_stasis_ready)
		to_chat(H, span_warning("我还需休息[CEILING((H.avali_stasis_ready - world.time) / 10, 1)]秒才能再次休眠。"))
		return FALSE
	H.stop_attack()
	H.avali_stasis = src
	damage_taken = 0
	ticks = 0
	chosen_wound = select_wound(H)
	last_whp = chosen_wound?.whp
	last_bleeding = chosen_wound?.bleed_rate
	RegisterSignal(H, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_DEATH), PROC_REF(on_interrupt))
	H.update_mobility()
	if(H.avali_stasis != src)
		return FALSE
	var/datum/species/avali/species = H.dna.species
	species.set_avali_pose(H, "stasis")
	new /obj/effect/temp_visual/avali(H.loc)
	feathers = mutable_appearance(button_icon, "stasis_idle", ABOVE_MOB_LAYER)
	H.add_overlay(feathers)
	H.visible_message(span_notice("[H]用羽翼裹住了自己。"), span_notice("我合拢羽翼，慢慢平复呼吸。"))
	healing_timer = addtimer(CALLBACK(src, PROC_REF(recover), H), 1 SECONDS, TIMER_STOPPABLE | TIMER_LOOP)
	return TRUE

/mob/living/carbon/human/update_mobility()
	. = ..()
	if(!avali_stasis)
		return
	if(stat != CONSCIOUS || IsUnconscious() || IsSleeping() || HAS_TRAIT(src, TRAIT_DEATHCOMA))
		avali_stasis.finish(src)
		return
	mobility_flags &= ~MOBILITY_MOVE

/datum/action/avali_stasis/proc/on_interrupt(mob/living/carbon/human/H)
	SIGNAL_HANDLER
	finish(H)

// 肢体结算包含护盾、减伤和部位上限。返回值表示图标变化，不能用它判断实际受伤量。
/obj/item/bodypart/receive_damage(brute = 0, burn = 0, stamina = 0, blocked = 0, updating_health = TRUE, required_status = null, list/burn_result = null)
	var/mob/living/carbon/human/H = owner
	if(!istype(H) || !H.avali_stasis)
		return ..()
	var/datum/action/avali_stasis/rest = H.avali_stasis
	var/old_brute = brute_dam
	var/old_burn = burn_dam
	. = ..()
	if(owner != H || H.avali_stasis != rest)
		return
	rest.damage_taken += max(0, brute_dam - old_brute) + max(0, burn_dam - old_burn)
	if(rest.damage_taken >= 20)
		rest.finish(H)

/datum/action/avali_stasis/proc/is_minor(datum/wound/W, mob/living/carbon/human/H)
	if(QDELETED(W) || W.owner != H || W.bodypart_owner?.owner != H || W.whp <= 0)
		return FALSE
	// Use the same second severity boundary as wound.update_name(), never translated names.
	switch(W.type)
		if(/datum/wound/slash/small, /datum/wound/bruise/small)
			return TRUE
		if(/datum/wound/dynamic/slash, /datum/wound/dynamic/bruise)
			var/datum/wound/dynamic/dynamic_wound = W
			if(dynamic_wound.is_maxed)
				return FALSE
			var/amount = W.bleed_rate ? W.bleed_rate : W.whp
			return amount < W.severity_names[W.severity_names[2]]
	return FALSE

/datum/action/avali_stasis/proc/select_wound(mob/living/carbon/human/H)
	var/datum/wound/bruise_candidate
	for(var/obj/item/bodypart/part as anything in H.bodyparts)
		for(var/datum/wound/W as anything in part.wounds)
			if(!is_minor(W, H))
				continue
			if(W.type == /datum/wound/slash/small || W.type == /datum/wound/dynamic/slash)
				return W
			bruise_candidate = W
	return bruise_candidate

/datum/action/avali_stasis/proc/recover(mob/living/carbon/human/H)
	if(QDELETED(H) || H.avali_stasis != src)
		return
	if(H.stat != CONSCIOUS || H.IsUnconscious() || H.IsSleeping() || HAS_TRAIT(H, TRAIT_DEATHCOMA) || !istype(H.dna?.species, /datum/species/avali))
		finish(H)
		return
	ticks++
	// Spend one point across all organic limbs. heal_damage already boosts healing under fortify.
	var/budget = 1
	var/boost = H.has_status_effect(/datum/status_effect/buff/fortify) ? 1.5 : 1
	var/redraw = FALSE
	for(var/physical in list(TRUE, FALSE))
		for(var/obj/item/bodypart/part as anything in H.bodyparts)
			if(part.status != BODYPART_ORGANIC || budget <= 0)
				continue
			var/amount = min(budget, physical ? part.brute_dam : part.burn_dam)
			if(amount <= 0)
				continue
			redraw |= part.heal_damage(physical ? amount / boost : 0, physical ? 0 : amount / boost, updating_health = FALSE)
			budget -= amount
	if(budget < 1)
		H.updatehealth()
	if(redraw)
		H.update_damage_overlays()
	if(!is_minor(chosen_wound, H) || chosen_wound.whp > last_whp || chosen_wound.bleed_rate > last_bleeding)
		chosen_wound = null
	else
		if(!(ticks % 2))
			chosen_wound.heal_wound(1)
		last_whp = chosen_wound?.whp
		last_bleeding = chosen_wound?.bleed_rate
	if(ticks >= 20)
		finish(H)

/datum/action/avali_stasis/proc/finish(mob/living/carbon/human/H)
	if(!H || H.avali_stasis != src)
		return
	H.avali_stasis = null
	H.avali_stasis_ready = world.time + 5 MINUTES
	UnregisterSignal(H, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_DEATH))
	if(healing_timer)
		deltimer(healing_timer)
		healing_timer = null
	chosen_wound = null
	if(!QDELETED(H))
		H.cut_overlay(feathers)
		H.update_mobility()
		var/datum/species/avali/species = H.dna?.species
		if(istype(species))
			species.set_avali_pose(H, null)
		if(isturf(H.loc))
			new /obj/effect/temp_visual/avali/exit(H.loc)
		if(H.stat == CONSCIOUS)
			to_chat(H, damage_taken >= 20 ? span_warning("剧痛打断了我的休眠！") : span_notice("我从休眠中醒来。"))
	feathers = null

/datum/action/avali_stasis/Remove(mob/remove_from)
	if(ishuman(remove_from))
		finish(remove_from)
	return ..()

/obj/effect/temp_visual/avali
	icon = 'modular_z121/species/avali/icons/effects.dmi'
	icon_state = "stasis_enter"
	duration = 3
	randomdir = FALSE

/obj/effect/temp_visual/avali/exit
	icon_state = "stasis_exit"
