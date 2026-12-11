/datum/z121_ai_fight
	var/armor_attempt_number = 0
	var/last_absorbed_attempt
	var/last_absorbed_key
	var/list/armor_avoid_until = list()
	var/list/recap_armor_blocks = list()

	var/datum/intent/armor_damage_intent
	var/armor_damage_zone
	var/armor_damage_penetration
	var/armor_damage_blocked
	var/armor_damage_type
	var/armor_damage_expected

/datum/z121_ai_fight/proc/armor_feedback_key(datum/intent/intent, zone, penetration)
	// 人形目标的原生拳击固定按 PEN_NONE 查询；怪物用拳击意图自身的穿甲。
	if(!intent.masteritem && zone)
		penetration = PEN_NONE
	return "[intent.masteritem?.type]|[intent.type]|[zone]|[penetration]"

/datum/z121_ai_fight/proc/armor_feedback_weight(datum/intent/intent, zone, penetration)
	if(!length(armor_avoid_until))
		return 1
	var/key = armor_feedback_key(intent, zone, penetration)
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
	if(!(blocked > 0) && !length(armor_avoid_until))
		return
	armor_damage_intent = strike
	armor_damage_zone = zone
	armor_damage_penetration = penetration
	armor_damage_blocked = blocked
	armor_damage_type = weapon ? weapon.damtype : (zone ? fighter.dna.species.attack_type : BRUTE)
	armor_damage_expected = damage
	RegisterSignal(enemy, COMSIG_MOB_APPLY_DAMGE, PROC_REF(on_armor_damage))

// 武器击中人形时，在查询护甲以后、apply_damage 以前，原生流程按物种弱点乘算伤害。
/mob/living/carbon/human/check_weakness(obj/item/weapon, mob/living/attacker)
	. = ..()
	var/datum/z121_ai_fight/session = attacker?.client?.z121_fight
	if(. && weapon && session?.armor_damage_intent?.masteritem == weapon && session.enemy == src && usr == attacker)
		session.armor_damage_expected *= .

/datum/z121_ai_fight/proc/clear_armor_damage_watch()
	if(!armor_damage_intent)
		return
	if(enemy)
		UnregisterSignal(enemy, COMSIG_MOB_APPLY_DAMGE)
	armor_damage_intent = null
	armor_damage_zone = null
	armor_damage_penetration = null
	armor_damage_blocked = null
	armor_damage_type = null
	armor_damage_expected = null

/datum/z121_ai_fight/proc/on_armor_damage(mob/living/victim, damage, damagetype, def_zone)
	SIGNAL_HANDLER
	if(!releasing || swing_interrupted || victim != enemy || usr != fighter || fighter.client != player || fighter.used_intent != armor_damage_intent)
		return
	if(damage != armor_damage_expected || damage <= 0 || damagetype != armor_damage_type || !(damagetype in list(BRUTE, BURN)) || (victim.status_flags & GODMODE) || victim.z121_has_spatial_barrier())
		return
	if(ishuman(victim))
		var/mob/living/carbon/human/opponent = victim
		var/obj/item/bodypart/hit_part = opponent.get_bodypart(armor_damage_zone)
		if(!hit_part || def_zone != (armor_damage_intent.masteritem ? hit_part.body_zone : hit_part))
			return
		var/damage_mod = damagetype == BRUTE ? opponent.dna.species.brutemod * opponent.physiology.brute_mod : opponent.dna.species.burnmod * opponent.physiology.burn_mod
		if(damage_mod <= 0 || opponent.physiology.damage_resistance >= 100)
			return
	else if(isanimal(victim))
		var/mob/living/simple_animal/opponent = victim
		if(opponent.damage_coeff[damagetype] <= 0)
			return
	var/key = armor_feedback_key(armor_damage_intent, armor_damage_zone, armor_damage_penetration)
	if(armor_damage_blocked >= damage)
		var/area_name = armor_damage_zone ? parse_zone(armor_damage_zone) : "全身"
		recap_armor_blocks["[armor_damage_intent.name]·[area_name]"]++
		if(last_absorbed_attempt == armor_attempt_number - 1 && last_absorbed_key == key)
			armor_avoid_until[key] = world.time + 8 SECONDS
		last_absorbed_attempt = armor_attempt_number
		last_absorbed_key = key
	else
		armor_avoid_until -= key
	clear_armor_damage_watch()
