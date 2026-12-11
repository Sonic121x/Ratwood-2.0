/datum/z121_ai_fight
	var/pre_chase_intent
	var/chase_direction
	var/chase_steps = 0
	var/next_chase_at = 0

/datum/z121_ai_fight/proc/stop_short_chase()
	if(isnull(pre_chase_intent))
		return
	var/previous = pre_chase_intent
	pre_chase_intent = null
	chase_direction = null
	chase_steps = 0
	next_chase_at = world.time + 1 SECONDS
	if(!QDELETED(fighter) && fighter.m_intent == MOVE_INTENT_RUN && !fighter.get_buckled_animal_mount())
		fighter.toggle_rogmove_intent(previous, TRUE)

/datum/z121_ai_fight/proc/safe_chase_surface(turf/tile)
	if(tile.GetComponent(/datum/component/wet_floor))
		return FALSE
	// 离开深水还要支付游泳耐力；有桥面或能悬浮时照常追步。
	var/turf/open/water/water = tile
	return !istype(water) || !water.swim_skill || water.platform_atom_count || fighter.is_floor_hazard_immune()

// 同一方向连续两步才算后撤。只沿正交直线追到能有效出手的位置，
// 遇到拐弯、旁人或预警就交还普通寻路，不以奔跑碰撞触发冲撞。
/datum/z121_ai_fight/proc/short_chase_destination()
	if(!enemy.client || straight_steps < 2 || isnull(observed_step_at) || world.time - observed_step_at > max(0.5 SECONDS, observed_step_interval * 1.5))
		return
	if(!(observed_step_dir in GLOB.cardinals) || fighter.dir != observed_step_dir || (chase_direction && chase_direction != observed_step_dir))
		return
	if(enemy.atkswinging || enemy.is_swinging() || pressed_intent || releasing || evading || warned_turfs[fighter.loc] || world.time < special_recovery_until)
		return
	if(!fighter.a_intent || !can_walk_for_combat() || fighter.resting || !(fighter.mobility_flags & MOBILITY_STAND) || fighter.incapacitated() || fighter.restrained() || fighter.confused || fighter.pulledby || fighter.pulling || fighter.doing)
		return
	if(HAS_TRAIT(fighter, TRAIT_NORUN) || fighter.legcuffed || !fighter.check_armor_skill() || recovering_stamina)
		return
	// carbon/Move 每跑一格调用 stamina_add(2)，过热会提高开销；每一步都重新核对防御储备。
	var/step_energy = fighter.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX ? 3 : 2
	if(!can_spend_stamina(2, defense_reserve(0)) || fighter.energy <= 0)
		return
	if(fighter.energy <= step_energy && !HAS_TRAIT(fighter, TRAIT_INFINITE_ENERGY) && !HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return
	var/turf/tile = get_turf(fighter)
	var/turf/target = get_turf(enemy)
	var/distance = get_dist(tile, target)
	var/desired = fighter.a_intent.effective_range_type == EFF_RANGE_ABOVE ? fighter.a_intent.reach : weapon_spacing()
	if(distance <= desired || !safe_chase_surface(tile))
		return
	var/turf/first_step
	var/list/visible = view(player.view, fighter)
	while(distance > desired)
		var/turf/next = get_step(tile, observed_step_dir)
		if(!next || next == target || get_dist(next, target) != distance - 1)
			return
		if(!(next in visible) || !z121_in_view_cone(fighter, next) || (fighter.lighting_alpha && get_dist(fighter, next) > fighter.see_in_dark && next.get_lumcount() <= 0))
			return
		if(!tile.z121_fight_path_step(fighter, next, null) || !safe_chase_surface(next) || (locate(/mob/living) in next))
			return
		if(!first_step)
			first_step = next
		tile = next
		distance--
	return attack_lane_clear(tile, target, fighter.a_intent) ? first_step : null

/datum/z121_ai_fight/proc/check_short_chase()
	if(!isnull(pre_chase_intent) && (fighter.m_intent != MOVE_INTENT_RUN || !short_chase_destination()))
		stop_short_chase()

/datum/z121_ai_fight/proc/try_chase_step()
	if(world.time < next_chase_at || world.time < player.move_delay)
		return FALSE
	var/turf/step = short_chase_destination()
	if(!step)
		stop_short_chase()
		return FALSE
	if(isnull(pre_chase_intent))
		if(fighter.m_intent == MOVE_INTENT_RUN)
			return FALSE
		var/previous = fighter.m_intent
		fighter.toggle_rogmove_intent(MOVE_INTENT_RUN, TRUE)
		if(fighter.m_intent != MOVE_INTENT_RUN)
			return FALSE
		pre_chase_intent = previous
		chase_direction = observed_step_dir
	if(fighter.m_intent != MOVE_INTENT_RUN || !move_one(step))
		stop_short_chase()
		return FALSE
	path = null
	repath_at = 0
	blocked_since = null
	if(++chase_steps >= 3 || fighter.loc != step)
		stop_short_chase()
	else
		check_short_chase()
	return TRUE
