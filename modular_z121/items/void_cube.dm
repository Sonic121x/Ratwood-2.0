#define Z121_CUBE_PAGE_SIZE 20
#define Z121_CUBE_EXTRACT_LIMIT 100
#define Z121_CUBE_COIN_STACK 20

// Counted records contain only a canonical type and a quantity. Sealed and old
// snapshot records stay separate: opening the UI must never normalize old items.
/obj/item/void_cube
	name = "虚空魔方"
	desc = "一枚刻满虚空纹路的黄铜魔方。可收纳手中或地上的物品。普通物资会合并计数，取出时恢复默认状态。装备、卷轴、技能书和容器则完整封存。"
	icon = 'modular_z121/icon/item.dmi'
	icon_state = "void_cube"
	w_class = WEIGHT_CLASS_SMALL
	dropshrink = 0.65
	grid_width = 32
	grid_height = 32
	var/list/stored_data = list()
	var/next_record_id = 1
	var/obj/effect/z121_void_cube_vault/vault
	var/list/cube_sessions = list()
	var/busy = FALSE

/obj/effect/z121_void_cube_vault
	name = "虚空封存空间"
	invisibility = INVISIBILITY_ABSTRACT
	mouse_opacity = 0

/obj/item/void_cube/Initialize(mapload)
	. = ..()
	vault = new(null)

/obj/item/void_cube/Destroy()
	SStgui.close_uis(src)
	for(var/mob/user as anything in cube_sessions)
		qdel(cube_sessions[user])
	cube_sessions.Cut()
	var/turf/destination = get_turf(src)
	var/list/data_to_release = list()
	for(var/list/record in stored_data)
		unseal_record(record)
		if(!("item" in record))
			data_to_release += list(record.Copy())
	if(!QDELETED(vault))
		if(destination)
			for(var/obj/item/I in vault.contents.Copy())
				I.forceMove(destination)
		qdel(vault)
	vault = null
	if(destination && length(data_to_release))
		// This worker owns its records and outlives the deleted cube.
		new /datum/z121_void_cube_release(destination, data_to_release)
	stored_data.Cut()
	return ..()

/obj/item/void_cube/proc/can_operate(mob/user)
	if(QDELETED(src) || !isliving(user) || QDELETED(user) || user.incapacitated())
		return FALSE
	return loc == user || (isturf(loc) && user.Adjacent(src))

/obj/item/void_cube/proc/can_use_cube(mob/user)
	return can_operate(user) && ui_status(user, ui_state(user)) == UI_INTERACTIVE

// Build once per UI refresh. Other consumers can remove records directly.
// Only records that reach the UI need an ID, including pre-ID snapshots.
/obj/item/void_cube/proc/index_records()
	var/list/by_id = list()
	var/list/unassigned = list()
	for(var/list/record in stored_data)
		var/id = record["id"]
		if(istext(id) && length(id) && !by_id[id])
			by_id[id] = record
		else
			unassigned += list(record)
	for(var/list/record in unassigned)
		var/id
		do
			id = "entry_[next_record_id++]"
		while(by_id[id])
		record["id"] = id
		by_id[id] = record
	return by_id

/obj/item/void_cube/proc/find_record(id)
	if(!istext(id))
		return null
	for(var/list/record in stored_data)
		if(record["id"] == id)
			return record
	return null

/obj/item/void_cube/proc/record_name(list/record)
	var/obj/item/I = record["item"]
	if(!QDELETED(I) && I.loc == vault)
		return I.name
	if(record["mode"] == "counted")
		var/item_path = record["type"]
		return initial(item_path:name)
	return record["name"]

