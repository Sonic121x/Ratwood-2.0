/mob/living/simple_animal/hostile/boss/lich
	name = "大巫妖"
	desc = "一位拥有不可思议力量的死灵法师，身着岩丘教士的教皇法袍——让人得以一窥往昔。你周围的空气中噼啪作响着不洁的能量。"
	mob_biotypes = MOB_HUMANOID|MOB_UNDEAD
	boss_abilities = list(/datum/action/boss/lich_summon_minions)
	faction = list("lich")
	del_on_death = TRUE
	icon = 'icons/mob/evilpope.dmi'
	icon_state = "EvilPope"
	wander = 0
	vision_range = 8
	aggro_vision_range = 24
	ranged = 1
	rapid = 3
	rapid_fire_delay = 8
	ranged_message = "施放了一个法术"
	ranged_cooldown_time = 40
	ranged_ignores_vision = TRUE
	environment_smash = 0
	minimum_distance = 8
	retreat_distance = 0
	move_to_delay = 10
	obj_damage = 100
	base_intents = list(/datum/intent/simple/lich)
	melee_damage_lower = 60
	melee_damage_upper = 80
	health = 6666
	maxHealth = 6666 //Increased from 5000, to account for the new vulnerabilities to silver. Revert if it's too hard.
	STASTR = 12
	STAPER = 20
	STAINT = 18
	STACON = 20
	STAWIL = 20
	STASPD = 15
	STALUC = 15
	loot = list(/obj/effect/temp_visual/lich_dying)
	projectiletype = /obj/projectile/magic
	var/allowed_projectile_types = list(/obj/projectile/magic/lightning,
	/obj/projectile/magic/sickness,
	/obj/projectile/magic/arcane_barrage,
	/obj/projectile/magic/acidsplash,
	/obj/projectile/magic/aoe/fireball/spitfire)
	patron = /datum/patron/inhumen/zizo
	footstep_type = FOOTSTEP_MOB_SHOE
	stat_attack = UNCONSCIOUS

	var/obj/effect/proc_holder/spell/targeted/turf_teleport/blink/blink = null
	var/next_cast = 0
	var/next_blink = 0
	var/list/taunt = list("见证我的力量！", "死吧！", "受死！")
	var/minions_to_spawn = 6
	var/next_summon = 0
	var/next_blaststrong = 0
	var/mob_type
	var/mob/new_mob
	var/spawned_mobs = 0
	var/list/minions = list(
		/mob/living/carbon/human/species/skeleton/npc/mediumspread/lich = 60,
	)
	var/turf/throne // 自定义修改：记录腐木谷固定遭遇的出生地，作为回防位置。
	var/area/rogue/under/cave/licharena/bossroom/arena
	var/turf/last_known_position
	var/obj/projectile/incoming_projectile
	var/alerted = FALSE
	var/retaliate_after = 0
	var/last_damage_time = -1
	var/next_ward_scan = 0
	var/mutable_appearance/throne_ward
	var/casting_arena_blink = FALSE // 自定义修改：仅在巫妖自行闪现时限制落点。

/mob/living/simple_animal/hostile/boss/lich/Initialize(mapload)
	projectiletype = /obj/projectile/bullet/reusable/deepone
	. = ..()
	blink = new /obj/effect/proc_holder/spell/targeted/turf_teleport/blink
	blink.clothes_req = 0
	blink.human_req = 0
	blink.player_lock = 0
	blink.inner_tele_radius = 5
	blink.outer_tele_radius = 6
	blink.invocations += pick(taunt)
	blink.invocation_type = "shout"
	AddSpell(blink)
	//ADD_TRAIT(src, TRAIT_NOFIRE, TRAIT_GENERIC) //Testing vulnerability to the new silver changes. Un-// these if it becomes too easy.
	ADD_TRAIT(src, TRAIT_SILVER_WEAK, TRAIT_GENERIC)
	//REMOVE_TRAIT(src, TRAIT_SIMPLE_WOUNDS, TRAIT_GENERIC) //Ditto.
	if(mapload)
		var/datum/map_config/map = SSmapping.current_map
		var/area/rogue/under/cave/licharena/bossroom/spawn_room = get_area(src)
		if(map?.map_file == "dun_world.dmm" && map.map_path == "map_files/dun_world" && istype(spawn_room))
			if(z >= SSmapping.station_start && z < SSmapping.station_start + length(map.traits) && (locate(/obj/structure/chair/wood/rogue/throne) in loc))
				throne = get_turf(src)
				arena = spawn_room
				RegisterSignal(arena, COMSIG_AREA_ENTERED, PROC_REF(on_arena_entered))
				RegisterSignal(src, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_attack_reported)) // 自定义修改：仅为腐木谷主地图首领房王座上预置的巫妖启用受击警戒。

