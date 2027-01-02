#include "hunt_patterns.dm"
#include "hunt_cast.dm"
#include "hunt_echo.dm"

/mob/living/simple_animal/hostile/rogue/chrono_interferer
	var/list/hunt_images = list()
	var/phase_two = FALSE
	var/list/hunt_cooldowns = list()
	var/hunt_next_cast = 0
	var/hunt_heal_done = FALSE
	var/hunt_dialogue_timer = 0

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_cd_ready(key)
	var/ready_at = hunt_cooldowns[key]
	return !ready_at || world.time >= ready_at

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_set_cd(key, seconds)
	hunt_cooldowns[key] = world.time + seconds * 10
	if(world.time + 30 > hunt_next_cast)
		hunt_next_cast = world.time + 30
	return TRUE

// 半血转换不依赖寻敌、挥击或选技计时。
/mob/living/simple_animal/hostile/rogue/chrono_interferer/renegade/update_stat()
	. = ..()
	if(!QDELETED(src) && stat != DEAD && health > 0 && hunt_owner)
		hunt_phase_change()

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_phase_change()
	if(chapter_num != 3 || phase_two || health > maxHealth * 0.5)
		return FALSE
	phase_two = TRUE
	icon_living = "renegade_fracture"
	icon_state = icon_living
	desc = "裂隙从他胸口的沙漏纹章向外蔓延。他松开剑柄，正用双手撕扯眼前的时空。"
	time_fx(src, "paradox", 1, 6)
	playsound(get_turf(src), 'sound/magic/cosmic_expansion.ogg', 48, TRUE)
	visible_message(span_danger("[src]胸前的沙漏骤然裂开，周围的光线随之扭曲！"))
	var/list/witnesses = list()
	for(var/mob/living/L in contributors + list(hunt_owner?.owner?.parent))
		if(L && !QDELETED(L) && L.client && is_valid_hunt_target(L))
			witnesses |= L
	var/question = "你知道他们为什么选择我们吗？"
	var/answer = "因为无论我们死在哪里，对他们而言，那都已经是过去了。"
	hunt_say_line(question, witnesses)
	hunt_dialogue_timer = addtimer(CALLBACK(src, PROC_REF(hunt_phase_two_answer), witnesses, answer), 2.5 SECONDS, TIMER_STOPPABLE)
	log_game("[src]在 [AREACOORD(src)] 进入第二阶段，剩余生命 [health]/[maxHealth]。")
	// 允许已经预警的攻击收尾，随后立即选用第二阶段法术。
	hunt_next_cast = casting_until
	return TRUE

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_say_line(line, list/witnesses)
	if(QDELETED(src) || stat == DEAD)
		return
	var/line_log = span_danger("[src]说：「[line]」")
	var/list/in_range = hearers(vision_range, src)
	audible_message(line_log, hearing_distance = vision_range, runechat_message = line)
	for(var/mob/living/L in witnesses)
		if(!QDELETED(L) && L.client && !(L in in_range))
			to_chat(L, line_log)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_phase_two_answer(list/witnesses, line)
	hunt_dialogue_timer = 0
	if(QDELETED(src) || stat == DEAD || !hunt_owner || QDELETED(hunt_owner))
		return
	var/datum/component/chronomancy/C = hunt_owner.owner
	if(!C || QDELETED(C) || C.hunt_disabled || hunt_owner.hunt_foe != src)
		return
	hunt_say_line(line, witnesses)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_cancel_dialogue()
	if(hunt_dialogue_timer)
		deltimer(hunt_dialogue_timer)
		hunt_dialogue_timer = 0

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_specials(mob/living/L)
	if(stat == DEAD || QDELETED(L) || !is_valid_hunt_target(L))
		return
	hunt_phase_change()
	if(world.time < casting_until || world.time < hunt_next_cast)
		return
	if(chapter_num == 1)
		if(get_dist(src, L) <= 1 && hunt_cd_ready("时序撕裂"))
			hunt_set_cd("时序撕裂", 10)
			hunt_cast(L, "时序撕裂")
		return
	if(chapter_num == 2)
		if(!hunt_heal_done && health <= maxHealth * 0.5)
			hunt_heal_done = TRUE
			if(world.time + 30 > hunt_next_cast)
				hunt_next_cast = world.time + 30
			hunt_heal()
			return
		if(hunt_cd_ready("hunt_summon"))
			hunt_set_cd("hunt_summon", 14)
			hunt_summon()
			return
		if(hunt_cd_ready("交错扑杀"))
			hunt_set_cd("交错扑杀", 7)
			hunt_cast(L, "交错扑杀")
		return
	if(chapter_num == 3)
		if(!phase_two)
			if(hunt_cd_ready("hunt_summon"))
				hunt_set_cd("hunt_summon", 15)
				hunt_summon()
				return
			if(hunt_cd_ready("千刃回响"))
				hunt_set_cd("千刃回响", 10)
				hunt_cast(L, "千刃回响")
				return
			if(hunt_cd_ready("针型聚焦"))
				hunt_set_cd("针型聚焦", 8)
				hunt_cast(L, "针型聚焦")
		else
			if(hunt_cd_ready("土归土"))
				hunt_set_cd("土归土", 7)
				hunt_cast(L, "土归土")
				return
			if(hunt_cd_ready("引力坍缩"))
				hunt_set_cd("引力坍缩", 12)
				hunt_cast(L, "引力坍缩")
				return
			if(hunt_cd_ready("破碎的明日"))
				hunt_set_cd("破碎的明日", 15)
				hunt_cast(L, "破碎的明日")
		return
