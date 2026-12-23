// 只借用巫妖的外形。独立的灵体没有首领行动点、召唤能力或掉落钥匙的死亡动画。
/mob/living/simple_animal/z121_lich_echo
	name = "大巫妖的分身"
	desc = "紫色的灵光勾勒出大巫妖的轮廓。它正为本体分担伤害。"
	icon = 'icons/mob/evilpope.dmi'
	icon_state = "EvilPope"
	icon_living = "EvilPope"
	color = "#bd91ff"
	alpha = 165
	gender = NEUTER
	mob_biotypes = MOB_SPIRIT
	faction = list("lich")
	maxHealth = 2000
	health = 2000
	loot = list()
	butcher_results = null
	rot_type = null
	del_on_death = TRUE
	unsuitable_atmos_damage = 0
	can_have_ai = FALSE
	AIStatus = AI_OFF
	wander = FALSE
	var/datum/weakref/lich_ref
	var/datum/weakref/prey
	var/next_scan = 0
	var/next_step_at = 0
	var/next_heal_at
	var/datum/beam/heal_link
	var/obj/effect/z121_lich_fx/soul_flame
	var/next_fireball = 0
	var/next_wither = 0
	var/turf/cast_origin
	var/obj/effect/z121_lich_warning/cast_mark
	var/datum/z121_lich_cast/echo_warning
	var/cast_due
	var/casting_wither = FALSE
	var/cast_red = FALSE

/mob/living/simple_animal/z121_lich_echo/Initialize(mapload, datum/z121_lich_controller/encounter)
	. = ..()
	if(!encounter)
		return INITIALIZE_HINT_QDEL
	lich_ref = WEAKREF(encounter)
	mark_contract_spawned(dust_corpse = FALSE)
	soul_flame = new(null, "echo_aura", 32, encounter.raging)
	vis_contents += soul_flame
	next_heal_at = world.time + 10 SECONDS

/mob/living/simple_animal/z121_lich_echo/Destroy()
	cancel_echo_cast()
	QDEL_NULL(heal_link)
	QDEL_NULL(soul_flame)
	var/datum/z121_lich_controller/encounter = lich_ref?.resolve()
	if(encounter)
		if(encounter.swap_echo == src)
			encounter.cancel_echo_swap()
		encounter.echoes -= src
	lich_ref = null
	prey = null
	return ..()

/mob/living/simple_animal/z121_lich_echo/Move(atom/newloc, dir, step_x, step_y)
	var/datum/z121_lich_controller/encounter = lich_ref?.resolve()
	if(!encounter?.in_arena(newloc))
		return FALSE
	return ..()

/mob/living/simple_animal/z121_lich_echo/bullet_act(obj/projectile/P, def_zone = BODY_ZONE_CHEST)
	var/datum/z121_lich_controller/encounter = lich_ref?.resolve()
	if(!encounter || (P.starting && !encounter.in_arena(P.starting)) || !encounter.admit_attack(P.firer))
		return BULLET_ACT_BLOCK
	return ..()

/datum/z121_lich_controller
	var/list/echoes = list()
	var/echo_phase = 1
	var/echo_requests = 0
	var/next_echo_spawn = 0
	var/next_echo_update = 0
	var/next_echo_swap = 0
	var/echo_swap_due = 0
	var/mob/living/simple_animal/z121_lich_echo/swap_echo
	var/turf/swap_origin
	var/turf/swap_destination
	var/list/swap_marks = list()

// 转场只替换持续魂焰。已经亮起的预警与后续弹体共用起手时的形态。
/datum/z121_lich_controller/proc/enrage_echoes()
	for(var/mob/living/simple_animal/z121_lich_echo/echo as anything in echoes)
		if(!QDELETED(echo.soul_flame))
			echo.soul_flame.icon_state = z121_lich_state("echo_aura", raging)

// 只按开战难度计算二、三阶段的名额。直跳第四阶段时，升档也不追补分身。
/datum/z121_lich_controller/proc/echo_limit()
	return hard_start ? 2 : 1

// 每次转阶段只拍一次缺额。跨越多个阈值也不会把尚未落地的名额重复累加。
/datum/z121_lich_controller/proc/queue_echo_phase(n)
	if(n <= echo_phase)
		return
	echo_phase = n
	cancel_echo_swap()
	if(n == 2 || n == 3)
		echo_requests = max(0, echo_limit() - length(echoes))
		next_echo_spawn = 0

