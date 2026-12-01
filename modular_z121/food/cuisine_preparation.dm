// 配方只读共享，进度与容器属于每份食材。
/datum/z121_cuisine_preparation_recipe
	var/base_type
	var/dish_name
	var/requires_knowledge = TRUE
	var/keeps_bowl = FALSE
	var/prep_name
	var/prep_icon
	var/prep_cooked = FALSE
	var/result_type
	var/list/steps

GLOBAL_LIST_INIT(z121_cuisine_recipes, z121_build_cuisine_recipes())

/proc/z121_build_cuisine_recipes()
	. = list()
	for(var/path in subtypesof(/datum/z121_cuisine_preparation_recipe))
		var/datum/z121_cuisine_preparation_recipe/R = new path()
		if(R.base_type)
			.[path] = R

/obj/item/reagent_containers/food/snacks
	var/z121_requires_bowl = FALSE

/proc/z121_cuisine_fresh(obj/item/reagent_containers/food/snacks/F)
	return !QDELETED(F) && !F.bitecount && F.reagents?.total_volume && F.can_craft_with() && F.eat_effect != /datum/status_effect/debuff/burnedfood && (!F.rotprocess || F.warming >= -F.rotprocess)

/proc/z121_cuisine_ingredient_check(obj/item/I, requirement, kind, amount)
	if(QDELETED(I))
		return FALSE
	switch(kind)
		if("reagent")
			if(istype(I, /obj/item/reagent_containers/food/snacks) && !z121_cuisine_fresh(I))
				return FALSE
			return I.reagents?.has_reagent(requirement, amount)
		if("tool")
			return istype(I, requirement)
		if("bowl")
			return istype(I, /obj/item/reagent_containers/glass/bowl) && !I.reagents?.total_volume
		if("food")
			return I.type == requirement && istype(I, /obj/item/reagent_containers/food/snacks) && z121_cuisine_fresh(I)
	return FALSE

// 保留污染、剩余保质时间和实际使用的碗；阶段转换不能恢复腐败食材。
/proc/z121_cuisine_transfer(obj/item/reagent_containers/food/snacks/F, obj/item/reagent_containers/food/snacks/into, normalize = FALSE)
	if(normalize)
		F.reagents.remove_reagent(/datum/reagent/consumable/nutriment, F.reagents.total_volume)
	into.reagents.maximum_volume += F.reagents.total_volume
	F.reagents.trans_to(into, F.reagents.total_volume)
	if(F.rotprocess && into.rotprocess)
		into.warming = min(into.warming, F.warming + F.rotprocess - into.rotprocess)
	if(istype(F.trash, /obj/item/reagent_containers/glass/bowl))
		var/obj/item/reagent_containers/glass/bowl/B = F.trash
		F.trash = null
		if(into.z121_requires_bowl)
			B.forceMove(into)
			into.trash = B
		else
			B.forceMove(get_turf(into))

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage
	name = "待加工的食材"
	desc = "放到信义菜板上，按照食谱继续处理。"
	icon = 'modular_z121/icon/food.dmi'
	experimental_inhand = TRUE
	rotprocess = SHELFLIFE_SHORT
	eat_effect = /datum/status_effect/debuff/uncookedfood
	faretype = FARE_IMPOVERISHED
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	cooktime = 0
	cooked_type = null
	fried_type = null
	deep_fried_type = null

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/heating_act(atom/A)
	return

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/MiddleClick(mob/user)
	to_chat(user, span_notice("食材还未料理妥当，接下来的做法可查阅《庖厨食典》。"))

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_preparation
	parent_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage
	name = "尚未配齐的信义食材"
	desc = "放回信义菜板，即可从当前工序继续。"
	icon_state = "raw_noodles"
	list_reagents = list()
	var/datum/z121_cuisine_preparation_recipe/preparation_recipe
	var/preparation_step = 1
	/// 当前调味步骤已经实际消耗的用量，允许小份粉末分次添足。
	var/preparation_reagent_amount = 0

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_preparation/examine(mob/user)
	. = ..()
	if(preparation_recipe)
		var/list/step = preparation_recipe.steps[preparation_step]
		. += span_notice("接下来还需[step["text"]]。")
		if(step["kind"] == "reagent")
			. += span_notice("这一步还需加入[step["amount"] - preparation_reagent_amount]单位。")
