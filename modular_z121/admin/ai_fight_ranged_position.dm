// 起手只影响选路，不向预警图添加假想的弹道。每个观察者各自消费本次提示。
/datum/z121_ranged_contact
	var/route_checked_at
	var/cover_checked_at
	var/rest_cover_checked_at
	var/cover_retry_at

/datum/z121_ai_fight
	var/list/ranged_cover_path
	var/datum/weakref/ranged_cover_source
	var/turf/ranged_cover_from
	var/turf/ranged_cover_target
	var/turf/ranged_cover_origin
	var/ranged_cover_cue
	var/ranged_cover_revision
	var/ranged_cover_control
	var/ranged_search_at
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
	ranged_cover_revision = null
	ranged_cover_control = null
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
/datum/z121_ai_fight/proc/ranged_step_safe(turf/from, turf/tile, list/visible, list/impacts, datum/intent/hold_lane, cover_reach = 0, datum/intent/longest)
	if(!clear_chase_step(from, tile, visible) || steps_into_swing(from, tile) || step_exposure(from, tile, impacts) >= 12)
		return FALSE
	if(hold_lane && !attack_lane_clear(tile, enemy.loc, hold_lane))
		return FALSE
	if(cover_reach && ranged_cover_enters_melee(from, tile, cover_reach, longest))
		return FALSE
	if(ISDIAGONALDIR(get_dir(from, tile)))
		for(var/turf/via in list(locate(from.x, tile.y, tile.z), locate(tile.x, from.y, tile.z)))
			if(!clear_chase_step(from, via, visible) || steps_into_swing(from, via) || group_exposure(via) >= 12)
				return FALSE
			if(cover_reach && (ranged_cover_enters_melee(from, via, cover_reach, longest) || ranged_cover_enters_melee(via, tile, cover_reach, longest)))
				return FALSE
	return TRUE

// 预判的射线不能换来确定的近战威胁。即使已被一人压制，也不向另一人的攻击线内转移。
/datum/z121_ai_fight/proc/ranged_cover_enters_melee(turf/from, turf/tile, reach, datum/intent/longest)
	if(!targeting_disabled() && get_dist(enemy, tile) <= reach)
		var/covered = longest ? attack_lane_clear(enemy.loc, tile, longest, enemy, fighter) : enemy.loc.Adjacent(tile, fighter)
		if(covered && (get_dist(enemy, tile) < get_dist(enemy, from) || !(longest ? attack_lane_clear(enemy.loc, from, longest, enemy, fighter) : enemy.loc.Adjacent(from, fighter))))
			return TRUE
	if(has_secondary_threat())
		for(var/datum/z121_fight_foe/entry as anything in visible_threats)
			if(entry != primary_foe && entry.covers(src, tile) && !entry.covers(src, from))
				return TRUE
	return FALSE

