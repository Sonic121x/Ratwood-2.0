/datum/intent/simple/claw/z121_displacer
	name = "利爪撕裂"
	attack_verb = list("抓伤了")
	clickcd = 1.6 SECONDS

/datum/intent/simple/claw/z121_displacer/lash
	name = "影鞭"
	attack_verb = list("抽打了")
	reach = 2
	// 前摇由每次地格预警承担，横扫的每个受击者不再各等一次。
	swingdelay = 0

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer
	name = "移位兽"
	desc = "紫黑色的猎兽背上伸出两条长鞭。它的身影时而一分为三，唯有闪着冷光的假身会留在原地。"
	icon = 'modular_z121/wild_ambush/elites/icons/displacer.dmi'
	icon_state = "displacer"
	icon_living = "displacer"
	icon_dead = "displacer_dead"
	health = 750
	maxHealth = 750
	STASTR = 14
	STACON = 11
	STASPD = 16
	move_to_delay = 3
	ranged = FALSE
	rapid_melee = 4
	attack_interval = 1.6 SECONDS
	base_intents = list(/datum/intent/simple/claw/z121_displacer)
	attack_verb_continuous = "抓伤了"
	attack_verb_simple = "抓伤"
	attack_sound = list('sound/vo/mobs/vw/attack (1).ogg', 'sound/vo/mobs/vw/attack (2).ogg')
	melee_damage_lower = 20
	melee_damage_upper = 30
	d_type = "slash"
	d_intent = INTENT_DODGE
	mob_can_dodge = TRUE
	mob_can_parry = FALSE
	var/list/decoys = list()
	var/turf/lash_origin
	var/turf/lash_focus
	COOLDOWN_DECLARE(shift_cooldown)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/death(gibbed)
	clear_decoys()
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/Destroy()
	clear_decoys()
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/proc/clear_decoys()
	for(var/obj/structure/z121_displacer_decoy/echo in decoys.Copy())
		qdel(echo)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/proc/can_displace()
	return ready_to_act() && !pulling && can_reposition()

// 真身原地虚化。按命中这一刻的假身数量独立判定，不再叠加动物的移动闪避。
/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/proc/evade_hit()
	if(!can_displace() || !cmode || !mob_can_dodge || HAS_TRAIT(src, TRAIT_NODEF))
		return FALSE
	if(has_status_effect(/datum/status_effect/debuff/riposted) || has_status_effect(/datum/status_effect/debuff/vulnerable) || has_status_effect(/datum/status_effect/debuff/exposed))
		return FALSE
	if(!prob(20 + 15 * length(decoys)))
		return FALSE
	visible_message(span_warning("[src]的轮廓一晃，这一击只擦过了虚影！"), null, null, COMBAT_MESSAGE_RANGE)
	return TRUE

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/attempt_dodge(datum/intent/intenty, mob/living/attacker)
	if(!intenty?.dodgeable_intent || QDELETED(attacker) || attacker.loc == loc || !evade_hit())
		return FALSE
	if(attacker.used_intent)
		attacker.aftermiss()
	attacker.z121_combat_ai?.confirm_attack_outcome(src, "dodge")
	return TRUE

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/bullet_act(obj/projectile/P, def_zone = BODY_ZONE_CHEST)
	if(!istype(P, /obj/projectile/bullet/reusable/arrow) || P.poisontype || istype(P, /obj/projectile/bullet/reusable/arrow/iron/paint))
		return ..()
	if(P.starting && P.starting != loc && evade_hit())
		return BULLET_ACT_MISS
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/try_special(mob/living/victim)
	var/distance = get_dist(src, victim)
	if(distance in 1 to 3)
		if(!COOLDOWN_TIMELEFT(src, shift_cooldown) && can_displace() && try_shift(victim))
			return TRUE
	if(distance == 2)
		return try_lash(victim)
	return FALSE

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/proc/try_shift(mob/living/victim)
	var/turf/origin = loc
	var/side = abs(x - victim.x) >= abs(y - victim.y) ? pick(NORTH, SOUTH) : pick(EAST, WEST)
	for(var/direction in list(side, turn(side, 180)))
		var/turf/place = get_step(origin, direction)
		if(!can_land(place) || !clear_line(origin, place) || !clear_line(place, victim.loc))
			continue
		var/token = begin_action()
		if(!token)
			return FALSE
		Move(place, direction)
		if(loc != place || !action_valid(token) || QDELETED(victim))
			end_action(token)
			return FALSE
		COOLDOWN_START(src, shift_cooldown, 8 SECONDS)
		face_atom(victim)
		set_action_pose(token, "shift")
		clear_decoys()
		if(can_land(origin))
			new /obj/structure/z121_displacer_decoy(origin, src)
		for(var/alternative in shuffle(GLOB.cardinals.Copy()))
			var/turf/other = get_step(origin, alternative)
			if(other != place && can_land(other) && clear_line(origin, other))
				new /obj/structure/z121_displacer_decoy(other, src)
				break
		visible_message(span_warning("[src]侧身一跃，身后泛起一阵紫光！"))
		addtimer(CALLBACK(src, PROC_REF(end_action), token), 0.4 SECONDS)
		return TRUE
	return FALSE

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/proc/lash_target(mob/living/victim, turf/place)
	if(!isturf(place) || QDELETED(victim) || victim.loc != place || get_dist(src, place) != 2)
		return FALSE
	return CanAttack(victim) && clear_line(loc, place) && can_see(src, victim, 2)

