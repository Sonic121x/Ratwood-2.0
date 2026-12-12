/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun
	name = "噬云 · 灭宗之兽"
	desc = "青云宗最后的钟声曾在它的爪下断绝。裂鳞间还嵌着当年折断的剑锋。"
	health = 6500
	maxHealth = 6500
	melee_damage_lower = 90
	melee_damage_upper = 90
	environment_smash = ENVIRONMENT_SMASH_NONE
	deaggroprob = 0
	inherent_spells = list()
	var/datum/qingyun_duel/duel

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/proc/start_duel(datum/qingyun_covenant/contract)
	if(!duel && contract.foe == src && stat != DEAD)
		duel = new(src, contract)

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/death()
	QDEL_NULL(duel)
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/Destroy()
	QDEL_NULL(duel)
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/CanAttack(atom/the_target)
	if(!isliving(the_target) || !duel?.contract.in_arena(the_target) || !isturf(the_target.loc) || !..())
		return FALSE
	return !duel.is_protected(the_target)

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/GiveTarget(mob/living/new_target)
	if(duel && new_target && (!isliving(new_target) || !new_target.client || !CanAttack(new_target)))
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/handle_automated_action()
	if(!duel || duel.locked())
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/setDir(newdir, ismousemovement)
	if(duel?.pending)
		return
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/Move(atom/newloc, direction)
	if(!duel || duel.locked() || !duel.contract.in_arena(newloc))
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/Goto(target, delay, minimum_distance)
	if(duel && !duel.locked() && duel.contract.in_arena(target))
		return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	var/datum/qingyun_covenant/contract = duel?.contract
	if(contract?.foe == src && contract.center && !contract.in_arena(src))
		forceMove(contract.center)

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/checkdefense(datum/intent/intenty, mob/living/attacker)
	if(duel && (world.time < duel.recover_until || duel.rage_step))
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/adjustHealth(amount, updating_health = TRUE)
	. = ..()
	if(duel && !enraged && stat != DEAD && health > 0 && health <= maxHealth / 2)
		duel.rage_pending = TRUE

// 保留原有寻敌、仇恨和追击。父类会在同一轮重击后补爪，拖拽还会从 Life 单独扫尾。
// 这三处均不直接施招，所有攻击由本场决战统一选取和结算。
/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/MeleeAction(patience = TRUE)
	if(patience)
		GainPatience()

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/OpenFire()
	return

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/TailSwipe(mob/victim)
	return

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/AttackingTarget()
	if(duel?.releasing_claw && duel.pending?.victim == target && CanAttack(target) && target.Adjacent(src))
		return ..()
	return FALSE

// 原生 attack_animal 会在挥爪动画后休眠，再调用 CanReach。届时仍须命中原地格。
/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/CanReach(atom/ultimate_target, obj/item/tool, view_only = FALSE)
	if(!duel || stat == DEAD)
		return FALSE
	if(duel.releasing_claw)
		var/datum/qingyun_strike/strike = duel.pending
		if(!strike || !duel.active() || ultimate_target != strike.victim || !CanAttack(ultimate_target))
			return FALSE
		if(loc != strike.origin || ultimate_target.loc != strike.focus || !duel.clear_path(strike.origin, strike.focus))
			return FALSE
	return ..()

/datum/qingyun_duel
	var/datum/qingyun_covenant/contract
	var/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/dragon
	var/datum/qingyun_strike/pending
	var/releasing_claw = FALSE
	var/recover_until = 0
	var/next_primary = 0
	var/next_claw = 0
	var/next_knockdown = 0
	var/last_primary
	var/insert_used = TRUE
	var/ranged_streak = 0
	var/approach_until = 0
	var/rage_pending = FALSE
	var/rage_step = 0
	var/rage_started = 0
	var/list/pillars = list()
	var/obj/structure/qingyun_pillar/last_pillar
	var/datum/weakref/last_marked
	var/last_bolt_at
	var/next_summon = 0
	var/pillar_hint = FALSE

/datum/qingyun_duel/New(mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/beast, datum/qingyun_covenant/bond)
	..()
	dragon = beast
	contract = bond
	START_PROCESSING(SSfastprocess, src)

/datum/qingyun_duel/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	QDEL_NULL(pending)
	clear_recoveries()
	for(var/obj/structure/qingyun_pillar/pillar as anything in pillars)
		pillar.duel = null
	QDEL_LIST(pillars)
	last_pillar = null
	last_marked = null
	if(dragon?.duel == src)
		dragon.duel = null
	dragon = null
	contract = null
	return ..()

/datum/qingyun_duel/proc/locked()
	return pending || rage_pending || world.time < recover_until

/datum/qingyun_duel/proc/active()
	return !QDELETED(dragon) && dragon.stat != DEAD && !QDELETED(contract) && contract.foe == dragon && contract.has_trial_site() && contract.in_arena(dragon)

