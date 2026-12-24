#define COMSIG_Z121_HELMET_ABSORB "z121_helmet_absorb"

#include "ai_fight_helmet.dm"

/datum/z121_ai_fight
	var/armor_attempt_number = 0
	var/last_absorbed_attempt
	var/last_absorbed_at
	var/last_absorbed_key
	var/list/armor_avoid_until = list()
	var/list/recap_armor_blocks = list()
	var/recap_shield_parries = 0
	var/recap_shields_broken = 0
	var/recap_armor_damaged = 0
	var/recap_armor_broken = 0
	var/recap_after_break_damage = 0
	var/list/recap_armor_zones = list()
	var/list/recap_focus_labels = list()
	var/list/recap_focus_wear = list()
	var/list/recap_layer_hits = list()
	var/list/recap_wear_locations = list()
	var/recap_wear_offsets = 0
	var/recap_wear_redirects = 0

	var/datum/weakref/resisting_gear
	var/resisted_attempt
	var/resisted_at
	var/pressure_until = 0
	var/list/armor_contacts
	var/list/confirmed_armor_hits
	var/list/watched_equipment
	var/list/damaged_equipment
	var/datum/intent/equipment_strike
	var/datum/z121_melee_attempt/equipment_attempt
	var/datum/z121_melee_attempt/cast_impact
	var/equipment_damage_flag
	var/list/armor_breaches

	var/datum/intent/armor_damage_intent
	var/armor_damage_zone
	var/armor_damage_penetration
	var/armor_damage_blocked
	var/armor_damage_type
	var/armor_damage_expected

/datum/z121_melee_attempt
	// 只保存本击确认的损耗信号，不持有装备本体，也不查询耐久余额。
	var/list/layer_wear
	var/datum/weakref/damaged_armor
	var/datum/weakref/missed_armor
	var/datum/weakref/focused_armor
	var/worn_at
	var/datum/z121_armor_zone_recap/armor_zone_stats
	var/absorbed_at
	var/damaged_rating = -1
	var/broken_coverage = NONE

/datum/z121_armor_zone_recap
	var/estimates = 0
	var/expected_wear = 0
	var/contacts = 0
	var/layers_hit = 0
	var/wear_reported = 0
	var/broken = 0
	var/still_protected = 0
	var/followups = 0

/datum/z121_ai_fight/proc/armor_zone_record(zone)
	if(!recap_armor_zones[zone])
		recap_armor_zones[zone] = new /datum/z121_armor_zone_recap
	return recap_armor_zones[zone]

/datum/z121_ai_fight/proc/armor_zone_recap()
	var/list/lines = list()
	if(!dummy_level?.basic)
		lines += "集中磨甲　实际继续损耗 [format_recap_counts(recap_focus_wear)]。耗甲时瞄点偏移 [recap_wear_offsets] 次，其中未损耗原定防具 [recap_wear_redirects] 次。击破后实伤 [recap_after_break_damage] 次。"
		if(length(recap_layer_hits))
			lines += "实际损耗装备　[format_recap_counts(recap_layer_hits)]。"
	for(var/zone in recap_armor_zones)
		var/datum/z121_armor_zone_recap/stats = recap_armor_zones[zone]
		if(!stats.contacts && !stats.estimates && !stats.followups)
			continue
		var/estimate = stats.estimates ? round(stats.expected_wear / stats.estimates, 0.1) : "无"
		lines += "破甲·[html_encode(parse_zone(zone))]　持械普攻预计每击耗甲 [estimate]，含战技确认损耗 [stats.contacts] 击（累计 [stats.layers_hit] 层，截断前 [round(stats.wear_reported, 0.1)] 点）。击坏 [stats.broken] 件，击坏后仍有同类防护 [stats.still_protected] 击，破甲后实伤 [stats.followups] 次。"
	return lines

/datum/z121_ai_fight/proc/armor_focus_metrics()
	return list("集中损耗装备" = recap_focus_wear.Copy(), "耗甲时瞄点偏移" = recap_wear_offsets, "偏移后未损耗原定防具" = recap_wear_redirects, "击破后实伤" = recap_after_break_damage,
		"实际损耗装备" = recap_layer_hits.Copy(), "瞄点与承伤部位" = recap_wear_locations.Copy())

