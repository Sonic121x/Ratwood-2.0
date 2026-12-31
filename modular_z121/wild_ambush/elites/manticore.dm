/datum/intent/simple/claw/z121_manticore
	name = "撕抓"
	attack_verb = list("撕抓了")
	swingdelay = 0.4 SECONDS
	clickcd = 1.8 SECONDS

// 战斗用的尾刺不生成可回收的屠宰材料。
/obj/projectile/z121_manticore_spike
	name = "蝎尾狮尾刺"
	icon = 'modular_z121/wild_ambush/elites/icons/effects.dmi'
	icon_state = "spike"
	damage = 15
	damage_type = BRUTE
	flag = "piercing"
	woundclass = BCLASS_PIERCE
	armor_penetration = PEN_LIGHT
	hitsound = 'sound/combat/hits/hi_arrow2.ogg'
	range = 6

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/manticore
	name = "蝎尾狮"
	desc = "赤铜色的鬃毛下生着一对褐翼。尾端挤满了弯曲的尖刺，竖起时如一把张开的利刃。"
	icon = 'modular_z121/wild_ambush/elites/icons/manticore.dmi'
	icon_state = "manticore"
	icon_living = "manticore"
	icon_dead = "manticore_dead"
	health = 900
	maxHealth = 900
	STASTR = 15
	STACON = 13
	STASPD = 13
	move_to_delay = 4
	base_intents = list(/datum/intent/simple/claw/z121_manticore)
	attack_verb_continuous = "撕抓了"
	attack_verb_simple = "撕抓"
	attack_sound = list('sound/combat/wooshes/bladed/wooshmed (1).ogg', 'sound/combat/wooshes/bladed/wooshmed (2).ogg')
	melee_damage_lower = 24
	melee_damage_upper = 34
	d_type = "slash"
	attack_interval = 1.8 SECONDS
	rapid_melee = 4
	ranged = FALSE
	check_friendly_fire = TRUE
	projectiletype = /obj/projectile/z121_manticore_spike
	projectilesound = 'sound/combat/Ranged/flatbow-shot-01.ogg'
	var/datum/weakref/last_claw_target
	COOLDOWN_DECLARE(volley_cooldown)
	COOLDOWN_DECLARE(dive_cooldown)
	COOLDOWN_DECLARE(retreat_cooldown)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/manticore/on_melee_start()
	last_claw_target = WEAKREF(target)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/manticore/try_special(mob/living/victim)
	var/after_claw = last_claw_target?.resolve() == victim
	last_claw_target = null
	var/distance = get_dist(src, victim)
	if(distance <= 1)
		if(!after_claw || COOLDOWN_TIMELEFT(src, retreat_cooldown) || !can_reposition())
			return FALSE
		var/list/retreat = retreat_path(victim)
		if(!length(retreat))
			return FALSE
		var/token = begin_action()
		if(!token)
			return FALSE
		COOLDOWN_START(src, retreat_cooldown, 8 SECONDS)
		INVOKE_ASYNC(src, PROC_REF(fly_back), token, victim, retreat)
		return TRUE

	if(!COOLDOWN_TIMELEFT(src, volley_cooldown) && can_launch_spike(victim))
		var/token = begin_action()
		if(!token)
			return FALSE
		COOLDOWN_START(src, volley_cooldown, 8 SECONDS)
		INVOKE_ASYNC(src, PROC_REF(spike_volley), token, victim, loc)
		return TRUE

	if(distance < 3 || distance > 5 || COOLDOWN_TIMELEFT(src, dive_cooldown) || !can_reposition() || !clear_line(loc, victim.loc))
		return FALSE
	// 锁定目标前一格，预警后不随目标改变落点。
	var/list/route = get_line(loc, victim.loc)
	route.Cut(length(route))
	for(var/i in 2 to length(route))
		if(!can_land(route[i]))
			return FALSE
	var/token = begin_action()
	if(!token)
		return FALSE
	COOLDOWN_START(src, dive_cooldown, 12 SECONDS)
	INVOKE_ASYNC(src, PROC_REF(dive), token, victim, route)
	return TRUE

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/manticore/proc/tracking_prey(mob/living/victim)
	return !QDELETED(victim) && target == victim && isturf(loc) && isturf(victim.loc) && z == victim.z && CanAttack(victim)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/manticore/proc/can_launch_spike(mob/living/victim)
	if(!tracking_prey(victim) || get_dist(src, victim) <= 1)
		return FALSE
	return can_see(src, victim, 6) && clear_line(loc, victim.loc) && !CheckFriendlyFire(victim)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/manticore/proc/spike_volley(token, mob/living/victim, turf/origin)
	face_atom(victim)
	set_action_pose(token, "aim")
	visible_message(span_danger("[src]高高竖起尾巴，尾刺朝[victim]张开！"))
	sleep(1 SECONDS)
	for(var/i in 1 to 3)
		if(!action_valid(token) || loc != origin || !can_launch_spike(victim))
			break
		face_atom(victim)
		set_action_pose(token, "shoot")
		Shoot(victim)
		if(i < 3)
			sleep(0.5 SECONDS)
	end_action(token)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/manticore/proc/retreat_path(mob/living/victim)
	var/away = get_dir(victim, src)
	if(!away)
		return
	var/side = pick(45, -45)
	for(var/angle in list(0, side, -side))
		var/direction = turn(away, angle)
		var/list/route = list(loc)
		var/turf/previous = loc
		for(var/i in 1 to 3)
			var/turf/place = get_step(previous, direction)
			if(!place || get_dist(place, victim) <= get_dist(previous, victim) || !can_land(place) || !clear_line(previous, place))
				break
			route += place
			previous = place
		if(length(route) >= 3)
			return route

