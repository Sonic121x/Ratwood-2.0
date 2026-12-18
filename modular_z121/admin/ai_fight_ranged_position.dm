// 起手只影响选路，不向预警图添加假想的弹道。每个观察者各自消费本次提示。
/datum/z121_ranged_contact
	var/route_checked_at

/datum/z121_ai_fight
	var/list/ranged_cover_path
	var/datum/weakref/ranged_cover_source
	var/turf/ranged_cover_from
	var/turf/ranged_cover_target
	var/turf/ranged_cover_origin
	var/ranged_cover_cue
	var/datum/weakref/ranged_rush_enemy
	var/ranged_rush_at
	var/ranged_rush_release

/datum/z121_ai_fight/proc/clear_ranged_approach()
	ranged_cover_path = null
	ranged_cover_source = null
	ranged_cover_from = null
	ranged_cover_target = null
	ranged_cover_origin = null
	ranged_cover_cue = null
	ranged_rush_enemy = null
	ranged_rush_at = null
	ranged_rush_release = null

// 只用实际见过的弹体类型和当前看得到的建筑。没有样本时保守地放行桌面、栏杆，
// 也不假设角色会挡下下一发。实际来弹另外按当时的速度、方向和覆盖处理。
/datum/z121_ai_fight/proc/ranged_sheltered(turf/tile, mob/living/shooter, datum/z121_ranged_contact/contact, list/visible)
	var/turf/from = shooter.loc
	if(get_dist(from, tile) < 2)
		return FALSE
	var/obj/projectile/template = contact.projectile_type
	var/flags = template ? initial(template.pass_flags) : (PASSTABLE | PASSGRILLE)
	var/splash = 0
	if(ispath(template, /obj/projectile/magic/aoe/fireball/rogue))
		var/obj/projectile/magic/aoe/fireball/rogue/fireball = template
		splash = initial(fireball.arcyne_aoe_radius)
	else if(ispath(template, /obj/projectile/magic/aoe/fireball))
		var/obj/projectile/magic/aoe/fireball/blast = template
		splash = max(0, initial(blast.exp_light), initial(blast.exp_heavy), initial(blast.exp_fire))
	else if(ispath(template, /obj/projectile/magic/ice_burst))
		var/obj/projectile/magic/ice_burst/ice = template
		splash = initial(ice.aoe_radius)
	else if(ispath(template, /obj/projectile/magic/zizo_orb))
		splash = 2
	else if(ispath(template, /obj/projectile/magic/acidsplash) || ispath(template, /obj/projectile/bullet/reusable/heavy_bolt/lux))
		splash = 1
	var/lich_bolt = ispath(template, /obj/projectile/magic/arcane_barrage/z121_lich)
	for(var/turf/part in get_line(from, tile))
		if(part == from)
			continue
		if(part == tile || !spell_tile_visible(part, visible))
			break
		var/turf/impact = ranged_barrier(flags, from, part, visible, shooter, lich_bolt)
		if(impact)
			return get_dist(impact, tile) > splash
		from = part
	return FALSE

/datum/z121_ai_fight/proc/ranged_exposure(turf/tile, list/contacts, list/visible)
	var/exposed = 0
	for(var/mob/living/shooter as anything in contacts)
		if(!ranged_sheltered(tile, shooter, contacts[shooter], visible))
			exposed++
	return exposed

// 只认同一目标亲眼见到的释放。本次射击后的短跑仍由原有追击预算和落点检查批准。
/datum/z121_ai_fight/proc/ranged_rush_window(list/shooters)
	if(!length(shooters) || is_searching() || recovering_stamina)
		return
	var/datum/z121_ranged_contact/contact = shooters[enemy]
	if(!isnull(contact?.released_at) && world.time < contact.released_at + 0.8 SECONDS && (isnull(contact.cue_at) || contact.cue_at <= contact.released_at))
		return contact