// 盾牌要求连续两次挡下，护甲则按近四击中同件装备真正吸收的次数记录。
/datum/z121_ai_fight/proc/reset_equipment_streak(obj/item/source)
	if(!source || istype(source, /obj/item/clothing))
		reset_armor_progress()
	if(!source || istype(source, /obj/item/rogueweapon/shield))
		reset_shield_progress()

/datum/z121_ai_fight/proc/reset_shield_progress(obj/item/source)
	SIGNAL_HANDLER
	if(source)
		primary_foe?.learning?.forget_hands()
	var/obj/item/gear = resisting_gear?.resolve()
	if(gear)
		UnregisterSignal(gear, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_OBJFIX))
	resisting_gear = null
	resisted_attempt = null
	pressure_until = 0

/datum/z121_ai_fight/proc/record_equipment_resistance(obj/item/gear)
	var/obj/item/previous = resisting_gear?.resolve()
	var/consecutive = previous && previous == gear && !previous.obj_broken && resisted_attempt == armor_attempt_number - 1 && world.time < resisted_at + 8 SECONDS
	if(previous != gear)
		reset_shield_progress()
	if(QDELETED(gear) || gear.obj_broken || !gear.max_integrity || (gear.resistance_flags & INDESTRUCTIBLE) || gear.loc != enemy)
		return
	if(!resisting_gear)
		resisting_gear = WEAKREF(gear)
		RegisterSignal(gear, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_OBJFIX), PROC_REF(reset_shield_progress))
	pressure_until = consecutive ? resisted_at + 8 SECONDS : 0
	resisted_attempt = armor_attempt_number
	resisted_at = world.time

/datum/z121_ai_fight/proc/pressure_shield()
	if(world.time >= pressure_until || resisted_attempt != armor_attempt_number)
		return
	var/obj/item/rogueweapon/shield/shield = resisting_gear?.resolve()
	if(istype(shield) && !shield.obj_broken && shield.alpha && shield.invisibility <= fighter.see_invisible && (shield in enemy.held_items) && can_observe_enemy())
		return shield

/datum/z121_ai_fight/proc/reset_armor_progress(obj/item/source)
	SIGNAL_HANDLER
	if(source && primary_foe?.learning)
		primary_foe.learning.moves.Cut()
	cached_ratings = null
	for(var/datum/weakref/ref as anything in armor_contacts)
		var/obj/item/clothing/gear = ref.resolve()
		if(gear)
			UnregisterSignal(gear, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_OBJFIX))
	armor_contacts = null
	confirmed_armor_hits = null
	armor_avoid_until.Cut()
	last_absorbed_key = null
	for(var/datum/z121_melee_attempt/attempt as anything in recent_attack_intents)
		attempt.absorbed_at = null
		attempt.worn_at = null

/datum/z121_ai_fight/proc/record_armor_progress(datum/z121_melee_attempt/attempt)
	// 完全吸收校准瞄点。较低难度仍从最近四次普攻中寻找磨甲进展。
	attempt.absorbed_at = world.time
	if(dummy_level?.basic)
		track_armor_wear(attempt)

/datum/z121_ai_fight/proc/watch_armor_contact(obj/item/clothing/gear, datum/z121_melee_attempt/attempt)
	var/datum/weakref/ref = WEAKREF(gear)
	if(!armor_contacts?[ref])
		RegisterSignal(gear, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_OBJFIX), PROC_REF(reset_armor_progress))
	LAZYSET(armor_contacts, ref, attempt)

/datum/z121_ai_fight/proc/watch_worn_layers(datum/z121_melee_attempt/attempt)
	if(isnull(attempt.worn_at) || world.time >= attempt.worn_at + 8 SECONDS)
		return
	for(var/datum/weakref/ref as anything in attempt.layer_wear)
		var/obj/item/clothing/layer = ref.resolve()
		if(istype(layer) && layer.loc == enemy && !layer.obj_broken)
			watch_armor_contact(layer, attempt)
	var/obj/item/clothing/missed = attempt.missed_armor?.resolve()
	if(istype(missed) && missed.loc == enemy && !missed.obj_broken)
		watch_armor_contact(missed, attempt)

