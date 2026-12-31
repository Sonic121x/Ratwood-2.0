/datum/intent/simple/bite/z121_bulette
	name = "巨颚撕咬"
	attack_verb = list("撕咬了")
	blade_class = BCLASS_STAB
	item_d_type = "stab"
	clickcd = 2.2 SECONDS

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette
	name = "鲨蜥兽"
	desc = "骨白的甲片从巨颚后方一路叠到尾根。它低伏时，前爪下的泥土也跟着颤动。"
	icon = 'modular_z121/wild_ambush/elites/icons/bulette.dmi'
	icon_state = "bulette"
	icon_living = "bulette"
	icon_dead = "bulette_dead"
	mob_size = MOB_SIZE_LARGE
	mob_biotypes = MOB_ORGANIC | MOB_BEAST | MOB_REPTILE
	health = 1200
	maxHealth = 1200
	STASTR = 18
	STACON = 16
	STASPD = 8
	move_to_delay = 7
	base_intents = list(/datum/intent/simple/bite/z121_bulette)
	attack_verb_continuous = "撕咬了"
	attack_verb_simple = "撕咬"
	attack_sound = list('sound/vo/mobs/direbear/direbear_attack1.ogg', 'sound/vo/mobs/direbear/direbear_attack2.ogg')
	d_type = "stab"
	armor_penetration = PEN_NONE
	melee_damage_lower = 30
	melee_damage_upper = 42
	attack_interval = 2.2 SECONDS
	ranged = FALSE
	rapid_melee = 4
	COOLDOWN_DECLARE(burrow_cooldown)
	COOLDOWN_DECLARE(leap_cooldown)
	var/exposed_belly = FALSE

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/Initialize(mapload)
	. = ..()
	bbarding = new /obj/item/clothing/barding/z121_bulette(src)
	RegisterSignal(bbarding, list(COMSIG_ITEM_BROKEN, COMSIG_QDELETING), PROC_REF(shell_broken))

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/update_action_pose()
	if(action_pose && !shell_intact())
		icon_state = "[action_pose]_broken"
		return
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/end_action(token)
	if(token && token == active_action)
		exposed_belly = FALSE
	return ..()

// 屠宰看甲壳本身的状态。露腹时仍保留甲壳和剩余耐久。
/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/proc/shell_intact()
	return !QDELETED(bbarding) && bbarding.loc == src && !bbarding.obj_broken

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/proc/shell_broken(obj/item/clothing/barding/shell)
	SIGNAL_HANDLER
	if(QDELETED(src) || shell != bbarding || icon_living == "bulette_broken")
		return
	icon_living = "bulette_broken"
	icon_dead = "bulette_broken_dead"
	if(stat == DEAD)
		icon_state = icon_dead
		return
	update_action_pose()
	visible_message(span_danger("[src]的背甲崩裂，碎片四散飞溅！"))

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/run_armor_check(def_zone, attack_flag = "blunt", absorb_text, soften_text, armor_penetration = PEN_NONE, penetrated_text, damage, blade_dulling, intdamfactor, used_weapon, pen_info, no_debuff = FALSE)
	// 动物近战入口传入的是伤口类别。只有持械命中才按招式还原护甲类别和穿甲等级。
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

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/getarmor(def_zone, type, damage, armor_penetration, blade_dulling, intdamfactor = 1, used_weapon)
	if(!shell_intact() || exposed_belly)
		return 0
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/damage_clothes(damage_amount, damage_type = BRUTE, damage_flag = 0, def_zone)
	if(shell_intact() && !exposed_belly)
		return ..()

/obj/item/clothing/barding/z121_bulette
	name = "鲨蜥兽甲壳"
	desc = "与鲨蜥兽的脊骨紧密相连的一层厚甲。"
	icon = null
	icon_state = null
	invisibility = INVISIBILITY_ABSTRACT
	natural_armor = TRUE
	valid_animal_types = list()
	armor = list("slash" = DBLOCK_HEAVY, "stab" = DBLOCK_HEAVY, "piercing" = DBLOCK_MEDIUM, "blunt" = DR_MEDIUM, "fire" = DR_NONE)
	max_integrity = 180
	integrity_failure = 0.1
	slowdown_factor = 1
	sewrepair = FALSE
	salvage_result = null
	salvage_amount = 0
	fiber_salvage = FALSE
	break_sound = 'sound/foley/smash_rock.ogg'

