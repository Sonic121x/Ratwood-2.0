/datum/intent/simple/headbutt/z121_stand_punch
	name = "拳击"
	attack_verb = list("挥拳击中")

/mob/living/simple_animal/z121_stand/the_world
	name = "世界"
	desc = "金甲覆身的近距离力量型替身，双拳足以撼动静止的时流。"
	icon = 'modular_z121/stands/the_world.dmi'
	icon_state = "world"
	icon_living = "world"
	icon_dead = "world"
	base_intents = list(/datum/intent/simple/headbutt/z121_stand_punch)
	melee_damage_lower = 30
	melee_damage_upper = 35
	d_type = "blunt"
	var/next_barrage = 0
	var/next_timestop = 0
	var/mob/living/barrage_target
	var/throwing_barrage_punch = FALSE

/mob/living/simple_animal/z121_stand/the_world/Initialize(mapload)
	. = ..()
	var/datum/action/z121_muda_barrage/barrage_action = new(src)
	barrage_action.Grant(src)

/datum/action/z121_muda_barrage
	name = "木大连打"
	desc = "选择近身目标，连续打出九拳。冷却30秒。"
	button_icon = 'modular_z121/stands/muda_barrage.dmi'
	button_icon_state = "muda_barrage"
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_IMMOBILE

/datum/action/z121_muda_barrage/IsAvailable()
	var/mob/living/simple_animal/z121_stand/the_world/stand = owner
	return ..() && istype(stand) && stand.can_fight() && world.time >= stand.next_barrage

/datum/action/z121_muda_barrage/Trigger(trigger_flags)
	if(!..())
		return FALSE
	var/mob/living/simple_animal/z121_stand/the_world/stand = owner
	var/client/controller = stand.client
	var/list/targets = list()
	for(var/mob/living/candidate in view(1, stand))
		if(stand.in_punch_range(candidate))
			targets += candidate
	if(!length(targets))
		to_chat(stand, span_warning("身边没有能用木大连打击中的目标。"))
		return FALSE
	var/mob/living/chosen = input(stand, "向谁发动木大连打？", name) as null|mob in targets
	if(!chosen || QDELETED(stand) || stand.client != controller || !controller || !IsAvailable())
		return FALSE
	stand.muda_barrage(chosen)
	return TRUE

/mob/living/simple_animal/z121_stand/the_world/proc/can_fight()
	return is_manifested() && client && !incapacitated()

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

/mob/living/simple_animal/z121_stand/the_world/verb/muda_barrage(mob/living/target as mob in view(1))
	set name = "木大连打"
	set category = "替身"
	set desc = "向近身目标连打九拳，每拳9点基础钝伤。冷却30秒。"
	if(!can_fight() || swinging || barrage_target || HAS_TRAIT(src, TRAIT_PACIFISM) || !in_punch_range(target))
		return
	if(world.time < next_barrage)
		to_chat(src, span_warning("木大连打尚未恢复。"))
		return

	next_barrage = world.time + 30 SECONDS
	update_mob_action_buttons(UPDATE_BUTTON_STATUS)
	addtimer(CALLBACK(src, PROC_REF(update_mob_action_buttons), UPDATE_BUTTON_STATUS), 30 SECONDS)
	barrage_target = target
	if(target != stand_host)
		RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(on_barrage_target_moved))
	var/started_at = world.time
	battle_cry("木大木大木大木大木大！")
	for(var/punch in 1 to 9)
		if(!can_fight() || barrage_target != target || !in_punch_range(target) || HAS_TRAIT(src, TRAIT_PACIFISM))
			break
		face_atom(target)
		flick("world_punch", src)
		// 沿用普通出拳的格挡、护甲和受击部位结算。
		used_intent = a_intent
		throwing_barrage_punch = TRUE
		melee_damage_lower = 9
		melee_damage_upper = 9
		target.attack_animal(src)
		melee_damage_lower = initial(melee_damage_lower)
		melee_damage_upper = initial(melee_damage_upper)
		throwing_barrage_punch = FALSE
		if(punch < 9 && barrage_target)
			sleep(max(0, started_at + punch * (0.2 SECONDS) - world.time))
	end_barrage()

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
	end_barrage()
	return ..()

/mob/living/simple_animal/z121_stand/the_world/verb/stop_time()
	set name = "时间停止"
	set category = "替身"
	set desc = "立刻暂停周围11×11格的时间9秒。你与本体可在其中行动。冷却1分钟。"
	if(!can_fight())
		return
	if(world.time < next_timestop)
		to_chat(src, span_warning("时间停止尚未恢复。"))
		return
	next_timestop = world.time + 1 MINUTES
	battle_cry("THE WORLD!")
	new /obj/effect/timestop_field(loc, src, stand_host, 9 SECONDS)