// 多层损耗仍只占一次历史。每个目标各自保留最近四次有效回执。
/datum/z121_ai_fight/proc/track_armor_wear(datum/z121_melee_attempt/attempt)
	var/obj/item/clothing/gear = attempt.damaged_armor?.resolve()
	if(!istype(gear) || gear.obj_broken || gear.loc != enemy || (gear in enemy.held_items))
		return
	attempt.worn_at = world.time
	if(!dummy_level?.basic)
		LAZYADD(confirmed_armor_hits, attempt)
		if(length(confirmed_armor_hits) > 4)
			confirmed_armor_hits.Cut(1, 2)
		cached_ratings = null
	var/list/history = dummy_level?.basic ? recent_attack_intents : confirmed_armor_hits
	for(var/datum/weakref/ref as anything in armor_contacts)
		var/datum/z121_melee_attempt/prior = armor_contacts[ref]
		if((prior in history) && world.time < prior.worn_at + 8 SECONDS)
			continue
		var/obj/item/clothing/old = ref.resolve()
		if(old)
			UnregisterSignal(old, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_OBJFIX))
		armor_contacts -= ref
	if(dummy_level?.basic)
		watch_armor_contact(gear, attempt)
	else
		watch_worn_layers(attempt)

// 一轮选招只汇总一次。仅用自身观察到的损耗估计相对进展，不用它预测哪一击一定破甲。
/datum/z121_ai_fight/proc/recent_layer_wear(list/cache)
	if(dummy_level?.basic || !length(confirmed_armor_hits))
		return
	if(!isnull(cache["recent_wear"]))
		return cache["recent_wear"]
	var/list/totals = list()
	for(var/datum/z121_melee_attempt/attempt as anything in confirmed_armor_hits)
		if(isnull(attempt.worn_at) || world.time >= attempt.worn_at + 8 SECONDS)
			continue
		for(var/datum/weakref/ref as anything in attempt.layer_wear)
			var/obj/item/clothing/layer = ref.resolve()
			if(istype(layer) && layer.loc == enemy && !layer.obj_broken && !(layer in enemy.held_items))
				totals[layer] += attempt.layer_wear[ref]
	cache["recent_wear"] = totals
	return totals

/datum/z121_ai_fight/proc/focus_armor()
	if(!length(armor_contacts))
		return
	var/list/history = dummy_level?.basic ? recent_attack_intents : confirmed_armor_hits
	var/obj/item/clothing/latest
	for(var/i = length(history), i >= 1, i--)
		var/datum/z121_melee_attempt/last = history[i]
		if(isnull(last.worn_at) || world.time >= last.worn_at + 8 SECONDS)
			continue
		var/obj/item/clothing/gear = last.damaged_armor?.resolve()
		if(!gear || gear.obj_broken || gear.loc != enemy || (gear in enemy.held_items))
			continue
		if(!latest)
			latest = gear
		for(var/j = i - 1, j >= 1, j--)
			var/datum/z121_melee_attempt/prior = history[j]
			if(prior.damaged_armor == last.damaged_armor && !isnull(prior.worn_at) && world.time < prior.worn_at + 8 SECONDS)
				return gear
	// 密集招架下能取得的样本较少。优先复用真正受损的装备，不以未命中的原瞄点代替。
	if(!dummy_level?.basic && latest && can_pressure_parry())
		return latest

/datum/z121_ai_fight/proc/focusing_armor(obj/item/gear)
	return gear && gear == focus_armor()

// 在原生扣耐久前记录可见防具。命中大部位仍可能损耗同一件装备，等各层回执齐全再判定。
/datum/z121_ai_fight/proc/observe_wear_plan(datum/z121_melee_attempt/attempt, zone, damage_flag)
	if(!can_observe_enemy())
		return
	var/list/visible = visible_armor_items(enemy, turn_ratings())
	var/obj/item/clothing/target = focus_armor()
	if(target && visible[target])
		attempt.focused_armor = WEAKREF(target)
	if(!attempt.aimed_zone || attempt.aimed_zone == zone || attempt.aimed_zone == BODY_ZONE_TAUR)
		return
	var/list/planned = list()
	armor_rating(enemy, attempt.aimed_zone, damage_flag, planned)
	var/highest = 0
	for(var/obj/item/clothing/layer as anything in planned)
		if(!visible[layer] || !layer.max_integrity || (layer.resistance_flags & INDESTRUCTIBLE))
			continue
		var/rating = layer.armor.getRating(damage_flag)
		if(rating > highest || (rating && rating == highest && layer == target))
			highest = rating
			attempt.missed_armor = WEAKREF(layer)