/datum/z121_lich_controller/proc/spawn_echoes()
	next_echo_spawn = world.time + 1 SECONDS
	var/list/choices = list()
	for(var/turf/open/floor/tile in range(6, boss))
		if(get_dist(tile, boss) < 2 || !vacant(tile) || !tile.can_traverse_safely(boss) || (locate(/obj/effect/curtain_fire) in tile))
			continue
		if(clear_path(boss.loc, tile))
			choices += tile
	while(echo_requests > 0 && length(echoes) < echo_limit() && length(choices))
		var/turf/tile = pick_n_take(choices)
		var/mob/living/simple_animal/z121_lich_echo/echo = new(tile, src)
		if(QDELETED(echo))
			continue
		if(!active() || echo.loc != tile || echo.stat == DEAD)
			qdel(echo)
			return
		echoes += echo
		echo_requests--
		if(length(echoes) == 1)
			next_echo_swap = world.time + rand(12, 18) SECONDS
		lich_fx(tile, "echo_spawn", 64, 1 SECONDS)
		playsound(tile, 'sound/magic/shadowstep_destination.ogg', 55, TRUE)
		announce(span_warning("大巫妖的分身从[raging ? "破碎的镜面" : "紫雾"]中现形，开始为本体分担伤害！"))

// 每具分身以同一笔穿透骨盾的数值计算分摊量。直接扣分身生命，不再经过护甲或本体的承伤入口。
/datum/z121_lich_controller/proc/share_damage(amount)
	if(amount <= 0 || !length(echoes) || locked())
		return amount
	var/portion = round(amount * 0.3, DAMAGE_PRECISION)
	if(portion <= 0)
		return amount
	// 分身耗尽生命会同步从所属列表移除，不能跳过下一具。
	for(var/mob/living/simple_animal/z121_lich_echo/echo as anything in echoes.Copy())
		if(QDELETED(echo) || echo.stat == DEAD || echo.health <= 0 || !isturf(echo.loc) || !in_arena(echo))
			continue
		// 玩家对分身的多段攻击可能尚未调用 updatehealth，按实时损失量截断。
		var/remaining = echo.maxHealth - echo.bruteloss - echo.getOxyLoss() - echo.getFireLoss() - echo.getToxLoss() - echo.getCloneLoss()
		var/loss = min(portion, remaining)
		var/turf/tile = echo.loc
		if(loss > 0 && echo.adjustHealth(loss))
			amount -= loss
			lich_fx(tile, "echo_share", 64, 3)
	return max(0, amount)

/datum/z121_lich_controller/proc/pause_echoes()
	cancel_echo_swap()
	for(var/mob/living/simple_animal/z121_lich_echo/echo as anything in echoes)
		echo.cancel_echo_cast()
		QDEL_NULL(echo.heal_link)
		echo.prey = null
		echo.next_scan = 0

/datum/z121_lich_controller/proc/clear_echoes()
	cancel_echo_swap()
	for(var/mob/living/simple_animal/z121_lich_echo/echo as anything in echoes.Copy())
		qdel(echo)
	echoes.Cut()
	echo_requests = 0
	echo_phase = 1
	next_echo_spawn = 0
	next_echo_update = 0
	next_echo_swap = 0

/datum/z121_lich_controller/proc/update_echoes()
	if(!echo_requests && !length(echoes))
		return
	if(!active())
		pause_echoes()
		return
	// 首次审判可能在两次轮询之间精确唤醒控制器，已到期的换位不得再占用一拍。
	if(world.time < next_echo_update && (!echo_swap_due || world.time < echo_swap_due))
		return
	next_echo_update = world.time + 0.2 SECONDS
	if(echo_requests && world.time >= next_echo_spawn)
		spawn_echoes()
	if(echo_swap_due)
		advance_echo_swap()
	// 分身先于本体行动。解锁与末轮同时到期时，先让末轮结算，再恢复治疗。
	var/final_wave_due = istype(pending, /datum/z121_lich_cast/judgment) && pending.wave == pending.waves && world.time >= pending.due
	for(var/mob/living/simple_animal/z121_lich_echo/echo as anything in echoes.Copy())
		if(QDELETED(src) || !active())
			return
		if(QDELETED(echo))
			continue
		if(!isturf(echo.loc) || !in_arena(echo))
			qdel(echo)
			continue
		if(!echo.can_act())
			echo.cancel_echo_cast()
			continue
		if(world.time >= echo.next_heal_at && !locked() && !final_wave_due)
			echo.next_heal_at = world.time + 10 SECONDS
			if(boss.health < boss.maxHealth && boss.invisibility <= echo.see_invisible && sight_clear(echo.loc, boss.loc))
				boss.adjustHealth(-min(60, boss.maxHealth - boss.health))
				echo.heal_link = echo.Beam(boss, z121_lich_state("echo_link", raging), z121_lich_icon(32), time = 0.6 SECONDS)
				lich_fx(boss.loc, "echo_heal", 48, 4)
				lich_fx(echo.loc, "echo_heal", 48, 4)
		if(echo != swap_echo)
			echo.act(src)