/obj/item/clothing/barding/z121_bulette/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_NODROP, TRAIT_GENERIC)

/obj/item/clothing/barding/z121_bulette/obj_destruction(damage_flag)
	// 保留破碎的天然甲壳，材料只在本体被屠宰时产出。
	return FALSE

/obj/item/clothing/barding/z121_bulette/obj_fix(mob/user, full_repair = TRUE)
	return FALSE

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/proc/burrow_route(list/route)
	var/static/list/soil = typecacheof(list(
		/turf/open/floor/rogue/dirt,
		/turf/open/floor/rogue/grass,
		/turf/open/floor/rogue/grasscold,
		/turf/open/floor/rogue/grassgrey,
		/turf/open/floor/rogue/grasspurple,
		/turf/open/floor/rogue/grassred,
		/turf/open/floor/rogue/grassyel,
		/turf/open/floor/rogue/sand,
		/turf/open/floor/rogue/dunes,
		/turf/open/floor/rogue/AzureSand,
	))
	for(var/turf/tile as anything in route)
		if(!is_type_in_typecache(tile, soil))
			return FALSE
	return TRUE

// 中心始终是预警格。中心有人时只把本体放在来路上紧邻中心的一格。
/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/proc/landing_tile(list/route)
	var/turf/center = route[length(route)]
	if(can_land(center))
		return center
	var/turf/nearby = route[length(route) - 1]
	if(nearby == loc || can_land(nearby))
		return nearby

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/try_special(mob/living/victim)
	var/turf/origin = loc
	var/turf/center = victim.loc
	if(!(mobility_flags & MOBILITY_MOVE) || !isturf(origin) || !isturf(center) || origin == center || origin.z != center.z)
		return FALSE
	var/distance = get_dist(origin, center)
	if(distance > 4 || !can_reposition() || !clear_line(origin, center))
		return FALSE
	var/list/route = get_line(origin, center)
	var/digging = distance >= 2 && !COOLDOWN_TIMELEFT(src, burrow_cooldown) && burrow_route(route)
	if(!digging && (distance > 3 || COOLDOWN_TIMELEFT(src, leap_cooldown)))
		return FALSE
	if(!landing_tile(route))
		return FALSE
	var/token = begin_action()
	if(!token)
		return FALSE
	if(digging)
		COOLDOWN_START(src, burrow_cooldown, 12 SECONDS)
	else
		COOLDOWN_START(src, leap_cooldown, 10 SECONDS)
	INVOKE_ASYNC(src, PROC_REF(perform_strike), token, victim, route, digging)
	return TRUE

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/proc/strike_valid(token, mob/living/victim, turf/origin, turf/center)
	if(!action_valid(token) || loc != origin || !can_reposition())
		return FALSE
	if(QDELETED(victim) || target != victim || victim.z != z || !CanAttack(victim))
		return FALSE
	return clear_line(origin, center)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/proc/perform_strike(token, mob/living/victim, list/route, digging)
	var/turf/origin = route[1]
	var/turf/center = route[length(route)]
	var/list/warned = list(center)
	var/windup = digging ? 1.5 SECONDS : 1 SECONDS
	face_atom(center)
	warn_tile(center, windup)
	if(digging)
		visible_message(span_boldwarning("[src]一头扎进泥土，前方的地面震颤开裂！"))
		set_action_pose(token, "burrow")
		playsound(origin, 'sound/foley/hit_rock.ogg', 75, TRUE)
		for(var/turf/open/tile in orange(1, center))
			if(tile.z == center.z && clear_line(center, tile))
				warned += tile
				warn_tile(tile, windup, TRUE)
		// 沿途翻土与九宫格预警共用前摇，避免逐格等待延长出土时间。
		var/started = world.time
		for(var/i in 1 to length(route))
			if(!strike_valid(token, victim, origin, center))
				end_action(token)
				return
			LAZYADD(attack_warnings, new /obj/effect/temp_visual/z121_bulette_soil(route[i]))
			var/until_step = started + round(windup * i / length(route)) - world.time
			if(until_step > 0)
				sleep(until_step)
	else
		visible_message(span_boldwarning("[src]压低身体，朝前方猛扑过去！"))
		set_action_pose(token, "leap")
		LAZYADD(attack_warnings, new /obj/effect/temp_visual/z121_bulette_shadow(center))
		sleep(windup)

	if(strike_valid(token, victim, origin, center))
		var/list/current_route = get_line(origin, center)
		var/turf/landing = landing_tile(current_route)
		if(landing && (!digging || burrow_route(current_route)))
			if(loc != landing)
				forceMove(landing)
			if(loc == landing && action_valid(token))
				resolve_strike(token, center, warned, digging)
	end_action(token)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/proc/resolve_strike(token, turf/center, list/warned, digging)
	// 不让前一轮排队的近战检查在落地时补咬。另一招仍可独立起手。
	next_attack = world.time + attack_interval
	if(digging)
		// 破土时立即结算。先恢复站姿作为动画底图，收尾不占用下一次行动。
		set_action_pose(token, null)
		flick(shell_intact() ? "emerge" : "emerge_broken", src)
		visible_message(span_danger("[src]破土而出，碎石向四面迸射！"))
	playsound(center, 'sound/foley/smash_rock.ogg', 85, TRUE)
	// 只命中预警过且结算时仍可触及的格子。先记录站位，防止同一人因位移受击两次。
	var/list/occupants = list()
	for(var/turf/tile as anything in warned)
		if(tile != center && (tile.z != center.z || !clear_line(center, tile)))
			continue
		for(var/mob/living/enemy in tile)
			if(enemy != src && CanAttack(enemy))
				occupants[enemy] = tile
	var/connected = FALSE
	for(var/mob/living/enemy as anything in occupants)
		if(!action_valid(token))
			return
		var/turf/tile = occupants[enemy]
		if(QDELETED(enemy) || enemy.loc != tile)
			continue
		if(!digging && enemy.checkdefense(a_intent, src))
			if(!QDELETED(enemy) && enemy.d_intent == INTENT_PARRY)
				connected = TRUE
			continue
		var/damage = digging ? (tile == center ? 32 : 16) : 44
		connected = TRUE
		if(!digging && ishuman(enemy))
			var/mob/living/carbon/human/human = enemy
			if(human.check_shields(src, damage, "致命跃击", MELEE_ATTACK))
				continue
		var/blocked = enemy.run_armor_check(BODY_ZONE_CHEST, "blunt", damage = damage, blade_dulling = BCLASS_BLUNT, intdamfactor = 1)
		var/previous_health = enemy.health
		var/hurt = enemy.apply_damage(damage, BRUTE, BODY_ZONE_CHEST, blocked)
		if(QDELETED(enemy))
			continue
		if(hurt || enemy.health < previous_health)
			log_combat(src, enemy, digging ? "破土重击" : "致命跃击")
			if(!digging && enemy.stat != DEAD)
				enemy.Knockdown(1 SECONDS)

	// 格挡或护甲挡住伤害仍算撞上了人，只有扑空才翻身。
	if(!digging && !connected && action_valid(token))
		exposed_belly = TRUE
		set_action_pose(token, "belly")
		visible_message(span_boldwarning("[src]扑了个空，翻倒在地，露出了柔软的腹部！"))
		sleep(1.5 SECONDS)

/obj/effect/temp_visual/z121_bulette_soil
	name = "翻起的泥土"
	icon = 'icons/roguetown/misc/foliage.dmi'
	icon_state = "rubble1"
	layer = BELOW_MOB_LAYER
	color = "#c0966b"
	duration = 0.5 SECONDS

/obj/effect/temp_visual/z121_bulette_soil/Initialize(mapload)
	. = ..()
	transform = matrix() * 0.45
	animate(src, transform = matrix() * 0.7, pixel_y = 4, alpha = 0, time = duration)

/obj/effect/temp_visual/z121_bulette_shadow
	name = "扑来的阴影"
	icon = 'icons/effects/effects.dmi'
	icon_state = "shadow"
	layer = BELOW_MOB_LAYER
	alpha = 150
	duration = 1 SECONDS