/datum/z121_ai_fight/proc/finish_wear_feedback(datum/z121_melee_attempt/attempt)
	if(attempt.aimed_zone && attempt.aimed_zone != attempt.zone)
		recap_wear_offsets++
		var/obj/item/clothing/planned = attempt.missed_armor?.resolve()
		if(planned && !(planned in damaged_equipment))
			recap_wear_redirects++
			if(attempt.dummy_strike)
				attempt.dummy_strike["偏移未损耗原定防具"] = "是"
		else
			attempt.missed_armor = null
	if(!attempt.broken_coverage)
		track_armor_wear(attempt)

// 战技可能在普通攻击的前摇中异步命中，单独采样这一波的实际部位，不占用近四击普攻历史。
/datum/z121_ai_fight/proc/begin_cast_impact(obj/item/weapon, zone, damage_flag)
	if(equipment_attempt || cast_impact || !zone || zone == BODY_ZONE_TAUR || !ishuman(enemy))
		return
	var/obj/item/bodypart/part = enemy.get_bodypart(zone)
	if(!part)
		return
	cast_impact = new
	cast_impact.disabled_target = cast_disabled_target
	cast_impact.intent_type = started_special?.type
	cast_impact.recorded_enemy = WEAKREF(enemy)
	cast_impact.zone = zone
	cast_impact.started_at = recap_cast_started_at
	cast_impact.part_ref = WEAKREF(part)
	cast_impact.damage_type = weapon.damtype
	cast_impact.damage_before = cast_impact.damage_amount(enemy)
	cast_impact.damage_generation = enemy.z121_damage_generation
	watch_armor_layers(zone, damage_flag, cast_impact)
	return src

/datum/z121_ai_fight/proc/finish_cast_impact()
	var/datum/z121_melee_attempt/impact = cast_impact
	if(!impact)
		return
	cast_impact = null
	if(impact.helmet_layer && enemy)
		UnregisterSignal(enemy, COMSIG_Z121_HELMET_ABSORB)
	clear_equipment_watch()
	if(!enemy || enemy.z121_damage_generation != impact.damage_generation + 1)
		if(impact.damaged_armor || impact.broken_coverage)
			note_art_impact(impact)
			finish_followup_hit(impact, cast = TRUE)
		return
	if(impact.helmet_absorbed)
		record_helmet_absorb(impact)
	if(impact.damage_amount(enemy) > impact.damage_before)
		impact.damage_confirmed_at = world.time
		reset_armor_progress()
		if(impact.started_at == recap_cast_started_at)
			confirm_dodge_cast_damage(impact.zone)
		record_breach_followup(impact)
		record_guard_followup(impact.started_at)
	note_art_impact(impact)
	finish_followup_hit(impact, cast = TRUE)

/datum/z121_ai_fight/proc/watch_armor_layers(zone, damage_flag, datum/z121_melee_attempt/attempt, datum/intent/strike)
	// 兽形下身的护甲查询会随机选腿，不能额外掷一次。
	if(zone == BODY_ZONE_TAUR)
		return
	var/list/coverage = list()
	var/rating = armor_rating(enemy, zone, damage_flag, coverage)
	if(focus_helmet() && rating && check_zone(zone) == BODY_ZONE_HEAD)
		observe_helmet_layers(attempt, coverage, damage_flag, rating)
	// 只有另一记确实命中的攻击才中断连续记录。招架、闪避或未确认结果不会进入这里。
	if(helmet_resistance && helmet_resistance != attempt.helmet_layer && world.time >= helmet_pause_until)
		reset_helmet_pressure()
	if(length(coverage))
		var/datum/z121_armor_zone_recap/stats = armor_zone_record(zone)
		attempt.armor_zone_stats = stats
		if(!dummy_level?.basic)
			observe_wear_plan(attempt, zone, damage_flag)
		// 按实际落点在原生扣耐久之前估值，避免把击坏后的新防护当成这一击的条件。
		if(strike?.masteritem && rating)
			var/penalized = range_penalty(strike, get_dist(fighter, enemy))
			var/list/profile = aim_profile(strike, turn_ratings(), penalized ? PEN_NONE : strike.penfactor, 0, 0, null, attempt.mode_type, FALSE)
			var/list/wear = profile["wear"]
			if(!isnull(wear[zone]))
				stats.expected_wear += strike_power(strike, attempt.mode_type) * (penalized ? 0.5 : 1) * wear[zone]
				stats.estimates++
	for(var/obj/item/clothing/layer as anything in coverage)
		watch_equipment(layer, strike, damage_flag, layer.armor.getRating(damage_flag), attempt)
	return rating