/obj/item/void_cube/proc/storage_reason(obj/item/target, mob/user, ground = FALSE)
	if(!can_operate(user))
		return "现在无法操作虚空魔方。"
	if(QDELETED(target))
		return "物品已不在原处。"
	if(!ground && (target.loc != user || !user.is_holding(target)))
		return "只能存入此刻拿在手上的物品。"
	if(istype(target, /obj/item/void_cube))
		return "虚空魔方不能收纳自身或另一枚魔方。"
	if(target.item_flags & (ABSTRACT | DROPDEL))
		return "这件物品无法安全存入。"
	if(HAS_TRAIT(target, TRAIT_NODROP))
		return "这件物品无法脱手。"
	for(var/atom/A as anything in target.GetAllContents())
		if(ismob(A) || istype(A, /obj/item/void_cube))
			return "物品内部不能包含生物或任何虚空魔方。"
		var/datum/component/storage/S = A.GetComponent(/datum/component/storage)
		if(S)
			var/datum/component/storage/concrete/master = S.master()
			if(S.real_location() != A || (master && length(master.slaves)))
				return "连接外部或共享储物空间的容器不能封存。"
	if(!should_seal(target) && !counted_spec(target))
		return "无法确定物品的类型或实际数量，未存入。"
	return null

/obj/item/void_cube/proc/should_seal(obj/item/I)
	// 天穹仪与本局唯一的新星相连，封存原物才能保留星门和冷却。
	if(istype(I, /obj/item/celestial_orrery))
		return TRUE
	// Learning scrolls keep their type after use; used/oneuse, names and icons
	// are instance state. Recreating the type would grant a fresh use. Preserve
	// the whole family, including unused scrolls and spell-point/skill books.
	if(istype(I, /obj/item/book/granter) || istype(I, /obj/item/teleportation_scroll) || istype(I, /obj/item/enchantmentscroll) || istype(I, /obj/item/paper/scroll))
		return TRUE
	if(istype(I, /obj/item/clothing) || istype(I, /obj/item/rogueweapon) || istype(I, /obj/item/gun) || istype(I, /obj/item/melee))
		return TRUE
	// Some optional modules use the alternate weapon hierarchy.
	var/weapon_path = text2path("/obj/item/weapon")
	if(weapon_path && istype(I, weapon_path))
		return TRUE
	if(istype(I, /obj/item/storage) || I.GetComponent(/datum/component/storage) || length(I.contents))
		return TRUE
	// Snacks contain nutrition reagents but are food, not liquid containers.
	if(!istype(I, /obj/item/reagent_containers/food/snacks) && (istype(I, /obj/item/reagent_containers) || I.reagents))
		return TRUE
	return FALSE

/obj/item/void_cube/proc/counted_spec(obj/item/I)
	if(should_seal(I))
		return null
	var/item_path = I.type
	var/amount = 1
	if(istype(I, /obj/item/natural/bundle))
		var/obj/item/natural/bundle/B = I
		item_path = B.stacktype
		amount = B.amount
	else if(istype(I, /obj/item/construction/bundle))
		var/obj/item/construction/bundle/B = I
		item_path = B.stacktype
		amount = B.amount
	else if(istype(I, /obj/item/roguecoin))
		var/obj/item/roguecoin/C = I
		// Pile subtypes randomize on Initialize; use the single-coin type.
		for(var/coin_path in list(/obj/item/roguecoin/gold, /obj/item/roguecoin/silver, /obj/item/roguecoin/copper, /obj/item/roguecoin/inqcoin, /obj/item/roguecoin/gilbranze))
			if(C.base_type == initial(coin_path:base_type))
				item_path = coin_path
				break
		amount = C.quantity
	else
		// This checkout has no /obj/item/stack definition. Support that optional
		// hierarchy without introducing a compile-time dependency on it.
		var/stack_path = text2path("/obj/item/stack")
		if(stack_path && istype(I, stack_path) && hasvar(I, "amount"))
			amount = I.vars["amount"]
	if(!ispath(item_path, /obj/item) || ispath(item_path, /obj/item/void_cube) || !isnum(amount) || amount < 1 || amount != round(amount))
		return null
	return list("mode" = "counted", "type" = item_path, "count" = amount)

/obj/item/void_cube/proc/unseal_record(list/record)
	var/list/locks = record["locks"]
	if(!islist(locks))
		return
	for(var/list/lock_record in locks)
		var/datum/component/storage/S = lock_record["storage"]
		if(!QDELETED(S))
			S.set_locked(src, lock_record["locked"])
	record["locks"] = null

