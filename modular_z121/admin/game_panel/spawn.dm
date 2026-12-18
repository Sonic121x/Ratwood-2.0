// 位置选项参考 Bubber SpawnPanel（1dc8656aebf）。旧表单、TGUI 和地图点选共用 Ratwood 的生成规则。
/datum/z121_game_spawn
	var/list/paths
	var/count
	var/spawn_dir
	var/custom_name
	var/quality
	var/taint
	var/where
	var/relative
	var/list/offset
	var/continuous
	var/notice

/datum/z121_game_spawn/proc/reject(message)
	notice = message
	return FALSE

/datum/z121_game_spawn/proc/needs_target()
	return where in list("target", "targetportal", "targethand")

/datum/z121_game_spawn/proc/uses_coordinates()
	return where == "onfloor" || where == "portal"

// 点选可以持续多次。只保留独立的参数快照，不存储标记对象或地图目标。
/datum/z121_game_spawn/proc/configure(list/params)
	if(!islist(params))
		return reject("生成参数无效。")
	var/list/selected = params["paths"]
	if(!islist(selected) || !length(selected) || length(selected) > 5)
		return reject("请选中 1 至 5 种类型。")
	paths = list()
	for(var/raw in selected)
		var/path = istext(raw) ? text2path(raw) : null
		if(!path || (path in paths))
			return reject("所选类型不存在或重复。")
		paths += path
	count = params["count"]
	spawn_dir = params["dir"]
	custom_name = params["name"]
	quality = params["quality"]
	taint = isnull(params["taint"]) ? TRUE : params["taint"]
	continuous = isnull(params["continuous"]) ? TRUE : params["continuous"]
	where = params["where"]
	// 已打开的旧表单和旧版 TGUI 仍可能发送原位置键，统一改走传送门。
	switch(where)
		if("frompod")
			where = "portal"
		if("targetpod")
			where = "targetportal"
	// 自定义修改：因管理员游戏面板更新，注释保留原空投坐标条件。
	// if(where == "onfloor" || where == "frompod")
	if(uses_coordinates())
		if(!(params["offsetType"] in list("absolute", "relative")))
			return reject("请选择相对坐标或绝对坐标。")
		relative = params["offsetType"] == "relative"
		var/list/coords = params["offset"]
		if(!islist(coords) || length(coords) != 3)
			return reject("请填写 X、Y、Z 三项坐标。")
		offset = coords.Copy()
	return validate()

/datum/z121_game_spawn/proc/validate()
	if(!z121_role_integer(count, 1, ADMIN_SPAWN_CAP))
		return reject("每种类型的生成数量必须为 1 至 [ADMIN_SPAWN_CAP] 的整数。")
	if(!isnum(spawn_dir) || !(spawn_dir in list(0, NORTH, SOUTH, EAST, WEST, NORTHEAST, NORTHWEST, SOUTHEAST, SOUTHWEST)))
		return reject("请选择有效的方向。")
	if(!istext(custom_name) || length_char(custom_name) > MAX_NAME_LEN)
		return reject("自定义名称不能超过 [MAX_NAME_LEN] 个字符。")
	if(!isnull(quality) && !z121_role_integer(quality, ITEM_QUALITY_RUINED, ITEM_QUALITY_MASTERWORK))
		return reject("物品品质无效。")
	if(!z121_role_integer(taint, 0, 1) || !z121_role_integer(continuous, 0, 1))
		return reject("战利品污染或连续生成选项无效。")
	// 自定义修改：因管理员游戏面板更新，注释保留原空投位置校验。
	// if(!(where in list("onfloor", "frompod", "inhand", "atmarked", "inmarked", "target", "targetpod", "targethand")))
	if(!uses_coordinates() && !needs_target() && !(where in list("inhand", "atmarked", "inmarked")))
		return reject("请选择有效的生成位置。")
	// 自定义修改：因管理员游戏面板更新，注释保留原空投坐标校验。
	// if(where == "onfloor" || where == "frompod")
	if(uses_coordinates())
		var/list/bounds = list(world.maxx, world.maxy, world.maxz)
		for(var/i in 1 to 3)
			if(!z121_role_integer(offset[i], relative ? -bounds[i] : 1, bounds[i]))
				return reject("坐标必须为有效范围内的整数。")
	if(!length(paths) || length(paths) > 5)
		return reject("请选中 1 至 5 种类型。")
	for(var/path in paths)
		if(!ispath(path, /obj) && !ispath(path, /mob) && !ispath(path, /turf))
			return reject("只能生成物体、生物或地块。")
		if(!z121_admin_can_spawn_path(path))
			return reject("这类披风只能在织机上制作。")
		if((where == "inhand" || where == "targethand") && !ispath(path, /obj/item))
			return reject("只有物品可以生成在手中。")
		if(ispath(path, /turf) && !(where in list("onfloor", "atmarked", "target")))
			return reject("地块只能在当前位置、标记所在位置或地图点选位置生成。")
	return TRUE