// 只在起手或来弹仍有效的时间内寻找真正挡住射线的掩体。无掩体时普通接近仍只试一次侧切。
/datum/z121_ai_fight/proc/ranged_shelter_route(mob/living/shooter, list/contacts, list/visible, list/impacts, datum/intent/hold_lane, cover_only)
	var/datum/z121_ranged_contact/contact = contacts[shooter]
	if(!contact || world.time < contact.cover_retry_at || (cover_only ? isnull(contact.last_threat_at) : isnull(contact.cue_at)))
		return
	// 回气抢先撤离和常规回气可能在同一拍依次询问。对同一射手只展开一次，仍可单独核实是否已在掩体内。
	if(cover_only)
		if(contact.rest_cover_checked_at == world.time)
			return
		contact.rest_cover_checked_at = world.time
	var/deadline = cover_only ? contact.last_threat_at + 1 SECONDS : contact.cue_at + 1.5 SECONDS - world.tick_lag
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/exposed = ranged_exposure(origin, contacts, visible)
	if(!exposed || ranged_sheltered(origin, shooter, contact, visible))
		return
	var/reach = max(1, visible_enemy_reach())
	var/datum/intent/longest = rest_longest_intent(reach)
	var/datum/path_minheap/frontier = new
	var/datum/PathNode/start = new(origin, null, max(world.time, movement_ready_at()), 0, 0)
	frontier.Insert(start)
	var/list/earliest = list()
	earliest[origin] = start.g
	var/datum/PathNode/best_from
	var/turf/best_cover
	var/best_score = -INFINITY
	while(length(frontier.L))
		var/datum/PathNode/node = frontier.Pop()
		if(node.g > deadline)
			break
		if(node.g != earliest[node.source])
			continue
		if(!retreat_search_available())
			if(!best_cover)
				contact.cover_retry_at = world.time + 0.3 SECONDS
			break
		for(var/direction in (node == start ? GLOB.alldirs : GLOB.cardinals))
			var/turf/tile = get_step(node.source, direction)
			if(!tile || tile == target || (!isnull(earliest[tile]) && earliest[tile] <= node.g))
				continue
			if(!chase_tile_visible(tile, visible) || !rest_walk_edge(node.source, tile) || !ranged_step_safe(node.source, tile, visible, impacts, null, reach, longest))
				continue
			var/new_exposure = ranged_exposure(tile, contacts, visible)
			if(new_exposure > exposed)
				continue
			if(new_exposure < exposed && ranged_sheltered(tile, shooter, contact, visible))
				var/score = (exposed - new_exposure) * 16 - step_exposure(node.source, tile, impacts) - node.nodes_traversed
				if(hold_lane && attack_lane_clear(tile, target, hold_lane))
					score += 6
				if(score > best_score)
					best_score = score
					best_from = node
					best_cover = tile
					if(!new_exposure)
						deadline = node.g
				continue
			var/ready = node.g + angle_interval(node.source, tile)
			if(ready > deadline || (!isnull(earliest[tile]) && earliest[tile] <= ready))
				continue
			earliest[tile] = ready
			var/datum/PathNode/next = new(tile, node, ready, 0, node.nodes_traversed + 1)
			frontier.Insert(next)
	if(!best_cover)
		return
	var/list/route = list(best_cover)
	while(best_from != start)
		route.Insert(1, best_from.source)
		best_from = best_from.prevNode
	return route

// 每次交回原生移动前，复核余下各边和掩体是否仍能赶上。射手已放箭则交给实际弹道预警。
/datum/z121_ai_fight/proc/ranged_shelter_valid(list/route, mob/living/shooter, list/contacts, list/visible, list/impacts)
	var/datum/z121_ranged_contact/contact = contacts[shooter]
	var/turf/from = fighter.loc
	if(isnull(contact?.cue_at) || !(get_dir(shooter, from) & shooter.dir) || ranged_sheltered(from, shooter, contact, visible))
		return FALSE
	var/ready = max(world.time, movement_ready_at())
	var/exposed = ranged_exposure(from, contacts, visible)
	var/reach = max(1, visible_enemy_reach())
	var/datum/intent/longest = rest_longest_intent(reach)
	for(var/turf/tile as anything in route)
		if(ready >= contact.cue_at + 1.5 SECONDS || !chase_tile_visible(tile, visible) || !rest_walk_edge(from, tile) || !ranged_step_safe(from, tile, visible, impacts, null, reach, longest))
			return FALSE
		var/shots = ranged_exposure(tile, contacts, visible)
		if(shots > exposed)
			return FALSE
		if(tile == route[length(route)])
			return shots < exposed && ranged_sheltered(tile, shooter, contact, visible)
		ready += angle_interval(from, tile)
		from = tile
	return FALSE

