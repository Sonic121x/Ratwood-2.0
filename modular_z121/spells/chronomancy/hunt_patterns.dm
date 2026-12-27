/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_pattern(mob/living/L, skill)
	var/list/pattern = list()
	if(!L || !skill)
		return pattern
	var/turf/target_turf = get_turf(L)
	if(!target_turf)
		return pattern
	if(!time_clear(src, target_turf, 10))
		return pattern
	if(skill == "时序撕裂")
		var/turf/tear_center = get_turf(src)
		if(tear_center)
			for(var/tx = tear_center.x - 1, tx <= tear_center.x + 1, tx++)
				for(var/ty = tear_center.y - 1, ty <= tear_center.y + 1, ty++)
					var/turf/tear_turf = locate(tx, ty, tear_center.z)
					if(tear_turf && !tear_turf.density)
						pattern[tear_turf] = 1
	else if(skill == "交错扑杀")
		pattern[target_turf] = (hunt_images && hunt_images.len > 0) ? 2 : 1
	else if(skill == "千刃回响")
		var/turf/echo_center = get_turf(src)
		if(echo_center)
			for(var/tx = echo_center.x - 1, tx <= echo_center.x + 1, tx++)
				for(var/ty = echo_center.y - 1, ty <= echo_center.y + 1, ty++)
					var/turf/echo_self_turf = locate(tx, ty, echo_center.z)
					if(echo_self_turf && !echo_self_turf.density)
						pattern[echo_self_turf] = 1
		if(hunt_images)
			for(var/atom/echo_ref in hunt_images)
				if(!echo_ref)
					continue
				var/turf/echo_turf = get_turf(echo_ref)
				if(!echo_turf)
					continue
				for(var/tx = echo_turf.x - 1, tx <= echo_turf.x + 1, tx++)
					for(var/ty = echo_turf.y - 1, ty <= echo_turf.y + 1, ty++)
						var/turf/echo_blade_turf = locate(tx, ty, echo_turf.z)
						if(echo_blade_turf && !echo_blade_turf.density)
							pattern[echo_blade_turf] = 1
	else if(skill == "针型聚焦" || skill == "土归土")
		var/turf/start = get_turf(src)
		if(start)
			for(var/turf/T in time_ray_turfs(start, target_turf, 7))
				if(!T)
					continue
				if(T.density || !time_clear(src, T, 7))
					break
				pattern[T] = 1
	else if(skill == "引力坍缩")
		for(var/tx = target_turf.x - 2, tx <= target_turf.x + 2, tx++)
			for(var/ty = target_turf.y - 2, ty <= target_turf.y + 2, ty++)
				var/turf/grav_turf = locate(tx, ty, target_turf.z)
				if(grav_turf && !grav_turf.density)
					if(grav_turf == target_turf || time_clear(L, grav_turf, 2))
						pattern[grav_turf] = 1
	else if(skill == "破碎的明日")
		var/list/candidates = list()
		for(var/turf/near_turf in range(2, target_turf))
			if(near_turf && !near_turf.density && (near_turf == target_turf || time_clear(L, near_turf, 2)))
				candidates += near_turf
		for(var/pick_count = 0, pick_count < 6 && candidates.len, pick_count++)
			var/turf/pick_turf = pick(candidates)
			candidates -= pick_turf
			pattern[pick_turf] = 1
	return pattern