/mob/living/simple_animal/hostile/boss/lich/Destroy()
	if(arena)
		UnregisterSignal(arena, COMSIG_AREA_ENTERED)
		UnregisterSignal(src, COMSIG_ATOM_WAS_ATTACKED)
		arena = null
		throne = null
		last_known_position = null
		incoming_projectile = null
		throne_ward = null // 自定义修改：释放王座战斗的信号和引用。
	QDEL_NULL(blink)
	. = ..()

/mob/living/simple_animal/hostile/boss/lich/Shoot(atom/targeted_atom)
	if(arena && (world.time < retaliate_after || throne_ward || !CanAttack(targeted_atom) || !has_clear_shot(targeted_atom)))
		return // 自定义修改：连射的每一发都重新检查反击时机、目标和掩体。
	projectiletype = pick(allowed_projectile_types)
	..()

//First Summon Ability. Spawns two fully armored carbon skeletons.
/datum/action/boss/lich_summon_minions
	name = "召唤仆从"
	button_icon_state = "art_summon"
	usage_probability = 100
	boss_cost = 70
	boss_type = /mob/living/simple_animal/hostile/retaliate/rogue/boss/lich
	needs_target = TRUE
	say_when_triggered = "Hgf'ant'kthar!"
	var/static/summoned_minions = 0

/datum/action/boss/lich_summon_minions/Trigger()
	if(summoned_minions <= 6 && ..())
		var/list/minions = list(
		/mob/living/carbon/human/species/skeleton/npc/dungeon/lich = 30)
		var/list/directions = GLOB.cardinals.Copy()
		for(var/i in 1 to 2)
			var/minions_chosen = pickweight(minions)
			new minions_chosen (get_step(boss,pick_n_take(directions)), 1)
		summoned_minions += 1;

/mob/living/simple_animal/hostile/boss/lich/handle_automated_action()
	if(arena && !ready_for_arena_combat())
		return // 自定义修改：警告、回防或搜索掩体期间暂停原有战斗技能。
	. = ..()
	if(target && next_cast < world.time && next_summon < world.time) //Second summon ability. Spawns a mob of simple skeletons
		spawn_minions(minions_to_spawn)
		INVOKE_ASYNC(src, TYPE_PROC_REF(/atom/movable, say), "仆从们，到我这里来！", null, list("colossus", "yell"))
		next_cast = world.time + 10
		next_summon = world.time + 600
		return .
	if(target && next_cast < world.time && next_blink < world.time) //Triggers a blink spell
		if(blink.cast_check(0,src))
			casting_arena_blink = !isnull(arena) // 自定义修改：标记本次主动闪现以检查首领房边界。
			blink.choose_targets(src)
			casting_arena_blink = FALSE // 自定义修改：施法结束后释放落点限制。
			blink.invocations += pick(taunt)
			next_cast = world.time + 20
			next_blink = world.time + 120
			return .
	if(target && next_cast < world.time && health < maxHealth * 0.33 && next_blaststrong < world.time) //Fires a wave of greater fireballs after blinking
		INVOKE_ASYNC(src, TYPE_PROC_REF(/atom/movable, say), "我是永生的，你什么都不是！", null, list("colossus", "yell"))
		playsound(get_turf(src), 'sound/magic/antimagic.ogg', 70, TRUE)
		blaststrong()
		next_cast = world.time + 100
		next_blaststrong = world.time + 300
		return .
	if(target && next_cast < world.time) //fires a wave of a random projectile after blinking
		blast()
		next_cast = world.time + 100
		return .


