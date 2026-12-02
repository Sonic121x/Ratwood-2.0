/datum/crafting_recipe/roguetown/survival/z121_fulu_paper
	name = "符纸（两张）"
	result = /obj/item/z121_fulu_paper
	reqs = list(/obj/item/paper/scroll = 1)
	subtype_reqs = FALSE
	skillcraft = null
	craftdiff = 0
	time = 1 SECONDS
	display_category = ITEM_CAT_RAW_MATERIAL_ORGANIC
	verbage_simple = "裁纸"
	verbage = "裁纸"

// 制作菜单按类型汇总材料。卷轴还须逐件核对，以免一旁的书信被当成白卷裁开。
/datum/component/personal_crafting/proc/find_fulu_scroll(mob/user)
	for(var/obj/item/paper/scroll/scroll in get_environment(user))
		if(scroll.type != /obj/item/paper/scroll || QDELETED(scroll) || !scroll.can_craft_with() || (scroll.flags_1 & HOLOGRAM_1))
			continue
		if(scroll.info || scroll.writer_draft || scroll.fields || scroll.stamps || length(scroll.stamped) || scroll.seal_label)
			continue
		if(scroll.mailer || scroll.mailedto || scroll.cached_mailer || scroll.cached_mailedto || scroll.trapped || scroll.rigged || scroll.contact_poison)
			continue
		return scroll

/datum/component/personal_crafting/check_contents(datum/crafting_recipe/R, list/contents)
	. = ..()
	if(. && istype(R, /datum/crafting_recipe/roguetown/survival/z121_fulu_paper))
		return !!find_fulu_scroll(parent)

/datum/component/personal_crafting/construct_item(mob/user, datum/crafting_recipe/R)
	if(!istype(R, /datum/crafting_recipe/roguetown/survival/z121_fulu_paper))
		return ..()
	if(HAS_TRAIT(user, TRAIT_CURSE_MALUM))
		to_chat(user, span_warning("你被诅咒的双手颤抖不止，根本无法制作任何东西……玛勒姆不允许如此。"))
		return FALSE
	if(user.doing || !find_fulu_scroll(user))
		return FALSE
	var/turf/place = get_step(user, user.dir)
	if(!isopenturf(place))
		place = get_turf(user)
	if(!place)
		return FALSE
	playsound(place, R.craftsound, 100, TRUE)
	// 与无技能手工配方一样，每次尝试耗时一秒，成功率上限为 99%。
	for(var/attempt in 1 to 100)
		if(!do_after(user, R.time, target = user))
			return FALSE
		var/obj/item/paper/scroll/scroll = find_fulu_scroll(user)
		if(!scroll)
			return FALSE
		if(!prob(99))
			to_chat(user, span_danger("我没能裁好符纸。[user.client?.prefs.showrolls ? "（成功率 99%）" : ""]"))
			continue
		// 扣料与产出之间不等待，合用同一卷轴的下一位制作者须重新找到材料。
		qdel(scroll)
		var/obj/item/z121_fulu_paper/paper = new(place)
		paper.OnCrafted(user.dir, user)
		paper.was_crafted = TRUE
		paper.add_fingerprint(user)
		user.visible_message(span_notice("[user]将空白卷轴裁成了两张符纸。"), span_notice("我将卷轴裁成了两张符纸。"))
		user.log_message("crafted [paper.name] ([R.type])", LOG_GAME)
		return TRUE
	return FALSE

/obj/item/z121_fulu_paper
	name = "符纸"
	desc = "裁成长条的淡黄纸，留给符师蘸血书符。一张空白卷轴可以裁出两张。"
	icon = 'modular_z121/spells/fulu/fulu.dmi'
	icon_state = "blank"
	w_class = WEIGHT_CLASS_TINY
	grid_width = 32
	grid_height = 32
	resistance_flags = FLAMMABLE
	max_integrity = 30
	drop_sound = 'sound/foley/dropsound/paper_drop.ogg'
	var/quantity = 1
	var/const/max_quantity = 10

/obj/item/z121_fulu_paper/OnCrafted(dirin, mob/user)
	set_quantity(2)
	return ..()

/obj/item/z121_fulu_paper/examine(mob/user)
	. = ..()
	. += span_info("共 [quantity]/[max_quantity] 张。单张占一格，两张以上占两格。用空手点击另一只手中的纸叠可抽出一张。")

/obj/item/z121_fulu_paper/proc/set_quantity(count)
	if(count < 1 || count > max_quantity)
		return FALSE
	if((quantity == 1) == (count == 1))
		quantity = count
		return TRUE
	var/width = count == 1 ? 32 : 64
	var/datum/component/storage/storage = loc?.GetComponent(/datum/component/storage)
	storage = storage?.master()
	var/list/cell = storage?.first_coordinates_item?[src]
	if(cell && width > grid_width && !storage.validate_grid_coordinates("[cell[1]],[cell[2]]", width, 32, src))
		return FALSE
	quantity = count
	grid_width = width
	grid_height = 32
	if(cell)
		storage.update_item(src)
		storage.refresh_mob_views()
	return TRUE

/obj/item/z121_fulu_paper/proc/use_sheets(count)
	if(QDELETED(src) || count <= 0 || count > quantity)
		return FALSE
	if(count < quantity)
		return set_quantity(quantity - count)
	quantity = 0
	qdel(src)
	return TRUE

/obj/item/z121_fulu_paper/attack_hand(mob/user)
	if(quantity < 2 || user.get_inactive_held_item() != src || user.get_active_held_item() || user.incapacitated())
		return ..()
	use_sheets(1)
	user.put_in_hands(new /obj/item/z121_fulu_paper(get_turf(user)))
	return TRUE

/obj/item/z121_fulu_paper/pre_attack(atom/target, mob/living/user, params)
	if(!istype(target, /obj/item/z121_fulu_paper))
		return ..()
	var/obj/item/z121_fulu_paper/other = target
	if(src == other || QDELETED(other) || !user.is_holding(src) || !user.CanReach(other))
		return TRUE
	var/transfer = min(quantity, max_quantity - other.quantity)
	if(!transfer)
		to_chat(user, span_warning("这叠符纸已有十张。"))
	else if(!other.set_quantity(other.quantity + transfer))
		to_chat(user, span_warning("符纸旁边得再空出一格才能叠放。"))
	else
		use_sheets(transfer)
		to_chat(user, span_notice("我把符纸叠好，共 [other.quantity] 张。"))
	return TRUE
