#include "hunt_patterns.dm"
#include "hunt_cast.dm"
#include "hunt_echo.dm"

/mob/living/simple_animal/hostile/rogue/chrono_interferer
	var/list/hunt_images = list()
	var/phase_two = FALSE
	var/list/hunt_cooldowns = list()
	var/hunt_next_cast = 0
	var/hunt_heal_done = FALSE

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_cd_ready(key)
	var/ready_at = hunt_cooldowns[key]
	return !ready_at || world.time >= ready_at

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_set_cd(key, seconds)
	hunt_cooldowns[key] = world.time + seconds * 10
	if(world.time + 30 > hunt_next_cast)
		hunt_next_cast = world.time + 30
	return TRUE

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_phase_change()
	if(chapter_num != 3 || phase_two || health > maxHealth * 0.5)
		return FALSE
	phase_two = TRUE
	icon_living = "renegade_fracture"
	icon_state = "renegade_fracture"
	time_fx(src, "paradox", 1, 6)
	playsound(get_turf(src), 'sound/magic/cosmic_expansion.ogg', 35, TRUE)
	visible_message(span_danger("[src]说：「你知道他们为什么选择我们吗？」"))
	visible_message(span_danger("[src]说：「因为无论我们死在哪里，对他们而言，那都已经是过去了。」"))
	if(world.time + 30 > hunt_next_cast)
		hunt_next_cast = world.time + 30
	return TRUE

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