// 拖拽、失去目标或暂时不能站立均不允许把攻击转到场外。解除保护后也能重新接战。
/datum/qingyun_duel/proc/find_quarry()
	var/mob/living/current = dragon.target
	var/turf/origin = get_turf(dragon)
	var/mob/living/chase
	if(isliving(current) && current.client && dragon.CanAttack(current))
		if(clear_path(origin, get_turf(current)))
			return current
		chase = current
	// 有人绕到墙后时先转攻看得见的参战者。无人可打才交回原有寻路追击。
	var/mob/living/best
	var/nearest = INFINITY
	for(var/mob/living/fighter as anything in contract.combatants)
		if(fighter == current || QDELETED(fighter) || !fighter.client || !dragon.CanAttack(fighter))
			continue
		if(!chase)
			chase = fighter
		var/distance = get_dist(dragon, fighter)
		if(distance < nearest && clear_path(origin, get_turf(fighter)))
			best = fighter
			nearest = distance
	best = best || chase
	if(current != best)
		if(best)
			dragon.GiveTarget(best)
		else
			dragon.LoseTarget()
	return best

/datum/qingyun_duel/process()
	if(!active())
		qdel(src)
		return
	update_recoveries()
	for(var/obj/structure/qingyun_pillar/pillar as anything in pillars.Copy())
		if(!contract.in_arena(pillar))
			qdel(pillar)
	if(pending)
		if(world.time >= pending.impact_at)
			resolve_strike()
		return
	if(rage_pending)
		advance_rage()
		return
	if(world.time < recover_until || dragon.incapacitated() || dragon.binded || !dragon.can_act)
		return
	var/mob/living/quarry = find_quarry()
	if(!quarry)
		walk(dragon, 0)
		return
	if(dragon.health <= dragon.maxHealth * 0.75 && length(pillars) < 2 && world.time >= next_summon)
		summon_pillars()
	var/distance = get_dist(dragon, quarry)
	if(ranged_streak >= 2)
		if(!approach_until)
			approach_until = world.time + 2 SECONDS
			dragon.Goto(quarry, dragon.move_to_delay, 1)
		if(distance > 2 && world.time < approach_until)
			return
		approach_until = 0
		ranged_streak = 0
	if(!insert_used && try_insert(quarry))
		return
	if(world.time < next_primary || !isturf(quarry.loc) || !clear_path(get_turf(dragon), get_turf(quarry)))
		return
	var/list/options = list()
	if(distance <= 3)
		options += /datum/qingyun_strike/sweep
	if(distance >= 2 && distance <= 4)
		options += /datum/qingyun_strike/ring
	if(distance >= 3)
		options += /datum/qingyun_strike/thunder
		if(distance <= 7)
			options += /datum/qingyun_strike/breath
	if(world.time >= next_knockdown)
		options += distance <= 2 ? /datum/qingyun_strike/slam : /datum/qingyun_strike/dive
	options -= last_primary
	// 贴身时若上次刚横扫且重击尚未恢复，以窄束龙息替代重复横扫。
	if(!length(options) && distance <= 2)
		options += /datum/qingyun_strike/breath
	while(length(options))
		var/kind = pick_n_take(options)
		if(!begin_strike(kind, quarry))
			continue
		last_primary = kind
		insert_used = FALSE
		ranged_streak = distance >= 3 && (kind == /datum/qingyun_strike/breath || kind == /datum/qingyun_strike/thunder) ? ranged_streak + 1 : 0
		next_primary = world.time + (dragon.enraged ? 5 SECONDS : 6 SECONDS)
		if(pending.knockdown)
			next_knockdown = world.time + (dragon.enraged ? 12 SECONDS : 14 SECONDS)
		return

/datum/qingyun_duel/proc/advance_rage()
	if(!rage_step)
		walk(dragon, 0)
		rage_started = world.time
		rage_step = 1
		dragon.rage_scene(0)
	else if(rage_step < 3 && world.time >= rage_started + rage_step * (1 SECONDS))
		dragon.rage_scene(rage_step)
		rage_step++
	else if(rage_step == 3 && world.time >= rage_started + 4 SECONDS)
		dragon.enraged = TRUE
		rage_pending = FALSE
		rage_step = 0
		dragon.rage_scene(3)

/datum/qingyun_duel/proc/try_insert(mob/living/quarry)
	var/mob/living/puller = dragon.pulledby
	if(isliving(puller) && dragon.CanAttack(puller) && dragon.Adjacent(puller) && begin_strike(/datum/qingyun_strike/tail, puller))
		insert_used = TRUE
		return TRUE
	if(try_bolt())
		insert_used = TRUE
		return TRUE
	if(world.time >= next_claw && dragon.Adjacent(quarry) && begin_strike(/datum/qingyun_strike/claw, quarry))
		next_claw = world.time + (dragon.enraged ? 2 SECONDS : 2.5 SECONDS)
		insert_used = TRUE
		return TRUE
	return FALSE

