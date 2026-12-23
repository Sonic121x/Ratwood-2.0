// 星域的公开图案和亲自收到的留影、暗星提示是两种证据。
// 不读取施法者的充能、留影名单或运行中的法术计时器。
/datum/z121_seen_star
	var/turf/center
	var/radius
	var/kind
	var/label
	var/last_seen
	var/notice_until
	var/initial_health
	var/datum/weakref/owner_mind
	var/inside = FALSE

/datum/z121_ai_fight
	var/list/seen_stars
	var/list/ink_options
	var/datum/weakref/field_goal
	var/turf/benefit_tile
	var/benefit_name
	var/benefit_until
	var/turf/benefit_from
	var/benefit_retry = 0

/datum/z121_ai_fight/proc/star_notice(obj/effect/temp_visual/z121_star_field/field)
	if(finishing || !pilot_can_act() || !has_control(FALSE) || fighter.stat)
		return
	var/datum/z121_seen_star/star = new
	star.notice_until = world.time + initial(field.duration)
	star.initial_health = fighter.health
	if(fighter.mind)
		star.owner_mind = WEAKREF(fighter.mind)
	LAZYSET(seen_stars, WEAKREF(field), star)
	if(istype(field, /obj/effect/temp_visual/z121_star_field/collapse))
		queue_warning_scan()

/datum/z121_ai_fight/proc/forget_field_options(reason)
	if(reason && field_goal)
		spell_event(benefit_name, "放弃取用", reason)
	field_goal = null
	benefit_tile = null
	benefit_name = null
	benefit_from = null
	benefit_until = null

/datum/z121_ai_fight/proc/clear_spell_fields()
	forget_field_options()
	ink_options = null
	seen_stars = null
	benefit_retry = 0

/datum/z121_ai_fight/proc/known_star_ward(turf/tile)
	if(tile)
		for(var/datum/weakref/key as anything in seen_stars)
			var/datum/z121_seen_star/star = seen_stars[key]
			if(star.kind == "ward" && star.center.z == tile.z && get_dist(star.center, tile) <= star.radius && world.time <= star.last_seen + 2 SECONDS)
				return TRUE
	return FALSE