/datum/z121_game_spawn/proc/resolve_target(mob/user, atom/clicked)
	switch(where)
		// 自定义修改：因管理员游戏面板更新，注释保留原空投坐标分支。
		// if("onfloor", "frompod")
		if("onfloor", "portal")
			if(!relative)
				return locate(offset[1], offset[2], offset[3])
			var/turf/origin = get_turf(user)
			if(origin)
				return locate(origin.x + offset[1], origin.y + offset[2], origin.z + offset[3])
		if("inhand")
			return user
		if("atmarked", "inmarked")
			var/atom/marked = user.client.holder.marked_datum
			if(isatom(marked) && !QDELETED(marked))
				return where == "atmarked" ? get_turf(marked) : marked
		// 自定义修改：因管理员游戏面板更新，注释保留原点选空投分支。
		// if("target", "targetpod", "targethand")
		if("target", "targetportal", "targethand")
			if(!QDELETED(clicked))
				return where == "targethand" ? clicked : get_turf(clicked)

/datum/z121_game_spawn/proc/execute(mob/user, atom/clicked)
	if(QDELETED(user) || user.client?.mob != user || !check_rights_for(user.client, R_SPAWN) || user.client.holder.owner != user.client)
		return reject("你没有生成权限。")
	if(!validate())
		return FALSE
	var/atom/target = resolve_target(user, clicked)
	var/turf/destination = QDELETED(target) ? null : get_turf(target)
	if(!destination)
		return reject("生成位置无效，请检查坐标、标记或点选目标。")
	var/mob/living/recipient
	if(where == "inhand" || where == "targethand")
		if(!isliving(target))
			return reject("请选择能手持物品的生物。")
		recipient = target
		if(!recipient.can_hold_items() || !(recipient.mobility_flags & MOBILITY_PICKUP) || (!recipient.has_left_hand() && !recipient.has_right_hand()))
			return reject("目标目前无法手持物品。")

	var/location = "[format_text(get_building_area_display(destination))] [COORD(destination)]"
	/* 自定义修改：因管理员游戏面板更新，注释保留原空投舱创建逻辑。
	var/obj/structure/closet/supplypod/centcompod/pod
	if(where == "frompod" || where == "targetpod")
		pod = new()
	*/
	var/obj/effect/temp_visual/z121_spawn_gate/gate
	if(where == "portal" || where == "targetportal")
		gate = new(destination)
		if(QDELETED(gate))
			return reject("无法在目标位置打开传送门。")
	var/display_name = sanitize(custom_name)
	var/created = 0
	var/dropped = 0
	for(var/path in paths)
		for(var/i in 1 to count)
			if(QDELETED(target))
				break
			if(ispath(path, /turf))
				var/turf/replacement = destination.ChangeTurf(path)
				if(replacement)
					target = replacement
					destination = replacement
					if(display_name)
						replacement.name = display_name
					created++
				continue
			// 自定义修改：因管理员游戏面板更新，注释保留原空投舱装载逻辑。
			// var/atom/spawned = new path(pod || target)
			// 个别类型初始化时会让出执行权，已经关闭的门不能再作为容器。
			var/atom/spawned = new path(!QDELETED(gate) && !gate.released ? gate : target)
			if(QDELETED(spawned))
				continue
			apply_settings(spawned, display_name)
			if(recipient && !recipient.put_in_hands(spawned))
				dropped++
			created++
	/* 自定义修改：因管理员游戏面板更新，注释保留原空投舱投放逻辑。
	if(pod)
		if(created)
			new /obj/effect/DPtarget(target, pod)
		else
			qdel(pod)
	*/
	if(!QDELETED(gate) && !gate.released)
		if(created)
			gate.open_gate()
		else
			qdel(gate)

	var/total = length(paths) * count
	notice = created == total ? "已生成 [created] 个。" : "已生成 [created] / [total] 个，部分对象未创建或已自行消失。"
	if(gate && created)
		notice = "传送门已开启。[notice]"
	if(dropped)
		notice += "其中 [dropped] 个未能放入手中，已落在脚下。"
	log_admin("[key_name(user)] created [created]/[total] ([count] each of [english_list(paths)]) via [where] at [location]")
	spawn_message_admins("[key_name_admin(user)] 在 [location] 生成了 [created] / [total] 个对象（[jointext(paths, "、")]）。")
	return created > 0

