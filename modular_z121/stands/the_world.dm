#define Z121_MUDA_PUNCH_COUNT 12
#define Z121_MUDA_PUNCH_DAMAGE 30

/datum/intent/simple/headbutt/z121_stand_punch
	name = "拳击"
	desc = "以本体觉醒或替身复活时的意志决定出拳速度。以10点意志为基准，每相差1点，普通拳和木大连打的攻速相应增减3%。"
	attack_verb = list("挥拳击中")

/mob/living/simple_animal/z121_stand/the_world
	name = "世界"
	desc = "近距离力量型替身，能在黑暗中视物。金甲坚如钢制板甲，显现时能以双拳架开迎面的攻击，即使时间停止也能行动。回归本体后，每秒恢复10点生命和5点金甲耐久。"
	icon = 'modular_z121/stands/the_world.dmi'
	icon_state = "world"
	icon_living = "world"
	icon_dead = "world"
	health = 777
	maxHealth = 777
	see_in_dark = 8
	lighting_alpha = LIGHTING_PLANE_ALPHA_MOSTLY_INVISIBLE
	base_intents = list(/datum/intent/simple/headbutt/z121_stand_punch)
	mob_can_parry = TRUE
	d_intent = INTENT_PARRY
	melee_damage_lower = 55
	melee_damage_upper = 55
	d_type = "blunt"
	var/punch_speed_multiplier = 1
	var/recalled_regeneration_timer
	var/mob/living/barrage_target
	var/throwing_barrage_punch = FALSE

/mob/living/simple_animal/z121_stand/the_world/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_MOB_MOVESPEED_UPDATED, PROC_REF(apply_stand_movespeed))
	update_movespeed(FALSE)
	bbarding = new /obj/item/clothing/barding/z121_stand_armor(src)
	adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_EXPERT, TRUE)
	var/datum/action/cooldown/z121_muda_barrage/barrage_action = new(src)
	barrage_action.Grant(src)
	var/datum/action/cooldown/spell/z121/self/timestop/time_stop = new(src)
	time_stop.name = "时间暂停"
	time_stop.desc += " 本体也能在你施展的时停中行动。每个游戏日限用一次。"
	time_stop.Grant(src)

/mob/living/simple_animal/z121_stand/the_world/bind_to_host(mob/living/carbon/human/host)
	. = ..()
	if(.)
		update_punch_speed()

/mob/living/simple_animal/z121_stand/the_world/proc/update_punch_speed()
	if(!QDELETED(stand_host))
		var/willpower = stand_host.get_stat(STAT_WILLPOWER)
		punch_speed_multiplier = max(0.01, 1 + (willpower - 10) * 0.03)

/mob/living/simple_animal/z121_stand/the_world/get_rmb_clickcd(base_clickcd)
	. = ..()
	if(istype(used_intent, /datum/intent/simple/headbutt/z121_stand_punch))
		. /= punch_speed_multiplier

/mob/living/simple_animal/z121_stand/the_world/proc/apply_stand_movespeed(mob/source)
	SIGNAL_HANDLER
	source.cached_multiplicative_slowdown /= 1.5

/datum/action/cooldown/z121_muda_barrage
	name = "木大连打"
	desc = "点击技能后，用鼠标中键点选近身目标，连续打出十二拳，每拳30点基础钝伤。冷却30秒。"
	button_icon = 'modular_z121/stands/muda_barrage.dmi'
	button_icon_state = "muda_barrage"
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_IMMOBILE
	cooldown_time = 30 SECONDS
	click_to_activate = TRUE
	retrigger_after_cooldown = FALSE

/datum/action/cooldown/z121_muda_barrage/IsAvailable()
	var/mob/living/simple_animal/z121_stand/the_world/stand = owner
	return ..() && istype(stand) && stand.can_fight()

/datum/action/cooldown/z121_muda_barrage/InterceptClickOn(mob/living/clicker, list/modifiers, atom/aim)
	if(istext(modifiers))
		modifiers = params2list(modifiers)
	if(clicker != owner || !modifiers)
		return FALSE
	// MouseUp 提供 button，普通 Click 有时仅提供按键标记。
	if(!modifiers[BUTTON_CHANGED] && modifiers[MIDDLE_CLICK] && !modifiers[LEFT_CLICK] && !modifiers[RIGHT_CLICK])
		modifiers[BUTTON_CHANGED] = MIDDLE_CLICK
	if(modifiers[BUTTON_CHANGED] != MIDDLE_CLICK)
		return FALSE
	..(clicker, modifiers, aim)
	return TRUE

/datum/action/cooldown/z121_muda_barrage/Activate(atom/aim)
	var/mob/living/simple_animal/z121_stand/the_world/stand = owner
	if(!IsAvailable() || stand.swinging || stand.barrage_target || stand.throwing_barrage_punch || HAS_TRAIT(stand, TRAIT_PACIFISM))
		return FALSE
	if(!stand.in_punch_range(aim) || !(aim in view(1, stand)))
		to_chat(stand, span_warning("请用中键点选身边可触及的存活目标。"))
		return FALSE
	StartCooldown()
	stand.muda_barrage(aim)
	return TRUE