/datum/z121_ai_fight/proc/observe_spell_fields(list/visible, list/fields, list/inks, rear_check)
	if(!rear_check)
		ink_options = null
	if(!dummy_level?.basic)
		for(var/obj/effect/ink_trail/ink as anything in inks)
			if(spell_visible(ink, visible) && ink_benefit(ink))
				LAZYSET(ink_options, ink.loc, ink)
	for(var/obj/effect/temp_visual/z121_star_field/field as anything in fields)
		if(!spell_visible(field, visible))
			continue
		var/datum/weakref/key = WEAKREF(field)
		var/datum/z121_seen_star/star = seen_stars?[key]
		if(!star)
			star = new
			LAZYSET(seen_stars, key, star)
		if(!star.center)
			star.center = field.loc
			star.radius = field.radius
			star.label = initial(field.name)
			if(istype(field, /obj/effect/temp_visual/z121_star_field/ward))
				star.kind = "ward"
			else if(istype(field, /obj/effect/temp_visual/z121_star_field/rewind))
				star.kind = "rewind"
			else if(istype(field, /obj/effect/temp_visual/z121_star_field/collapse))
				star.kind = "collapse"
			else
				star.kind = "chorus"
			spell_event(star.label, "识别星域", star.kind == "chorus" ? "仅合格法术可获得充能" : "看清星域边界")
		star.last_seen = world.time
		if(star.kind == "collapse" && !(fighter.status_flags & GODMODE) && !HAS_TRAIT(fighter, TRAIT_ANTIMAGIC))
			var/obj/effect/temp_visual/z121_star_field/collapse/danger = field
			// 后进入的人没有倒计时提示，始终按紧急危险区处理。
			for(var/turf/tile in RANGE_TURFS(star.radius, star.center))
				note_spell_hazard(danger.collapse_wave, tile, star.notice_until, star.notice_until ? "延迟" : "持续", star.center)
		if(star.kind == "ward")
			var/inside = field.covers(fighter)
			if(inside != star.inside)
				star.inside = inside
				spell_event(star.label, inside ? "进入保护" : "离开一处保护", "按实际位置重评重叠星域")
			if(inside && field_goal == key)
				forget_field_options()
	if(rear_check)
		return
	for(var/datum/weakref/key as anything in seen_stars)
		var/datum/z121_seen_star/star = seen_stars[key]
		// 记忆中的区域仍覆盖脚下，而自己已不受保护时，不能继续依赖这处掩体。
		if(star.kind == "ward" && star.center.z == fighter.z && get_dist(star.center, fighter) <= star.radius && !fighter.z121_in_star_ward())
			seen_stars -= key
			spell_event(star.label, "保护结束", "自身保护已失效，重新判断进攻和站位")
			continue
		if(star.last_seen == world.time || (!star.center && star.notice_until >= world.time))
			continue
		if(star.center && !chase_tile_visible(star.center, visible) && world.time <= max(star.notice_until, star.last_seen + 2 SECONDS))
			continue
		seen_stars -= key
		if(star.kind == "ward")
			spell_event(star.label, "撤销区域估值", "星域消失或观测已过期，重评可用攻击")
	var/obj/effect/ink_trail/selected_ink = ink_options?[benefit_tile]
	if(field_goal && !seen_stars?[field_goal] && selected_ink?.weak_reference != field_goal)
		forget_field_options(benefit_tile && chase_tile_visible(benefit_tile, visible) ? "已消耗、变色或失去收益" : "失去视野")
	else if(field_goal && world.time > benefit_until)
		forget_field_options("路线中断")
		benefit_retry = world.time + 1 SECONDS

// 视野或时间不足以走出整个大圈时，仍可沿安全边向外走，先避开高伤内圈。
// 多个倒计时、机关和火区交叠时让给完整的撤离搜索。
/datum/z121_ai_fight/proc/escape_collapse(turf/origin)
	if(length(spell_threats) != 1 || other_unknown_warnings[origin] || fire_warnings[origin])
		return
	var/datum/z121_spell_sighting/event = spell_threats[1]
	if(event.wave.z121_cover_rule != "collapse" || (!event.field() && event.impact_here <= world.time + world.tick_lag))
		return
	for(var/datum/weakref/key as anything in seen_stars)
		var/datum/z121_seen_star/star = seen_stars[key]
		if(star.kind != "collapse" || star.last_seen != world.time || star.center.z != origin.z)
			continue
		var/obj/effect/temp_visual/z121_star_field/collapse/field = key.resolve()
		if(field?.collapse_wave != event.wave)
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/tile = get_step(origin, direction)
			if(!tile || get_dist(tile, star.center) <= get_dist(origin, star.center) || other_unknown_warnings[tile] || fire_warnings[tile] || burning_tiles[tile] || stasis_tiles[tile])
				continue
			var/list/hits = warning_impacts[tile]
			if(length(hits) && (length(hits) > 1 || hits[1] != event.impact_here))
				continue
			if(enters_charge_lane(origin, tile) || !evasion_passage(origin, tile) || !safe_chase_surface(tile) || (!is_searching() && steps_into_swing(origin, tile)))
				continue
			var/overlap = FALSE
			for(var/datum/z121_fight_wave/wave as anything in spell_sightings)
				var/datum/z121_spell_sighting/other = spell_sightings[wave]
				if(other != event && !isnull(other.tiles[tile]))
					overlap = TRUE
					break
			if(overlap)
				continue
			return tile

/datum/z121_ai_fight/proc/received_ink(mode)
	if(finishing || !pilot_can_act() || !has_control(FALSE))
		return
	spell_event("[mode]墨迹", "确认取用", "自身获得或刷新效果")
	forget_field_options()

