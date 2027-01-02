// 驻守点只在所属房间绑定时消耗，避免认领从邻室追来的同类敌人。
/obj/effect/z121_tomb_guard_post
	name = "守卫驻守点"
	anchored = TRUE
	invisibility = INVISIBILITY_ABSTRACT
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/guard_slot = 0

/obj/effect/z121_tomb_controller/encounter
	anchored = TRUE
	var/guard_type
	var/guard_count
	// 旧房使用同种守卫和未编号的驻守点。新房按驻守点编号指定兵种。
	var/list/guard_roster
	var/boss_slot = 0
	var/reward_type
	var/list/remaining_guards
	var/reward_granted = FALSE

/obj/effect/z121_tomb_controller/encounter/arena
	guard_type = /mob/living/simple_animal/hostile/retaliate/rogue/minotaur/axe
	guard_count = 2
	reward_type = /obj/structure/closet/crate/chest/loot_chest/z121_tomb/arena

/obj/effect/z121_tomb_controller/encounter/phalanx
	guard_type = /mob/living/simple_animal/hostile/rogue/skeleton/guard
	guard_count = 3
	reward_type = /obj/structure/closet/crate/chest/loot_chest/z121_tomb/phalanx

/obj/effect/z121_tomb_controller/encounter/brood
	guard_type = /mob/living/simple_animal/hostile/retaliate/rogue/spider/mutated
	guard_count = 5
	reward_type = /obj/structure/closet/crate/chest/loot_chest/z121_tomb/brood

/obj/effect/z121_tomb_controller/encounter/gallery
	guard_type = /mob/living/simple_animal/hostile/rogue/deepone/spit
	guard_count = 1
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/gallery

/obj/effect/z121_tomb_controller/encounter/falsevault
	guard_type = /mob/living/simple_animal/hostile/retaliate/rogue/mimic
	guard_count = 1
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/falsevault

/obj/effect/z121_tomb_controller/encounter/bog
	guard_type = /mob/living/simple_animal/hostile/retaliate/rogue/troll/bog
	guard_count = 1
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/bog

/obj/effect/z121_tomb_controller/encounter/bind_room(list/room_tiles)
	var/expected_count = guard_roster ? length(guard_roster) : guard_count
	if(remaining_guards || !expected_count || (!guard_roster && !guard_type) || !reward_type)
		return FALSE
	var/list/posts = guard_roster ? new/list(expected_count) : list()
	for(var/turf/tile as anything in room_tiles)
		for(var/obj/effect/z121_tomb_guard_post/post in tile)
			// 先核对所有编号，避免漏号、重号或地图遍历顺序改变实际站位。
			if(guard_roster)
				var/slot = post.guard_slot
				if(!isnum(slot) || slot < 1 || slot > expected_count || round(slot) != slot)
					return FALSE
				if(posts[slot] || !ispath(guard_roster[slot], /mob/living))
					return FALSE
				posts[slot] = post
			else
				posts += post
	if(length(posts) != expected_count || (null in posts))
		return FALSE

	remaining_guards = list()
	for(var/obj/effect/z121_tomb_guard_post/post as anything in posts)
		var/spawn_type = guard_roster ? guard_roster[post.guard_slot] : guard_type
		var/is_boss = boss_slot && post.guard_slot == boss_slot
		var/mob/living/guard = new spawn_type(get_turf(post))
		qdel(post)
		if(QDELETED(guard) || guard.stat == DEAD)
			stop_tracking()
			return FALSE
		// 仅约束待机闲逛，避免牛头人在开战前自行撞开斗场大门。仍可追敌、被引走。
		var/datum/idle_behavior/idle_random_walk/patrol = guard.ai_controller?.idle_behavior
		if(istype(patrol))
			patrol.walk_chance = 0
		if(istype(guard, /mob/living/simple_animal/hostile/retaliate/rogue/spider))
			ADD_TRAIT(guard, TRAIT_WEBWALK, INNATE_TRAIT)
		if(is_boss)
			z121_bind_dungeon_boss(guard, room_tiles)
		remaining_guards += guard
		RegisterSignal(guard, COMSIG_LIVING_DEATH, PROC_REF(guard_defeated))
		RegisterSignal(guard, COMSIG_QDELETING, PROC_REF(guard_lost))
	return TRUE

