// 额外破盔倾向只影响选招。实际吸收、装备受损与后续实伤仍分别以原生回执为准。
/datum/z121_ai_fight
	var/datum/weakref/helmet_resistance
	var/helmet_resisted_at
	var/helmet_pause_until = 0
	var/recap_helmet_attempts = 0
	var/recap_helmet_worn = 0
	var/recap_helmet_broken = 0
	var/recap_helmet_followups = 0
	var/recap_helmet_pauses = 0

/datum/z121_melee_attempt
	var/helmet_revision
	var/list/helmet_layers
	var/datum/weakref/helmet_layer
	var/helmet_absorbed = FALSE
	var/helmet_worn = FALSE
	var/helmet_breach = NONE

/datum/z121_ai_fight/proc/note_helmet_attempt(datum/z121_melee_attempt/attempt)
	if(construct_policy && attempt.strike_kind == "纯磨甲" && check_zone(attempt.aimed_zone) == BODY_ZONE_HEAD)
		recap_helmet_attempts++

/datum/z121_ai_fight/proc/helmet_pressure_paused()
	if(!construct_policy || world.time >= helmet_pause_until || !ishuman(enemy))
		return FALSE
	var/obj/item/clothing/layer = helmet_resistance?.resolve()
	if(!layer || layer.obj_broken || layer.loc != enemy)
		return FALSE
	var/list/visible = visible_armor_items(enemy, turn_ratings())
	return !!visible[layer]

/datum/z121_ai_fight/proc/helmet_pressure_weight(zone, list/barriers)
	if(!construct_policy || !length(barriers) || check_zone(zone) != BODY_ZONE_HEAD)
		return 1
	// barriers 仅含可见防具。暂停只跟随原实例，不能连带压低其他无遮蔽部位的收益。
	if(world.time < helmet_pause_until)
		var/obj/item/clothing/layer = helmet_resistance?.resolve()
		if(layer && barriers[layer])
			return 1
	return construct_policy == /datum/species/construct/metal/porcelain ? 1.15 : 1.5

/datum/z121_ai_fight/proc/reset_helmet_pressure()
	SIGNAL_HANDLER
	var/obj/item/clothing/layer = helmet_resistance?.resolve()
	if(layer)
		UnregisterSignal(layer, COMSIG_ITEM_EQUIPPED)
	helmet_resistance = null
	helmet_resisted_at = null
	helmet_pause_until = 0
	cached_ratings = null

// 记录本次原生查询覆盖的可见层。多层钝击按最高防护层归因，不能把不可见内衬当成头盔。
/datum/z121_ai_fight/proc/observe_helmet_layers(datum/z121_melee_attempt/attempt, list/coverage, damage_flag, rating)
	if(!can_observe_enemy())
		return
	attempt.helmet_revision = construct_revision
	var/list/visible = visible_armor_items(enemy, turn_ratings())
	for(var/obj/item/clothing/layer as anything in coverage)
		if(!visible[layer] || !layer.max_integrity || (layer.resistance_flags & INDESTRUCTIBLE))
			continue
		var/protection = layer.armor.getRating(damage_flag)
		if(protection <= 0)
			continue
		LAZYSET(attempt.helmet_layers, WEAKREF(layer), TRUE)
		if(!attempt.helmet_layer && protection == rating)
			attempt.helmet_layer = WEAKREF(layer)
	if(attempt == cast_impact && attempt.helmet_layer)
		RegisterSignal(enemy, COMSIG_Z121_HELMET_ABSORB, PROC_REF(observe_helmet_absorb))

// 只有当前战技命中、同一部位、同一伤害代次的完全吸收才算。没有实伤不代表被护甲挡住。
/datum/z121_ai_fight/proc/observe_helmet_absorb(mob/living/victim, obj/item/bodypart/part, damage_type)
	SIGNAL_HANDLER
	if(cast_impact && victim == enemy && cast_impact.part_ref?.resolve() == part && cast_impact.damage_type == damage_type && victim.z121_damage_generation == cast_impact.damage_generation + 1)
		cast_impact.helmet_absorbed = TRUE

/datum/z121_ai_fight/proc/record_helmet_absorb(datum/z121_melee_attempt/attempt)
	if(!construct_policy || attempt.helmet_revision != construct_revision || attempt.helmet_worn || attempt.broken_coverage)
		return
	var/obj/item/clothing/layer = attempt.helmet_layer?.resolve()
	if(!layer || layer.obj_broken || layer.loc != enemy)
		return
	if(helmet_pressure_paused())
		return
	if(helmet_resistance != attempt.helmet_layer)
		reset_helmet_pressure()
		helmet_resistance = attempt.helmet_layer
		RegisterSignal(layer, COMSIG_ITEM_EQUIPPED, PROC_REF(reset_helmet_pressure))
	if(!isnull(helmet_resisted_at) && world.time < helmet_resisted_at + 8 SECONDS)
		helmet_pause_until = world.time + 4 SECONDS
		helmet_resisted_at = null
		cached_ratings = null
		recap_helmet_pauses++
	else
		helmet_resisted_at = world.time

/datum/z121_ai_fight/proc/helmet_recap_line()
	return "集中破盔　瞄准头部的纯磨甲普攻 [recap_helmet_attempts] 次。含战技在内，确认损耗头部防具 [recap_helmet_worn] 击，击坏 [recap_helmet_broken] 件，击坏后同部位实伤 [recap_helmet_followups] 次。暂停破盔加权 [recap_helmet_pauses] 次。"