/datum/z121_ai_fight/proc/field_step_safe(turf/from, turf/tile, list/visible, list/impacts)
	return tile && chase_tile_visible(tile, visible) && !warned_turfs[tile] && !phalanx_front[tile] && rest_walk_edge(from, tile) && group_exposure(tile) < 12 && ranged_step_safe(from, tile, visible, impacts, null)

// 默认视野半径与星域相同。走到第八格后只用固定边界记忆，不追查视野外的施法实例。
/datum/z121_ai_fight/proc/star_goal_value(datum/z121_seen_star/star, need_ward, protected_here)
	if(!star?.center || star.center.z != fighter.z)
		return 0
	if(star.kind == "ward")
		return need_ward && !protected_here && world.time <= star.last_seen + 2 SECONDS ? 12 : 0
	if(star.kind != "rewind" || star.notice_until <= world.time || star.notice_until > world.time + 5 SECONDS || star.initial_health <= fighter.health)
		return 0
	if((star.owner_mind && (!fighter.mind || fighter.mind != star.owner_mind.resolve())) || (!star.owner_mind && fighter.mind) || fighter.is_shapeshift_shell())
		return 0
	return 10

/datum/z121_ai_fight/proc/leaves_ready_echo(turf/origin, turf/step)
	for(var/datum/weakref/key as anything in seen_stars)
		var/datum/z121_seen_star/star = seen_stars[key]
		if(star.kind == "rewind" && star_goal_value(star, FALSE, FALSE) && in_star_echo_range(star.center, origin, star.radius) && !in_star_echo_range(star.center, step, star.radius))
			return TRUE
	return FALSE

// 能从保护侧攻击时不白白走出去。紧急避险、真实破绽和失联搜索另行决策。
/datum/z121_ai_fight/proc/keep_ward_side(turf/origin, turf/step)
	if(!length(seen_stars) || dummy_level?.basic || !can_observe_enemy() || opening_time_left() > 0)
		return FALSE
	if(leaves_ready_echo(origin, step))
		defense_hold_at = world.time
		return TRUE
	if(!known_star_ward(origin) || known_star_ward(step) || !fighter.z121_in_star_ward())
		return FALSE
	var/datum/intent/current = fighter.a_intent
	return current && get_dist(origin, enemy) <= current.reach && attack_lane_clear(origin, enemy.loc, current)