/mob/living/simple_animal/z121_lich_echo/proc/can_act()
	return !client && !binded && stat == CONSCIOUS && !incapacitated() && !HAS_TRAIT(src, TRAIT_PACIFISM)

// 只用自己的视野选敌。两具分身也避开彼此正在预警的诅咒，避免同时刷新一名玩家。
/mob/living/simple_animal/z121_lich_echo/proc/wither_available(datum/z121_lich_controller/encounter, mob/living/victim)
	if(world.time < next_wither || victim.has_status_effect(/datum/status_effect/debuff/z121_lich_wither))
		return FALSE
	for(var/mob/living/simple_animal/z121_lich_echo/other as anything in encounter.echoes)
		if(other != src && other.casting_wither && other.prey?.resolve() == victim)
			return FALSE
	return get_dist(src, victim) <= 10 && encounter.ground_clear(loc, victim.loc)

/mob/living/simple_animal/z121_lich_echo/proc/select_prey(datum/z121_lich_controller/encounter)
	next_scan = world.time + 1 SECONDS
	var/mob/living/chosen
	var/best = -INFINITY
	for(var/mob/living/player in SSmobs.clients_by_zlevel[z])
		if(!encounter.valid_player(player) || !encounter.can_see_from(src, player, TRUE))
			continue
		var/score = -get_dist(src, player)
		if(wither_available(encounter, player))
			score += 50
		if(encounter.bolt_clear(loc, player.loc, src))
			score += 10
		if(score > best)
			best = score
			chosen = player
	if(!chosen)
		for(var/mob/living/unit in hearers(10, src))
			if(!encounter.valid_player(unit) && encounter.can_see_from(src, unit) && (!chosen || get_dist(src, unit) < get_dist(src, chosen)))
				chosen = unit
	prey = chosen ? WEAKREF(chosen) : null

/mob/living/simple_animal/z121_lich_echo/proc/act(datum/z121_lich_controller/encounter)
	if(cast_due)
		advance_echo_cast(encounter)
		return
	if(world.time >= next_scan)
		select_prey(encounter)
	var/mob/living/victim = prey?.resolve()
	if(!encounter.can_see_from(src, victim))
		prey = null
		victim = null
	if(world.time >= next_step_at && !anchored && !buckled && !pulledby && (mobility_flags & MOBILITY_MOVE))
		next_step_at = world.time + 0.8 SECONDS
		echo_step(encounter, victim)
		if(QDELETED(src) || QDELETED(encounter) || !encounter.active() || !can_act())
			return
	if(!victim || !encounter.can_see_from(src, victim) || get_dist(src, victim) > 10 || (locate(/obj/effect/curtain_fire) in loc))
		return
	casting_wither = wither_available(encounter, victim)
	if(casting_wither)
		next_wither = world.time + 12 SECONDS
		cast_due = world.time + 1 SECONDS
	else if(world.time >= next_fireball && loc != victim.loc && encounter.bolt_clear(loc, victim.loc, src))
		next_fireball = world.time + 3 SECONDS
		cast_due = world.time + 0.6 SECONDS
	else
		return
	cast_origin = loc
	face_atom(victim)
	cast_red = encounter.raging
	cast_mark = encounter.lich_marker(victim.loc, casting_wither ? "echo_mark" : "echo_bolt_mark", cast_due - world.time, cast_red)
	cast_mark.name = casting_wither ? "分身的枯萎诅咒" : "分身的火球"
	// 分身独立施法，不占用本体的 pending。地面诅咒和实际飞行的火球分别提供规避凭据。
	if(casting_wither)
		echo_warning = new
		echo_warning.controller = encounter
		echo_warning.z121_recap_wave = new(cast_mark.name, src, world.time, 1, cast_due)
		echo_warning.z121_recap_wave.z121_blocked_by_antimagic = TRUE
		cast_mark.z121_lich_cast_ref = WEAKREF(echo_warning)
	playsound(src, 'sound/magic/charging.ogg', 35, TRUE)