// All callers hold the cube's operation lock, including click-based transfers.
/obj/item/void_cube/proc/store_item(obj/item/target, mob/user)
	var/reason = storage_reason(target, user)
	if(reason)
		return cube_result(reason)
	if(QDELETED(vault))
		vault = new(null)
	var/list/record = list("name" = target.name, "item" = target)
	var/list/locks = list()
	record["locks"] = locks
	for(var/atom/A as anything in target.GetAllContents())
		var/datum/component/storage/S = A.GetComponent(/datum/component/storage)
		if(S)
			locks += list(list("storage" = S, "locked" = S.locked))
			S.set_locked(src, TRUE)
	var/transferred = FALSE
	try
		transferred = user.transferItemToLoc(target, vault)
	catch(var/exception/transfer_error)
		log_runtime("Void cube inventory transfer failed: [transfer_error]")
	if(!transferred || QDELETED(target) || target.loc != vault)
		if(!QDELETED(target) && target.loc == vault)
			stored_data += list(record)
			return cube_result("转移异常，已改为封存[record["name"]]原件。", 1)
		unseal_record(record)
		return cube_result("无法转移[record["name"]]，未存入。")
	// Keep a recovery record until normalization commits. A failed callback must
	// not leave an unreachable object in the private vault.
	stored_data += list(record)
	// Re-evaluate after dropped()/movement callbacks, before deleting anything.
	if(should_seal(target))
		return cube_result("已封存[target.name]，保留原物品及内容。", 1, "success")
	var/list/spec = counted_spec(target)
	if(!spec)
		return cube_result("[target.name]数量发生变化，已改为封存原件。", 1)
	var/list/existing
	for(var/list/candidate in stored_data)
		if(candidate["mode"] == "counted" && candidate["type"] == spec["type"])
			existing = candidate
			break
	var/old_count = existing ? existing["count"] : 0
	var/new_count = old_count + spec["count"]
	if(new_count > SHORT_REAL_LIMIT || new_count - old_count != spec["count"])
		return cube_result("[target.name]数量超出可精确记录的范围，已改为封存原件。", 1)
	if(existing)
		existing["count"] = new_count
	else
		stored_data += list(spec)
	try
		qdel(target)
	catch(var/exception/deletion_error)
		log_runtime("Void cube normalization deletion failed: [deletion_error]")
	if(!QDELETED(target))
		if(existing)
			existing["count"] = old_count
		else
			stored_data -= list(spec)
		return cube_result("[record["name"]]无法数据化，已改为封存原件。", 1)
	stored_data -= list(record)
	// Keep the most recently deposited record last, retaining its stable ID.
	if(existing)
		stored_data -= list(existing)
		stored_data += list(existing)
	return cube_result("已存入[record_name(spec)] × [spec["count"]]，库存 [new_count]。", spec["count"], "success")