// 普通切入不保存路线，不为侧移放宽拉距、近战或退路限制。
/datum/z121_ai_fight/proc/ranged_approach_side(mob/living/shooter, list/contacts, list/visible, list/impacts, distance)
	var/turf/origin = fighter.loc
	var/exposed = ranged_exposure(origin, contacts, visible)
	var/turf/best
	var/best_score = 0
	for(var/direction in GLOB.alldirs)
		if(direction == get_dir(origin, shooter))
			continue
		var/turf/tile = get_step(origin, direction)
		if(!tile || tile == last_footwork_origin || tile == enemy.loc || get_dist(tile, enemy) > distance || !ranged_step_safe(origin, tile, visible, impacts, null))
			continue
		var/shots = ranged_exposure(tile, contacts, visible)
		if(shots > exposed)
			continue
		var/score = 5 + (distance - get_dist(tile, enemy)) * 8 + (exposed - shots) * 16 - step_exposure(origin, tile, impacts)
		if(score > best_score)
			best_score = score
			best = tile
	return best

// 进阶陪练保留原有三步试算，完整决策仅为掩体扩展搜索。
/datum/z121_ai_fight/proc/ranged_entry_route(mob/living/shooter, list/contacts, list/visible, list/impacts, datum/intent/hold_lane, cover_only = FALSE)
	if(uses_full_rest_tactics())
		return ranged_shelter_route(shooter, contacts, visible, impacts, hold_lane, cover_only)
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

// 实际来招先处理。有明确的掩体才在拾取、换装和常规选招前走，不提前启动追击或消耗侧切机会。
/datum/z121_ai_fight/proc/try_priority_cover(reserve)
	if(!length(ranged_memory) || !uses_full_rest_tactics() || recovering_stamina || is_searching() || pressed_intent || attack_unresolved() || special_pending() || evading || moving || fighter.doing)
		return FALSE
	return try_ranged_approach(get_dist(fighter, enemy), reserve, TRUE)