// 普通 Move 会把对角线拆成随机单轴步。逐格复查通路、束缚和落点后沿预定航线飞行。
/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/manticore/proc/fly_route(token, mob/living/victim, list/route)
	var/start_time = world.time
	var/flight_duration = 0.6 SECONDS
	var/steps = length(route) - 1
	for(var/i in 2 to length(route))
		// 按飞行总时长分配各步，避免逐步取整把四格俯冲拖长。
		var/step_time = start_time + round(flight_duration * (i - 1) / steps)
		if(step_time > world.time)
			sleep(step_time - world.time)
		var/turf/place = route[i]
		if(!action_valid(token) || loc != route[i - 1] || !tracking_prey(victim))
			return FALSE
		if(!can_reposition() || !can_land(place) || !clear_line(loc, place))
			return FALSE
		if(!forceMove(place) || loc != place)
			return FALSE
	return TRUE

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/manticore/proc/fly_back(token, mob/living/victim, list/route)
	set_action_pose(token, "retreat")
	visible_message(span_warning("[src]振翅向后飞退！"))
	fly_route(token, victim, route)
	end_action(token)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/manticore/proc/dive(token, mob/living/victim, list/route)
	var/turf/landing = route[length(route)]
	face_atom(victim)
	set_action_pose(token, "spread")
	visible_message(span_danger("[src]猛地展开双翼，准备俯冲！"))
	warn_tile(landing, 1 SECONDS)
	sleep(1 SECONDS)
	if(!action_valid(token) || loc != route[1] || !tracking_prey(victim) || !can_see(src, victim, 6) || !clear_line(loc, landing) || !can_land(landing))
		end_action(token)
		return
	set_action_pose(token, "dive")
	var/arrived = fly_route(token, victim, route)
	if(arrived && action_valid(token) && tracking_prey(victim) && Adjacent(victim) && clear_line(loc, victim.loc))
		face_atom(victim)
		on_melee_start()
		next_attack = world.time + attack_interval
		// 只在这次爪击期间监听真正扣血的信号，格挡和护甲全吸收均不击倒。
		RegisterSignal(src, COMSIG_MOB_AFTERATTACK_SUCCESS, PROC_REF(dive_hit))
		victim.attack_animal(src)
		UnregisterSignal(src, COMSIG_MOB_AFTERATTACK_SUCCESS)
	if(action_valid(token))
		set_action_pose(token, "recover")
		sleep(1.5 SECONDS)
	end_action(token)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/manticore/proc/dive_hit(mob/living/source, mob/living/victim)
	SIGNAL_HANDLER
	if(!QDELETED(victim) && victim.stat != DEAD && victim == target)
		victim.Knockdown(1 SECONDS)