// 正向取第二圈的一排三格，斜向取角格及其两侧，均不波及贴身目标。
/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/proc/sweep_tiles(turf/focus)
	var/facing = get_dir(src, focus)
	if(abs(x - focus.x) > abs(y - focus.y))
		facing &= (EAST | WEST)
	else if(abs(y - focus.y) > abs(x - focus.x))
		facing &= (NORTH | SOUTH)
	var/turf/center = get_step(get_step(src, facing), facing)
	var/angle = ISDIAGONALDIR(facing) ? 135 : 90
	var/list/tiles = list()
	for(var/turf/place in list(center, get_step(center, turn(facing, angle)), get_step(center, turn(facing, -angle))))
		if(clear_line(loc, place))
			tiles += place
	return tiles

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/proc/sweep_targets(list/tiles)
	var/list/victims = list()
	for(var/turf/place in tiles)
		for(var/mob/living/victim in place)
			if(lash_target(victim, place))
				victims[victim] = place
	return victims

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/proc/try_lash(mob/living/victim)
	if(AIStatus != AI_ON || ckey || world.time < next_attack || !isturf(loc) || !lash_target(victim, victim.loc))
		return FALSE
	var/token = begin_action()
	if(!token)
		return FALSE
	next_attack = world.time + attack_interval
	INVOKE_ASYNC(src, PROC_REF(lash_sequence), token, victim, loc)
	return TRUE

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/proc/lash_sequence(token, mob/living/victim, turf/origin)
	if(!action_valid(token) || loc != origin || victim != target || QDELETED(victim) || !lash_target(victim, victim.loc))
		end_action(token)
		return
	var/list/tiles = sweep_tiles(victim.loc)
	if(length(sweep_targets(tiles)) >= 2)
		face_atom(victim)
		visible_message(span_danger("[src]的两条影鞭向外张开，准备横扫前方！"))
		set_action_pose(token, "sweep")
		for(var/turf/place in tiles)
			warn_tile(place, 0.8 SECONDS)
		sleep(0.8 SECONDS)
		if(action_valid(token) && loc == origin && target == victim && !QDELETED(victim))
			// 以落鞭时的站位为准，先记录再逐人结算，闪避移到另一预警格也只受击一次。
			var/list/victims = sweep_targets(tiles)
			for(var/mob/living/foe in victims)
				if(!action_valid(token) || loc != origin)
					break
				lash_hit(foe, victims[foe], 16, 22)
	else
		visible_message(span_danger("[src]扬起影鞭，瞄准了[victim]！"))
		for(var/i in 1 to 2)
			if(!action_valid(token) || loc != origin || victim != target || QDELETED(victim) || !lash_target(victim, victim.loc))
				break
			var/turf/focus = victim.loc
			face_atom(victim)
			set_action_pose(token, "lash")
			warn_tile(focus, 0.6 SECONDS)
			sleep(0.6 SECONDS)
			if(!action_valid(token) || loc != origin || victim != target)
				break
			lash_hit(victim, focus, 12, 18)
	end_action(token)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/proc/lash_hit(mob/living/victim, turf/focus, lower, upper)
	if(!lash_target(victim, focus) || HAS_TRAIT(src, TRAIT_PACIFISM))
		return
	var/datum/intent/old_intent = a_intent
	var/datum/intent/old_used = used_intent
	var/old_lower = melee_damage_lower
	var/old_upper = melee_damage_upper
	var/datum/intent/simple/claw/z121_displacer/lash/whip = new(src)
	a_intent = whip
	used_intent = whip
	melee_damage_lower = lower
	melee_damage_upper = upper
	lash_origin = loc
	lash_focus = focus
	victim.attack_animal(src)
	lash_origin = null
	lash_focus = null
	melee_damage_lower = old_lower
	melee_damage_upper = old_upper
	if(a_intent == whip)
		a_intent = old_intent
	if(used_intent == whip)
		used_intent = old_used
	qdel(whip)

// attack_animal 即使前摇为零也会让出执行权，真正格挡、扣血前再核对双方位置。
/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/CanReach(atom/ultimate_target, obj/item/tool, view_only = FALSE)
	if(lash_focus && (loc != lash_origin || !isliving(ultimate_target) || !lash_target(ultimate_target, lash_focus)))
		return FALSE
	return ..()

/obj/structure/z121_displacer_decoy
	name = "移位兽的幻影"
	desc = "一层泛着冷光的薄影，爪下没有足迹。"
	icon = 'modular_z121/wild_ambush/elites/icons/displacer.dmi'
	icon_state = "decoy"
	pixel_x = -16
	plane = GAME_PLANE
	layer = BELOW_MOB_LAYER
	mouse_opacity = MOUSE_OPACITY_ICON
	anchored = TRUE
	density = FALSE
	obj_flags = CAN_BE_HIT
	max_integrity = 1
	attacked_sound = 'sound/magic/magic_nulled.ogg'
	var/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/beast

/obj/structure/z121_displacer_decoy/Initialize(mapload, mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/source)
	. = ..()
	if(QDELETED(source))
		return INITIALIZE_HINT_QDEL
	beast = source
	beast.decoys += src
	setDir(beast.dir)
	QDEL_IN(src, 2.5 SECONDS)

/obj/structure/z121_displacer_decoy/bullet_act(obj/projectile/P)
	if(P.original != src)
		return BULLET_ACT_MISS
	return ..()

/obj/structure/z121_displacer_decoy/Destroy()
	if(beast)
		beast.decoys -= src
		beast = null
		if(isturf(loc))
			new /obj/effect/temp_visual/dir_setting/z121_displacer_fade(loc, dir)
	return ..()

/obj/effect/temp_visual/dir_setting/z121_displacer_fade
	icon = 'modular_z121/wild_ambush/elites/icons/displacer.dmi'
	icon_state = "fade"
	pixel_x = -16
	duration = 0.4 SECONDS
