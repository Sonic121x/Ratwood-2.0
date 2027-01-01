/obj/item/chalk/proc/draw_noc_eye(mob/living/carbon/human/user)
	var/turf/center = get_turf(user)
	if(!user.is_holding(src) || !amount || !noc_clear_ground(center))
		to_chat(user, span_warning("眼纹需要九格连在一起的空地，不能与其他符文交叠。"))
		return
	user.visible_message(span_notice("[user]俯下身，用粉笔勾勒月相与眼纹。"))
	playsound(center, 'sound/magic/chalkdraw.ogg', 75, TRUE)
	if(!do_after(user, 10 SECONDS - user.get_skill_level(/datum/skill/magic/arcane) * 0.5 SECONDS, target = src))
		return
	if(QDELETED(src) || !amount || !user.is_holding(src) || user.loc != center || !isarcyne(user) || !noc_clear_ground(center))
		to_chat(user, span_warning("阵纹已被打断。"))
		return
	new /obj/effect/decal/cleanable/roguerune/noc_tile/eye(center)
	amount--
	if(!amount)
		qdel(src)

/proc/noc_clear_ground(turf/center)
	if(!center || center.x <= 1 || center.y <= 1 || center.x >= world.maxx || center.y >= world.maxy)
		return FALSE
	for(var/turf/T in range(1, center))
		if(!isfloorturf(T) || T.density || locate(/obj/structure) in T)
			return FALSE
		for(var/obj/O in T)
			if(O.density)
				return FALSE
	for(var/obj/effect/decal/cleanable/roguerune/R in range(4, center))
		if(get_dist(R, center) <= R.runesize + 1)
			return FALSE
	return TRUE

/// Each tile has normal 32px hit bounds. The larger artwork is mouse-transparent.
/obj/effect/decal/cleanable/roguerune/noc_tile
	name = "诺克之眼法阵"
	desc = "以粉笔勾出的月相环围绕着一只眼睛。空手、持样本或持储物容器触摸眼纹，可翻阅手稿。空手右击可擦去整座法阵。"
	icon = 'icons/mob/screen_gen.dmi'
	icon_state = "blank"
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	can_be_scribed = FALSE
	var/obj/effect/decal/cleanable/roguerune/noc_tile/eye/manuscript

/obj/effect/decal/cleanable/roguerune/noc_tile/Initialize(mapload, obj/effect/decal/cleanable/roguerune/noc_tile/eye/center)
	. = ..(mapload)
	manuscript = center

/obj/effect/decal/cleanable/roguerune/noc_tile/attack_hand(mob/living/user)
	if(!isarcyne(user))
		to_chat(user, span_notice("眼中的笔迹不断变幻，我读不懂这些奥术符号。"))
		return TRUE
	manuscript?.ui_interact(user)
	return TRUE

/obj/effect/decal/cleanable/roguerune/noc_tile/attackby(obj/item/tool, mob/living/user, params)
	if(user.is_holding(tool) && (noc_sample_value(tool.type) || tool.GetComponent(/datum/component/storage) || istype(tool, /obj/item/void_cube)))
		return attack_hand(user)
	return ..()

/obj/effect/decal/cleanable/roguerune/noc_tile/attack_right(mob/living/user)
	if(!isliving(user) || user.incapacitated() || user.get_active_held_item() || !user.Adjacent(src))
		return
	user.visible_message(span_warning("[user]开始擦拭眼纹。"), span_warning("我开始擦去法阵。五秒后，这座阵的研究与手稿将全部消失。"))
	if(do_after(user, 5 SECONDS, target = src) && !QDELETED(manuscript) && !user.get_active_held_item() && user.Adjacent(src))
		qdel(manuscript)

/obj/effect/decal/cleanable/roguerune/noc_tile/Destroy()
	if(manuscript != src && !QDELETED(manuscript))
		qdel(manuscript)
	manuscript = null
	return ..()

