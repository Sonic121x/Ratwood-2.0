/datum/intent/simple/axe/chrono_thrust
	blade_class = BCLASS_PIERCE
	attack_verb = list("刺向")

/datum/intent/simple/axe/chrono_staff
	blade_class = BCLASS_BLUNT
	attack_verb = list("猛击")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent
	chapter_num = 0
	icon = 'modular_z121/spells/chronomancy/icons/commissions/agents.dmi'
	var/cast_gap = 35
	var/arrived = FALSE
	var/list/props = list()
	var/list/marks = list()
	var/list/traces = list()
	var/obj/structure/chrono_prop/channel
	var/variant
	var/chain_due = 0
	var/chain_used = FALSE
	var/reading_due = 0
	var/reading_broken = FALSE
	var/mutable_appearance/letter
	var/skill_name
	var/list/replay = list()
	var/turf/cast_origin
	var/turf/cast_target
	var/arrival_line
	var/arrival_note

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/prepare(datum/component/chronomancy/C)
	return

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/Destroy()
	channel = null
	QDEL_LIST(marks)
	QDEL_LIST(extra_marks)
	QDEL_LIST(traces)
	for(var/obj/structure/chrono_prop/P in props.Copy())
		P.master = null
		qdel(P)
	props.Cut()
	return ..()

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/speak_line(words)
	visible_message(span_danger("[src]低声道：「[words]」"))
	show_hunt_dialogue(words, src)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/process()
	if(!isturf(loc) || !hunt_owner)
		return TRUE
	if(!arrived)
		arrived = TRUE
		casting_until = world.time + 2 SECONDS
		hunt_next_cast = casting_until
		if(variant)
			speak_line("那封信，我拿去引火了。你呢？")
		else if(arrival_line)
			speak_line(arrival_line)
		else if(arrival_note)
			visible_message(span_warning(arrival_note))
	if(!phase_two && health <= maxHealth * 0.5 && !skill_name && !swinging && world.time >= casting_until)
		phase_two = TRUE
		if(variant)
			cut_overlay(letter)
			speak_line("你说，若当初签字的是我呢？")
			time_fx(src, "paradox", 1, 10)
			casting_until = world.time + 2 SECONDS
			hunt_next_cast = casting_until
		else if(istype(src, /mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/stag))
			icon_living = "shed"
			icon_state = icon_living
			visible_message(span_warning("红绸从[src]的角上飘落。鹿影偏离了它的足迹！"))
	return ..()

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/hunt_specials(mob/living/L)
	if(skill_name || world.time < casting_until || world.time < hunt_next_cast || !time_clear(src, get_turf(L), 7))
		return
	choose_skill(get_turf(L), get_dist(src, L))

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/choose_skill(turf/T, distance)
	return

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/bridge
	name = "守桥人艾文"
	desc = "断矛上的锈迹还沾着河泥。他每走一步，脚下便浮起一道逐渐褪色的足印。"
	death_line = "守桥人艾文松开了断矛，身后的脚印在暮钟里一步步淡去，桥头终于等来了迟到的换岗。"
	icon_state = "bridge"
	icon_living = "bridge"
	maxHealth = 820
	health = 820
	melee_damage_lower = 26
	melee_damage_upper = 34
	armor_penetration = 1
	attack_cooldown = 16
	move_cooldown = 4
	cast_gap = 40
	var/list/history = list()
	var/last_print = 0
	var/returned = FALSE
	var/returning = FALSE

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/bridge/process()
	if(returning)
		return TRUE
	if(isturf(loc) && world.time >= last_print)
		last_print = world.time + 5
		history += get_turf(src)
		if(length(history) > 7)
			history.Cut(1, 2)
		if(length(history) < 2 || history[length(history)-1] != loc)
			var/obj/effect/time_fx/print = new(loc)
			print.icon_state = "pulse"
			print.alpha = 100
			print.transform = matrix().Scale(0.4)
			animate(print, alpha = 0, time = 30)
			QDEL_IN(print, 30)
	return ..()

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/bridge/choose_skill(turf/T, distance)
	if(distance <= (returned ? 4 : 3) && hunt_cd_ready("拦路矛"))
		begin("拦路矛", T, ray(src, T, returned ? 4 : 3), 12, returned ? 6 : 8, 48, "piercing", 1, "weapon")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/bridge/proc/valid_return(turf/T)
	return T && hunt_owner?.hunt_inside(T) && time_clear(src, T, 5) && !T.is_blocked_turf()