/datum/z121_ai_fight/proc/note_ranged_rush(mob/living/target, released)
	if(is_searching() || enemy != target || recovering_stamina)
		return
	if(ranged_rush_enemy?.resolve() != target || ranged_rush_release != released)
		ranged_rush_enemy = WEAKREF(target)
		ranged_rush_release = released
		ranged_rush_at = world.time
		ranged_count("发射后突进")
		ranged_event("突进", "确认出手后短跑接近")
	ranged_count("突进短跑格数")
	// move_one 在返回前就会取样贴身，第一步直接抵达时在此补记。
	if(!isnull(contact_at))
		ranged_contact_reached()

/datum/z121_ai_fight/proc/ranged_contact_reached()
	if(isnull(ranged_rush_at))
		return
	if(ranged_rush_enemy?.resolve() == enemy && !recovering_stamina && world.time <= ranged_rush_at + 3 SECONDS)
		ranged_count("突进后贴身")
		ranged_count("突进至贴身累计秒数", z121_dummy_record_seconds(world.time - ranged_rush_at))
		ranged_event("突进贴身", "耗时 [z121_dummy_record_seconds(world.time - ranged_rush_at)] 秒")
	// 第二、三步的落点会先触发 sample_contact，再调用 note_ranged_rush。
	// 只关闭计时，保留本轮发射标记，避免把最后一步重复计为新突进。
	ranged_rush_at = null

// 保留近战攻击线。斜向一步有两个可能的正交子步，不能借斜切穿过危险或进入夹击。
/datum/z121_ai_fight/proc/ranged_step_safe(turf/from, turf/tile, list/visible, list/impacts, datum/intent/hold_lane)
	if(!clear_chase_step(from, tile, visible) || steps_into_swing(from, tile) || step_exposure(from, tile, impacts) >= 12)
		return FALSE
	if(hold_lane && !attack_lane_clear(tile, enemy.loc, hold_lane))
		return FALSE
	if(ISDIAGONALDIR(get_dir(from, tile)))
		for(var/turf/via in list(locate(from.x, tile.y, tile.z), locate(tile.x, from.y, tile.z)))
			if(!clear_chase_step(from, via, visible) || steps_into_swing(from, via) || group_exposure(via) >= 12)
				return FALSE
	return TRUE

// 三步内优先选可继续接近的掩体。首步可侧移，后续只沿接近方向移动；
// 空旷地仅比较一次侧切，绝不为等对方出手而停在原地。
/datum/z121_ai_fight/proc/ranged_entry_route(mob/living/shooter, list/contacts, list/visible, list/impacts, datum/intent/hold_lane, cover_only = FALSE)
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/distance = get_dist(origin, target)
	var/exposed = ranged_exposure(origin, contacts, visible)
	var/origin_risk = cover_only ? group_exposure(origin) : 0
	var/list/routes = list()
	routes[origin] = list()
	var/list/best
	var/best_score = 0
	for(var/index = 1, index <= length(routes), index++)
		if(index > 1 && TICK_CHECK)
			break
		var/turf/from = routes[index]
		var/list/route = routes[from]
		if(length(route) >= 3)
			break
		var/toward = get_dir(from, target)
		for(var/direction in (from == origin ? GLOB.alldirs : GLOB.cardinals))
			if(!cover_only && from != origin && !(direction & toward))
				continue
			var/turf/tile = get_step(from, direction)
			if(!tile || routes[tile] || tile == target || (!cover_only && get_dist(tile, target) > distance) || (from == origin && tile == last_footwork_origin))
				continue
			if(cover_only && (!rest_walk_edge(from, tile) || group_exposure(tile) > origin_risk))
				continue
			if(!ranged_step_safe(from, tile, visible, impacts, hold_lane))
				continue
			var/new_exposure = ranged_exposure(tile, contacts, visible)
			if(new_exposure > exposed)
				continue
			var/list/next = route + tile
			routes[tile] = next
			var/sheltered = new_exposure < exposed && ranged_sheltered(tile, shooter, contacts[shooter], visible)
			if(!sheltered && (cover_only || from != origin || hold_lane || direction == get_dir(origin, shooter)))
				continue
			var/score = (sheltered ? 80 : 12) + (exposed - new_exposure) * 16 + (distance - get_dist(tile, target)) * 8
			score -= length(next) * 7 + step_exposure(from, tile, impacts)
			if(score > best_score)
				best_score = score
				best = next
	return best