/mob/living/simple_animal/z121_lich_echo/proc/cancel_echo_cast()
	QDEL_NULL(echo_warning)
	QDEL_NULL(cast_mark)
	cast_origin = null
	cast_due = null
	casting_wither = FALSE

/mob/living/simple_animal/z121_lich_echo/proc/advance_echo_cast(datum/z121_lich_controller/encounter)
	var/mob/living/victim = prey?.resolve()
	if(QDELETED(cast_mark) || loc != cast_origin || !encounter.can_see_from(src, victim))
		cancel_echo_cast()
		return
	if(world.time < cast_due)
		return
	var/turf/aim = get_turf(cast_mark)
	var/wither = casting_wither
	if(!wither)
		cancel_echo_cast()
		if(encounter.bolt_clear(loc, aim, src))
			encounter.launch_bolt(aim, 0, list(), src, cast_red)
		return
	release_echo_wither(encounter, victim, aim)
	echo_warning?.z121_recap_wave?.z121_finish_impact()
	cancel_echo_cast()

/mob/living/simple_animal/z121_lich_echo/proc/release_echo_wither(datum/z121_lich_controller/encounter, mob/living/victim, turf/aim)
	// 固定地格可以躲避。沿用本体的唯一状态，既不叠加也不延长已有诅咒。
	if(!encounter.ground_clear(loc, aim))
		return
	playsound(aim, 'sound/magic/shadowstep_destination.ogg', 50, TRUE)
	if(victim.loc != aim || victim.has_status_effect(/datum/status_effect/debuff/z121_lich_wither))
		return
	if(!victim.z121_has_spatial_barrier() && !victim.anti_magic_check() && !victim.guard_deflect_spell("枯萎诅咒", FALSE, src, FALSE))
		victim.z121_combat_ai?.confirmed_spell_contact(echo_warning?.z121_recap_wave)
		encounter.apply_wither(victim)
		if(!QDELETED(victim) && victim.has_status_effect(/datum/status_effect/debuff/z121_lich_wither))
			encounter.lich_fx(aim, "echo_wither", 32, 5, cast_red)

// 有目标时争取四至七格的通射角度。失去视野后只向本体靠拢，不追踪隐身玩家。
/mob/living/simple_animal/z121_lich_echo/proc/echo_step(datum/z121_lich_controller/encounter, mob/living/victim)
	var/turf/origin = loc
	var/turf/goal = victim ? victim.loc : encounter.boss.loc
	var/distance = get_dist(origin, goal)
	var/burning = (locate(/obj/effect/curtain_fire) in origin)
	if(!burning && (victim ? (distance >= 4 && distance <= 7 && encounter.bolt_clear(origin, goal, src)) : distance <= 4))
		return
	var/list/queue = list(origin)
	var/list/depth = list()
	var/list/first_step = list()
	depth[origin] = 0
	var/index = 1
	var/turf/destination
	var/best = burning ? -INFINITY : encounter.position_score(origin, goal, !victim, null)
	while(index <= length(queue))
		var/turf/current = queue[index++]
		if(depth[current] >= 3)
			break
		for(var/direction in GLOB.cardinals)
			var/turf/tile = get_step(current, direction)
			if(!tile || !isnull(depth[tile]) || !encounter.search_passage(src, current, tile) || (locate(/obj/effect/curtain_fire) in tile))
				continue
			if(current == origin && (!encounter.vacant(tile) || !current.reachableTurftest(src, tile)))
				continue
			if(burning)
				Move(tile, direction)
				return
			queue += tile
			depth[tile] = depth[current] + 1
			first_step[tile] = current == origin ? tile : first_step[current]
			var/score = encounter.position_score(tile, goal, !victim, null) - 0.05 * depth[tile]
			if(score > best)
				best = score
				destination = first_step[tile]
	if(destination)
		Move(destination, get_dir(origin, destination))

// 换位占用本体的行动窗口，绝不取消已蓄力的法术、闪现或被选分身的前摇。
/datum/z121_lich_controller/proc/can_swap_now()
	return !pending && !casting_auxiliary() && !blink_destination && !boss.swinging && world.time >= recover_until