/obj/effect/noc_eye_drawing
	name = "诺克之眼"
	icon = 'modular_z121/noc_eye/noc_eye.dmi'
	icon_state = "tier0"
	pixel_x = -32
	pixel_y = -32
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = SIGIL_LAYER

/obj/effect/decal/cleanable/roguerune/noc_tile/eye
	var/list/tiles = list()
	var/obj/effect/noc_eye_drawing/drawing
	var/points = 0
	var/research_tier = 0
	var/list/notes = list()
	var/static/list/thresholds = list(30, 80, 160, 280)

/obj/effect/decal/cleanable/roguerune/noc_tile/eye/Initialize(mapload)
	. = ..()
	manuscript = src
	drawing = new(loc)
	for(var/turf/T in range(1, src))
		if(T != loc)
			tiles += new /obj/effect/decal/cleanable/roguerune/noc_tile(T, src)

/obj/effect/decal/cleanable/roguerune/noc_tile/eye/Destroy()
	SStgui.close_uis(src)
	for(var/obj/effect/decal/cleanable/roguerune/noc_tile/tile as anything in tiles)
		tile.manuscript = null
		if(!QDELETED(tile))
			qdel(tile)
	tiles = null
	QDEL_NULL(drawing)
	notes = null
	return ..()

/obj/effect/decal/cleanable/roguerune/noc_tile/eye/proc/can_study(mob/user)
	if(QDELETED(src) || !isarcyne(user) || user.incapacitated() || !isturf(user.loc) || user.z != z || get_dist(user, src) > 2)
		return FALSE
	if(user.Adjacent(src))
		return TRUE
	for(var/obj/effect/decal/cleanable/roguerune/noc_tile/tile as anything in tiles)
		if(user.Adjacent(tile))
			return TRUE
	return FALSE

/obj/effect/decal/cleanable/roguerune/noc_tile/eye/ui_status(mob/user, datum/ui_state/state)
	return can_study(user) ? user.shared_ui_interaction(src) : UI_CLOSE