/mob/living/simple_animal/hostile/boss/lich/proc/in_arena(atom/place) // 自定义修改：按王座所在区域和楼层界定战场。
	return place && place.z == throne?.z && get_area(place) == arena

/mob/living/simple_animal/hostile/boss/lich/proc/has_clear_shot(atom/challenger) // 自定义修改：检查视线和弹道上的实体掩体。
	if(!in_arena(challenger) || z != challenger.z || !is_in_sight(src, challenger))
		return FALSE
	var/list/firing_line = getline(src, challenger)
	if(abs(x - challenger.x) == 1 && abs(y - challenger.y) == 1)
		firing_line += locate(x, challenger.y, z)
		firing_line += locate(challenger.x, y, z)
	for(var/turf/tile as anything in firing_line)
		if(is_blocked_turf(tile, exclude_mobs = TRUE))
			return FALSE
	return TRUE

/mob/living/simple_animal/hostile/boss/lich/CanAttack(atom/candidate, reported = FALSE) // 自定义修改：王座巫妖从房内敌人中索敌，受击来源可用于追踪。
	if(!arena)
		return ..()
	if(!isliving(candidate) || candidate == src || !isturf(candidate.loc) || !in_arena(candidate))
		return FALSE
	var/mob/living/challenger = candidate
	return !(challenger.rogue_sneaking && !challenger.alpha) && ..() && (reported || challenger == target || has_clear_shot(challenger))

/mob/living/simple_animal/hostile/boss/lich/Found(atom/candidate) // 自定义修改：仅对房内视线可达的潜行敌人执行原有侦测。
	if(!arena)
		return ..()
	if(isliving(candidate) && in_arena(candidate))
		var/mob/living/challenger = candidate
		if(challenger.rogue_sneaking && !challenger.alpha && !faction_check_mob(challenger) && has_clear_shot(challenger))
			return ..()
	return FALSE

/mob/living/simple_animal/hostile/boss/lich/GiveTarget(atom/new_target, turf/reported_position) // 自定义修改：接敌时解除王座护盾并记录搜索位置。
	if(!arena)
		return ..()
	if(!CanAttack(new_target, !isnull(reported_position)))
		return FALSE
	if(throne_ward)
		cut_overlay(throne_ward)
		throne_ward = null
		visible_message(span_notice("[src]周身的紫色护盾消散了。"))
		toggle_ai(AI_ON)
	last_known_position = in_arena(reported_position) ? reported_position : get_turf(new_target)
	return ..()

/mob/living/simple_animal/hostile/boss/lich/proc/find_challenger_or_guard() // 自定义修改：无法归因的伤害触发全房搜索，无目标时回防。
	if(throne_ward && world.time < next_ward_scan)
		return FALSE
	var/mob/living/closest
	for(var/turf/tile in arena)
		for(var/mob/living/candidate in tile)
			if((!closest || get_dist(src, candidate) < get_dist(src, closest)) && CanAttack(candidate))
				closest = candidate
	if(closest)
		face_atom(closest)
		return GiveTarget(closest)
	next_ward_scan = world.time + 2 SECONDS
	if(!throne_ward)
		LoseTarget()
		last_known_position = null
		if(loc != throne)
			visible_message(span_warning("[src]化作一团黑雾，退回王座。"))
			forceMove(throne)
		throne_ward = mutable_appearance('icons/effects/effects.dmi', "m_shield")
		throne_ward.color = "#bb88ff"
		add_overlay(throne_ward)
		visible_message(span_warning("一道紫色护盾笼罩了[src]。踏入王座大厅，方能打破它！"), vision_distance = 32)
	consider_wakeup()
	return FALSE

/mob/living/simple_animal/hostile/boss/lich/proc/on_arena_entered(area/source, atom/movable/entrant) // 自定义修改：有敌人入场时解除守座状态。
	SIGNAL_HANDLER
	if(throne_ward && stat == CONSCIOUS && !client && AIStatus != NPC_AI_OFF && CanAttack(entrant, TRUE))
		INVOKE_ASYNC(src, PROC_REF(GiveTarget), entrant, get_turf(entrant))