// 观察范围只覆盖这一次原生护甲查询或招架的同步结算，不采样任何装备的剩余耐久。
/datum/z121_ai_fight/proc/watch_equipment(obj/item/gear, datum/intent/strike, damage_flag, rating = 0, datum/z121_melee_attempt/attempt)
	if(gear.obj_broken || !gear.max_integrity || gear.loc != enemy)
		return
	if(damage_flag && !rating && !gear.has_armor_value())
		return
	equipment_strike = strike
	equipment_attempt = attempt || recent_attack_intents[length(recent_attack_intents)]
	equipment_damage_flag = damage_flag
	LAZYSET(watched_equipment, gear, rating)
	RegisterSignal(gear, COMSIG_OBJ_TAKE_DAMAGE, PROC_REF(observe_equipment_damage))
	RegisterSignal(gear, COMSIG_ITEM_BROKEN, PROC_REF(observe_equipment_break))

/datum/z121_ai_fight/proc/clear_equipment_watch()
	for(var/obj/item/gear as anything in watched_equipment)
		if(!QDELETED(gear))
			UnregisterSignal(gear, list(COMSIG_OBJ_TAKE_DAMAGE, COMSIG_ITEM_BROKEN))
	if(!dummy_level?.basic && equipment_damage_flag && equipment_attempt?.damaged_armor && equipment_attempt.armor_zone_stats && !QDELETED(enemy))
		finish_wear_feedback(equipment_attempt)
	// 一击可能同时击坏多层，整次结算完成后再复查同一落点。
	if(equipment_attempt?.broken_coverage && equipment_attempt.armor_zone_stats && equipment_attempt.zone && equipment_damage_flag && !QDELETED(enemy) && ishuman(enemy))
		if(armor_rating(enemy, equipment_attempt.zone, equipment_damage_flag) > 0)
			equipment_attempt.armor_zone_stats.still_protected++
	watched_equipment = null
	damaged_equipment = null
	equipment_strike = null
	equipment_attempt = null
	equipment_damage_flag = null

/datum/z121_ai_fight/proc/observing_equipment(obj/item/gear)
	if(!equipment_attempt || fighter?.z121_combat_ai != src || !(gear in watched_equipment))
		return FALSE
	return equipment_attempt == cast_impact || (releasing && !swing_interrupted && usr == fighter && equipment_strike && fighter.used_intent == equipment_strike)

/datum/z121_ai_fight/proc/observe_equipment_damage(obj/item/gear, amount, damage_type, damage_flag, sound_effect, attack_dir, armor_penetration)
	SIGNAL_HANDLER
	// 原生信号在减免后、精度门槛前发出。只有护甲查询使用无声、100 穿透的物品伤害。
	if(!observing_equipment(gear) || amount < DAMAGE_PRECISION || damage_type != BRUTE || gear.loc != enemy)
		return
	if(equipment_damage_flag && (damage_flag != equipment_damage_flag || sound_effect || armor_penetration != 100))
		return
	if(gear in damaged_equipment)
		return
	LAZYOR(damaged_equipment, gear)
	if(!istype(gear, /obj/item/clothing))
		return
	var/datum/z121_melee_attempt/attempt = equipment_attempt
	// 同一击同时损耗多层按一次命中统计，层数另记。战技沿用施放时的装备快照。
	var/list/row = attempt == cast_impact ? dummy_record?.cast_event : attempt.dummy_strike
	if(dummy_record && row)
		if(!row["损耗层数"])
			row["确认损耗护甲"] = "是"
			dummy_record.weapon_stat(row, "确认磨甲")
		row["损耗层数"]++
	if(attempt.helmet_layers?[WEAKREF(gear)])
		if(!attempt.helmet_worn)
			attempt.helmet_worn = TRUE
			recap_helmet_worn++
		if(helmet_resistance && (helmet_resistance == WEAKREF(gear) || helmet_resistance == attempt.helmet_layer))
			reset_helmet_pressure()
	if(attempt.armor_zone_stats)
		attempt.armor_zone_stats.layers_hit++
		// 原生此信号早于击坏阈值截断，不用隐藏剩余耐久倒算实际扣除量。
		attempt.armor_zone_stats.wear_reported += amount
	var/datum/weakref/layer_ref = WEAKREF(gear)
	if(!dummy_level?.basic && attempt.armor_zone_stats)
		var/label = recap_focus_labels[layer_ref]
		if(!label)
			label = "[initial(gear.name)]（[length(recap_focus_labels) + 1]）"
			recap_focus_labels[layer_ref] = label
		LAZYSET(attempt.layer_wear, layer_ref, amount)
		recap_layer_hits[label]++
		var/aim = attempt.aimed_zone ? parse_zone(attempt.aimed_zone) : "战技"
		var/location = "[aim]→[parse_zone(attempt.zone)]·[label]"
		recap_wear_locations[location]++
		if(row)
			var/list/actual = row["实际耗甲"] || list()
			actual[location]++
			row["实际耗甲"] = actual
		if(attempt.focused_armor == layer_ref)
			recap_focus_wear[label]++
			if(row)
				row["集中损耗装备"] = label
	if(!attempt.damaged_armor)
		if(attempt.intent_recap)
			attempt.intent_recap.results["worn"]++
		confirm_trial_wear(attempt)
		record_shield_wear(attempt)
		if(attempt.armor_zone_stats)
			attempt.armor_zone_stats.contacts++
		recap_armor_damaged++
		if(attempt.strike_context && (stationary_strikes in attempt.strike_context))
			stationary_armor_hits++
		if(attempt.quick_wear)
			recap_worn_hits++
	// 多层钝击按一次命中统计，选择实际承伤且防护最高的层。同级优先沿用原目标。
	var/rating = watched_equipment[gear]
	if(rating > attempt.damaged_rating || (rating == attempt.damaged_rating && focusing_armor(gear)))
		attempt.damaged_rating = rating
		attempt.damaged_armor = WEAKREF(gear)

