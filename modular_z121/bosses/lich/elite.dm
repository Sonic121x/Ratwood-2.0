// 攻击信号可能早于结算，也可能与投射物、近战入口重复。每次实扣只允许同拍认领一次。
/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich
	var/unclaimed_hit_at = -1
	var/armor_reduction = 0
	var/silver_hit_at = -1

/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/armored
	name = "重甲骷髅"
	color = "#a8c7ef"
	maxHealth = 500
	health = 500
	melee_damage_lower = 35
	melee_damage_upper = 50
	armor_reduction = 0.15

/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/royal
	name = "王座禁卫"
	color = "#ffda91"
	maxHealth = 750
	health = 750
	melee_damage_lower = 45
	melee_damage_upper = 65
	armor_reduction = 0.25

// 近战和投掷都在实际伤害前将武器交给查甲。只在这里认领银制命中，不跨越攻击前摇。
/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/run_armor_check(def_zone = null, attack_flag = "blunt", absorb_text = null, soften_text = null, armor_penetration = PEN_NONE, penetrated_text, damage, blade_dulling, intdamfactor, used_weapon = null, pen_info, no_debuff = FALSE)
	. = ..()
	silver_hit_at = -1
	if(!armor_reduction || damage <= 0)
		return
	var/obj/item/item = used_weapon
	if((istype(item) && item.is_silver) || (istype(used_weapon, /obj/projectile) && z121_lich_silver_projectile(used_weapon)))
		silver_hit_at = world.time

/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/adjustHealth(amount, updating_health = TRUE, forced = FALSE)
	unclaimed_hit_at = -1
	if(!forced && amount > 0 && armor_reduction && silver_hit_at != world.time)
		amount *= 1 - armor_reduction
	silver_hit_at = -1
	var/before = bruteloss
	. = ..()
	if(!QDELETED(src) && !forced && bruteloss > before)
		unclaimed_hit_at = world.time

// 完全挡住的法术和未过伤害阈值的近战都不会进入 adjustHealth。
/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/apply_damage(damage = 0, damagetype = BRUTE, def_zone = null, blocked = 0, forced = FALSE, spread_damage = FALSE)
	unclaimed_hit_at = -1
	. = ..()
	silver_hit_at = -1

/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/attack_threshold_check(damage, bodypart = null, damagetype = BRUTE, armorcheck = 0)
	unclaimed_hit_at = -1
	return ..()

// 脉冲光束等在 on_hit 返回后才扣血，提前保存射手，不使用弹道起点推断玩家位置。
/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/bullet_act(obj/projectile/P, def_zone = BODY_ZONE_CHEST)
	var/atom/shooter = P.firer
	unclaimed_hit_at = -1
	. = ..()
	silver_hit_at = -1
	claim_hit(shooter)

/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/attacked_by(obj/item/I, mob/living/user)
	unclaimed_hit_at = -1
	. = ..()
	claim_hit(user)

/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/attack_hand(mob/living/carbon/human/user)
	unclaimed_hit_at = -1
	. = ..()
	claim_hit(user)

/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/onbite(mob/living/carbon/human/user)
	unclaimed_hit_at = -1
	. = ..()
	claim_hit(user)

/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/attack_animal(mob/living/simple_animal/attacker)
	// 原生挥击会休眠。只有命中并经过本次阈值检查后才认领，期间不暂存攻击者。
	. = ..()
	if(.)
		claim_hit(attacker)

/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/hitby(atom/movable/AM, skipcatch, hitpush = TRUE, blocked = FALSE, datum/thrownthing/throwingdatum, damage_flag = "blunt")
	var/atom/thrower = throwingdatum?.get_thrower()
	if(!thrower && isitem(AM))
		var/obj/item/thrown_item = AM
		thrower = thrown_item.get_thrownby()
	unclaimed_hit_at = -1
	. = ..()
	claim_hit(thrower)

/datum/z121_lich_controller/proc/on_elite_damage(mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/guard, atom/attacker, damage)
	SIGNAL_HANDLER
	if(damage > 0)
		guard.claim_hit(attacker)

/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/proc/claim_hit(atom/attacker)
	if(QDELETED(src) || unclaimed_hit_at != world.time)
		return
	unclaimed_hit_at = -1
	var/datum/ai_controller/simple_skeleton/z121_lich/elite/guard_ai = ai_controller
	if(!istype(guard_ai) || !isliving(attacker) || !guard_ai.can_fight())
		return
	var/datum/z121_lich_controller/encounter = guard_ai.lich_ref?.resolve()
	if(!encounter || !encounter.active() || !encounter.in_arena(src) || !encounter.valid_player(attacker))
		return
	if(get_dist(src, attacker) > aggro_vision_range || faction_check_mob(attacker) || !encounter.can_see_from(src, attacker))
		return
	// 已在拦截玩家时继续按离巫妖的远近选敌，不能通过挨打强制转火。
	var/mob/living/current = guard_ai.blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(encounter.valid_player(current) && guard_ai.valid_order(current))
		return
	guard_ai.order_attack(attacker)