/mob/living/simple_animal/hostile/boss/lich/proc/on_attack_reported(datum/source, atom/attacker, damage) // 自定义修改：接收光束等法术在扣血后报告的施法者。
	SIGNAL_HANDLER
	if(alerted && damage > 0 && last_damage_time == world.time && CanAttack(attacker, TRUE))
		INVOKE_ASYNC(src, PROC_REF(GiveTarget), attacker, get_turf(attacker))
		face_atom(attacker)

/mob/living/simple_animal/hostile/boss/lich/bullet_act(obj/projectile/P) // 自定义修改：在命中结算期间获取发射者，并用护盾阻挡房外投射物。
	if(!arena)
		return ..()
	if(throne_ward && !CanAttack(P.firer, TRUE))
		return BULLET_ACT_BLOCK
	var/obj/projectile/previous_projectile = incoming_projectile
	incoming_projectile = P
	. = ..()
	incoming_projectile = previous_projectile

/mob/living/simple_animal/hostile/boss/lich/adjustHealth(amount, updating_health = TRUE, forced = FALSE) // 自定义修改：首次实际受伤后预警，再根据来袭方向或施法者反击。
	if(!arena || amount <= 0 || forced || client || stat != CONSCIOUS || AIStatus == NPC_AI_OFF)
		return ..()
	var/atom/attacker = incoming_projectile?.firer
	if(alerted && !CanAttack(target) && !CanAttack(attacker, TRUE) && !find_challenger_or_guard())
		return FALSE
	var/previous_loss = bruteloss
	. = ..()
	if(QDELETED(src) || stat != CONSCIOUS || bruteloss <= previous_loss)
		return
	last_damage_time = world.time
	if(!alerted)
		alerted = TRUE
		retaliate_after = world.time + 1 SECONDS
		walk(src, 0)
		toggle_ai(AI_ON)
		audible_message(span_danger("[src]的声音在大厅中回荡：“谁敢惊扰我的王座？”"), hearing_distance = 32)
	if(incoming_projectile?.starting)
		face_atom(incoming_projectile.starting)
	if(CanAttack(attacker, TRUE))
		GiveTarget(attacker, incoming_projectile.starting || get_turf(attacker))
	else if(!CanAttack(target))
		find_challenger_or_guard()

/mob/living/simple_animal/hostile/boss/lich/proc/ready_for_arena_combat() // 自定义修改：失去射线后前往最后已知位置，重新发现敌人后恢复施法。
	if(stat != CONSCIOUS || client || AIStatus == NPC_AI_OFF || world.time < retaliate_after)
		return FALSE
	if(!CanAttack(target))
		if(target)
			LoseTarget()
		return !alerted || find_challenger_or_guard()
	if(has_clear_shot(target))
		last_known_position = get_turf(target)
		return TRUE
	if(last_known_position && loc != last_known_position)
		Goto(last_known_position, move_to_delay, 0)
	else
		LoseTarget()
		if(alerted)
			find_challenger_or_guard()
	return FALSE

/mob/living/simple_animal/hostile/boss/lich/Goto(atom/destination, delay, minimum_distance) // 自定义修改：过滤父类在投射物命中时发出的越界追击。
	if(arena && (incoming_projectile || !in_arena(destination) || world.time < retaliate_after))
		return
	return ..()

/mob/living/simple_animal/hostile/boss/lich/Move(atom/newloc, dir, step_x, step_y) // 自定义修改：将巫妖的自动移动限制在首领房内。
	if(arena && isturf(newloc) && !client && !in_arena(newloc))
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/boss/lich/forceMove(atom/destination) // 自定义修改：阻止巫妖自行闪现到首领房外。
	if(casting_arena_blink && !in_arena(destination))
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/boss/lich/proc/blast(set_angle)
	var/turf/target_turf = get_turf(target)
	var/angle_to_target = Get_Angle(src, target_turf)
	if(isnum(set_angle))
		angle_to_target = set_angle
	var/static/list/colossus_shotgun_shot_angles = list(30, 20, 10, 0, -10, -20, -30)
	for(var/i in colossus_shotgun_shot_angles)
		shoot_projectile(target_turf, angle_to_target + i)