/datum/z121_ai_fight/proc/observe_equipment_break(obj/item/gear)
	SIGNAL_HANDLER
	if(!observing_equipment(gear) || !(gear in damaged_equipment))
		return
	reset_equipment_streak(gear)
	if(istype(gear, /obj/item/rogueweapon/shield))
		recap_shields_broken++
		return
	var/obj/item/clothing/armor = gear
	var/datum/z121_melee_attempt/attempt = equipment_attempt
	var/list/row = attempt == cast_impact ? dummy_record?.cast_event : attempt.dummy_strike
	if(dummy_record && row)
		row["击坏护甲件数"]++
		dummy_record.weapon_stat(row, "击坏护甲件数")
	if(attempt.helmet_layers?[WEAKREF(gear)])
		attempt.helmet_breach |= armor.body_parts_covered_dynamic
		recap_helmet_broken++
	recap_armor_broken++
	if(attempt.intent_recap)
		attempt.intent_recap.results["broken"]++
	if(attempt.armor_zone_stats)
		attempt.armor_zone_stats.broken++
	attempt.broken_coverage |= armor.body_parts_covered_dynamic
	LAZYSET(armor_breaches, attempt, world.time + 8 SECONDS)

/datum/z121_ai_fight/proc/record_breach_followup(datum/z121_melee_attempt/strike)
	var/followed_up = FALSE
	var/quick_breach = FALSE
	var/helmet_breach = FALSE
	var/head_hit = focus_helmet() && check_zone(strike.zone) == BODY_ZONE_HEAD
	if(head_hit && helmet_resistance)
		reset_helmet_pressure()
	for(var/datum/z121_melee_attempt/breach as anything in armor_breaches)
		if(world.time >= armor_breaches[breach])
			armor_breaches -= breach
		else if(breach != strike && zone2covered(strike.zone, breach.broken_coverage))
			if(head_hit && breach.helmet_breach && breach.helmet_revision == construct_revision && zone2covered(strike.zone, breach.helmet_breach))
				helmet_breach = TRUE
			if(breach.quick_wear)
				quick_breach = TRUE
			armor_breaches -= breach
			followed_up = TRUE
	if(helmet_breach)
		recap_helmet_followups++
	if(quick_breach)
		recap_worn_followups++
	if(followed_up)
		recap_after_break_damage++
		var/datum/z121_armor_zone_recap/stats = armor_zone_record(strike.zone)
		stats.followups++

// 递归施伤（包括其他来源）改变序号，外层攻击便不能将内层的伤害记作自己的成果。
/mob/living/var/tmp/z121_damage_generation = 0