// Intercept lethal health changes before simple_animal emits its death signal.
/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/bridge/update_stat()
	if(returning)
		health = 1
		return
	if(!returned && health <= 0 && stat != DEAD && hunt_owner && isturf(loc))
		returned = TRUE
		returning = TRUE
		health = 1
		cancel_cast()
		casting_until = world.time + 15
		var/turf/T = length(history) == 7 ? history[1] : null
		if(!valid_return(T))
			T = get_turf(src)
		speak_line("换岗的呢？钟都响了！")
		time_fx(T, "paradox", 0, 15)
		playsound(T, 'sound/magic/chime.ogg', 45, TRUE)
		alpha = 100
		addtimer(CALLBACK(src, PROC_REF(rewind), T), 15)
		return
	return ..()

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/bridge/proc/rewind(turf/T)
	if(!hunt_owner || stat == DEAD)
		return
	if(valid_return(T))
		forceMove(T)
	alpha = 255
	icon_living = "returned"
	icon_state = icon_living
	returning = FALSE
	// Simple animals rebuild health from bruteloss on every subsequent hit.
	bruteloss = maxHealth - 320
	updatehealth()
	next_attack_at = world.time + 10
	hunt_next_cast = next_attack_at
	visible_message(span_warning("[src]拄着断矛重新站起，身后的足印消失了。"))

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/stag
	name = "食梦鹿"
	desc = "鹿角缠满旧日的红绸。它的影子总比它慢上一拍。"
	death_line = "食梦鹿低下头，角上的红绸一条条滑落在泥里；它未及吞下的明日随着晨光回到了人间。"
	icon = 'modular_z121/spells/chronomancy/icons/commissions/stag.dmi'
	icon_state = "ribbons"
	icon_living = "ribbons"
	icon_dead = "shed"
	pixel_x = -32
	base_pixel_x = -32
	mob_biotypes = MOB_ORGANIC|MOB_BEAST
	maxHealth = 1120
	health = 1120
	melee_damage_lower = 23
	melee_damage_upper = 31
	armor_penetration = 1
	d_type = "piercing"
	base_intents = list(/datum/intent/simple/axe/chrono_thrust)
	attack_cooldown = 14
	cast_gap = 40

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/stag/choose_skill(turf/T, distance)
	if(distance > 4 || !hunt_cd_ready("挑角"))
		return
	var/list/line = ray(src, T, 4)
	replay = line.Copy()
	if(phase_two)
		var/side = turn(get_dir(src, T), pick(90, -90))
		for(var/direction in list(side, turn(side, 180)))
			var/list/shifted = list()
			for(var/turf/tile in line)
				var/turf/offset = get_step(tile, direction)
				if(offset && !chrono_path_blocked(offset) && time_clear(src, offset, 5))
					shifted |= offset
			if(length(shifted) == length(line))
				replay = shifted
				for(var/turf/tile in replay)
					trace(tile, "shards", 12)
				break
	begin("挑角", T, line, 12, phase_two ? 6 : 7, 42, "piercing", 1, "weapon")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/scribe
	name = "逆行的抄经士"
	desc = "墨迹沿纸页逆流，淌回他的笔尖。腰间一枚石英透镜泛着幽光。"
	death_line = "逆行的抄经士合上经卷，纸页终于顺着他走过的方向翻完了最后一页，墨迹静静停住。"
	icon_state = "scribe"
	icon_living = "scribe"
	maxHealth = 1220
	health = 1220
	melee_damage_lower = 20
	melee_damage_upper = 28
	armor_penetration = 1
	d_type = "blunt"
	base_intents = list(/datum/intent/simple/axe/chrono_staff)
	attack_cooldown = 17
	move_cooldown = 4

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/scribe/choose_skill(turf/T, distance)
	if(reading_due)
		if(world.time < reading_due)
			return
		reading_due = 0
		if(!reading_broken && hunt_cd_ready("倒读"))
			begin("倒读", T, ray(src, T, distance + 1), 13, 6, 58, "stab", 2)
			return
	if(distance <= 1 && hunt_cd_ready("合卷"))
		var/list/pages = flank_tiles(T, 1)
		if(length(pages) && safe_exit(T, pages))
			begin("合卷", T, pages, 12, 14)
		else
			hunt_set_cd("合卷", 3)
		return
	if(distance >= 2 && hunt_cd_ready("倒读"))
		begin("倒读", T, ray(src, T, distance + 1), 13, 6, 58, "stab", 2)
	else if(distance <= 6 && hunt_cd_ready("书页坠落"))
		begin("书页坠落", T, area_tiles(T), 15, 11, 44, "blunt", 0, "pull")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/captain
	name = "无税船长"
	desc = "他的腰带上缠着黄铜锁链。链条的另一头消失在空气里。"
	death_line = "无税船长腰间的黄铜锁链寸寸崩散，异时货箱的缆索落在地上，再没有船只回应他的号子。"
	icon_state = "captain"
	icon_living = "captain"
	maxHealth = 1420
	health = 1420
	melee_damage_lower = 32
	melee_damage_upper = 42

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/captain/choose_skill(turf/T, distance)
	var/second = chain_due && world.time >= chain_due
	chain_due = 0
	if(!second && hunt_cd_ready("提前卸货"))
		var/list/landing = flank_tiles(T, 2)
		if(length(landing))
			begin("提前卸货", T, landing, 14, 15, 35)
			return
	for(var/obj/structure/chrono_prop/crate/P in props)
		var/d = get_dist(src, P)
		if(d < 2 || d > 7 || !time_clear(src, get_turf(P), 7))
			continue
		if(second || hunt_cd_ready("收缆"))
			chain_used = second
			begin("收缆", T, getline(get_turf(P), get_turf(src)), 15, 5, 65, "blunt", 1, "ground", P)
		return
	if(distance <= 1 && hunt_cd_ready("短秤"))
		begin("短秤", T, sweep(T, 1), 12, 8, 50, "slash", 2, "weapon")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/mirror
	name = "拒签者"
	desc = "那张脸你再熟悉不过了。对方身上披着一件仿制的征衣。"
	death_line = "拒签者的身影像两封重叠的回执般裂开，那张与你相同的脸在消散前归于平静。"
	maxHealth = 1800
	health = 1800
	melee_damage_lower = 32
	melee_damage_upper = 42
	cast_gap = 30

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/mirror/prepare(datum/component/chronomancy/C)
	var/mob/living/carbon/human/H = C.parent
	variant = !C.mage ? "弓剑" : (C.material_path ? "物质" : "引力")
	name = "拒签者·[H.real_name]"
	real_name = name
	// Snapshot visual layers only. No equipment, inventory or traits are transferred.
	icon = H.icon
	icon_state = H.icon_state
	icon_living = icon_state
	var/list/layers = H.get_overlays_copy(list(CLOAK_LAYER, CLOAK_BEHIND_LAYER, TABARD_LAYER, UNDER_CLOAK_LAYER, BACK_LAYER, BACK_BEHIND_LAYER, HANDS_LAYER, HANDS_BEHIND_LAYER, HANDCUFF_LAYER, LEGCUFF_LAYER, HALO_LAYER))
	add_overlay(layers)
	var/coat = "sanctum"
	if((H.gender == FEMALE && !H.dna?.species?.use_m) || H.dna?.species?.use_f)
		coat += "_f"
	if(H.dna?.species?.custom_clothes && (H.dna.species.clothes_id in list("dwarf", "lamia")))
		coat += "_[H.dna.species.clothes_id]"
	add_overlay(mutable_appearance('modular_z121/spells/chronomancy/icons/uniforms/embroidered_worn.dmi', coat, -CLOAK_LAYER))
	letter = mutable_appearance('modular_z121/spells/chronomancy/icons/commissions/agents.dmi', "refusal", -HEAD_LAYER)
	add_overlay(letter)
	var/sign = !C.mage ? "bow" : (C.material_path ? "crystal" : "gravity")
	add_overlay(mutable_appearance('modular_z121/spells/chronomancy/icons/commissions/agents.dmi', sign, -HANDS_LAYER))
	color = "#A1B4CD"
	if(C.mage)
		melee_damage_lower = 22
		melee_damage_upper = 30
		armor_penetration = 1
		d_type = "blunt"
		a_intent = new /datum/intent/simple/axe/chrono_staff(src)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/mirror/choose_skill(turf/T, distance)
	var/obj/structure/chrono_prop/P = length(props) ? props[1] : null
	var/turf/anchor = get_turf(P)
	switch(variant)
		if("弓剑")
			if(phase_two && !P && distance > 2 && hunt_cd_ready("借剑"))
				place_prop(/obj/structure/chrono_prop, get_turf(src), 80)
				hunt_set_cd("借剑", 8)
				visible_message(span_warning("[src]在身后留下一道持剑的残影！"))
			else if(phase_two && P && get_dist(P, T) <= 1 && hunt_cd_ready("迟来一剑"))
				begin("迟来一剑", anchor, area_tiles(anchor), 16, 12, 70, "slash", 2, "ground", P)
			else if(distance <= 2 && hunt_cd_ready("借剑"))
				begin("借剑", T, sweep(T, 2), 13, 8, 48, "slash", 2, "weapon")
			else if(hunt_cd_ready("对射"))
				begin("对射", T, ray(src, T, 7), 15, 7, 55, "piercing", 0, "arrow", P)
		if("物质")
			if(phase_two && P && hunt_cd_ready("刻名"))
				var/list/zone = area_tiles(anchor, dusty(anchor) ? 2 : 1)
				if(T in zone)
					begin("刻名", anchor, zone, 18, 12, 70, "stab", 2, "ground", P)
					return
			if(!P && hunt_cd_ready("立碑") && (phase_two || !hunt_cd_ready("尘迹")))
				var/list/spots = list()
				for(var/turf/open/floor/spot in orange(1, T))
					if(!spot.is_blocked_turf() && time_clear(src, spot, 8) && safe_exit(T, list(spot)))
						spots += spot
						if(dusty(spot))
							spots = list(spot)
							break
				if(length(spots))
					var/turf/choice = pick(spots)
					begin("立碑", choice, list(choice), 12, 10)
					return
			if(distance <= 6 && hunt_cd_ready("尘迹"))
				begin("尘迹", T, ray(src, T, 6), 14, 7, 50, "stab", 2)
		if("引力")
			if(phase_two && P && hunt_cd_ready("潮汐反转"))
				var/list/ring = area_tiles(anchor, 2) - area_tiles(anchor)
				if(T in ring)
					begin("潮汐反转", anchor, ring, 18, 12, 70, "blunt", 1, "ground", P)
					return
			if(distance <= 6 && hunt_cd_ready("落星"))
				begin("落星", T, area_tiles(T), 15, 10, 40, "blunt", 0, "pull")
			else if(hunt_cd_ready("逆流"))
				begin("逆流", T, ray(src, T, 7), 13, 6, 55, "stab", 2)