// 每次只提交第一步。下一次决策根据实际可见的颜色、受益人、敌我位置重算。
// 四步外不为地面收益改道，避免在数片相邻墨迹之间来回折返。
/datum/z121_ai_fight/proc/try_field_position(distance, resting = FALSE)
	if(dummy_level?.basic || (!length(ink_options) && !length(seen_stars)) || is_searching() || pressed_intent || attack_unresolved() || fighter.doing || fighter.pulledby || fighter.pulling || evading || warned_turfs[fighter.loc] || world.time < special_recovery_until)
		return FALSE
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/protected_here = known_star_ward(origin) && fighter.z121_in_star_ward()
	var/need_ward = resting || fighter.health < fighter.maxHealth * 0.7 || fighter.stamina > fighter.max_stamina * 0.55
	var/list/goals
	for(var/datum/weakref/key as anything in seen_stars)
		var/datum/z121_seen_star/star = seen_stars[key]
		var/value = star_goal_value(star, need_ward, protected_here)
		if(!value)
			continue
		if(star.kind == "rewind" && in_star_echo_range(star.center, origin, star.radius))
			if(field_goal == key)
				spell_event(star.label, "回到留影范围", "等待实际结算")
				forget_field_options()
			continue
		LAZYSET(goals, key, value)
	if(resting && protected_here && !length(ink_options) && !length(goals) && !has_secondary_threat())
		defense_hold_at = world.time
		note_rest_hold("保护区内回气")
		return TRUE
	if((!length(goals) && !length(ink_options)) || !can_walk_for_combat() || world.time < benefit_retry || world.time < movement_ready_at())
		return FALSE
	if(!resting && hand_ready() && distance <= weapon_spacing() && !spell_direct_protected(enemy) && fighter.health >= fighter.maxHealth * 0.4)
		return FALSE
	var/list/visible = turn_view()
	var/list/impacts = possible_weapon_impacts()
	var/list/steps = list()
	var/list/first = list()
	steps[origin] = 0
	var/turf/best
	var/best_score = 0
	var/datum/weakref/pick
	var/label
	for(var/i = 1, i <= length(steps), i++)
		var/turf/from = steps[i]
		var/cost = steps[from] + 1
		if(cost > 4 || (i > 1 && TICK_CHECK))
			break
		for(var/direction in GLOB.cardinals)
			var/turf/tile = get_step(from, direction)
			if(!tile || !isnull(steps[tile]) || tile == target || tile == benefit_from || !field_step_safe(from, tile, visible, impacts))
				continue
			if((protected_here && need_ward && !known_star_ward(tile)) || leaves_ready_echo(origin, tile))
				continue
			steps[tile] = cost
			first[tile] = first[from] || tile
			var/obj/effect/ink_trail/ink = ink_options?[tile]
			var/value = ink ? ink_benefit(ink) : 0
			var/datum/weakref/key
			var/title
			if(value)
				key = WEAKREF(ink)
				title = "[ink.z121_paint_mode()]墨迹"
			for(var/datum/weakref/candidate as anything in goals)
				var/datum/z121_seen_star/star = seen_stars[candidate]
				if(get_dist(star.center, tile) > star.radius || value >= goals[candidate])
					continue
				if(star.kind == "rewind" && (!in_star_echo_range(star.center, tile, star.radius) || world.time + (cost - 1) * evasion_step_interval(from, direction) >= star.notice_until))
					continue
				key = candidate
				value = goals[candidate]
				title = star.label
			if(!key)
				continue
			var/score = value - cost - max(0, get_dist(tile, target) - distance) - group_exposure(tile) + (field_goal == key ? 1 : 0)
			if(score > best_score)
				best_score = score
				best = tile
				pick = key
				label = title
	if(!best)
		if(field_goal)
			forget_field_options("没有安全且有收益的路径")
			benefit_retry = world.time + 1 SECONDS
		return FALSE
	var/turf/step = first[best]
	var/revision = control_revision
	var/sight = vision_revision
	if(!switch_to_walk())
		return QDELETED(src) || !pilot_can_act() || step_consumed_turn(origin)
	if(!validate() || control_revision != revision || sight != vision_revision || fighter.loc != origin || enemy.loc != target || evading || enemy_attack_pending() || fighter.pulling || fighter.pulledby || react_to_warnings())
		return TRUE
	if(!field_step_safe(origin, step, turn_view(), possible_weapon_impacts()))
		return FALSE
	if(goals?[pick])
		if(!star_goal_value(seen_stars?[pick], resting || fighter.health < fighter.maxHealth * 0.7 || fighter.stamina > fighter.max_stamina * 0.55, known_star_ward(origin)))
			return FALSE
	else
		var/obj/effect/ink_trail/ink = ink_options?[best]
		if(!spell_visible(ink, turn_view()) || ink.weak_reference != pick || ink.loc != best || !ink_benefit(ink))
			return FALSE
	if(field_goal != pick)
		forget_field_options("改选更有收益的区域")
		field_goal = pick
		benefit_name = label
		benefit_until = world.time + 4 SECONDS
		spell_event(label, "争夺增益", "自身受益，预计步行[steps[best]]格")
	benefit_tile = best
	benefit_from = origin
	forget_route()
	if(move_one(step, purpose = "争夺增益") || step_consumed_turn(origin))
		return TRUE
	forget_field_options("移动受阻")
	benefit_retry = world.time + 1 SECONDS
	return FALSE
