// 每款保留最后一次结算的弱引用。即使新披风马上被销毁，先前开工的人也能识别出本次竞制已经结束。
GLOBAL_LIST_EMPTY(z121_arcane_capes)

/datum/z121_cape_weaving
	var/datum/crafting_recipe/recipe
	var/datum/weakref/previous
	var/turf/site
	var/paid = FALSE

/datum/component/personal_crafting
	var/datum/z121_cape_weaving/z121_weaving

/datum/component/personal_crafting/construct_item(mob/user, datum/crafting_recipe/R)
	if(!ispath(R.result, /obj/item/clothing/cloak/cape/z121_arcane))
		return ..()
	if(user.doing || z121_weaving || !istype(R, /datum/crafting_recipe/roguetown/weaving))
		return FALSE
	var/datum/weakref/previous = GLOB.z121_arcane_capes[R.result]
	if(previous?.resolve())
		to_chat(user, span_warning("世上已有一件[R.name]，无法再织第二件。"))
		return FALSE

	// 旧版制作菜单共享配方，进度只记录在当前裁缝身上。开工时不占用名额。
	var/datum/z121_cape_weaving/attempt = new
	attempt.recipe = R
	attempt.previous = previous
	attempt.site = get_step(user, user.dir)
	if(!isopenturf(attempt.site) || R.ontile)
		attempt.site = get_turf(user.loc)
	z121_weaving = attempt
	. = ..()
	z121_weaving = null
	if(!. && !QDELETED(user) && GLOB.z121_arcane_capes[R.result] != previous)
		to_chat(user, span_warning("已有裁缝先织成了[R.name]，这次尝试没有额外消耗材料。"))

/datum/component/personal_crafting/check_contents(datum/crafting_recipe/R, list/contents)
	if(ispath(R.result, /obj/item/clothing/cloak/cape/z121_arcane))
		var/datum/weakref/latest = GLOB.z121_arcane_capes[R.result]
		if(latest?.resolve())
			return FALSE
		// 原版每次等待结束后都会先复查材料，再判定成功率、扣料。菜单查询不参与结算。
		if(z121_weaving?.recipe == R)
			if(latest != z121_weaving.previous || !(locate(/obj/machinery/loom) in z121_weaving.site))
				return FALSE
	return ..()

/datum/component/personal_crafting/del_reqs(datum/crafting_recipe/R, mob/user, list/quality_out = null)
	if(z121_weaving?.recipe != R)
		return ..()
	// 从最后一次复查到此处没有等待。先占用本款，只有扣料结束后紧接着在织机处的创建才能消耗这次许可。
	GLOB.z121_arcane_capes[R.result] = WEAKREF(z121_weaving)
	. = ..()
	z121_weaving.paid = TRUE

// 精确匹配材料，避免消耗绷带或用蓝珍珠代替普通珍珠。
/datum/crafting_recipe/roguetown/weaving/z121_arcane_fire
	name = /obj/item/clothing/cloak/cape/z121_arcane/fire::name
	result = /obj/item/clothing/cloak/cape/z121_arcane/fire
	reqs = list(/obj/item/natural/silk = 4, /obj/item/natural/cloth = 2, /obj/item/alch/firedust = 2, /obj/item/roguegem/ruby = 1)
	subtype_reqs = FALSE
	craftdiff = SKILL_LEVEL_LEGENDARY
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/z121_arcane_dragon
	name = /obj/item/clothing/cloak/cape/z121_arcane/dragon::name
	result = /obj/item/clothing/cloak/cape/z121_arcane/dragon
	reqs = list(/obj/item/natural/silk = 4, /obj/item/natural/cloth = 2, /obj/item/carvedgem/jade/wyrm = 1, /obj/item/pearl = 2)
	subtype_reqs = FALSE
	craftdiff = SKILL_LEVEL_LEGENDARY
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/z121_arcane_blood
	name = /obj/item/clothing/cloak/cape/z121_arcane/blood::name
	result = /obj/item/clothing/cloak/cape/z121_arcane/blood
	reqs = list(/obj/item/natural/silk = 4, /obj/item/natural/cloth = 2, /obj/item/roguegem/blood_diamond = 1, /obj/item/roguegem/coral = 1)
	subtype_reqs = FALSE
	craftdiff = SKILL_LEVEL_LEGENDARY
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/z121_arcane_sun
	name = /obj/item/clothing/cloak/cape/z121_arcane/sun::name
	result = /obj/item/clothing/cloak/cape/z121_arcane/sun
	reqs = list(/obj/item/natural/silk = 4, /obj/item/natural/cloth = 2, /obj/item/ingot/gold = 1, /obj/item/carvedgem/amber/sun = 1)
	subtype_reqs = FALSE
	craftdiff = SKILL_LEVEL_LEGENDARY
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/z121_arcane_moon
	name = /obj/item/clothing/cloak/cape/z121_arcane/moon::name
	result = /obj/item/clothing/cloak/cape/z121_arcane/moon
	reqs = list(/obj/item/natural/silk = 4, /obj/item/natural/cloth = 2, /obj/item/ingot/silver = 1, /obj/item/pearl/blue = 1)
	subtype_reqs = FALSE
	craftdiff = SKILL_LEVEL_LEGENDARY
	display_category = ITEM_CAT_GARMENT_FINE