/mob/living/simple_animal/z121_stand/the_world/proc/can_fight()
	return is_manifested() && client && !incapacitated()

/mob/living/simple_animal/z121_stand/the_world/checkdefense(datum/intent/attack_intent, mob/living/attacker)
	return can_fight() && d_intent == INTENT_PARRY && ..()

/mob/living/simple_animal/z121_stand/the_world/attempt_parry(datum/intent/attack_intent, mob/living/attacker)
	if(!attack_intent.parriable_intent || pulledby || pulling || HAS_TRAIT(src, TRAIT_NODEF))
		return FALSE
	// 简单生物的 HUD 没有视野遮罩，显式检查攻击者与双拳的朝向。
	if((attacker.loc != loc && !attacker.InCone(src, dir)) || !can_see_cone(attacker))
		return FALSE
	if(has_status_effect(/datum/status_effect/debuff/exposed) || has_status_effect(/datum/status_effect/debuff/vulnerable) || has_status_effect(/datum/status_effect/debuff/riposted))
		return FALSE
	if(world.time < last_parry + parrydelay)
		return FALSE
	last_parry = world.time
	changeNext_def(setparrytime)
	// 沿用小树精的空手招架公式，不依赖武器槽或人形角色的锁刃动作。
	var/attack_skill = attack_intent.masteritem?.associated_skill || /datum/skill/combat/unarmed
	var/chance = 12 * get_skill_level(/datum/skill/combat/unarmed) - 7 * attacker.get_skill_level(attack_skill)
	if(!prob(clamp(chance, 5, 75)) || !do_unarmed_parry(0, attacker))
		return FALSE
	visible_message(span_warning("[src]用金色臂甲架开了[attacker]的攻击！"))
	return TRUE

/mob/living/simple_animal/z121_stand/the_world/proc/in_punch_range(mob/living/target)
	return istype(target) && !QDELETED(target) && target != src && target.stat != DEAD && isturf(target.loc) && Adjacent(target)

/mob/living/simple_animal/z121_stand/the_world/UnarmedAttack(atom/target, proximity)
	if(!can_fight() || barrage_target || throwing_barrage_punch || swinging)
		return
	if(isliving(target))
		if(!in_punch_range(target) || HAS_TRAIT(src, TRAIT_PACIFISM))
			return
		face_atom(target)
		flick("world_punch", src)
	return ..()

/mob/living/simple_animal/z121_stand/the_world/CanReach(atom/ultimate_target, obj/item/tool, view_only = FALSE)
	// attack_animal 在挥拳后再次检查距离，收回或中断时连当前这一拳也不能隔空命中。
	if(!is_manifested() || (throwing_barrage_punch && !barrage_target))
		return FALSE
	return ..()

/mob/living/simple_animal/z121_stand/the_world/proc/battle_cry(words)
	audible_message(span_danger("[src]大喊：「[words]」"), self_message = span_danger("你大喊：「[words]」"), runechat_message = words)
	log_talk(words, LOG_SAY, tag = "替身")

/mob/living/simple_animal/z121_stand/the_world/proc/muda_barrage(mob/living/target)
	set waitfor = FALSE
	barrage_target = target
	if(target != stand_host)
		RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(on_barrage_target_moved))
	var/started_at = world.time
	var/punch_interval = (0.2 SECONDS) / punch_speed_multiplier
	battle_cry("木大木大木大木大木大！")
	for(var/punch in 1 to Z121_MUDA_PUNCH_COUNT)
		if(!can_fight() || barrage_target != target || !in_punch_range(target) || HAS_TRAIT(src, TRAIT_PACIFISM))
			break
		face_atom(target)
		flick("world_punch", src)
		// 沿用普通出拳的格挡、护甲和受击部位结算。
		used_intent = a_intent
		throwing_barrage_punch = TRUE
		melee_damage_lower = Z121_MUDA_PUNCH_DAMAGE
		melee_damage_upper = Z121_MUDA_PUNCH_DAMAGE
		target.attack_animal(src)
		melee_damage_lower = initial(melee_damage_lower)
		melee_damage_upper = initial(melee_damage_upper)
		throwing_barrage_punch = FALSE
		if(punch < Z121_MUDA_PUNCH_COUNT && barrage_target)
			sleep(max(0, started_at + punch * punch_interval - world.time))
	end_barrage()

#undef Z121_MUDA_PUNCH_COUNT
#undef Z121_MUDA_PUNCH_DAMAGE

/mob/living/simple_animal/z121_stand/the_world/proc/end_barrage()
	if(barrage_target && barrage_target != stand_host)
		UnregisterSignal(barrage_target, COMSIG_MOVABLE_MOVED)
	barrage_target = null

/mob/living/simple_animal/z121_stand/the_world/proc/on_barrage_target_moved()
	SIGNAL_HANDLER
	if(!in_punch_range(barrage_target))
		end_barrage()