/datum/z121_ai_fight/proc/record_hit_context(zone, rating)
	var/datum/z121_melee_attempt/attempt = recent_attack_intents[length(recent_attack_intents)]
	attempt.zone = zone
	attempt.distance = get_dist(fighter, enemy)
	attempt.rating = rating

/datum/z121_ai_fight/proc/armor_feedback_key(datum/intent/intent, zone, penetration, rating)
	// 人形目标的原生拳击固定按 PEN_NONE 查询；怪物用拳击意图自身的穿甲。
	if(!intent.masteritem && zone)
		penetration = PEN_NONE
	return "[REF(intent.masteritem)]|[intent.type]|[zone]|[penetration]|[rating]|[get_dist(fighter, enemy)]"

/datum/z121_ai_fight/proc/armor_feedback_weight(datum/intent/intent, zone, penetration, rating)
	if(!length(armor_avoid_until))
		return 1
	var/key = armor_feedback_key(intent, zone, penetration, rating)
	if(armor_avoid_until[key] > world.time)
		return 0.3
	armor_avoid_until -= key
	return 1

// 护甲耐久、穿甲附伤均已在 run_armor_check 内结算。只观察随后同一普攻的本体伤害。
/datum/z121_ai_fight/proc/watch_armor_damage(datum/intent/strike, zone, penetration, blocked, attack_flag, damage)
	if(!releasing || swing_interrupted || QDELETED(enemy) || QDELETED(strike))
		return
	var/obj/item/weapon = strike.masteritem
	if(weapon?.sharpness && weapon.max_blade_int && !(attack_flag in ARMOR_DR_TYPES) && weapon.blade_int <= weapon.max_blade_int * SHARPNESS_TIER2_THRESHOLD)
		// 严重缺口的利器连无甲部位也会被原生流程判为完全挡下。
		return
	armor_damage_intent = strike
	armor_damage_zone = zone
	armor_damage_penetration = penetration
	armor_damage_blocked = blocked
	armor_damage_type = weapon ? weapon.damtype : (zone ? fighter.dna.species.attack_type : BRUTE)
	armor_damage_expected = damage

// 武器击中人形时，在查询护甲以后、apply_damage 以前，原生流程按物种弱点乘算伤害。
/mob/living/carbon/human/check_weakness(obj/item/weapon, mob/living/attacker)
	. = ..()
	var/datum/z121_ai_fight/session = attacker?.z121_combat_ai
	if(. && weapon && session?.armor_damage_intent?.masteritem == weapon && session.enemy == src && usr == attacker)
		session.armor_damage_expected *= .

/datum/z121_ai_fight/proc/clear_armor_damage_watch()
	if(!armor_damage_intent)
		return
	armor_damage_intent = null
	armor_damage_zone = null
	armor_damage_penetration = null
	armor_damage_blocked = null
	armor_damage_type = null
	armor_damage_expected = null

/mob/living/proc/z121_begin_strike_damage(damage, damagetype, def_zone, blocked)
	if(z121_combat_ai?.pending_shield_hit?.armor_round)
		z121_combat_ai.confirm_pilot_absorb(src, damage, damagetype, def_zone, blocked)
	z121_damage_generation++
	// 战技由计时器结算，usr 未必是施放者。只同步通知正在观察这次头部命中的会话。
	if(damage > 0 && blocked >= damage && isbodypart(def_zone))
		var/obj/item/bodypart/part = def_zone
		if(part.body_zone == BODY_ZONE_HEAD)
			SEND_SIGNAL(src, COMSIG_Z121_HELMET_ABSORB, part, damagetype)
	if(!isliving(usr) || QDELETED(usr))
		return
	var/datum/z121_ai_fight/session = usr.z121_combat_ai
	if(session?.armor_damage_intent && session.enemy == src && session.armor_damage_blocked == blocked)
		return session.sample_strike_damage(src, damage, damagetype, def_zone)