/mob/living/simple_animal/hostile/boss/lich/proc/shoot_projectile(turf/marker, set_angle)
	if(!isnum(set_angle) && (!marker || marker == loc))
		return
	var/turf/startloc = get_turf(src)
	var/obj/projectile/P = new projectiletype(startloc)
	P.preparePixelProjectile(marker, startloc)
	P.firer = src
	if(target)
		P.original = target
	P.fire(set_angle)

/mob/living/simple_animal/hostile/boss/lich/proc/blaststrong(set_angle)
	var/turf/target_turf = get_turf(target)
	var/angle_to_target = Get_Angle(src, target_turf)
	if(isnum(set_angle))
		angle_to_target = set_angle
	var/static/list/colossus_shotgun_shot_angles = list(45, 30, 15, 0, -15, -30, -45)
	for(var/i in colossus_shotgun_shot_angles)
		shoot_projectilestrong(target_turf, angle_to_target + i)

/mob/living/simple_animal/hostile/boss/lich/proc/shoot_projectilestrong(turf/marker, set_angle)
	if(!isnum(set_angle) && (!marker || marker == loc))
		return
	var/turf/startloc = get_turf(src)
	var/obj/projectile/P = new /obj/projectile/magic/aoe/fireball/rogue/great/lich(startloc)
	P.preparePixelProjectile(marker, startloc)
	P.firer = src
	if(target)
		P.original = target
	P.fire(set_angle)

/obj/projectile/magic/sickness/lich
	speed = 15
	damage = 20

/obj/projectile/magic/aoe/fireball/rogue/great/lich
	speed = 20

/obj/projectile/magic/lich/lightning
	name = "闪电箭"
	tracer_type = /obj/effect/projectile/tracer/stun
	muzzle_type = null
	impact_type = null
	hitscan = TRUE
	movement_type = UNSTOPPABLE
	light_color = LIGHT_COLOR_WHITE
	damage = 25
	damage_type = BURN
	nodamage = FALSE
	speed = 0.3
	flag = "fire"
	light_color = "#ffffff"
/obj/projectile/magic/lich/lightning/on_hit(target)
	. = ..()
	if(ismob(target))
		var/mob/M = target
		if(M.anti_magic_check())
			visible_message(span_warning("[src]接触到[target]后消散了！"))
			playsound(get_turf(target), 'sound/magic/magic_nulled.ogg', 100)
			qdel(src)
			return BULLET_ACT_BLOCK
		if(isliving(target))
			var/mob/living/L = target
			L.Immobilize(1, src)
			playsound(get_turf(src), pick('sound/misc/elec (1).ogg', 'sound/misc/elec (2).ogg', 'sound/misc/elec (3).ogg'), 100, FALSE)
	qdel(src)

/mob/living/simple_animal/hostile/boss/lich/proc/spawn_minions()
	var/spawn_chance = 100
	if (prob(spawn_chance))
		var/turf/spawn_turf
		var/i = 0
		while (i < minions_to_spawn)
			spawn_turf = get_random_valid_turf()
			if (spawn_turf)
				mob_type = pickweight(minions)
				new_mob = new mob_type(spawn_turf)
				if (new_mob)
					spawned_mobs++
			i++

/mob/living/simple_animal/hostile/boss/lich/proc/get_random_valid_turf()
	var/list/valid_turfs = list()
	for (var/turf/T in range(6, src))
		if (is_valid_spawn_turf(T))
			valid_turfs += T
	if (valid_turfs.len == 0)
		return null
	return pick(valid_turfs)

/mob/living/simple_animal/hostile/boss/lich/proc/is_valid_spawn_turf(turf/T)
	if (!(istype(T, /turf/open/floor/rogue)))
		return FALSE
	if (istype(T, /turf/closed))
		return FALSE
	return TRUE

/obj/effect/temp_visual/lich_dying
	name = "巫妖"
	desc = ""
	layer = ABOVE_OPEN_TURF_LAYER
	icon = 'icons/mob/evilpope.dmi'
	icon_state = "popedeath"
	anchored = TRUE
	duration = 30
	randomdir = FALSE