/datum/z121_ai_fight/proc/try_ranged_approach(distance, reserve)
	if(!length(ranged_memory) || !ranged_proactive() || recovering_stamina || is_searching() || world.time < movement_ready_at() || !chase_available() || !can_spend_stamina(0, reserve))
		return FALSE
	var/list/contacts = ranged_contacts()
	if(!length(contacts))
		return FALSE
	var/turf/origin = fighter.loc
	var/list/visible = turn_view()
	var/mob/living/shooter = ranged_cover_source?.resolve()
	var/datum/z121_ranged_contact/contact = shooter ? contacts[shooter] : null
	var/list/route = ranged_cover_path
	ranged_cover_path = null
	var/datum/intent/hold_lane = spacing_attack_intent(visible_enemy_reach())
	if(!hold_lane || !attack_lane_clear(origin, enemy.loc, hold_lane))
		hold_lane = null
	var/list/impacts = possible_weapon_impacts()
	if(length(route) && (!contact || contact.cue_at != ranged_cover_cue || shooter.loc != ranged_cover_from || enemy.loc != ranged_cover_target || origin != ranged_cover_origin))
		route = null
	if(length(route) && !ranged_sheltered(route[length(route)], shooter, contact, visible))
		ranged_count("接近掩体路线失效")
		route = null
	if(!length(route))
		shooter = null
		for(var/mob/living/source as anything in contacts)
			var/datum/z121_ranged_contact/seen = contacts[source]
			if(isnull(seen.cue_at) || seen.cue_at == seen.route_checked_at || (!isnull(seen.adjusted_at) && seen.cue_at < seen.adjusted_at + 1 SECONDS))
				continue
			if(!(get_dir(source, origin) & source.dir) || get_dist(source, origin) <= 1 || ranged_sheltered(origin, source, seen, visible))
				continue
			if(!shooter || source == enemy || seen.cue_at > contact.cue_at)
				shooter = source
				contact = seen
				if(source == enemy)
					break
		if(!shooter)
			return FALSE
		contact.route_checked_at = contact.cue_at
		route = ranged_entry_route(shooter, contacts, visible, impacts, hold_lane)
		if(!length(route))
			return FALSE
		ranged_cover_source = WEAKREF(shooter)
		ranged_cover_from = shooter.loc
		ranged_cover_target = enemy.loc
		ranged_cover_cue = contact.cue_at
		if(ranged_sheltered(route[length(route)], shooter, contact, visible))
			ranged_count("接近找到掩体")
	var/turf/step = route[1]
	if(get_dist(step, enemy) > distance || !ranged_step_safe(origin, step, visible, impacts, hold_lane))
		return FALSE
	var/covered = ranged_sheltered(step, shooter, contact, visible)
	var/turf/target = ranged_cover_target
	var/first = isnull(contact.adjusted_at) || contact.adjusted_at < contact.cue_at
	if(!switch_to_walk() || !validate() || fighter.loc != origin || enemy.loc != target || !group_can_see(shooter) || shooter.loc != ranged_cover_from || contact.cue_at != ranged_cover_cue || evading || warned_turfs[origin])
		return step_consumed_turn(origin)
	if(!move_one(step, purpose = "远程切入") || QDELETED(src))
		return step_consumed_turn(origin)
	if(first)
		contact.adjusted_at = world.time
		ranged_count("起手变向")
		ranged_event("起手变向", "[contact.kind]·距离 [distance] → [get_dist(fighter, target)]")
	if(fighter.loc == step && covered)
		ranged_count("接近抵达掩体")
	else if(fighter.loc == step && length(route) > 1 && !is_searching())
		ranged_cover_origin = step
		ranged_cover_path = route.Copy(2)
	path = null
	repath_at = 0
	blocked_since = null
	if(!is_searching())
		resume_approach()
	return TRUE