/obj/item/void_cube/proc/retrieve_item(id, mob/user, amount, floor_only = FALSE)
	if(!can_use_cube(user))
		return cube_result("现在无法操作虚空魔方。")
	var/list/record = find_record(id)
	if(!record)
		return cube_result("物品已被取走，请重新选择。")
	var/turf/destination = get_turf(user)
	if(!destination)
		return cube_result("当前位置无法释放物品。")
	var/label = record_name(record)
	if(!valid_amount(record, amount))
		return cube_result("[label]的提取数量无效或库存不足。")
	var/released = 0
	var/in_hands = 0
	if(record["mode"] == "counted")
		while(released < amount && can_operate(user) && get_turf(user) == destination)
			var/list/created = z121_void_cube_materialize(record, amount - released)
			if(!created)
				break
			var/obj/item/I = created["item"]
			// Older records can be larger than the single-unit precision limit.
			var/after = record["count"] - created["count"]
			if(record["count"] - after != created["count"])
				qdel(I)
				break
			var/placement = z121_void_cube_place(I, destination, user, floor_only)
			if(!placement)
				if(!QDELETED(I))
					qdel(I)
				break
			// A coin pile may already have merged on the floor. Count the original units.
			released += created["count"]
			record["count"] = after
			if(placement == "hand")
				in_hands += created["count"]
		if(record["count"] <= 0)
			stored_data -= list(record)
	else
		var/obj/item/I
		if("item" in record)
			I = record["item"]
			if(QDELETED(I) || QDELETED(vault) || I.loc != vault)
				return cube_result("封存的[label]已失效，记录保留供检查。")
		else
			I = z121_void_cube_restore_legacy(record)
			if(QDELETED(I))
				return cube_result("[label]的旧快照无法完整还原，记录仍被保留。")
		var/placement = z121_void_cube_place(I, destination, user, floor_only)
		if(!placement)
			if(!("item" in record) && !QDELETED(I))
				qdel(I)
			return cube_result("[label]取回失败，记录仍被保留。")
		stored_data -= list(record)
		unseal_record(record)
		released = 1
		in_hands = placement == "hand" ? 1 : 0
	var/summary = "已取出[label] × [released]（手中 [in_hands]，脚下 [released - in_hands]）"
	if(record["mode"] == "counted")
		summary += "，库存 [record["count"]]"
	if(released < amount)
		summary += "，另有 [amount - released] 未能取出"
	return cube_result("[summary]。", released, released == amount ? "success" : "warning", in_hands, released - in_hands)

// Produces one normal object/stack and reports how many base units it represents.
// No runtime item/reagent/component state is copied into counted records.
/proc/z121_void_cube_materialize(list/record, requested)
	var/item_path = record["type"]
	if(!ispath(item_path, /obj/item) || ispath(item_path, /obj/item/void_cube) || requested < 1)
		return null
	var/spawn_path = item_path
	var/units = 1
	var/bundle_path
	if(ispath(item_path, /obj/item/natural) || ispath(item_path, /obj/item/construction))
		bundle_path = initial(item_path:bundletype)
	if(requested > 1 && (ispath(bundle_path, /obj/item/natural/bundle) || ispath(bundle_path, /obj/item/construction/bundle)))
		if(initial(bundle_path:stacktype) == item_path && initial(bundle_path:maxamount) >= 2)
			spawn_path = bundle_path
			units = min(requested, initial(bundle_path:maxamount))
	var/obj/item/I
	try
		I = new spawn_path(null)
		if(QDELETED(I))
			return null
		if(istype(I, /obj/item/roguecoin))
			var/obj/item/roguecoin/C = I
			units = min(requested, Z121_CUBE_COIN_STACK)
			C.set_quantity(units)
		else if(istype(I, /obj/item/natural/bundle))
			var/obj/item/natural/bundle/B = I
			B.amount = units
			B.update_bundle()
		else if(istype(I, /obj/item/construction/bundle))
			var/obj/item/construction/bundle/B = I
			B.amount = units
			B.update_bundle()
		else
			var/stack_path = text2path("/obj/item/stack")
			if(stack_path && istype(I, stack_path) && hasvar(I, "amount") && hasvar(I, "max_amount"))
				units = min(requested, I.vars["max_amount"])
				I.vars["amount"] = units
				I.update_icon()
	catch(var/exception/error)
		log_runtime("Void cube materialization failed: [error]")
		if(!QDELETED(I))
			qdel(I)
		return null
	if(QDELETED(I) || I.type != spawn_path || units < 1)
		if(!QDELETED(I))
			qdel(I)
		return null
	return list("item" = I, "count" = units)

