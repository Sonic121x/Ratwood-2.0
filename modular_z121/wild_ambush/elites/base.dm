// 与毒蛇共用原生伏击的 GiveTarget、追击、仇恨与脱战流程。
/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite
	pixel_x = -16
	flip_on_death = FALSE
	ai_controller = null
	aggressive = TRUE
	faction = list("z121_elite")
	aggro_vision_range = 9
	minimum_distance = 1
	retreat_distance = null
	deaggroprob = 0
	wander = FALSE
	food_type = null
	pooptype = null
	obj_damage = 0
	defprob = 40
	rapid_melee = 4
	var/attack_interval = 2 SECONDS
	var/next_attack = 0
	var/active_action = 0
	var/action_serial = 0
	var/action_pose
	var/list/attack_warnings
	var/harvest_locked = FALSE

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/ready_to_act()
	return !QDELETED(src) && stat == CONSCIOUS && can_act && !binded && !incapacitated() && !IsKnockdown() && isturf(loc)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/can_reposition()
	return (mobility_flags & MOBILITY_MOVE) && !buckled && !is_move_blocked_by_grab() && !has_status_effect(STATUS_EFFECT_IMMOBILIZED)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/begin_action()
	if(active_action || swinging || !ready_to_act())
		return 0
	active_action = ++action_serial
	walk(src, 0)
	return active_action

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/action_valid(token)
	return token && active_action == token && ready_to_act()

// 姿势随技能阶段切换，单帧贴图也能保持到前摇或恢复期结束。
/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/set_action_pose(token, pose)
	if(!token || token != active_action || pose == action_pose)
		return
	action_pose = pose
	if(!QDELETED(src) && stat != DEAD)
		update_action_pose()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/update_action_pose()
	icon_state = action_pose ? action_pose : icon_living

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/end_action(token)
	if(!token || token != active_action)
		return
	set_action_pose(token, null)
	active_action = 0
	QDEL_LIST(attack_warnings)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/LoseTarget()
	end_action(active_action)
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/on_enemy_destroyed(datum/source)
	// 在父类清空目标前启动伏击脱战计时。
	if(source == target)
		LoseTarget()
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/PickTarget(list/Targets)
	if(active_action && target && (target in Targets))
		return target
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/Destroy()
	end_action(active_action)
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/death(gibbed)
	if(!harvest_locked)
		harvest_locked = TRUE
		lock_harvest()
	end_action(active_action)
	walk(src, 0)
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/try_special(mob/living/victim)
	return FALSE

// 追击回调比主 AI 更频繁。进入技能射程时及时起手，不必等到已经贴身。
/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/CheckAndAttack()
	if(active_action || swinging || AIStatus != AI_ON || ckey || !ready_to_act())
		return
	if(isliving(target) && isturf(target.loc) && z == target.z && (get_dist(src, target) in 2 to 4))
		if(CanAttack(target) && can_see(src, target, 4) && try_special(target))
			return
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/MoveToTarget(list/possible_targets)
	if(active_action || swinging || !ready_to_act())
		return TRUE
	if(isliving(target) && (target in possible_targets) && isturf(target.loc) && z == target.z && CanAttack(target))
		if(try_special(target))
			GainPatience()
			return TRUE
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/on_melee_start()
	return

// 原生 AI 可能在一次调度中安排多个近战回调。这里只允许一次有效起手。
/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/AttackingTarget()
	if(AIStatus != AI_ON || active_action || swinging || !ready_to_act() || world.time < next_attack)
		return FALSE
	if(QDELETED(target) || !isliving(target) || !isturf(target.loc) || !Adjacent(target) || !CanAttack(target))
		return FALSE
	next_attack = world.time + attack_interval
	walk(src, 0)
	on_melee_start()
	return ..()
