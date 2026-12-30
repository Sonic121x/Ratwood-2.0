/datum/species/avali
	var/pending_base_hunger = FALSE
	var/datum/reagent/consumable/pending_food

// 原版消化先扣基础饥饿，再计算产乳和口渴。只放大首次扣减，保留原有体温和特质修正。
/datum/species/avali/handle_digestion(mob/living/carbon/human/H)
	pending_base_hunger = TRUE
	. = ..()
	pending_base_hunger = FALSE

/mob/living/carbon/adjust_nutrition(change)
	var/datum/species/avali/avali = dna?.species
	if(istype(avali))
		if(change < 0 && avali.pending_base_hunger)
			avali.pending_base_hunger = FALSE
			change *= 1.2
		else if(change > 0 && avali.pending_food)
			var/datum/reagent/consumable/food = avali.pending_food
			// 只折算当前食物的那一次营养回复，保留其他试剂效果和饱腹检查。
			if(change == food.nutriment_factor * food.metabolization_rate)
				avali.pending_food = null
				change *= food.avali_nutrition_ratio
	return ..(change)

// 只在原版食物代谢结算时标记营养来源，不改写试剂本身。
/datum/reagent/consumable/on_mob_life(mob/living/carbon/M)
	if(avali_nutrition_ratio == 1 || !ishuman(M))
		return ..()
	var/datum/species/avali/avali = M.dna?.species
	if(!istype(avali))
		return ..()
	avali.pending_food = src
	. = ..()
	avali.pending_food = null

/datum/preferences/proc/is_innate_avali_quirk(quirk_type)
	return quirk_type == /datum/quirk/rawdiet && istype(pref_species, /datum/species/avali)

// 旧存档可能已买过生食习性。只清理当前角色的重复项，保留其他怪癖的读档配置。
/datum/preferences/_load_quirks(S)
	. = ..()
	if(istype(pref_species, /datum/species/avali))
		for(var/datum/quirk/rawdiet/diet in quirks.Copy())
			if(is_innate_avali_quirk(diet.type))
				quirks -= diet

/datum/quirk/rawdiet/fits_preferences(datum/preferences/prefs)
	return !prefs.is_innate_avali_quirk(type) && ..()

// apply_prefs_quirks 在消耗怪癖点数或凯旋点数之前会复查实际角色。
/datum/quirk/rawdiet/fits_or_warn(mob/living/carbon/human/recipient)
	return !istype(recipient.dna?.species, /datum/species/avali) && ..()