/obj/effect/decal/cleanable/roguerune/noc_tile/eye/ui_interact(mob/user, datum/tgui/ui)
	if(!can_study(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NocEye", name)
		ui.open()

/// Index only loose items on the center tile. Keep the actual objects for atomic crafting.
/obj/effect/decal/cleanable/roguerune/noc_tile/eye/proc/center_materials()
	var/list/stock = list()
	for(var/obj/item/I in loc)
		if(QDELETED(I))
			continue
		if(istype(I, /obj/item/paper/scroll))
			var/obj/item/paper/scroll/paper = I
			if(paper.info || paper.stamps || paper.mailer || paper.seal_label)
				continue
		var/list/pile = stock[I.type]
		if(!pile)
			pile = list()
			stock[I.type] = pile
		pile += I
	return stock

/obj/effect/decal/cleanable/roguerune/noc_tile/eye/ui_static_data(mob/user)
	var/list/catalog = noc_catalog()
	var/list/recipes = list()
	for(var/id in catalog)
		var/datum/noc_recipe/recipe = catalog[id]
		var/list/cost = list()
		for(var/obj/item/material as anything in recipe.ingredients)
			cost += list(list("material" = "[material]", "name" = initial(material.name), "need" = recipe.ingredients[material]))
		recipes += list(list("id" = id, "name" = recipe.title, "school" = recipe.school, "tier" = recipe.tier, "count" = recipe.yield_count, "cost" = cost))
	return list("thresholds" = thresholds, "recipes" = recipes)

/obj/effect/decal/cleanable/roguerune/noc_tile/eye/ui_data(mob/user)
	var/list/data = list()
	data["points"] = points
	data["level"] = research_tier
	data["samples"] = research_tier < length(thresholds) ? noc_held_samples(user) : list()
	data["notes"] = notes
	var/list/catalog = noc_catalog()
	var/list/stock = center_materials()
	var/list/counts = list()
	var/list/available = list()
	for(var/id in catalog)
		var/datum/noc_recipe/recipe = catalog[id]
		var/ready = research_tier >= recipe.tier
		for(var/material in recipe.ingredients)
			var/have = length(stock[material])
			if(have)
				counts["[material]"] = have
			if(have < recipe.ingredients[material])
				ready = FALSE
		if(ready)
			available[id] = TRUE
	data["stock"] = counts
	data["ready"] = available
	data["chants"] = research_tier ? noc_chant_entries(user) : list()
	return data

/obj/effect/decal/cleanable/roguerune/noc_tile/eye/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE
	var/mob/living/carbon/human/user = ui.user
	if(usr != user || !can_study(user) || user.shared_ui_interaction(src) != UI_INTERACTIVE)
		return FALSE
	switch(action)
		if("study")
			if(research_tier == 4 || !istext(params["material"]))
				return FALSE
			var/material = text2path(params["material"])
			var/value = noc_sample_value(material)
			if(!value)
				return FALSE
			var/sample_name
			for(var/obj/item/source in user.held_items)
				if(!QDELETED(source) && source.loc == user && REF(source) == params["source"])
					sample_name = source.noc_consume_sample(material, user)
					break
			if(!sample_name)
				to_chat(user, span_warning("手中物品或容器内的样本已变动，请重新选择。"))
				return TRUE
			var/observation
			if(ispath(material, /obj/item/magic/melded))
				observation = "三股纹路一齐显现，在瞳孔中结成同心环。"
			else if(ispath(material, /obj/item/magic/infernal))
				observation = "暗红的火沿着粉笔走过，冷却后留下细密的刻痕。"
			else if(ispath(material, /obj/item/magic/fae))
				observation = "眼睑下浮出叶脉般的细线，迎着月纹渐渐舒展。"
			else
				observation = "细粒一颗颗归入月相的刻度，最后一颗落在瞳边。"
			var/entry = "[user.real_name]研读[sample_name]（+[value]）。[observation]"
			points += value
			if(points >= thresholds[research_tier + 1])
				research_tier++
				drawing.icon_state = "tier[research_tier]"
				var/list/discoveries = list()
				var/list/catalog = noc_catalog()
				for(var/id in catalog)
					var/datum/noc_recipe/recipe = catalog[id]
					if(recipe.tier == research_tier)
						discoveries += recipe.title
				if(research_tier == 1)
					discoveries += "个人吟唱改写"
				entry += " 第[research_tier]重月相显现，解开了[jointext(discoveries, "、")]。"
			notes.Insert(1, entry)
			if(length(notes) > 20)
				notes.Cut(21)
		if("craft")
			if(!istext(params["id"]))
				return FALSE
			var/list/catalog = noc_catalog()
			var/datum/noc_recipe/recipe = catalog[params["id"]]
			if(!recipe || recipe.tier > research_tier)
				return FALSE
			var/list/stock = center_materials()
			var/list/consume = list()
			for(var/material in recipe.ingredients)
				var/list/pile = stock[material]
				var/need = recipe.ingredients[material]
				if(length(pile) < need)
					to_chat(user, span_warning("阵心的材料不足。"))
					return TRUE
				consume += pile.Copy(1, need + 1)
			for(var/obj/item/I as anything in consume)
				qdel(I)
			var/held_count = 0
			for(var/i in 1 to recipe.yield_count)
				var/obj/item/product
				if(recipe.lesson)
					product = new /obj/item/noc_lesson(user.loc, recipe.lesson)
				else
					product = new recipe.product(user.loc)
				if(user.put_in_active_hand(product) || user.put_in_inactive_hand(product))
					held_count++
			var/delivery = "落在我脚下"
			if(held_count == recipe.yield_count)
				delivery = "落入我手中"
			else if(held_count)
				delivery = "中有[held_count]件落入我手中，另[recipe.yield_count - held_count]件落在我脚下"
			to_chat(user, span_notice("月纹收拢，[recipe.yield_count]件[recipe.title][delivery]。"))
		if("chant", "restore")
			if(!research_tier || !noc_edit_chant(user, params, action == "restore"))
				return FALSE
		else
			return FALSE
	return TRUE