// Return the actual placement, including successful native coin merges.
/proc/z121_void_cube_place(obj/item/I, turf/destination, mob/user, floor_only = FALSE)
	if(QDELETED(I) || !destination)
		return FALSE
	try
		// Try hands without first crossing a turf (which can merge coins).
		if(user && !floor_only)
			if(!user.get_active_held_item() && user.put_in_active_hand(I))
				return "hand"
			for(var/hand_index = 1, !QDELETED(I) && hand_index <= length(user.held_items), hand_index++)
				if(hand_index != user.active_hand_index && !user.held_items[hand_index] && user.put_in_hand(I, hand_index))
					return "hand"
		if(!QDELETED(I))
			I.forceMove(destination)
	catch(var/exception/placement_error)
		// Movement/equip callbacks can fail after moving the item. Inspect its
		// final location before deciding whether its data should be consumed.
		log_runtime("Void cube placement callback failed: [placement_error]")
	if(QDELETED(I))
		// Coins can be deleted by a successful native merge during forceMove.
		return (istype(I, /obj/item/roguecoin) && I:quantity <= 0) ? "floor" : FALSE
	if(user && I.loc == user && user.is_holding(I))
		return "hand"
	if(I.loc != destination)
		return FALSE
	I.layer = initial(I.layer)
	I.plane = initial(I.plane)
	if(user)
		try
			I.dropped(user)
		catch(var/exception/drop_error)
			// Placement already succeeded; retrying would duplicate an item.
			log_runtime("Void cube floor drop callback failed: [drop_error]")
	return "floor"

// Compatibility only: new liquid containers always keep their original object.
/proc/z121_void_cube_restore_legacy(list/record)
	var/item_path = record["type"]
	if(!ispath(item_path, /obj/item) || ispath(item_path, /obj/item/void_cube))
		return null
	var/list/liquids = record["reagents"]
	var/total = 0
	for(var/list/R in liquids)
		if(!GLOB.chemical_reagents_list[R["type"]] || !isnum(R["volume"]) || R["volume"] <= 0)
			return null
		total += R["volume"]
	var/obj/item/I = new item_path(null)
	if(QDELETED(I))
		return null
	if(total && (!I.reagents || I.reagents.maximum_volume < total))
		qdel(I)
		return null
	if(islist(liquids) && I.reagents)
		I.reagents.clear_reagents()
		for(var/list/R in liquids)
			var/temperature = R["temperature"]
			if(!isnum(temperature))
				temperature = 300
			if(!I.reagents.add_reagent(R["type"], R["volume"], R["data"], temperature, TRUE))
				qdel(I)
				return null
	I.name = record["name"]
	I.desc = record["desc"]
	if(record["amount"] != null && hasvar(I, "amount"))
		I.vars["amount"] = record["amount"]
	if(record["integrity"] != null)
		I.obj_integrity = record["integrity"]
	return I

/datum/z121_void_cube_release
	var/turf/destination
	var/list/records

/datum/z121_void_cube_release/New(turf/release_turf, list/release_records)
	..()
	destination = release_turf
	records = release_records
	addtimer(CALLBACK(src, PROC_REF(release_batch)), 1)

/datum/z121_void_cube_release/proc/release_batch()
	// At most 25 objects per tick, even for an unlimited counted inventory.
	for(var/i = 1, i <= 25 && length(records), i++)
		var/list/record = records[1]
		var/list/created
		if(record["mode"] == "counted")
			created = z121_void_cube_materialize(record, min(record["count"], Z121_CUBE_EXTRACT_LIMIT))
		else
			var/obj/item/legacy = z121_void_cube_restore_legacy(record)
			if(!QDELETED(legacy))
				created = list("item" = legacy, "count" = 1)
		if(!created || !z121_void_cube_place(created["item"], destination))
			if(created)
				qdel(created["item"])
			log_runtime("Void cube destruction could not release [record["type"]].")
			records.Cut(1, 2)
			continue
		if(record["mode"] == "counted")
			record["count"] -= created["count"]
			if(record["count"] > 0)
				continue
		records.Cut(1, 2)
	if(length(records))
		addtimer(CALLBACK(src, PROC_REF(release_batch)), 1)
	else
		qdel(src)

#include "void_cube_actions.dm"
#include "void_cube_gather.dm"
#include "void_cube_ui.dm"

#undef Z121_CUBE_PAGE_SIZE
#undef Z121_CUBE_EXTRACT_LIMIT
#undef Z121_CUBE_COIN_STACK