/obj/effect/z121_tomb_controller/encounter/proc/guard_defeated(mob/living/guard)
	SIGNAL_HANDLER
	if(reward_granted || !(guard in remaining_guards))
		return
	// 骷髅在父级死亡流程返回后立刻删除。这里直接记下首死，之后不依赖尸体。
	UnregisterSignal(guard, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING))
	remaining_guards -= guard
	if(length(remaining_guards))
		return
	reward_granted = TRUE
	var/obj/structure/closet/crate/chest/prize = new reward_type(get_turf(src))
	prize.visible_message(span_notice("石板轻颤，[prize]从墓室地面缓缓升起。"))

/obj/effect/z121_tomb_controller/encounter/proc/guard_lost(mob/living/guard)
	SIGNAL_HANDLER
	if(!(guard in remaining_guards))
		return
	// 未收到死亡信号就被移除的守卫不能抵扣击杀要求。
	log_mapping("墓室 [type] 的守卫 [guard.type] 被直接移除，已停止本房奖励结算 [AREACOORD(src)]")
	stop_tracking()

/obj/effect/z121_tomb_controller/encounter/proc/stop_tracking()
	for(var/mob/living/guard as anything in remaining_guards)
		UnregisterSignal(guard, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING))
	remaining_guards?.Cut()

/obj/effect/z121_tomb_controller/encounter/Destroy()
	stop_tracking()
	return ..()

// 主题奖品独立于宝箱原有的额外抽取，保证至少有一件对应战利品。
/obj/structure/closet/crate/chest/loot_chest/z121_tomb
	icon_state = "chest3"
	base_icon_state = "chest3"
	loot_spawn_dice_string = "1d2+1"
	loot_weighted_list = list(
		/obj/effect/spawner/lootdrop/general_loot_hi = 4,
		/obj/effect/spawner/lootdrop/valuable_jewelry_spawner = 1,
	)
	var/list/primary_loot

/obj/structure/closet/crate/chest/loot_chest/z121_tomb/PopulateContents()
	..()
	if(length(primary_loot))
		var/prize_type = pick(primary_loot)
		new prize_type(src)

/obj/structure/closet/crate/chest/loot_chest/z121_tomb/arena
	name = "断角斗士的战利箱"
	primary_loot = list(
		/obj/item/rogueweapon/greataxe/steel,
		/obj/item/rogueweapon/greatsword/zwei,
		/obj/item/rogueweapon/eaglebeak/lucerne,
		/obj/item/clothing/suit/roguetown/armor/plate,
	)

/obj/structure/closet/crate/chest/loot_chest/z121_tomb/phalanx
	name = "殉葬者的军械箱"
	primary_loot = list(
		/obj/item/rogueweapon/spear/silver,
		/obj/item/rogueweapon/sword/long/silver,
		/obj/item/rogueweapon/mace/warhammer/steel/silver,
		/obj/item/clothing/suit/roguetown/armor/plate/half,
	)

/obj/structure/closet/crate/chest/loot_chest/z121_tomb/brood
	name = "蛛丝缠裹的珠宝箱"
	primary_loot = list(
		/obj/item/clothing/ring/diamond,
		/obj/item/clothing/ring/ruby,
		/obj/item/carvedgem/onyxa/spider,
		/obj/item/ingot/gold,
	)

// 单守卫房只发一件奖品，使用普通宝箱避开 loot_chest 的额外抽取。
/obj/structure/closet/crate/chest/gold/z121_guard
	anchored = TRUE

/obj/structure/closet/crate/chest/gold/z121_guard/gallery
	name = "射廊卫兵的盾箱"

/obj/structure/closet/crate/chest/gold/z121_guard/gallery/PopulateContents()
	..()
	new /obj/item/rogueweapon/shield/wood(src)

/obj/structure/closet/crate/chest/gold/z121_guard/falsevault
	name = "司库的戒匣"

/obj/structure/closet/crate/chest/gold/z121_guard/falsevault/PopulateContents()
	..()
	new /obj/item/clothing/ring/silver(src)

/obj/structure/closet/crate/chest/gold/z121_guard/bog
	name = "猎魔人的遗物箱"

/obj/structure/closet/crate/chest/gold/z121_guard/bog/PopulateContents()
	..()
	var/prize_type = pick(
		/obj/item/clothing/suit/roguetown/armor/plate/half,
		/obj/item/rogueweapon/spear/silver,
		/obj/item/rogueweapon/mace/warhammer/steel/silver,
	)
	new prize_type(src)

// 虚假宝库里与宝箱怪外观相同的真箱。
/obj/structure/closet/crate/chest/z121_rations/PopulateContents()
	..()
	new /obj/item/reagent_containers/food/snacks/rogue/crackerscooked(src)