/datum/qingyun_duel/proc/begin_strike(kind, mob/living/quarry, obj/structure/qingyun_pillar/pillar)
	var/datum/qingyun_strike/strike = new kind
	if(!strike.prepare(src, quarry, pillar))
		qdel(strike)
		return FALSE
	walk(dragon, 0)
	dragon.face_atom(quarry)
	pending = strike
	strike.warn(src)
	return TRUE

/datum/qingyun_duel/proc/resolve_strike()
	var/primary = pending.primary
	// 原生普攻可能跨处理帧。只有外圈震环可以再次设置结算时间。
	pending.impact_at = INFINITY
	var/finished = pending.resolve(src)
	if(QDELETED(src) || !finished)
		return
	if(istype(pending, /datum/qingyun_strike/dive))
		dragon.icon_state = dragon.icon_living
	QDEL_NULL(pending)
	if(primary)
		recover_until = world.time + (dragon.enraged ? 1.8 SECONDS : 2.5 SECONDS)
		if(!rage_pending)
			contract.field_message(span_notice("噬云收势不及，胸前的裂鳞露了出来！"))
	else
		next_primary = max(next_primary, world.time + 0.8 SECONDS)

/datum/qingyun_duel/proc/summon_pillars()
	var/list/tiles = list()
	for(var/turf/open/floor/tile in range(3, dragon))
		if(tile != dragon.loc && contract.in_arena(tile) && !tile.is_blocked_turf() && clear_path(get_turf(dragon), tile))
			tiles += tile
	var/placed = 0
	while(length(pillars) < 2 && length(tiles))
		var/obj/structure/qingyun_pillar/pillar = new(pick_n_take(tiles))
		pillar.duel = src
		pillars += pillar
		placed++
	if(!placed)
		next_summon = world.time + 2 SECONDS
		return
	next_summon = world.time + (dragon.enraged ? 35 SECONDS : 50 SECONDS)
	if(isnull(last_bolt_at))
		last_bolt_at = world.time
	contract.field_message(span_danger("[placed == 2 ? "两道" : "一道"]虚空裂缝划破泥土，方尖碑自地底升起。"))
	var/mob/living/user = contract.master.current
	if(!pillar_hint && user && contract.in_arena(user))
		pillar_hint = TRUE
		to_chat(user, span_notice("<b>青云</b>「[placed == 2 ? "看那两块石头！它们在替那畜生引雷。先砍碎一块，咱们能轻松不少。" : "那块石头在替它引雷，快砍碎它！"]」"))

/datum/qingyun_duel/proc/try_bolt()
	if(!length(pillars) || world.time < last_bolt_at + (length(pillars) == 2 ? 5 SECONDS : 10 SECONDS))
		return FALSE
	var/mob/living/previous = last_marked?.resolve()
	// 另一座碑若被墙隔开或无人进入射程，剩下的碑按单碑间隔继续放电。
	var/list/order = pillars.Copy()
	if(last_pillar)
		order -= last_pillar
		if(world.time >= last_bolt_at + 10 SECONDS)
			order += last_pillar
	for(var/obj/structure/qingyun_pillar/pillar as anything in order)
		var/list/candidates = list()
		for(var/mob/living/fighter in view(6, pillar))
			if(fighter.client && dragon.CanAttack(fighter) && isturf(fighter.loc) && clear_path(get_turf(pillar), get_turf(fighter)))
				candidates += fighter
		if(!length(candidates))
			continue
		if(length(candidates) > 1)
			candidates -= previous
		var/mob/living/marked = pick(candidates)
		if(!begin_strike(/datum/qingyun_strike/bolt, marked, pillar))
			continue
		last_pillar = pillar
		last_marked = WEAKREF(marked)
		last_bolt_at = world.time
		return TRUE
	return FALSE

/obj/structure/qingyun_pillar
	name = "噬云方尖碑"
	desc = "石碑循着脚下的气息引雷。雷纹亮起后及时移开，或在落雷前击碎它。"
	icon = 'icons/mob/summonable/32x32.dmi'
	icon_state = "obelisk-combined"
	density = TRUE
	anchored = TRUE
	max_integrity = 200
	var/datum/qingyun_duel/duel

/obj/structure/qingyun_pillar/Destroy()
	if(duel)
		duel.pillars -= src
		if(duel.last_pillar == src)
			duel.last_pillar = null
		if(duel.pending?.pillar == src)
			QDEL_NULL(duel.pending)
			duel.contract.field_message(span_notice("石碑碎裂，地上的雷纹随之熄灭了。"))
		duel = null
	return ..()
