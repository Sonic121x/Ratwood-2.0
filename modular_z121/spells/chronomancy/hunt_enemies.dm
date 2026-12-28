/mob/living/simple_animal/hostile/rogue/chrono_interferer
	name = "时空干扰者"
	desc = "一团被撕裂的时间线聚成的幽影。它所过之处，因果次序微微错位；只有将它从这一条时间线上抹除，零点圣域才能重新稳定。"
	icon = 'modular_z121/spells/chronomancy/hunt_outfits.dmi'
	icon_state = "anomaly"
	icon_living = "anomaly"
	icon_dead = "anomaly"
	faction = list("chrono_interferer")
	mob_biotypes = MOB_UNDEAD|MOB_HUMANOID
	health = 600
	maxHealth = 600
	melee_damage_lower = 20
	melee_damage_upper = 28
	obj_damage = 30
	environment_smash = ENVIRONMENT_SMASH_NONE
	pass_flags = PASSTABLE
	mob_size = MOB_SIZE_HUMAN
	see_in_dark = 8
	vision_range = 10
	aggro_vision_range = 12
	STACON = 12
	STASTR = 10
	STASPD = 10
	defprob = 30
	del_on_death = TRUE
	can_have_ai = FALSE
	AIStatus = AI_OFF
	var/datum/component/chronomancy/hunt_owner
	var/list/contributors = list()
	var/chapter_num = 1
	var/casting_until = 0
	var/next_hunt_seek = 0
	var/next_move_at = 0
	var/next_attack_at = 0
	var/attack_cooldown = 15
	var/move_cooldown = 3
	base_intents = list(/datum/intent/simple/axe/chrono_blade)
	d_type = "slash"
	armor_penetration = 2
	var/resolved = FALSE

/mob/living/simple_animal/hostile/rogue/chrono_interferer/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/relay_attackers)
	RegisterSignal(src, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_was_attacked))
	START_PROCESSING(SSfastprocess, src)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	hunt_images_expire()
	return ..()

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/on_was_attacked(datum/source, atom/attacker, damage)
	SIGNAL_HANDLER
	if(isliving(attacker))
		record_contribution(attacker)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/record_contribution(mob/living/attacker)
	if(!attacker || QDELETED(attacker) || attacker == src)
		return
	if(!is_valid_hunt_target(attacker))
		return
	if(!(attacker in contributors))
		contributors += attacker
	if(attacker.ckey && is_valid_hunt_target(attacker))
		var/mob/living/current_target = target
		if(!current_target || QDELETED(current_target) || current_target.stat == DEAD || !is_valid_hunt_target(current_target))
			target = attacker

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/is_valid_hunt_target(mob/living/L)
	if(!L || QDELETED(L) || L.stat == DEAD)
		return FALSE
	return hunt_owner?.hunt_inside(L)

/datum/intent/simple/axe/chrono_blade
	attack_verb = list("挥出时序之刃斩向")
	hitsound = "genslash"