/obj/effect/temp_visual/lich_dying/Initialize(mapload)
	. = ..()
	visible_message(span_boldannounce("大巫妖崩溃为一堆尘土与枯骨，不洁的能量消散在空气中！"))
	INVOKE_ASYNC(src, TYPE_PROC_REF(/atom/movable, say), "不可能！", null, list("colossus", "yell"))

/obj/effect/temp_visual/lich_dying/Destroy()
	for(var/mob/M in range(7,src))
		shake_camera(M, 7, 1)
	var/turf/T = get_turf(src)
	playsound(T,'sound/vo/mobs/skel/skeleton_death (5).ogg', 80, TRUE, TRUE)
	new /obj/item/roguekey/mage/lich(T)
	return ..()


/mob/living/simple_animal/hostile/retaliate/rogue/boss/lich/simple_limb_hit(zone)
	if(!zone)
		return ""
	switch(zone)
		if(BODY_ZONE_PRECISE_R_EYE)
			return "头部"
		if(BODY_ZONE_PRECISE_L_EYE)
			return "头部"
		if(BODY_ZONE_PRECISE_NOSE)
			return "鼻子"
		if(BODY_ZONE_PRECISE_MOUTH)
			return "嘴巴"
		if(BODY_ZONE_PRECISE_SKULL)
			return "头部"
		if(BODY_ZONE_PRECISE_EARS)
			return "头部"
		if(BODY_ZONE_PRECISE_NECK)
			return "脖子"
		if(BODY_ZONE_PRECISE_L_HAND)
			return "foreleg"
		if(BODY_ZONE_PRECISE_R_HAND)
			return "foreleg"
		if(BODY_ZONE_PRECISE_L_FOOT)
			return "leg"
		if(BODY_ZONE_PRECISE_R_FOOT)
			return "leg"
		if(BODY_ZONE_PRECISE_STOMACH)
			return "腹部"
		if(BODY_ZONE_PRECISE_GROIN)
			return "tail"
		if(BODY_ZONE_HEAD)
			return "头部"
		if(BODY_ZONE_R_LEG)
			return "leg"
		if(BODY_ZONE_L_LEG)
			return "leg"
		if(BODY_ZONE_R_ARM)
			return "foreleg"
		if(BODY_ZONE_L_ARM)
			return "foreleg"
	return ..()

/datum/intent/simple/lich
	name = "巫妖攻击"
	icon_state = "instrike"
	attack_verb = list("击打", "切割", "劈开", "砍")
	animname = "blank22"
	blade_class = BCLASS_CUT
	hitsound = 'sound/combat/hits/bladed/genchop (1).ogg'
	chargetime = 20
	penfactor = PEN_MEDIUM
	swingdelay = 3
	item_d_type = "stab"

/mob/living/simple_animal/hostile/rogue/skeleton/guard/shield/lich
	wander = FALSE
	stat_attack = UNCONSCIOUS
	STAPER = 20
	faction = list("lich")
/mob/living/simple_animal/hostile/rogue/skeleton/guard/xbow/lich
	wander = FALSE
	stat_attack = UNCONSCIOUS
	STAPER = 20
	faction = list("lich")
/mob/living/simple_animal/hostile/rogue/skeleton/guard/crypt_guard/lich
	wander = FALSE
	stat_attack = UNCONSCIOUS
	STAPER = 20
	faction = list("lich")
/mob/living/simple_animal/hostile/rogue/skeleton/guard/crypt_guard_spear/lich
	wander = FALSE
	stat_attack = UNCONSCIOUS
	STAPER = 20
	faction = list("lich")

/mob/living/carbon/human/species/skeleton/npc/dungeon/lich
	skel_fragile = FALSE
	skel_outfit = /datum/outfit/job/roguetown/npc/skeleton/dungeon/lich