/mob/living/simple_animal/z121_stand/the_world/Moved()
	. = ..()
	if(barrage_target && !in_punch_range(barrage_target))
		end_barrage()

/mob/living/simple_animal/z121_stand/the_world/update_mobility(value_otherwise = TRUE)
	. = ..()
	if(barrage_target && incapacitated())
		end_barrage()

/mob/living/simple_animal/z121_stand/the_world/on_host_moved()
	..()
	if(barrage_target == stand_host && !in_punch_range(barrage_target))
		end_barrage()

/mob/living/simple_animal/z121_stand/the_world/on_stand_recalled()
	var/datum/action/cooldown/z121_muda_barrage/selected_barrage = click_intercept
	if(istype(selected_barrage))
		selected_barrage.unset_click_ability(src, refund_cooldown = FALSE)
	end_barrage()
	return ..()

/mob/living/simple_animal/z121_stand/the_world/recall()
	. = ..()
	update_mob_action_buttons(UPDATE_BUTTON_STATUS)
	update_recalled_regeneration()

/mob/living/simple_animal/z121_stand/the_world/manifest()
	. = ..()
	update_mob_action_buttons(UPDATE_BUTTON_STATUS)
	update_recalled_regeneration()

/mob/living/simple_animal/z121_stand/the_world/proc/update_recalled_regeneration()
	if(recalled && stat != DEAD && !QDELETED(stand_host) && stand_host.stat != DEAD && loc == stand_host)
		if(!recalled_regeneration_timer)
			recalled_regeneration_timer = addtimer(CALLBACK(src, PROC_REF(regenerate_while_recalled)), 1 SECONDS, TIMER_LOOP | TIMER_STOPPABLE | TIMER_DELETE_ME)
	else if(recalled_regeneration_timer)
		deltimer(recalled_regeneration_timer)
		recalled_regeneration_timer = null

/mob/living/simple_animal/z121_stand/the_world/proc/regenerate_while_recalled()
	if(!recalled || stat == DEAD || QDELETED(stand_host) || stand_host.stat == DEAD || loc != stand_host)
		return
	if(health < maxHealth)
		adjustHealth(-10)
	if(!QDELETED(bbarding) && bbarding.obj_integrity < bbarding.max_integrity)
		bbarding.obj_integrity = min(bbarding.obj_integrity + 5, bbarding.max_integrity)
		if(bbarding.obj_broken && bbarding.obj_integrity > bbarding.integrity_failure * bbarding.max_integrity)
			bbarding.obj_fix(full_repair = FALSE)

/mob/living/simple_animal/z121_stand/the_world/run_armor_check(def_zone, attack_flag = "blunt", absorb_text, soften_text, armor_penetration = PEN_NONE, penetrated_text, damage, blade_dulling, intdamfactor, used_weapon, pen_info, no_debuff = FALSE)
	// 简单生物受武器攻击时传入创伤类别；钢甲按当前招式的护甲伤害类别结算。
	if(isitem(used_weapon))
		var/obj/item/weapon = used_weapon
		var/mob/living/wielder = weapon.loc
		if(istype(wielder) && wielder.used_intent && attack_flag == wielder.used_intent.blade_class)
			attack_flag = wielder.used_intent.item_d_type
			armor_penetration = wielder.used_intent.penfactor
			if(isnull(intdamfactor))
				intdamfactor = wielder.used_intent.intent_intdamage_factor
	if(isnull(intdamfactor))
		intdamfactor = 1
	return ..(def_zone, attack_flag, absorb_text, soften_text, armor_penetration, penetrated_text, damage, blade_dulling, intdamfactor, used_weapon, pen_info, no_debuff)

/mob/living/simple_animal/z121_stand/the_world/revive(full_heal = FALSE, admin_revive = FALSE, bypass_foreign_brain_check = FALSE)
	. = ..()
	if(!.)
		return
	update_punch_speed()
	if(full_heal)
		if(QDELETED(bbarding))
			bbarding = new /obj/item/clothing/barding/z121_stand_armor(src)
		else if(bbarding.obj_broken)
			bbarding.obj_fix()
		else
			bbarding.obj_integrity = bbarding.max_integrity
	update_recalled_regeneration()

/obj/item/clothing/barding/z121_stand_armor
	name = "替身金甲"
	desc = "「世界」与生俱来的金色护甲。"
	icon = null
	icon_state = null
	invisibility = INVISIBILITY_ABSTRACT
	natural_armor = TRUE
	valid_animal_types = list()
	armor = ARMOR_PLATE
	max_integrity = ARMOR_INT_CHEST_PLATE_STEEL
	slowdown_factor = 1
	sewrepair = FALSE
	salvage_result = null
	salvage_amount = 0
	fiber_salvage = FALSE
	break_sound = 'sound/items/hit_plateobj1.ogg'

/obj/item/clothing/barding/z121_stand_armor/obj_destruction(damage_flag)
	// 破甲后护甲留在替身体内，随替身复原。
	return FALSE