// 部分食谱继承了面团的 GRAIN 分类。只在阿瓦利的饮食判断中补充，不改原有食物标签。
/proc/avali_contains_meat(food_path, food_flags)
	// 普通蛋类也标有 MEAT，但不含肉。培根或香肠煎蛋仍按原标签计算。
	var/static/list/egg_dishes = list(
		/obj/item/reagent_containers/food/snacks/egg,
		/obj/item/reagent_containers/food/snacks/rogue/friedegg,
		/obj/item/reagent_containers/food/snacks/rogue/friedegg/fried,
		/obj/item/reagent_containers/food/snacks/rogue/friedegg/two,
		/obj/item/reagent_containers/food/snacks/rogue/friedegg/tiberian,
		/obj/item/reagent_containers/food/snacks/rogue/stuffedegg,
		/obj/item/reagent_containers/food/snacks/rogue/stuffedegg/cooked,
		/obj/item/reagent_containers/food/snacks/rogue/sandwich/egg,
		/obj/item/reagent_containers/food/snacks/rogue/tostada_meat/egg,
	)
	if(food_path in egg_dishes)
		return FALSE
	if(food_flags & MEAT)
		return TRUE
	var/static/list/meat_dishes = typecacheof(list(
		/obj/item/reagent_containers/food/snacks/fish,
		/obj/item/reagent_containers/food/snacks/fat/salo,
		/obj/item/reagent_containers/food/snacks/balefire,
		/obj/item/reagent_containers/food/snacks/rogue/meat, /obj/item/reagent_containers/food/snacks/rogue/meat_rotten, /obj/item/reagent_containers/food/snacks/rogue/lemoncoppiette,
		/obj/item/reagent_containers/food/snacks/rogue/handpie/meat, /obj/item/reagent_containers/food/snacks/rogue/handpie/fish, /obj/item/reagent_containers/food/snacks/rogue/handpie/crab, /obj/item/reagent_containers/food/snacks/rogue/pie/cooked/crab,
		/obj/item/reagent_containers/food/snacks/rogue/foodbase/nitzel, /obj/item/reagent_containers/food/snacks/rogue/foodbase/schnitzel, /obj/item/reagent_containers/food/snacks/rogue/foodbase/wienernitzel,
		/obj/item/reagent_containers/food/snacks/rogue/foodbase/chickentender, /obj/item/reagent_containers/food/snacks/rogue/foodbase/crabcakeraw, /obj/item/reagent_containers/food/snacks/rogue/foodbase/griddlewiener_raw,
		/obj/item/reagent_containers/food/snacks/rogue/peppersteak, /obj/item/reagent_containers/food/snacks/rogue/onionsteak, /obj/item/reagent_containers/food/snacks/rogue/carrotsteak, /obj/item/reagent_containers/food/snacks/rogue/steakcarrotonion,
		/obj/item/reagent_containers/food/snacks/rogue/wienercabbage, /obj/item/reagent_containers/food/snacks/rogue/wienerpotato, /obj/item/reagent_containers/food/snacks/rogue/wieneronions, /obj/item/reagent_containers/food/snacks/rogue/wienerpotatonions,
		/obj/item/reagent_containers/food/snacks/rogue/frybirdtato, /obj/item/reagent_containers/food/snacks/rogue/frybirdbucket, /obj/item/reagent_containers/food/snacks/rogue/pepperfish, /obj/item/reagent_containers/food/snacks/rogue/dendorsalmon,
		/obj/item/reagent_containers/food/snacks/rogue/berrysalmon, /obj/item/reagent_containers/food/snacks/rogue/pepperlobsta, /obj/item/reagent_containers/food/snacks/rogue/garlickbass, /obj/item/reagent_containers/food/snacks/rogue/milkclam,
		/obj/item/reagent_containers/food/snacks/rogue/alecod, /obj/item/reagent_containers/food/snacks/rogue/onionplaice, /obj/item/reagent_containers/food/snacks/rogue/buttersole, /obj/item/reagent_containers/food/snacks/rogue/jelliedeel, /obj/item/reagent_containers/food/snacks/rogue/crabcake,
		/obj/item/reagent_containers/food/snacks/rogue/ricepork, /obj/item/reagent_containers/food/snacks/rogue/riceporkcuc, /obj/item/reagent_containers/food/snacks/rogue/ricebeef, /obj/item/reagent_containers/food/snacks/rogue/ricebeefcar,
		/obj/item/reagent_containers/food/snacks/rogue/riceshrimp, /obj/item/reagent_containers/food/snacks/rogue/riceshrimpcar, /obj/item/reagent_containers/food/snacks/rogue/ricebird, /obj/item/reagent_containers/food/snacks/rogue/ricebirdcar,
		/obj/item/reagent_containers/food/snacks/rogue/eggplantmeat, /obj/item/reagent_containers/food/snacks/rogue/eggplantstuffedraw, /obj/item/reagent_containers/food/snacks/rogue/preserved/eggplantstuffed,
		/obj/item/reagent_containers/food/snacks/rogue/preserved/eggplantstuffedcheese, /obj/item/reagent_containers/food/snacks/rogue/mett, /obj/item/reagent_containers/food/snacks/rogue/ribs_raw, /obj/item/reagent_containers/food/snacks/rogue/royal_truffle,
		/obj/item/reagent_containers/food/snacks/rogue/smoked_ham, /obj/item/reagent_containers/food/snacks/rogue/smoked_ham_slice, /obj/item/reagent_containers/food/snacks/rogue/smoked_jerky, /obj/item/reagent_containers/food/snacks/rogue/smoked_bear,
		/obj/item/reagent_containers/food/snacks/rogue/smokefish, /obj/item/reagent_containers/food/snacks/rogue/sandwich/ham_smoked, /obj/item/reagent_containers/food/snacks/rogue/chocolate_carp, /obj/item/reagent_containers/food/snacks/rogue/tostada_meat,
		/obj/item/reagent_containers/food/snacks/rogue/omelette_raw_meat, /obj/item/reagent_containers/food/snacks/rogue/omelette_meat, /obj/item/reagent_containers/food/snacks/rogue/omelette_meat_slice,
		/obj/item/reagent_containers/food/snacks/rogue/filetmeal, /obj/item/reagent_containers/food/snacks/rogue/plaicepepper, /obj/item/reagent_containers/food/snacks/rogue/sunnyonion, /obj/item/reagent_containers/food/snacks/rogue/sunnypepper,
		/obj/item/reagent_containers/food/snacks/rogue/sunnypotato, /obj/item/reagent_containers/food/snacks/rogue/wienerstick, /obj/item/reagent_containers/food/snacks/rogue/griddlewiener, /obj/item/reagent_containers/food/snacks/rogue/solyanka_fixings,
		/obj/item/reagent_containers/food/snacks/rogue/durum_poultry_bulgur, /obj/item/reagent_containers/food/snacks/rogue/durum_mince_cabbage, /obj/item/reagent_containers/food/snacks/rogue/durum_beans_mince,
		/obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_poultry, /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_poultry_bulgur, /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_mince,
		/obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_mince_cabbage, /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_beans_mince,
	))
	return !!meat_dishes[food_path]

