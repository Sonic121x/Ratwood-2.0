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

// 递归施伤（包括其他来源）改变序号，外层攻击便不能将内层的伤害记作自己的成果。
/mob/living/var/tmp/z121_damage_generation = 0

/datum/z121_ai_fight/proc/record_hit_context(zone, rating)
	var/datum/z121_melee_attempt/attempt = recent_attack_intents[length(recent_attack_intents)]
	attempt.zone = zone
	attempt.distance = get_dist(fighter, enemy)
	attempt.rating = rating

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
	armor_damage_intent = strike
	armor_damage_zone = zone
	armor_damage_penetration = penetration
	armor_damage_blocked = blocked
	armor_damage_type = weapon ? weapon.damtype : (zone ? fighter.dna.species.attack_type : BRUTE)
	armor_damage_expected = damage

// 武器击中人形时，在查询护甲以后、apply_damage 以前，原生流程按物种弱点乘算伤害。
/mob/living/carbon/human/check_weakness(obj/item/weapon, mob/living/attacker)
	. = ..()
	var/datum/z121_ai_fight/session = attacker?.client?.z121_fight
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
	z121_damage_generation++
	var/datum/z121_ai_fight/session = usr?.client?.z121_fight
	if(session?.armor_damage_intent && session.enemy == src && session.armor_damage_blocked == blocked)
		return session.sample_strike_damage(src, damage, damagetype, def_zone)

/datum/z121_ai_fight/proc/sample_strike_damage(mob/living/victim, damage, damagetype, def_zone)
	if(!releasing || swing_interrupted || victim != enemy || usr != fighter || fighter.client != player || fighter.used_intent != armor_damage_intent)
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
	var/key = armor_feedback_key(armor_damage_intent, armor_damage_zone, armor_damage_penetration)
	if(armor_damage_blocked >= damage)
		var/area_name = armor_damage_zone ? parse_zone(armor_damage_zone) : "全身"
		recap_armor_blocks["[armor_damage_intent.name]·[area_name]"]++
		if(last_absorbed_attempt == armor_attempt_number - 1 && last_absorbed_key == key)
			armor_avoid_until[key] = world.time + 8 SECONDS
		last_absorbed_attempt = armor_attempt_number
		last_absorbed_key = key
		clear_armor_damage_watch()
		return
	var/datum/z121_melee_attempt/attempt = recent_attack_intents[length(recent_attack_intents)]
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
	var/datum/z121_ai_fight/session = usr?.client?.z121_fight
	if(!session?.releasing || session.swing_interrupted || session.fighter != usr || session.enemy != victim || session.recent_attack_intents[length(session.recent_attack_intents)] != src)
		return
	if(damage_generation == victim.z121_damage_generation && damage_amount(victim) > damage_before)
		damage_confirmed_at = world.time
		session.armor_avoid_until -= armor_key
		if(counter_window && !counter_window.wounded)
			counter_window.wounded = TRUE
			session.recap_counter_wounded++

/mob/living/simple_animal/apply_damage(damage = 0, damagetype = BRUTE, def_zone = null, blocked = 0, forced = FALSE, spread_damage = FALSE)
	var/datum/z121_melee_attempt/attempt = z121_begin_strike_damage(damage, damagetype, def_zone, blocked)
	if(attempt)
		attempt.applying_damage = TRUE
	. = ..()
	if(attempt)
		attempt.applying_damage = FALSE
	if(. && attempt && !QDELETED(src))
		attempt.confirm_damage(src)