/datum/z121_ai_fight/proc/try_ranged_approach(distance, reserve, priority_cover = FALSE)
	if(!length(ranged_memory) || !ranged_proactive() || recovering_stamina || is_searching() || (!priority_cover && world.time < movement_ready_at()) || !can_spend_stamina(0, reserve))
		return FALSE
	if(priority_cover && !fighter.a_intent)
		// 失械时没有可用招式仍能撤离，不给追击和近战选招放宽条件。
		if(!can_walk_for_combat() || enemy_attack_pending() || releasing || warned_turfs[fighter.loc] || world.time < special_recovery_until || fighter.resting || !(fighter.mobility_flags & MOBILITY_STAND) || fighter.incapacitated() || fighter.restrained() || fighter.confused || fighter.pulledby || fighter.pulling)
			return FALSE
	else if(!chase_available())
		return FALSE
	var/list/contacts = ranged_contacts()
	if(!length(contacts))
		ranged_cover_path = null
		return FALSE
	var/turf/origin = fighter.loc
	var/list/visible = turn_view()
	var/mob/living/shooter = ranged_cover_source?.resolve()
	var/datum/z121_ranged_contact/contact = shooter ? contacts[shooter] : null
	var/list/route = ranged_cover_path
	ranged_cover_path = null
	var/datum/intent/hold_lane = fighter.a_intent ? spacing_attack_intent(visible_enemy_reach()) : null
	if(!hold_lane || !attack_lane_clear(origin, enemy.loc, hold_lane))
		hold_lane = null
	var/list/impacts = possible_weapon_impacts()
	var/dynamic_cover = uses_full_rest_tactics()
	var/sidestep = FALSE
	if(length(route) && (!contact || contact.cue_at != ranged_cover_cue || origin != ranged_cover_origin || (dynamic_cover && (vision_revision != ranged_cover_revision || control_revision != ranged_cover_control))))
		route = null
	if(length(route) && (shooter.loc != ranged_cover_from || enemy.loc != ranged_cover_target || !(dynamic_cover ? ranged_shelter_valid(route, shooter, contacts, visible, impacts) : ranged_sheltered(route[length(route)], shooter, contact, visible))))
		ranged_count("接近掩体路线失效")
		route = null
		if(dynamic_cover && ranged_search_at != world.time && (get_dir(shooter, origin) & shooter.dir))
			ranged_search_at = world.time
			route = ranged_entry_route(shooter, contacts, visible, impacts, hold_lane)
		if(length(route))
			ranged_cover_from = shooter.loc
			ranged_cover_target = enemy.loc
	if(!length(route))
		shooter = null
		for(var/mob/living/source as anything in contacts)
			var/datum/z121_ranged_contact/seen = contacts[source]
			if(isnull(seen.cue_at) || seen.cue_at == seen.route_checked_at || (priority_cover && seen.cue_at == seen.cover_checked_at) || world.time < seen.cover_retry_at || (!isnull(seen.adjusted_at) && seen.cue_at < seen.adjusted_at + 1 SECONDS))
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
		if(!dynamic_cover || contact.cover_checked_at != contact.cue_at)
			if(dynamic_cover)
				if(ranged_search_at == world.time)
					return FALSE
				ranged_search_at = world.time
			route = ranged_entry_route(shooter, contacts, visible, impacts, hold_lane)
			if(world.time < contact.cover_retry_at)
				return FALSE
			if(dynamic_cover)
				contact.cover_checked_at = contact.cue_at
		if(!length(route) && dynamic_cover)
			if(priority_cover)
				return FALSE
			var/turf/side = hold_lane ? null : ranged_approach_side(shooter, contacts, visible, impacts, distance)
			if(side)
				route = list(side)
				sidestep = TRUE
		contact.route_checked_at = contact.cue_at
		if(!length(route))
			return FALSE
		ranged_cover_source = WEAKREF(shooter)
		ranged_cover_from = shooter.loc
		ranged_cover_target = enemy.loc
		ranged_cover_cue = contact.cue_at
		ranged_cover_revision = vision_revision
		ranged_cover_control = control_revision
		if(!sidestep && ranged_sheltered(route[length(route)], shooter, contact, visible))
			ranged_count("接近找到掩体")
	var/turf/step = route[1]
	var/seeking_cover = dynamic_cover && !sidestep
	if(priority_cover && !seeking_cover)
		return FALSE
	if((!seeking_cover && get_dist(step, enemy) > distance) || !ranged_step_safe(origin, step, visible, impacts, seeking_cover ? null : hold_lane))
		return FALSE
	if(priority_cover && world.time < movement_ready_at())
		ranged_cover_origin = origin
		ranged_cover_path = route
		move_requested = TRUE
		return TRUE
	var/covered = ranged_sheltered(step, shooter, contact, visible)
	var/turf/target = ranged_cover_target
	var/first = isnull(contact.adjusted_at) || contact.adjusted_at < contact.cue_at
	if(!switch_to_walk() || !validate() || fighter.loc != origin || enemy.loc != target || !group_can_see(shooter) || shooter.loc != ranged_cover_from || contact.cue_at != ranged_cover_cue || evading || warned_turfs[origin] || (dynamic_cover && (ranged_cover_revision != vision_revision || ranged_cover_control != control_revision)))
		return step_consumed_turn(origin)
	if(!move_one(step, purpose = seeking_cover ? "远程掩体" : "远程切入") || QDELETED(src))
		return step_consumed_turn(origin)
	if(first)
		contact.adjusted_at = world.time
		ranged_count("起手变向")
		ranged_event("起手变向", "[contact.kind]·距离 [distance] → [get_dist(fighter, target)]")
	if(fighter.loc == step && covered)
		ranged_count("接近抵达掩体")
	else if(fighter.loc == step && length(route) > 1 && !is_searching() && ranged_cover_revision == vision_revision && ranged_cover_control == control_revision && ranged_cover_cue == contact.cue_at && enemy?.loc == target && shooter?.loc == ranged_cover_from)
		ranged_cover_origin = step
		ranged_cover_path = route.Copy(2)
		if(dynamic_cover)
			move_requested = TRUE
	path = null
	repath_at = 0
	blocked_since = null
	if(!is_searching() && !seeking_cover)
		resume_approach()
	return TRUE