/obj/item/reagent_containers/food/snacks/proc/avali_meat_dish()
	return avali_contains_meat(type, foodtype)

/obj/item/reagent_containers/food/snacks/rogue/foodbase/piebottom/avali_meat_dish()
	return fishy || meaty || spidermeaty || potpie || crabby || ..()

// 肉馅、鱼馅和水果馅共用一个切片类型，切分时保留这块馅饼的实际馅料分类。
/obj/item/reagent_containers/food/snacks/rogue/pieslice
	var/avali_meat_filling = FALSE

/obj/item/reagent_containers/food/snacks/rogue/pie/cooked/initialize_slice(obj/item/reagent_containers/food/snacks/rogue/pieslice/slice, reagents_per_slice)
	. = ..()
	if(istype(slice))
		slice.avali_meat_filling = avali_meat_dish()

/obj/item/reagent_containers/food/snacks/rogue/pieslice/avali_meat_dish()
	return avali_meat_filling || ..()

// 这两种素食与含肉做法共用汤底。只记录本次投料，烧水、延时和配方选择均由炉灶处理。
/obj/machinery/light/rogue/hearth/attackby(obj/item/attacking_item, mob/living/user, params)
	var/obj/item/reagent_containers/glass/bucket/pot/pot = attachment
	if(!istype(pot))
		return ..()
	var/output
	switch(attacking_item.type)
		if(/obj/item/reagent_containers/food/snacks/rogue/riceeggcheese)
			output = /datum/reagent/consumable/soup/stew/lavishfryrice
		if(/obj/item/reagent_containers/food/snacks/rogue/friedegg/tiberian)
			output = /datum/reagent/consumable/soup/stew/lavishfryegg
		else
			return ..()
	. = ..()
	if(!QDELETED(attacking_item) || QDELETED(pot))
		return
	// 原版加汤后立即返回。按本次实际入锅量修正荤素比例，不能用烹饪开始时的存量。
	var/datum/reagent/consumable/soup/soup = pot.reagents?.has_reagent(output, 0)
	if(!soup || soup.avali_batch_tick != world.time || soup.volume <= 0)
		return
	var/meat = islist(soup.data) ? soup.data["avali_meat"] : null
	if(!islist(soup.data))
		soup.data = list()
	var/added = isnull(soup.avali_batch_volume) ? soup.volume : soup.avali_batch_volume
	soup.data["avali_meat"] = max(0, (isnull(meat) ? 1 : meat) - added / soup.volume)
	soup.avali_batch_tick = null

