// 随机法术书等会在初始化中替换自身。地图全部加载后只登记一次，跨战斗沿用原件身份。
/area/rogue/under/cave/licharena/bossroom
	var/list/z121_lich_presets

/area/rogue/under/cave/licharena/bossroom/Initialize()
	. = ..()
	RegisterSignal(SSatoms, COMSIG_SUBSYSTEM_POST_INITIALIZE, PROC_REF(z121_record_lich_presets))

/area/rogue/under/cave/licharena/bossroom/proc/z121_record_lich_presets()
	SIGNAL_HANDLER
	UnregisterSignal(SSatoms, COMSIG_SUBSYSTEM_POST_INITIALIZE)
	z121_lich_presets = list()
	for(var/turf/tile in src)
		if(tile.teleport_restricted || (locate(/obj/effect/oneway/lich) in tile))
			continue
		for(var/obj/item/item in tile.GetAllContentsIgnoring(GLOB.typecache_mob))
			if(!QDELETED(item))
				z121_lich_presets[WEAKREF(item)] = tile.z

/datum/z121_lich_controller/proc/fallen_in_room(mob/living/body)
	return !QDELETED(body) && body.stat == DEAD && (body.weak_reference in fallen_challengers) && fallen_challengers[body.weak_reference] == body.timeofdeath && in_arena(body)

// 仅由战败后的完整重置调用。正常击杀、短暂空场和本体越界归位都不清场。
/datum/z121_lich_controller/proc/clear_challenge_supplies()
	var/area/rogue/under/cave/licharena/bossroom/room = arena
	if(!istype(room) || isnull(room.z121_lich_presets))
		fallen_challengers.Cut()
		return
	for(var/datum/weakref/body_ref as anything in fallen_challengers)
		var/mob/living/body = body_ref.resolve()
		if(fallen_in_room(body))
			clear_fallen_gear(body, room.z121_lich_presets)

	// 先卸遗体装备，再收地面上的物品。浅水和桌面同样在内，箱柜和活人不作为清理入口。
	for(var/turf/tile in room)
		if(!in_arena(tile))
			continue
		for(var/obj/item/item in tile.contents.Copy())
			if(!QDELETED(item) && item.loc == tile)
				clear_supply(item, tile, room.z121_lich_presets)
	fallen_challengers.Cut()

/datum/z121_lich_controller/proc/clear_fallen_gear(mob/living/body, list/presets)
	var/turf/tile = get_turf(body)
	var/list/embedded = body.get_embedded_objects()
	body.spill_embedded_objects()
	// 遗体若躺在箱内，取出的箭矢会落在箱内而非地面。
	for(var/obj/item/missile in embedded)
		if(!QDELETED(missile) && missile.loc == body.loc && missile.loc != tile)
			clear_supply(missile, tile, presets)

	var/list/gear = body.held_items.Copy()
	if(ishuman(body))
		var/mob/living/carbon/human/human = body
		// 先处理附属槽，避免脱下腰带、裤子和护甲时自动掉入尸体所在的容器。
		gear |= list(human.beltr, human.beltl, human.s_store, human.l_store, human.r_store)
		gear |= human.get_all_slots()
	else
		gear |= body.get_equipped_items(TRUE)
	for(var/obj/item/item in gear)
		if(!fallen_in_room(body))
			break
		if(!QDELETED(item) && item.loc == body && !(item.item_flags & ABSTRACT))
			clear_supply(item, tile, presets, TRUE)

// 从内到外清物资。角色及其身体（包括背包里的无头骑士头颅）必须整体保全。
// 原装容器可以后来装进玩家物品，所以仍需检查其内容物。
/datum/z121_lich_controller/proc/clear_supply(atom/movable/entry, turf/tile, list/presets, release_kept = FALSE)
	var/obj/item/item = entry
	var/keep_whole = ismob(entry) || isbodypart(entry) || isorgan(entry)
	var/keep = keep_whole || (entry.weak_reference && presets[entry.weak_reference] == tile.z)
	if(keep && release_kept)
		var/mob/wearer = entry.loc
		if(istype(wearer) && istype(item))
			wearer.transferItemToLoc(item, tile, force = TRUE)
		else if(!istype(item) || !item.remove_item_from_storage(tile))
			entry.forceMove(tile)
		if(entry.loc != tile)
			return FALSE
	// 无头骑士离体的头颅另有头盔和面罩槽。只清理本轮阵亡者的装备，不动脑和眼睛。
	if(istype(entry, /obj/item/bodypart/head/dullahan))
		var/obj/item/bodypart/head/dullahan/head = entry
		if(length(head.head_items) && fallen_in_room(head.original_owner))
			for(var/slot in head.head_items)
				var/obj/item/worn = head.head_items[slot]
				if(!QDELETED(worn) && worn.loc == head)
					clear_supply(worn, tile, presets, TRUE)
			head.head_items.Cut()
			head.update_icon_dropped()
	if(keep_whole)
		return TRUE
	var/remove = !keep && istype(item) && !(item.item_flags & ABSTRACT)
	var/atom/container = entry.loc
	for(var/atom/movable/nested in entry.contents.Copy())
		if(QDELETED(nested) || nested.loc != entry)
			continue
		if(!clear_supply(nested, tile, presets, remove || (release_kept && !keep)))
			return FALSE
	if(remove && !QDELETED(item) && item.loc == container)
		qdel(item)
	return TRUE