/datum/intent/simple/bite/chrono_hound
	blade_class = BCLASS_BITE
	attack_verb = list("猛扑上去撕咬")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/attack_hunt_target(mob/living/L)
	set waitfor = FALSE
	if(QDELETED(src) || QDELETED(L) || stat != CONSCIOUS || swinging || !Adjacent(L) || !a_intent)
		return
	// 普攻沿用动物近战流程，含挥击延迟、闪避、招架、盾牌及护甲结算。
	record_contribution(L)
	used_intent = a_intent
	L.attack_animal(src)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/process()
	if(QDELETED(src) || stat != CONSCIOUS || !isturf(loc) || swinging)
		return TRUE
	if(world.time >= next_hunt_seek)
		next_hunt_seek = world.time + 5
		var/mob/living/carbon/human/best
		var/best_dist = 11
		for(var/mob/living/carbon/human/H in view(10, src))
			if(H.stat == DEAD || !H.ckey || !is_valid_hunt_target(H))
				continue
			var/d = get_dist(src, H)
			if(d < best_dist)
				best = H
				best_dist = d
		if(best)
			target = best
	var/mob/living/L = isliving(target) ? target : null
	if(!L || QDELETED(L) || L.stat == DEAD || !is_valid_hunt_target(L))
		target = null
		return TRUE
	hunt_specials(L)
	if(QDELETED(src) || stat != CONSCIOUS)
		return TRUE
	if(world.time < casting_until)
		return TRUE
	if(QDELETED(L) || L.stat == DEAD || !is_valid_hunt_target(L))
		target = null
		return TRUE
	if(Adjacent(L))
		if(world.time >= next_attack_at)
			next_attack_at = world.time + attack_cooldown
			attack_hunt_target(L)
	else if(world.time >= next_move_at)
		next_move_at = world.time + move_cooldown
		var/list/path = get_path_to(src, get_turf(L), TYPE_PROC_REF(/turf, Heuristic_cardinal_3d), 10, 40, 1)
		if(QDELETED(src) || QDELETED(L))
			return TRUE
		var/turf/next_step
		if(length(path) >= 2)
			next_step = get_step(src, get_dir(src, path[2]))
		else
			next_step = get_step(src, get_dir(src, L))
		if(next_step && hunt_owner?.hunt_inside(next_step))
			step(src, get_dir(src, next_step))
	return TRUE

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/drop_hunt_loot()
	var/turf/T = get_turf(src)
	if(!T)
		return
	var/drop_text
	switch(chapter_num)
		if(2)
			new /obj/item/roguegem/violet(T)
			new /obj/item/roguegem/green(T)
			drop_text = "蓝晶与翠晶各一枚"
		if(3)
			new /obj/item/roguegem/ruby(T)
			new /obj/item/roguegem/violet(T)
			new /obj/item/roguegem/green(T)
			new /obj/item/clothing/cloak/zero_sanctum/weathered(T)
			new /obj/item/clothing/head/roguetown/roguehood/zero_sanctum/weathered(T)
			new /obj/item/rogueweapon/sword(T)
			drop_text = "隆兹石、蓝晶、翠晶各一枚，磨损的零点圣域征召者罩袍与兜帽各一件，以及一把钢制单手剑"
		else
			new /obj/item/roguegem/green(T)
			drop_text = "一枚翠晶"
	if(chapter_num == 3)
		visible_message(span_notice("[src]的身旁散落着[drop_text]。"))
	else
		visible_message(span_notice("[src]溃散后留下了[drop_text]。"))

/mob/living/simple_animal/hostile/rogue/chrono_interferer/death(gibbed)
	if(resolved || z121_in_star_ward())
		return FALSE
	resolved = TRUE
	var/datum/component/chronomancy/C = hunt_owner
	if(chapter_num == 3 && isturf(loc))
		visible_message(span_danger("[src]低声说：「这一次……我能回家了吗？」"))
		visible_message(span_notice("最后一道裂隙合拢了。一张泛黄的画像从他的衣襟里滑落，落在遗骸旁。"))
		spawn_dust(FALSE)
	if(C && C.finish_hunt(src))
		drop_hunt_loot()
	return ..()

/obj/effect/decal/remains/human/chrono_renegade
	name = "无名征召者的遗骸"
	desc = "碎骨间压着一张折了许多次的画像。一个女人和两个孩子站在木屋前。纸背刻着四十七道短痕，最后一道划破了纸。"

/mob/living/simple_animal/hostile/rogue/chrono_interferer/hound
	name = "失控的时空猎犬"
	desc = "从错乱的时序裂隙中挣出的猎犬，撕咬间带着时间错位的余震。"
	icon_state = "hound"
	icon_living = "hound"
	icon_dead = "hound"
	health = 960
	maxHealth = 960
	melee_damage_lower = 28
	melee_damage_upper = 36
	STASPD = 12
	chapter_num = 2
	attack_cooldown = 13
	move_cooldown = 2
	base_intents = list(/datum/intent/simple/bite/chrono_hound)
	d_type = "stab"

/mob/living/simple_animal/hostile/rogue/chrono_interferer/renegade
	name = "叛离者·无名的征召者"
	desc = "曾为征召者，如今背离了时序的秩序，手中长刃只余下错乱的杀意。"
	icon_state = "renegade"
	icon_living = "renegade"
	icon_dead = "renegade"
	health = 1500
	maxHealth = 1500
	remains_type = /obj/effect/decal/remains/human/chrono_renegade
	melee_damage_lower = 32
	melee_damage_upper = 42
	chapter_num = 3