/datum/z121_ai_fight/proc/sample_strike_damage(mob/living/victim, damage, damagetype, def_zone)
	if(!releasing || swing_interrupted || victim != enemy || usr != fighter || fighter.z121_combat_ai != src || fighter.used_intent != armor_damage_intent)
		return
	if(damage != armor_damage_expected || damage <= 0 || damagetype != armor_damage_type || !(damagetype in list(BRUTE, BURN)) || (victim.status_flags & GODMODE) || victim.z121_has_spatial_barrier())
		return
	var/obj/item/bodypart/hit_part
	if(ishuman(victim))
		var/mob/living/carbon/human/opponent = victim
		hit_part = opponent.get_bodypart(armor_damage_zone)
		if(!hit_part || def_zone != (armor_damage_intent.masteritem ? hit_part.body_zone : hit_part))
			return
		var/damage_mod = damagetype == BRUTE ? opponent.dna.species.brutemod * opponent.physiology.brute_mod : opponent.dna.species.burnmod * opponent.physiology.burn_mod
		if(damage_mod <= 0 || opponent.physiology.damage_resistance >= 100)
			return
	else if(isanimal(victim))
		var/mob/living/simple_animal/opponent = victim
		if(opponent.damage_coeff[damagetype] <= 0)
			return
	var/datum/z121_melee_attempt/attempt = recent_attack_intents[length(recent_attack_intents)]
	var/key = armor_feedback_key(armor_damage_intent, armor_damage_zone, armor_damage_penetration, attempt.rating)
	if(armor_damage_blocked >= damage)
		attempt.learned_move?.revise(-0.5)
		if(attempt.strike_sequence)
			show_melee_result(attempt, armor_damage_zone, "护甲吸收")
		var/area_name = armor_damage_zone ? parse_zone(armor_damage_zone) : "全身"
		recap_armor_blocks["[armor_damage_intent.name]·[area_name]"]++
		if(attempt.dummy_strike)
			attempt.dummy_strike["护甲完全吸收"] = "是"
		record_aim_absorbed(attempt)
		if(attempt.helmet_layer)
			record_helmet_absorb(attempt)
		if(attempt.broken_coverage)
			clear_armor_damage_watch()
			return
		record_armor_progress(attempt)
		if(last_absorbed_attempt == armor_attempt_number - 1 && last_absorbed_key == key && world.time < last_absorbed_at + 8 SECONDS)
			armor_avoid_until[key] = world.time + 8 SECONDS
		last_absorbed_at = world.time
		last_absorbed_attempt = armor_attempt_number
		last_absorbed_key = key
		clear_armor_damage_watch()
		return
	attempt.damage_generation = victim.z121_damage_generation
	attempt.damage_type = damagetype
	attempt.armor_key = key
	attempt.part_ref = hit_part ? WEAKREF(hit_part) : null
	attempt.damage_before = attempt.damage_amount(victim)
	clear_armor_damage_watch()
	return attempt

/datum/z121_melee_attempt/proc/damage_amount(mob/living/victim)
	if(part_ref)
		var/obj/item/bodypart/part = part_ref.resolve()
		if(part?.owner == victim)
			return damage_type == BRUTE ? part.brute_dam : part.burn_dam
		return null
	// 怪物的烧伤和蛮力伤害均结算到同一个损伤池。
	return victim.getBruteLoss()

/datum/z121_melee_attempt/proc/confirm_damage(mob/living/victim)
	if(!isliving(usr) || QDELETED(usr))
		return
	var/datum/z121_ai_fight/session = usr.z121_combat_ai
	if(!session?.releasing || session.swing_interrupted || session.fighter != usr || session.enemy != victim || session.recent_attack_intents[length(session.recent_attack_intents)] != src)
		return
	if(isnull(damage_confirmed_at) && damage_generation == victim.z121_damage_generation && damage_amount(victim) > damage_before)
		damage_confirmed_at = world.time
		if(strike_sequence)
			session.show_melee_result(src, zone, "造成伤害")
		session.recap_damaging_attacks++
		session.armor_avoid_until -= armor_key
		session.reset_equipment_streak()
		session.record_breach_followup(src)
		session.record_pressure_damage(src)
		if(counter_window && !counter_window.wounded)
			counter_window.wounded = TRUE
			session.recap_counter_wounded++
			if(counter_window.bind_advantage)
				session.bind_counter_wounds++

/mob/living/simple_animal/apply_damage(damage = 0, damagetype = BRUTE, def_zone = null, blocked = 0, forced = FALSE, spread_damage = FALSE)
	var/datum/z121_melee_attempt/attempt = z121_begin_strike_damage(damage, damagetype, def_zone, blocked)
	if(attempt)
		attempt.applying_damage = TRUE
	. = ..()
	if(attempt)
		attempt.applying_damage = FALSE
	if(. && attempt && !QDELETED(src))
		attempt.confirm_damage(src)

#undef COMSIG_Z121_HELMET_ABSORB