/datum/z121_lich_controller/proc/try_echo_swap()
	if(!length(echoes) || echo_swap_due || world.time < next_echo_swap || !can_swap_now() || !fits_before_judgment(0.8 SECONDS))
		return FALSE
	start_echo_swap()
	return !!echo_swap_due

/datum/z121_lich_controller/proc/safe_swap_end(mob/living/occupant, mob/living/arrival)
	var/turf/tile = occupant.loc
	if(!isturf(tile) || !open_tile(tile, path_occupy) || !tile.can_traverse_safely(arrival) || (locate(/obj/effect/curtain_fire) in tile))
		return FALSE
	if(occupant.anchored || occupant.buckled || occupant.has_buckled_mobs() || !(occupant.mobility_flags & MOBILITY_MOVE) || HAS_TRAIT(occupant, TRAIT_NO_TELEPORT))
		return FALSE
	for(var/mob/living/other in tile)
		if(other != occupant)
			return FALSE
	return TRUE

/datum/z121_lich_controller/proc/can_swap_with(mob/living/simple_animal/z121_lich_echo/echo)
	if(QDELETED(echo) || !echo.can_act() || echo.cast_due || echo.loc == boss.loc || arena.noteleport)
		return FALSE
	return safe_swap_end(boss, echo) && safe_swap_end(echo, boss) && !spatial_wall_between(boss.loc, echo.loc)

/datum/z121_lich_controller/proc/start_echo_swap()
	var/list/choices = list()
	for(var/mob/living/simple_animal/z121_lich_echo/echo as anything in echoes)
		if(can_swap_with(echo))
			choices += echo
	if(!length(choices))
		next_echo_swap = world.time + 1 SECONDS
		return
	swap_echo = pick(choices)
	swap_origin = boss.loc
	swap_destination = swap_echo.loc
	next_echo_swap = world.time + rand(12, 18) SECONDS
	echo_swap_due = world.time + 0.8 SECONDS
	for(var/turf/tile as anything in list(swap_origin, swap_destination))
		var/obj/effect/z121_lich_warning/mark = lich_marker(tile, "swap_mark", 0.8 SECONDS)
		mark.name = "移形换影"
		if(tile == swap_destination)
			mark.transform = matrix().Scale(-1, 1)
		swap_marks += mark
	announce(span_warning("两道镜像法印同时亮起，大巫妖即将与分身交换位置！"))

/datum/z121_lich_controller/proc/cancel_echo_swap()
	telegraph_clear(swap_marks)
	echo_swap_due = 0
	swap_echo = null
	swap_origin = null
	swap_destination = null

/datum/z121_lich_controller/proc/advance_echo_swap()
	if(QDELETED(swap_echo) || boss.loc != swap_origin || swap_echo.loc != swap_destination || !can_swap_now())
		cancel_echo_swap()
		return
	if(world.time < echo_swap_due)
		return
	var/mob/living/simple_animal/z121_lich_echo/echo = swap_echo
	var/turf/origin = swap_origin
	var/turf/destination = swap_destination
	cancel_echo_swap()
	if(!can_swap_with(echo))
		return
	// 发送与原生魔法传送一致的拦截信号。两端都确认后再搬移，避免一端被拒时角色叠在同格。
	if(SEND_SIGNAL(destination, COMSIG_ATOM_INTERCEPT_TELEPORT, TELEPORT_CHANNEL_MAGIC, origin, destination))
		return
	if(SEND_SIGNAL(origin, COMSIG_ATOM_INTERCEPT_TELEPORT, TELEPORT_CHANNEL_MAGIC, destination, origin))
		return
	echo.forceMove(origin)
	if(QDELETED(src) || QDELETED(echo) || echo.loc != origin)
		return
	if(active() && boss.loc == origin && vacant(destination))
		boss.forceMove(destination)
	if(QDELETED(src) || QDELETED(echo))
		return
	if(boss.loc != destination)
		if(echo.loc == origin && vacant(destination))
			echo.forceMove(destination)
		return
	echo.next_step_at = world.time + 0.8 SECONDS
	failed_steps.Cut()
	stuck_since = null
	patrol_path.Cut()
	playsound(destination, 'sound/magic/swap.ogg', 80, TRUE)
	lich_fx(origin, "swap", 64, 6)
	var/obj/effect/z121_lich_fx/reflection = lich_fx(destination, "swap", 64, 6)
	reflection.transform = matrix().Scale(-1, 1)