// 只送出本批生成时装入门内的对象。没有入口、通行触发器或与其他传送门的连接。
/obj/effect/temp_visual/z121_spawn_gate
	name = "传送门"
	desc = "短暂开启的单向传送门。"
	icon = 'icons/roguetown/misc/structure.dmi'
	icon_state = "shitportal"
	randomdir = FALSE
	duration = 0.6 SECONDS
	fade_time = 0.5 SECONDS
	var/released = FALSE

/obj/effect/temp_visual/z121_spawn_gate/proc/open_gate()
	playsound(src, 'sound/misc/portalopen.ogg', 50, TRUE)
	transform = matrix().Scale(0.1, 1)
	animate(src, transform = matrix(), time = duration, easing = QUAD_EASING | EASE_OUT)

/obj/effect/temp_visual/z121_spawn_gate/proc/release_batch()
	if(released)
		return
	var/turf/exit_tile = get_turf(src)
	if(!exit_tile)
		return
	released = TRUE
	for(var/atom/movable/traveler as anything in contents.Copy())
		if(!QDELETED(traveler) && traveler.loc == src)
			traveler.forceMove(exit_tile)

/obj/effect/temp_visual/z121_spawn_gate/timed_out()
	release_batch()
	return ..()

/obj/effect/temp_visual/z121_spawn_gate/Destroy()
	// 门被提前清除时仍让尚未送出的对象落地。
	if(length(contents))
		release_batch()
	return ..()

/datum/z121_game_spawn/proc/apply_settings(atom/spawned, display_name)
	spawned.flags_1 |= ADMIN_SPAWNED_1
	if(spawn_dir)
		spawned.setDir(spawn_dir)
	if(!isnull(quality) && isitem(spawned))
		var/obj/item/item = spawned
		if(istype(item, /obj/item/ingot))
			var/obj/item/ingot/ingot = item
			ingot.apply_smelt_quality(quality)
		else if(item.has_item_quality)
			item.apply_quality(null, null, quality)
	if(display_name)
		spawned.name = display_name
		if(ismob(spawned))
			var/mob/creature = spawned
			creature.real_name = display_name
	if(ishuman(spawned))
		var/mob/living/carbon/human/person = spawned
		person.taints_loot = taint
		if(!taint)
			for(var/obj/item/equipment in person.get_equipped_items(TRUE) + person.held_items)
				equipment.unmark_as_looted()

// 旧 HTML 表单发送字符串，未填写的偏移默认值为字面量 x,y,z，未勾选的复选框不随表单提交。
/proc/z121_legacy_game_spawn(mob/user, list/form)
	for(var/field in list("offset", "object_count", "object_dir", "object_name", "object_quality", "taints_loot", "object_where", "offset_type"))
		if(!isnull(form[field]) && !istext(form[field]))
			to_chat(user, span_warning("创建表单包含重复或无效的参数。"))
			return
	var/list/coords = splittext(form["offset"] || "", ",")
	var/list/offset = list(0, 0, 0)
	for(var/i in 1 to min(length(coords), 3))
		offset[i] = text2num(coords[i]) || 0
	var/selected = form["object_list"]
	var/list/params = list(
		"paths" = istext(selected) ? list(selected) : selected,
		"count" = text2num(form["object_count"] || "1"),
		"dir" = text2num(form["object_dir"] || "0"),
		"name" = form["object_name"] || "",
		"quality" = length(form["object_quality"]) ? text2num(form["object_quality"]) : null,
		"taint" = !!form["taints_loot"],
		"where" = form["object_where"] || "onfloor",
		"offsetType" = form["offset_type"] || "relative",
		"offset" = offset,
	)
	var/datum/z121_game_spawn/request = new
	if(!request.configure(params) || !request.execute(user))
		to_chat(user, span_warning(request.notice))