/datum/ai_controller/simple_skeleton/z121_lich/elite
	var/datum/weakref/observed_enemy
	var/turf/last_seen
	var/search_until = 0
	var/list/search_visited

// 原生骷髅死亡和遭遇重置都会删除本体及其控制器。
/datum/ai_controller/simple_skeleton/z121_lich/elite/Destroy(force, ...)
	forget_target()
	return ..()

/datum/ai_controller/simple_skeleton/z121_lich/elite/proc/forget_target()
	observed_enemy = null
	last_seen = null
	search_until = 0
	search_visited = null

// 所有非空命令都已通过本体视野复核。失去视野时原生 AI 可能先撤令，保留独立的目击记录。
/datum/ai_controller/simple_skeleton/z121_lich/elite/order_attack(mob/living/enemy)
	if(enemy)
		observed_enemy = WEAKREF(enemy)
		last_seen = get_turf(enemy)
		search_until = 0
		search_visited = null
	return ..()

/datum/z121_lich_controller/proc/update_elites()
	for(var/datum/weakref/guard_ref as anything in guard_refs)
		var/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/guard = guard_ref.resolve()
		if(!istype(guard))
			continue
		var/datum/ai_controller/simple_skeleton/z121_lich/elite/guard_ai = guard.ai_controller
		if(!istype(guard_ai) || !guard_ai.observed_enemy)
			continue
		var/mob/living/enemy = guard_ai.observed_enemy.resolve()
		if(!active() || !guard_ai.can_fight() || !in_arena(guard) || !can_hit(enemy) || guard.faction_check_mob(enemy))
			guard_ai.forget_target()
			guard_ai.order_attack(null)
			continue
		if(!guard_ai.search_until)
			if(get_dist(guard, enemy) <= guard.aggro_vision_range && can_see_from(guard, enemy))
				guard_ai.last_seen = get_turf(enemy)
				if(guard_ai.blackboard[BB_BASIC_MOB_CURRENT_TARGET] != enemy)
					guard_ai.order_attack(enemy)
				continue
			guard_ai.order_attack(null)
			guard_ai.search_until = world.time + 3 SECONDS
			guard_ai.search_visited = list()
		if(world.time >= guard_ai.search_until || !in_arena(guard_ai.last_seen))
			guard_ai.forget_target()
			continue
		// 搜索时只做被动复核，主动潜行侦测仍由每秒一次的 command_guards 负责。
		var/mob/living/chosen = choose_guard_target(guard, null, FALSE)
		if(chosen)
			guard_ai.order_attack(chosen)
			continue
		guard_ai.search_step(src)

// 不向近战黑板或原生寻路写入搜索目标。沿用护卫的步速，每次只走一格。
/datum/ai_controller/simple_skeleton/z121_lich/elite/proc/search_step(datum/z121_lich_controller/encounter)
	var/mob/living/simple_animal/hostile/rogue/skeleton/guard = pawn
	if(!COOLDOWN_FINISHED(src, movement_cooldown) || guard.anchored || guard.buckled || guard.pulledby || guard.swinging || !(guard.mobility_flags & MOBILITY_MOVE))
		return
	COOLDOWN_START(src, movement_cooldown, movement_delay)
	var/turf/origin = guard.loc
	search_visited |= origin
	var/list/queue = list(origin)
	var/list/depth = list()
	var/list/first_step = list()
	depth[origin] = 0
	var/index = 1
	var/turf/destination
	var/best = -INFINITY
	// 在最后目击点附近优先探查能绕到墙角背后的路线，评分不读取失踪目标的新坐标。
	var/near_goal = get_dist(origin, last_seen) <= 2
	while(index <= length(queue))
		var/turf/current = queue[index++]
		if(depth[current] >= 4)
			break
		for(var/direction in GLOB.cardinals)
			var/turf/tile = get_step(current, direction)
			if(!tile || !isnull(depth[tile]) || !encounter.search_passage(guard, current, tile) || (locate(/obj/effect/curtain_fire) in tile))
				continue
			if(current == origin && (locate(/mob/living) in tile))
				continue
			queue += tile
			depth[tile] = depth[current] + 1
			first_step[tile] = current == origin ? tile : first_step[current]
			var/score = -abs(tile.x - last_seen.x) - abs(tile.y - last_seen.y) - 0.1 * depth[tile]
			if(near_goal && !encounter.sight_clear(origin, tile))
				score += 4
			if(tile in search_visited)
				score -= 6
			if(score > best)
				best = score
				destination = first_step[tile]
	if(destination)
		guard.Move(destination, get_dir(origin, destination))