/datum/reagent/consumable/soup
	var/tmp/avali_batch_tick
	var/tmp/avali_batch_volume

/datum/reagent/consumable/soup/stew/lavishfryrice/New()
	. = ..()
	avali_batch_tick = world.time

/datum/reagent/consumable/soup/stew/lavishfryegg/New()
	. = ..()
	avali_batch_tick = world.time

/datum/reagent/consumable/soup/on_merge(list/newdata, newvolume)
	. = ..()
	if(type == /datum/reagent/consumable/soup/stew/lavishfryrice || type == /datum/reagent/consumable/soup/stew/lavishfryegg)
		avali_batch_tick = world.time
		avali_batch_volume = newvolume
	if(volume <= 0 || (!islist(data) && !islist(newdata)))
		return
	var/old_share = islist(data) ? data["avali_meat"] : null
	var/new_share = islist(newdata) ? newdata["avali_meat"] : null
	if(isnull(old_share) && isnull(new_share))
		return
	if(!islist(data))
		data = list()
	data["avali_meat"] = ((isnull(old_share) ? 1 : old_share) * (volume - newvolume) + (isnull(new_share) ? 1 : new_share) * newvolume) / volume

/datum/reagent/consumable/soup/proc/avali_soup_multiplier()
	if(islist(data) && isnum(data["avali_meat"]))
		return 0.5 + 0.5 * data["avali_meat"]
	// 其余汤粥按真实配方的原料判断，结果按试剂类型缓存。
	var/static/list/meat_soups
	if(!meat_soups)
		meat_soups = list(/datum/reagent/consumable/soup/bone_broth = TRUE, /datum/reagent/consumable/soup/stew/viscera_broth = TRUE)
		for(var/datum/stew_recipe/recipe as anything in GLOB.stew_recipes)
			if(!ispath(recipe.output, /datum/reagent/consumable/soup))
				continue
			for(var/obj/item/reagent_containers/food/snacks/food as anything in recipe.inputs)
				if(ispath(food, /obj/item/reagent_containers/food/snacks) && avali_contains_meat(food, initial(food.foodtype)))
					meat_soups[recipe.output] = TRUE
					break
	return meat_soups[type] ? 1 : 0.5

/datum/reagent/consumable
	// 接收者体内同类试剂的有效营养比例。每次代谢或移除部分混合物时其比例不变。
	var/avali_nutrition_ratio = 1

/datum/reagent/consumable/on_transfer(atom/recipient, method = TOUCH, trans_volume)
	. = ..()
	if(!ishuman(recipient) || trans_volume <= 0 || nutriment_factor <= 0)
		return
	var/mob/living/carbon/human/H = recipient
	if(!istype(H.dna?.species, /datum/species/avali))
		return
	// trans_to 先在接收者身上合并试剂，随后在来源试剂上调用本方法。
	var/datum/reagent/consumable/received = H.reagents?.has_reagent(type, 0)
	if(!received || received.volume <= 0)
		return
	var/multiplier = 1
	if(method == INGEST)
		var/obj/item/reagent_containers/food/snacks/meal = holder?.my_atom
		if(istype(meal))
			multiplier = meal.avali_meat_dish() ? 1 : 0.5
		else if(istype(src, /datum/reagent/consumable/soup))
			var/datum/reagent/consumable/soup/soup = src
			multiplier = soup.avali_soup_multiplier()
	var/share = min(1, trans_volume / received.volume)
	received.avali_nutrition_ratio += (multiplier - received.avali_nutrition_ratio) * share