/datum/outfit/job/roguetown/npc/skeleton/dungeon/lich/pre_equip(mob/living/carbon/human/H)
	..()
	H.set_patron(/datum/patron/inhumen/zizo)
	wrists = /obj/item/clothing/wrists/roguetown/bracers
	neck = /obj/item/clothing/neck/roguetown/bevor
	pants = /obj/item/clothing/under/roguetown/platelegs/zizo
	shoes = /obj/item/clothing/shoes/roguetown/boots/armor/zizo
	shirt = /obj/item/clothing/suit/roguetown/shirt/undershirt/black
	armor = /obj/item/clothing/suit/roguetown/armor/plate/full/zizo // unremovable darksteel; as opposed to giving them lootable blacksteel
	gloves = /obj/item/clothing/gloves/roguetown/plate/zizo
	head = /obj/item/clothing/head/roguetown/helmet/heavy/zizo
	belt = /obj/item/storage/belt/rogue/leather/black
	r_hand = /obj/item/rogueweapon/sword/long/zizo
	l_hand = null
	H.STASTR = 20
	H.STAPER = 20
	H.STASPD = 10
	H.STACON = 20
	H.STAWIL = 20
	H.STAINT = 1
	H.faction = list("lich")
	H.wander = FALSE

	H.adjust_skillrank_up_to(/datum/skill/craft/carpentry, 1, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/craft/masonry, 1, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/craft/crafting, 1, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/craft/sewing, 1, TRUE)

	H.adjust_skillrank_up_to(/datum/skill/combat/polearms, 4, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/combat/maces, 3, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/combat/axes, 3, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/combat/wrestling, 2, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, 2, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/misc/athletics, 4, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/combat/swords, 4, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/combat/shields, 2, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/combat/knives, 3, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/misc/climbing, 2, TRUE)

	H.set_patron(/datum/patron/inhumen/zizo)
	ADD_TRAIT(H, TRAIT_HEAVYARMOR, TRAIT_GENERIC)

	H.possible_rmb_intents = list(/datum/rmb_intent/feint,\
	/datum/rmb_intent/aimed,\
	/datum/rmb_intent/strong,\
	/datum/rmb_intent/swift,\
	/datum/rmb_intent/riposte,\
	/datum/rmb_intent/weak)
	H.swap_rmb_intent(num=1)

/obj/effect/oneway
	name = "单向效果"
	desc = ""
	icon = 'icons/effects/mapping_helpers.dmi'
	icon_state = "field_dir"
	invisibility = INVISIBILITY_MAXIMUM
	anchored = TRUE

/obj/effect/oneway/CanPass(atom/movable/mover, turf/target)
	if(!(ismob(mover))) //Fixes cart exploit that broke one way boss arena doors. Only mobs can pass through now.
		return ..() && 0
	var/turf/T = get_turf(src)
	var/turf/MT = get_turf(mover)
	return ..() && (T == MT || get_dir(MT,T) == dir)

/obj/effect/oneway/lich //one way barrier to the boss room. Can be despawned with the key the boss drops.
	name = "魔法屏障"
	max_integrity = 99999
	desc = "胜利或死亡——一旦越过此处，你要么凯旋，要么倒下。建议至少5名玩家同行。"
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke"
	invisibility = SEE_INVISIBLE_LIVING
	anchored = TRUE

/obj/effect/oneway/lich/attackby(obj/item/W, mob/user, params)
	. = ..()
	if(istype(W, /obj/item/roguekey/mage/lich))
		visible_message(span_boldannounce("魔法屏障消散了！"))
		qdel(src)


/turf/open/floor/rogue/carpet/lord/center/no_teleport //sanity check to keep the Lich from blinking outside the combat arena
	teleport_restricted = TRUE

//Loot
/obj/item/roguekey/mage/lich
	name = "大巫妖的钥匙"
	desc = "大巫妖掉落的一把奇怪的钥匙。"
	icon_state = "eyekey"
	lockid = "lich"

/obj/effect/proc_holder/spell/targeted/turf_teleport/blink
	name = "闪现"
	desc = ""

	school = "abjuration"
	recharge_time = 20
	clothes_req = FALSE
	range = -1
	include_user = TRUE
	cooldown_min = 5 //4 deciseconds reduction per rank


	smoke_spread = 1
	smoke_amt = 0

	inner_tele_radius = 0
	outer_tele_radius = 6

	action_icon_state = "blink"
	sound1 = 'sound/blank.ogg'
	sound2 = 'sound/blank.ogg'
