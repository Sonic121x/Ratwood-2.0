GLOBAL_LIST_INIT(da_bubbles, list(
	'sound/foley/bubb (1).ogg',
	'sound/foley/bubb (2).ogg',
	'sound/foley/bubb (3).ogg',
	'sound/foley/bubb (4).ogg',
	'sound/foley/bubb (5).ogg',
))

/obj/item
	var/aura_color

/obj/item/Initialize(mapload)
	. = ..()
	if(aura_color)
		apply_aura()

/obj/item/proc/apply_aura()
	if(!aura_color)
		return
	remove_aura()
	add_filter("matthios_aura", 2, list("type" = "outline", "color" = "[aura_color]40", "size" = 2))

/obj/item/proc/remove_aura()
	remove_filter("matthios_aura")

/obj/item/proc/refresh_aura()
	if(aura_color)
		apply_aura()

/obj/item/alchserum
	var/current_color = "#ffffff"

/obj/item/alchserum/Initialize(mapload)
	. = ..()
	update_icon()

/obj/item/alchserum/update_icon()
	. = ..()
	cut_overlays()

/proc/funny_smoke(atom/source, radius = 0, sound_vol = 50)
	var/turf/source_turf = get_turf(source)
	if(!source_turf)
		return
	playsound(source_turf, 'sound/items/smokebomb.ogg', sound_vol)
	var/datum/effect_system/smoke_spread/smoke = new
	smoke.set_up(radius, source_turf)
	smoke.start()

/obj/item/matthios_canister
	name = "鎏金炼金瓶"
	desc = "一只奇异而易碎的炼金瓶，里面沉睡着凡人难以理解的力量。"
	icon = 'icons/obj/structures/heart_items.dmi'
	icon_state = "canister_empty"
	w_class = WEIGHT_CLASS_TINY
	var/current_color = "#ffffff"
	var/list/required_ingredients = list()
	var/list/inserted_ingredients = list()
	var/list/ingredient_colors = list()
	var/result_path

/obj/item/matthios_canister/Initialize(mapload)
	. = ..()
	update_icon()

/obj/item/matthios_canister/examine(mob/user)
	. = ..()
	if(HAS_TRAIT(user, TRAIT_COMMIE))
		. += span_notice("[freeman_truth()]")
		. += span_warning("[freeman_progress(user)]")

/obj/item/matthios_canister/proc/freeman_truth()
	return "..."

/obj/item/matthios_canister/proc/freeman_progress(mob/user)
	return "..."

/obj/item/matthios_canister/update_icon()
	. = ..()
	cut_overlays()
	var/mutable_appearance/fluid = mutable_appearance(icon, "canister_fluid")
	fluid.color = current_color
	add_overlay(fluid)

/obj/item/matthios_canister/attackby(obj/item/item, mob/user)
	if(!HAS_TRAIT(user, TRAIT_MATTHIOS_EYES))
		to_chat(user, span_warning("我参不透这只瓶子的原理。"))
	return TRUE

/obj/item/matthios_canister/proc/finish_recipe(mob/user, result_type)
	if(!result_type)
		return FALSE
	var/turf/result_turf = get_turf(src)
	if(!result_turf)
		return FALSE
	to_chat(user, span_notice("混合液稳定下来了。"))
	new result_type(result_turf)
	funny_smoke(src)
	qdel(src)
	return TRUE

/obj/item/matthios_canister/firstlaw
	name = "第一律之瓶"
	desc = "瓶中之物仿佛压得现实本身都在下沉，像是把太多价值硬塞进了这一点空间。"
	current_color = "#e100ff"
	aura_color = "#ff00b3"
	var/stored_value = 0

/obj/item/matthios_canister/firstlaw/freeman_truth()
	return "万物皆服从第一律。价值不会凭空出现，也不会消失，只会改变形态。"

/obj/item/matthios_canister/firstlaw/freeman_progress(mob/user)
	return "积存价值：[stored_value]"

/obj/item/matthios_canister/firstlaw/proc/get_value(obj/item/item)
	if(istype(item, /obj/item/roguecoin) || istype(item, /obj/item/rogueore) || istype(item, /obj/item/roguegem) || istype(item, /obj/item/riddleofsteel))
		return item.get_real_price()
	if(istype(item, /obj/item/natural/stone) || istype(item, /obj/item/natural/clay) || istype(item, /obj/item/natural/dirtclod) || istype(item, /obj/item/natural/glass_shard))
		return 1
	if(istype(item, /obj/item/natural/rock))
		return 4
	if(istype(item, /obj/item/scrap) || istype(item, /obj/item/natural/glass))
		return 10
	return 0

/obj/item/matthios_canister/firstlaw/attackby(obj/item/item, mob/user)
	if(!HAS_TRAIT(user, TRAIT_MATTHIOS_EYES))
		to_chat(user, span_warning("我参不透这只瓶子的原理。"))
		return TRUE
	var/value = get_value(item)
	if(value <= 0)
		to_chat(user, span_warning("这东西一文不值。"))
		return TRUE
	if(!do_after(user, 0.75 SECONDS, target = user))
		return TRUE
	stored_value += value
	qdel(item)
	to_chat(user, span_notice("瓶中之物压缩成熵尘。（当前价值：[stored_value]）"))
	playsound(user, 'sound/misc/smelter_sound.ogg', 50, FALSE)
	return TRUE

/obj/item/matthios_canister/firstlaw/afterattack(atom/target, mob/user, proximity_flag, params)
	if(!proximity_flag || !HAS_TRAIT(user, TRAIT_MATTHIOS_EYES) || !isturf(target))
		return
	var/turf/target_turf = target
	var/batch_size = 2 + (user.get_skill_level(/datum/skill/magic/holy) * 2)
	var/processed = 0
	for(var/obj/item/item in target_turf)
		var/value = get_value(item)
		if(value <= 0 || processed >= batch_size)
			continue
		if(!do_after(user, 1 SECONDS, target = user))
			break
		stored_value += value
		qdel(item)
		processed++
	if(processed)
		playsound(user, 'sound/misc/smelter_sound.ogg', 25, FALSE)
		to_chat(user, span_notice("材料坍缩成熵尘。（当前价值：[stored_value]）"))

/obj/item/matthios_canister/firstlaw/attack_self(mob/user)
	if(!HAS_TRAIT(user, TRAIT_MATTHIOS_EYES) || stored_value <= 0)
		to_chat(user, span_warning("瓶中没有可供交换的价值。"))
		return
	var/choice = input_translation_choice(user, "要让第一律将价值化为什么？", "第一律", list("Coin begets Coin!", "Return as Stones", "Cancel"), list("Coin begets Coin!" = "钱生钱！", "Return as Stones" = "化为石头", "Cancel" = "取消"))
	if(!choice || choice == "Cancel" || !do_after(user, 2 SECONDS, target = user))
		return
	var/turf/result_turf = get_turf(src)
	if(choice == "Return as Stones")
		var/batch_size = 2 + (user.get_skill_level(/datum/skill/magic/holy) * 2)
		while(stored_value > 0)
			if(!do_after(user, 1 SECONDS, target = user))
				break
			var/count = min(batch_size, stored_value)
			for(var/i in 1 to count)
				new /obj/item/natural/stone(result_turf)
			stored_value -= count
			playsound(user, 'sound/misc/smelter_sound.ogg', 20, FALSE)
		to_chat(user, span_notice("第一律松开了束缚。（剩余价值：[stored_value]）"))
	else
		var/efficiency = min(100, 20 + (user.get_skill_level(/datum/skill/magic/holy) * 20))
		var/coin_value = round(stored_value * efficiency / 100)
		var/gold_count = round(coin_value / 10)
		coin_value -= gold_count * 10
		var/silver_count = round(coin_value / 5)
		coin_value -= silver_count * 5
		while(gold_count > 0)
			var/stack_size = min(gold_count, 20)
			var/obj/item/roguecoin/gold/gold_stack = new(result_turf)
			gold_stack.set_quantity(stack_size)
			gold_count -= stack_size
		while(silver_count > 0)
			var/stack_size = min(silver_count, 20)
			var/obj/item/roguecoin/silver/silver_stack = new(result_turf)
			silver_stack.set_quantity(stack_size)
			silver_count -= stack_size
		while(coin_value > 0)
			var/stack_size = min(coin_value, 20)
			var/obj/item/roguecoin/copper/copper_stack = new(result_turf)
			copper_stack.set_quantity(stack_size)
			coin_value -= stack_size
		stored_value = 0
	if(stored_value > 0)
		update_icon()
		return
	funny_smoke(src)
	qdel(src)

/obj/item/matthios_canister/kingsfeast
	name = "王宴基液"
	desc = "一股难闻的药液，能溶解有机物，萃取其中的养分。"
	aura_color = "#d67a4a"
	var/max_ingredients = 10
	var/ingredient_count = 0

/obj/item/matthios_canister/kingsfeast/freeman_truth()
	return "有机物被分解成养分，再重新化作食物。"

/obj/item/matthios_canister/kingsfeast/freeman_progress(mob/user)
	return "还需要 [max(0, max_ingredients - ingredient_count)] 份有机祭品。"

/obj/item/matthios_canister/kingsfeast/attackby(obj/item/item, mob/user)
	if(!HAS_TRAIT(user, TRAIT_MATTHIOS_EYES))
		to_chat(user, span_warning("这怎么能拿来炼金！"))
		return TRUE
	if(!(istype(item, /obj/item/reagent_containers/food) || istype(item, /obj/item/natural/bone) || istype(item, /obj/item/natural/fibers) || istype(item, /obj/item/alch/sinew) || istype(item, /obj/item/reagent_containers/powder/salt)))
		return TRUE
	if(ingredient_count >= max_ingredients)
		to_chat(user, span_warning("炼金瓶不肯再收了。"))
		return TRUE
	if(!do_after(user, 1.5 SECONDS))
		return TRUE
	ingredient_count++
	qdel(item)
	current_color = "#d67a4a"
	update_icon()
	playsound(user, pick(GLOB.da_bubbles), 30, FALSE)
	check_completion(user)
	return TRUE

/obj/item/matthios_canister/kingsfeast/proc/check_completion(mob/user)
	if(ingredient_count < max_ingredients)
		return
	var/list/food_options = list(
		"Meat Tomatoplate" = /obj/item/reagent_containers/food/snacks/rogue/meattomatoplate,
		"Chocolate" = /obj/item/reagent_containers/food/snacks/chocolate,
		"Meat Handpie" = /obj/item/reagent_containers/food/snacks/rogue/handpie/meat,
		"Bread" = /obj/item/reagent_containers/food/snacks/rogue/bread,
	)
	var/food_choice = input_translation_choice(user, "要把祭品变成什么食物？", "王宴", food_options, list("Meat Tomatoplate" = "番茄肉盘", "Chocolate" = "巧克力", "Meat Handpie" = "手拿肉馅饼", "Bread" = "面包"))
	if(!food_choice)
		return
	var/result_type = food_options[food_choice]
	var/is_hungry = user.nutrition < NUTRITION_LEVEL_HUNGRY
	var/skill_bonus = 10 * user.get_skill_level(/datum/skill/magic/holy)
	if(prob(25) && !is_hungry)
		new /obj/item/reagent_containers/food/snacks/badrecipe(get_turf(src))
	else if(!is_hungry && prob(80 - skill_bonus))
		new /obj/item/reagent_containers/food/snacks/rogue/bread(get_turf(src))
	else
		new result_type(get_turf(src))
	funny_smoke(src)
	qdel(src)

/obj/item/matthios_canister/kingsfeast/attack_self(mob/user)
	if(ingredient_count < max_ingredients)
		to_chat(user, span_warning("药液还没调好。"))
		return
	check_completion(user)

/obj/item/matthios_canister/goodnite
	name = "安眠基液"
	desc = "昏暗浑浊的液体，看着它便觉眼皮沉重。"
	aura_color = "#5e53ff"
	var/max_ingredients = 5
	var/ingredient_count = 0

/obj/item/matthios_canister/goodnite/freeman_truth()
	return "凝聚的星尘，引导肉体随天地的节律入眠。"

/obj/item/matthios_canister/goodnite/freeman_progress(mob/user)
	return "还需要 [max(0, max_ingredients - ingredient_count)] 份粉末或炼金祭品。"

/obj/item/matthios_canister/goodnite/attackby(obj/item/item, mob/user)
	if(!HAS_TRAIT(user, TRAIT_MATTHIOS_EYES))
		return TRUE
	if(!(istype(item, /obj/item/alch/bonemeal) || istype(item, /obj/item/alch/mentha) || istype(item, /obj/item/alch/manabloompowder) || istype(item, /obj/item/reagent_containers/powder) || istype(item, /obj/item/natural/bone)))
		return TRUE
	if(ingredient_count >= max_ingredients || !do_after(user, 1.5 SECONDS))
		return TRUE
	ingredient_count++
	qdel(item)
	update_icon()
	playsound(user, pick(GLOB.da_bubbles), 30, FALSE)
	if(ingredient_count >= max_ingredients)
		finish_recipe(user, /obj/item/alchserum/matthios_goodnite)
	return TRUE

/obj/item/alchserum/matthios_goodnite
	name = "安眠药剂"
	desc = "泛着柔光的药剂，使人沉沉入睡，在睡梦中恢复。"
	icon = 'icons/obj/structures/heart_items.dmi'
	icon_state = "canister_empty"
	current_color = "#5c6fb2"
	aura_color = "#5e53ff"
	w_class = WEIGHT_CLASS_TINY

/obj/item/alchserum/matthios_goodnite/attack(mob/living/target, mob/user)
	if(target.is_mouth_covered())
		to_chat(user, span_warning("我得先摘下[target == user ? "自己" : target]脸上的遮挡物！"))
		return TRUE
	if(HAS_TRAIT(target, TRAIT_NOSLEEP))
		to_chat(user, span_warning("药效对[target]毫无作用。"))
		return TRUE
	if(!do_after(user, 12 SECONDS, target = target))
		return TRUE
	if(QDELETED(target))
		return TRUE
	if(translation_button_alert(target, "[user]递来一剂药，让你能在睡梦中恢复。你愿意喝下吗？", "安眠药剂", list("接受" = "Accept", "拒绝" = "Refuse")) != "Accept")
		to_chat(user, span_warning("[target]拒绝喝下药剂。"))
		return TRUE
	if(QDELETED(target))
		return TRUE
	to_chat(target, span_notice("全身松弛下来，一阵沉沉的睡意将你淹没。"))
	target.SetSleeping(120)
	target.SetUnconscious(0)
	target.apply_status_effect(/datum/status_effect/buff/matthios_restful_sleep)
	qdel(src)
	return TRUE

/datum/status_effect/buff/matthios_restful_sleep
	id = "matthios_restful_sleep"
	duration = 60 SECONDS
	tick_interval = 5 SECONDS

/datum/status_effect/buff/matthios_restful_sleep/tick()
	. = ..()
	if(!owner.IsSleeping())
		owner.remove_status_effect(src)
		return
	owner.energy_add(50)
	if(owner.nutrition > 0)
		owner.adjustBruteLoss(-2)
		owner.adjustFireLoss(-2)
	if(owner.hydration > 0)
		owner.adjustOxyLoss(-4)
		owner.adjustToxLoss(-2)

/obj/item/matthios_canister/warsmith
	name = "战匠基液"
	desc = "一剂刺鼻的烈液，能将金属与纤维还原为最初的形态。"
	aura_color = "#ffe4b9"
	var/current_scrap = 0
	var/current_fibers = 0
	var/has_needle = FALSE

/obj/item/matthios_canister/warsmith/freeman_truth()
	return "将金属和纤维分解，方可重铸其形，使之臻于完美。"

/obj/item/matthios_canister/warsmith/freeman_progress(mob/user)
	return "废料：[current_scrap]/3；纤维：[current_fibers]/6；针：[has_needle ? "已加入" : "尚缺"]。"

/obj/item/matthios_canister/warsmith/attackby(obj/item/item, mob/user)
	if(!HAS_TRAIT(user, TRAIT_MATTHIOS_EYES))
		return TRUE
	if(istype(item, /obj/item/scrap) || istype(item, /obj/item/rogueore/iron) || item.smeltresult == /obj/item/ingot/iron)
		if(current_scrap >= 3 || !do_after(user, 2 SECONDS))
			return TRUE
		current_scrap++
	else if(istype(item, /obj/item/natural/fibers) || istype(item, /obj/item/natural/bundle/fibers))
		if(current_fibers >= 6 || !do_after(user, 2 SECONDS))
			return TRUE
		var/amount = 1
		if(istype(item, /obj/item/natural/bundle/fibers))
			var/obj/item/natural/bundle/fibers/bundle = item
			amount = min(bundle.amount, 6 - current_fibers)
			bundle.amount -= amount
			if(bundle.amount <= 0)
				qdel(bundle)
			else
				bundle.update_icon()
		else
			qdel(item)
		current_fibers += amount
		item = null
	else if(istype(item, /obj/item/needle))
		if(has_needle || !do_after(user, 2 SECONDS))
			return TRUE
		has_needle = TRUE
	else
		to_chat(user, span_warning("这不是炼金瓶所需的材料。"))
		return TRUE
	if(item && !QDELETED(item))
		qdel(item)
	current_color = "#9c7b45"
	update_icon()
	if(current_scrap >= 3 && current_fibers >= 6 && has_needle)
		finish_recipe(user, /obj/item/alchserum/matthios_warsmith)
	return TRUE

/obj/item/alchserum/matthios_warsmith
	name = "战匠药剂"
	desc = "将织物与金属结合的炼金药剂，性质很不稳定。"
	icon = 'icons/obj/structures/heart_items.dmi'
	icon_state = "canister_empty"
	current_color = "#9c7b45"
	aura_color = "#ffe4b9"
	w_class = WEIGHT_CLASS_TINY
	var/uses = 4

/obj/item/alchserum/matthios_warsmith/attack_obj(obj/target, mob/living/user)
	if(!isitem(target))
		return
	var/obj/item/item = target
	if(!item.max_integrity || item.obj_integrity >= item.max_integrity)
		to_chat(user, span_warning("这东西完好无损。"))
		return
	if(!do_after(user, 6 SECONDS, target = item))
		return
	if(item.body_parts_covered != item.body_parts_covered_dynamic)
		item.repair_coverage()
	item.obj_integrity = item.max_integrity
	if(item.obj_broken)
		item.obj_fix()
	uses--
	if(uses <= 0)
		qdel(src)
	return TRUE

/obj/item/matthios_canister/kingswine
	name = "王酿基液"
	desc = "一团臭浆，能用水果或血液发酵出窃来的佳酿。"
	aura_color = "#9c3b1f"
	var/current_liquid = 0
	var/needed_liquid = 10
	var/path

/obj/item/matthios_canister/kingswine/freeman_truth()
	if(path == "blood")
		return "王血的酿法已定。瓶中正渴求蕴含生机的材料。"
	return "尚未定性的基液。水果或液体都能投入其中。"

/obj/item/matthios_canister/kingswine/freeman_progress(mob/user)
	return "进度：[current_liquid]/[needed_liquid]。酿法：[path == "wine" ? "王酿" : (path == "blood" ? "王血" : (path || "尚未成形"))]"

/obj/item/matthios_canister/kingswine/attackby(obj/item/item, mob/user)
	if(!HAS_TRAIT(user, TRAIT_MATTHIOS_EYES))
		return TRUE
	if(current_liquid >= needed_liquid)
		return TRUE
	if(istype(item, /obj/item/reagent_containers/food/snacks/grown/fruit))
		if(path && path != "wine")
			to_chat(user, span_warning("药液已经择定了王血的酿法。"))
			return TRUE
		if(!do_after(user, 2 SECONDS))
			return TRUE
		path = "wine"
		current_liquid++
		current_color = "#9c3b1f"
		qdel(item)
	else if(istype(item, /obj/item/organ) || istype(item, /obj/item/alch/viscera))
		if(user.get_skill_level(/datum/skill/magic/holy) < SKILL_LEVEL_JOURNEYMAN || (path && path != "blood"))
			to_chat(user, span_warning("我还不懂如何处理这种材料。"))
			return TRUE
		if(!do_after(user, 2 SECONDS))
			return TRUE
		path = "blood"
		current_liquid++
		current_color = "#5c0a0a"
		qdel(item)
	else
		return TRUE
	update_icon()
	if(current_liquid >= needed_liquid)
		var/result_type = path == "blood" ? /obj/item/alchserum/matthios_kingsblood : /obj/item/reagent_containers/glass/bottle/rogue/wine
		finish_recipe(user, result_type)
	return TRUE

/obj/item/matthios_canister/kingswine/attack(atom/target, mob/user)
	if(!ishuman(target) || current_liquid >= needed_liquid || !HAS_TRAIT(user, TRAIT_MATTHIOS_EYES))
		return ..()
	if(user.get_skill_level(/datum/skill/magic/holy) < SKILL_LEVEL_JOURNEYMAN || (path && path != "blood"))
		to_chat(user, span_warning("我对神术的领悟还不足以用血酿制。"))
		return TRUE
	var/mob/living/carbon/human/victim = target
	if(!victim.get_bleed_rate() || !do_after(user, 2 SECONDS, target = victim))
		to_chat(user, span_warning("没有可供取血的开放性伤口。"))
		return TRUE
	path = "blood"
	current_liquid++
	current_color = "#5c0a0a"
	victim.adjust_blood_volume(-round(BLOOD_VOLUME_NORMAL * 0.05))
	update_icon()
	if(current_liquid >= needed_liquid)
		finish_recipe(user, /obj/item/alchserum/matthios_kingsblood)
	return TRUE

/obj/item/matthios_canister/kingswine/afterattack(atom/target, mob/user, proximity_flag, params)
	if(!proximity_flag || !istype(target, /turf/open/water) || current_liquid >= needed_liquid || !HAS_TRAIT(user, TRAIT_MATTHIOS_EYES))
		return
	var/is_bloodwater = istype(target, /turf/open/water/bloody)
	if(is_bloodwater && user.get_skill_level(/datum/skill/magic/holy) < SKILL_LEVEL_JOURNEYMAN)
		to_chat(user, span_warning("我对神术的领悟还不足以用血酿制。"))
		return
	if(path && path != (is_bloodwater ? "blood" : "wine"))
		to_chat(user, span_warning("药液排斥这份祭品。"))
		return
	path = is_bloodwater ? "blood" : "wine"
	current_liquid = needed_liquid
	current_color = is_bloodwater ? "#5c0a0a" : "#7a2f1b"
	update_icon()
	finish_recipe(user, is_bloodwater ? /obj/item/alchserum/matthios_kingsblood : /obj/item/reagent_containers/glass/bottle/rogue/wine)

/obj/item/alchserum/matthios_kingsblood
	name = "王血药剂"
	desc = "浓稠的绯红酊剂，能让流失的血液重回体内。"
	icon = 'icons/obj/structures/heart_items.dmi'
	icon_state = "canister_empty"
	current_color = "#ff0000"
	aura_color = "#8a0f0f"
	w_class = WEIGHT_CLASS_TINY
	var/uses = 4

/obj/item/alchserum/matthios_kingsblood/attack(mob/living/carbon/human/target, mob/living/user)
	if(!istype(target))
		return ..()
	var/is_vampire = target.mind?.has_antag_datum(/datum/antagonist/vampire)
	var/is_blood_drinker = is_vampire || target.get_vampire_generation() || HAS_TRAIT(target, TRAIT_HEMOPHAGE) || HAS_TRAIT(target, TRAIT_ORGAN_EATER)
	if(target == user && user.zone_selected == BODY_ZONE_PRECISE_MOUTH && is_blood_drinker)
		if(is_vampire)
			target.adjust_bloodpool(100)
			target.apply_status_effect(/datum/status_effect/buff/vitae)
		for(var/datum/wound/wound as anything in target.get_wounds())
			if(wound && wound.bleed_rate > 0)
				wound.set_bleed_rate(0)
		playsound(user, 'sound/misc/drink_blood.ogg', 100)
	else
		if(!target.get_bleed_rate())
			to_chat(user, span_warning("[target]没有流血。"))
			return TRUE
		for(var/datum/wound/wound as anything in target.get_wounds())
			if(wound && wound.bleed_rate > 0)
				wound.set_bleed_rate(0)
		var/current_blood = target.get_blood_volume()
		var/new_blood = min(current_blood + round(BLOOD_VOLUME_NORMAL * 0.2), BLOOD_VOLUME_NORMAL)
		target.adjust_blood_volume(new_blood - current_blood)
	uses--
	if(uses <= 0)
		qdel(src)
	return TRUE

/obj/item/matthios_canister/lyfestruth
	name = "生命真谛基液"
	desc = "一剂滚烫的药液，翻腾如熔金。"
	aura_color = "#fffaad"
	var/route
	var/list/required_herbs = list(
		/obj/item/alch/atropa,
		/obj/item/alch/matricaria,
		/obj/item/alch/symphitum,
		/obj/item/alch/taraxacum,
		/obj/item/alch/euphrasia,
		/obj/item/alch/paris,
		/obj/item/alch/calendula,
		/obj/item/alch/mentha,
		/obj/item/alch/urtica,
		/obj/item/alch/salvia,
		/obj/item/alch/hypericum,
		/obj/item/alch/benedictus,
		/obj/item/alch/valeriana,
		/obj/item/alch/artemisia,
		/obj/item/reagent_containers/food/snacks/grown/manabloom,
		/obj/item/alch/rosa,
	)
	var/coin_value = 0
	var/lux_count = 0
	var/impure_lux_count = 0
	var/lux_blood = 0
	var/blood_uses = 0

/obj/item/matthios_canister/lyfestruth/Initialize(mapload)
	. = ..()
	required_herbs = required_herbs.Copy()

/obj/item/matthios_canister/lyfestruth/freeman_truth()
	return "首份祭品决定炼制途径：集齐所需草药（最多五份可以用血替代），或献上五百玛门，或献上一份纯净灵辉。不纯的灵辉需要两份，并用五份心头血调和。"

/obj/item/matthios_canister/lyfestruth/freeman_progress(mob/user)
	if(route == "coin")
		return "已纳入的玛门：[coin_value]/500。"
	if(route == "lux")
		return "纯净灵辉：[lux_count]/1；不纯灵辉：[impure_lux_count]/2；心头血：[lux_blood]/5。"
	if(route == "herb")
		return "尚缺草药：[required_herbs.len]。已用血替代：[blood_uses]/5。"
	return "可选途径：草药（需 [required_herbs.len] 份，最多五份可用血替代）、五百玛门、灵辉（一份纯净灵辉，或两份不纯灵辉加五份心头血）。"

/obj/item/matthios_canister/lyfestruth/proc/set_route(new_route, mob/user)
	if(route && route != new_route)
		to_chat(user, span_warning("药液排斥这份材料。炼制途径已经定下了。"))
		return FALSE
	route = new_route
	return TRUE

/obj/item/matthios_canister/lyfestruth/proc/check_completion(mob/user)
	if((route == "herb" && !required_herbs.len) || (route == "coin" && coin_value >= 500) || (route == "lux" && (lux_count >= 1 || (impure_lux_count >= 2 && lux_blood >= 5))))
		if(route == "lux" && lux_count >= 1 && impure_lux_count)
			new /obj/item/reagent_containers/lux_impure(get_turf(src))
		finish_recipe(user, /obj/item/alchserum/matthios_lyfestruth)

/obj/item/matthios_canister/lyfestruth/attackby(obj/item/item, mob/user)
	if(istype(item, /obj/item/alch) || istype(item, /obj/item/reagent_containers/food/snacks/grown/manabloom))
		if(!required_herbs.Find(item.type) || !set_route("herb", user) || !do_after(user, 1 SECONDS))
			return TRUE
		required_herbs -= item.type
		qdel(item)
	else if(istype(item, /obj/item/roguecoin))
		if(!set_route("coin", user) || !do_after(user, 1 SECONDS))
			return TRUE
		var/obj/item/roguecoin/coin = item
		var/value = coin.get_real_price()
		if(value <= 0)
			return TRUE
		coin_value += value
		qdel(coin)
	else if(istype(item, /obj/item/reagent_containers/lux))
		if(!set_route("lux", user) || !do_after(user, 1 SECONDS))
			return TRUE
		lux_count++
		qdel(item)
	else if(istype(item, /obj/item/reagent_containers/lux_impure))
		if(!set_route("lux", user) || !do_after(user, 1 SECONDS))
			return TRUE
		impure_lux_count++
		qdel(item)
	else
		return TRUE
	check_completion(user)
	return TRUE

/obj/item/matthios_canister/lyfestruth/afterattack(atom/target, mob/user, proximity_flag, params)
	if(!proximity_flag || !ishuman(target) || (route && route != "herb" && route != "lux"))
		return
	var/mob/living/carbon/human/victim = target
	if(!victim.get_bleed_rate() || !do_after(user, 2 SECONDS, target = victim))
		return
	if(!route)
		route = "herb"
	if(route == "herb")
		if(blood_uses >= 5)
			return
		blood_uses++
		if(required_herbs.len)
			required_herbs -= pick(required_herbs)
	else if(route == "lux" && impure_lux_count)
		if(lux_blood >= 5)
			return
		lux_blood++
	else
		return
	victim.adjust_blood_volume(-round(BLOOD_VOLUME_NORMAL * 0.05))
	check_completion(user)

/obj/item/alchserum/matthios_lyfestruth
	name = "生命真谛药剂"
	desc = "橙金色的药液极不稳定，灼热如熔金。"
	icon = 'icons/obj/structures/heart_items.dmi'
	icon_state = "canister_empty"
	current_color = "#ff9d00"
	aura_color = "#fffaad"
	w_class = WEIGHT_CLASS_TINY

/obj/item/alchserum/matthios_lyfestruth/attack(mob/living/target, mob/user)
	if(target.stat != DEAD || !target.mind || !target.mind.active || HAS_TRAIT(target, TRAIT_DNR))
		to_chat(user, span_warning("药液未能生效。"))
		return TRUE
	if(!do_after(user, 6 SECONDS, target))
		return TRUE
	var/accepted = target.client ? alert(target, "神圣的暖意向你涌来，愿助你挣脱内克拉的枷锁。", "复生", "唤醒我！", "让我安息。") : null
	if(accepted == "唤醒我！")
		target.revive(full_heal = TRUE)
		target.adjust_fire_stacks(5)
		target.ignite_mob()
		target.emote("superagony", forced = TRUE)
	else
		to_chat(target, span_warning("你拒绝了召唤。那股暖意凝结起来，变得躁动不安。"))
	var/turf/target_turf = get_turf(target)
	if(target_turf)
		explosion(target_turf, light_impact_range = 4, flame_range = 8, smoke = TRUE)
	qdel(src)
	return TRUE

/obj/item/impact_grenade/pocketsand
	name = "一把扬沙"
	desc = "一把细沙，进了眼睛可不好受。"
	icon = 'icons/roguetown/items/natural.dmi'
	icon_state = "clod1"

/obj/item/impact_grenade/pocketsand/explodes()
	STOP_PROCESSING(SSfastprocess, src)
	var/turf/explosion_turf = get_turf(src)
	if(explosion_turf)
		for(var/mob/living/target in explosion_turf)
			if(!target.mind || istype(target, /mob/living/simple_animal))
				target.adjustBruteLoss(5)
			if(iscarbon(target))
				target.blur_eyes(5)
				target.adjust_blurriness(10)
				target.blind_eyes(1.5)
			target.visible_message(span_warning("一蓬沙子扑了[target]满脸！"), span_warning("沙子进眼睛了！"))
			target.emote("pain")
			target.apply_status_effect(/datum/status_effect/debuff/clickcd, 3 SECONDS)
		qdel(src)

/datum/component/storage/concrete/roguetown/pouch/matthios
	screen_max_rows = 4
	screen_max_columns = 2

/obj/item/storage/belt/rogue/pouch/matthios
	desc = "一只受过祝福的鎏金小袋，护佑着主人的财物。"
	aura_color = "#fff385"
	component_type = /datum/component/storage/concrete/roguetown/pouch/matthios

/obj/item/storage/belt/rogue/pouch/matthios/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_COMMIE, "BLESSED POUCH")

/obj/item/storage/backpack/rogue/backpack/matthios
	name = "走私袋"
	desc = "用祝圣绳索系紧的鎏金背袋。"
	aura_color = "#fff385"
	icon_state = "rucksack_untied"
	item_state = "rucksack"
	component_type = /datum/component/storage/concrete/roguetown/backpack
	max_integrity = 100

/obj/item/storage/backpack/rogue/backpack/matthios/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_COMMIE, "BLESSED RUCKSACK")

/obj/item/melee/touch_attack/lesserknock/matthios
	name = "鎏金开锁器"
	desc = "一根靠马西奥斯的真理维系形体的金色开锁器。"
	catchphrase = null
	possible_item_intents = list(/datum/intent/use)
	icon = 'icons/roguetown/items/keys.dmi'
	icon_state = "lockpick"
	color = "#eeff00"
	max_integrity = 20
	destroy_sound = 'sound/items/pickbreak.ogg'
	resistance_flags = FIRE_PROOF
	aura_color = "#ffe761"

/obj/item/clothing/gloves/roguetown/fingerless_leather/muffle_matthios
	name = "露指手套"
	desc = "一双鎏金手套，让佩戴者能悄无声息地行事。"
	sewrepair = TRUE
	armor = ARMOR_LEATHER
	color = "#fce517"
	aura_color = "#fff385"

/obj/item/clothing/gloves/roguetown/fingerless_leather/muffle_matthios/equipped(mob/living/carbon/human/user, slot)
	. = ..()
	if(slot == SLOT_GLOVES && HAS_TRAIT(user, TRAIT_COMMIE))
		ADD_TRAIT(user, TRAIT_SILENT_LOCKPICK, "matthios_tools")

/obj/item/clothing/gloves/roguetown/fingerless_leather/muffle_matthios/dropped(mob/living/carbon/human/user)
	. = ..()
	REMOVE_TRAIT(user, TRAIT_SILENT_LOCKPICK, "matthios_tools")

/obj/item/clothing/shoes/roguetown/boots/muffle_matthios
	name = "皮靴"
	desc = "一双能消去脚步声的鎏金靴。"
	sewrepair = TRUE
	armor = ARMOR_LEATHER
	color = "#fff9c0"
	aura_color = "#ffe600"

/obj/item/clothing/shoes/roguetown/boots/muffle_matthios/equipped(mob/living/carbon/human/user, slot)
	. = ..()
	if(slot == SLOT_SHOES && HAS_TRAIT(user, TRAIT_COMMIE))
		ADD_TRAIT(user, TRAIT_SILENT_FOOTSTEPS, "matthios_tools")
		ADD_TRAIT(user, TRAIT_LIGHT_STEP, "matthios_tools")

/obj/item/clothing/shoes/roguetown/boots/muffle_matthios/dropped(mob/living/carbon/human/user)
	. = ..()
	if(user.shoes != src)
		REMOVE_TRAIT(user, TRAIT_SILENT_FOOTSTEPS, "matthios_tools")
		REMOVE_TRAIT(user, TRAIT_LIGHT_STEP, "matthios_tools")

/obj/item/clothing/mask/rogue/spectacles/matthios
	name = "鎏金眼镜"
	desc = "透过鎏金镜片，锁中的机关一览无余。"
	color = "#faf5cb"
	aura_color = "#fffb00"

/obj/item/clothing/mask/rogue/spectacles/matthios/equipped(mob/living/carbon/human/user, slot)
	. = ..()
	if((slot == SLOT_WEAR_MASK || slot == SLOT_HEAD) && HAS_TRAIT(user, TRAIT_COMMIE))
		user.apply_status_effect(/datum/status_effect/buff/matthios_vision)

/obj/item/clothing/mask/rogue/spectacles/matthios/dropped(mob/living/carbon/human/user)
	. = ..()
	user.remove_status_effect(/datum/status_effect/buff/matthios_vision)

/atom/movable/screen/alert/status_effect/buff/matthios_vision
	name = "鎏金真视"
	desc = "借马西奥斯之眼，万物无所遁形。"
	icon_state = "darkvision"
	color = "#ffe600"

/datum/status_effect/buff/matthios_vision
	id = "matthios_vision"
	alert_type = /atom/movable/screen/alert/status_effect/buff/matthios_vision
	duration = -1
	tick_interval = 20 SECONDS

/datum/status_effect/buff/matthios_vision/on_apply()
	. = ..()
	ADD_TRAIT(owner, TRAIT_GILDED_SIGHT, "matthios_vision")
	ADD_TRAIT(owner, TRAIT_NIGHT_VISION, "matthios_vision")
	ADD_TRAIT(owner, TRAIT_PSYCHOSIS, "matthios_vision")
	owner.update_sight()

/datum/status_effect/buff/matthios_vision/on_remove()
	. = ..()
	REMOVE_TRAIT(owner, TRAIT_GILDED_SIGHT, "matthios_vision")
	REMOVE_TRAIT(owner, TRAIT_NIGHT_VISION, "matthios_vision")
	REMOVE_TRAIT(owner, TRAIT_PSYCHOSIS, "matthios_vision")
	owner.update_sight()

/datum/status_effect/buff/matthios_vision/tick()
	. = ..()
	var/mob/living/carbon/human/user = owner
	if(!user)
		return
	var/weighted_skill = (user.get_skill_level(/datum/skill/magic/holy) * 0.8) + (user.get_skill_level(/datum/skill/misc/lockpicking) * 0.2)
	var/hallucination_chance = clamp(100 - (weighted_skill * (100 / 6)), 0, 100)
	if(prob(hallucination_chance) && user.hallucination < 400)
		user.hallucination = min(400, user.hallucination + rand(5, 15))

/obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/gilded
	name = "马西奥斯华饰护符"
	desc = "鎏金护符上刻着自由之神的印记。"
	icon_state = "matthios"
	resistance_flags = FIRE_PROOF
	slot_flags = ITEM_SLOT_NECK | ITEM_SLOT_RING
	aura_color = "#ffe761"
	var/active_item = FALSE
	var/grant_chant = FALSE
	var/swap_type = /obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/gilded/astrata

/obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/gilded/attack_self(mob/living/carbon/human/user)
	if(!HAS_TRAIT(user, TRAIT_COMMIE) || !do_after(user, 1 SECONDS))
		return
	var/obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/gilded/replacement = new swap_type(get_turf(user))
	if(user.is_holding(src))
		user.temporarilyRemoveItemFromInventory(src)
		user.put_in_hands(replacement)
	qdel(src)

/obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/gilded/astrata
	name = "阿斯特拉塔华饰护符"
	desc = "从阿斯特拉塔手中窃来的一缕圣火，如今归于马西奥斯。"
	icon_state = "astrata_g"
	aura_color = null
	swap_type = /obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/gilded

/obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/gilded/equipped(mob/living/carbon/human/user, slot)
	. = ..()
	if(active_item || obj_broken || !(slot == SLOT_NECK || slot == SLOT_RING) || !user.patron || !(user.patron.type in ALL_INHUMEN_PATRONS))
		return
	active_item = TRUE
	if(!istype(src, /obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/gilded/astrata) && HAS_TRAIT(user, TRAIT_COMMIE))
		user.change_stat(STATKEY_LCK, 1, "matthios_boldness")
	if(!user.has_language(/datum/language/thievescant))
		user.grant_language(/datum/language/thievescant)
		grant_chant = TRUE

/obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/gilded/dropped(mob/living/carbon/human/user)
	. = ..()
	if(active_item)
		active_item = FALSE
		if(!istype(src, /obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/gilded/astrata) && HAS_TRAIT(user, TRAIT_COMMIE))
			user.change_stat(STATKEY_LCK, 0, "matthios_boldness")
		if(grant_chant)
			user.remove_language(/datum/language/thievescant)
			grant_chant = FALSE

/obj/item/rope/chain/matthios
	name = "鎏金锁链"
	desc = "一条沉重的鎏金锁链，潜藏的神力使它微微震颤。"
	color = "#fdff86"
	aura_color = "#fff385"
	smeltresult = /obj/item/ash

/obj/effect/proc_holder/spell/self/freemans_tools
	name = "自由民的工具"
	desc = "向马西奥斯祈求解放者的器具、鎏金工具或秘炼基液。"
	action_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	overlay_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	overlay_state = "lockpick"
	human_req = TRUE
	clothes_req = FALSE
	associated_skill = /datum/skill/magic/holy
	invocation_type = "none"
	antimagic_allowed = FALSE
	releasedrain = 5
	chargedrain = 0
	chargetime = 0
	recharge_time = 10 SECONDS
	miracle = TRUE
	devotion_cost = 0
	var/list/options = list(
		"Pocket Sand" = list("path" = /obj/item/impact_grenade/pocketsand, "cooldown" = 60 SECONDS, "devotion" = 10, "rank" = SKILL_LEVEL_NOVICE, "category" = "Rogue Arts", "lines" = list("Dust to blind thee!", "A handful of freedom!", "Mind yer eyes!")),
		"Gilded Lockpick" = list("path" = /obj/item/melee/touch_attack/lesserknock/matthios, "cooldown" = 5 SECONDS, "devotion" = 10, "rank" = SKILL_LEVEL_NOVICE, "category" = "Gilded Tools", "lines" = list("#By thine hands...", "#No locks shall bar the free!")),
		"Pouch of Smuggling" = list("path" = /obj/item/storage/belt/rogue/pouch/matthios, "cooldown" = 10 MINUTES, "devotion" = 100, "rank" = SKILL_LEVEL_NOVICE, "category" = "Rogue Arts", "lines" = list("#Matthios, protect my goods!")),
		"Bag of Smuggling" = list("path" = /obj/item/storage/backpack/rogue/backpack/matthios, "cooldown" = -1, "devotion" = 200, "rank" = SKILL_LEVEL_APPRENTICE, "category" = "Rogue Arts", "lines" = list("#Matthios, ordain me your blessed storage!")),
		"Gilded Dexterous Gloves" = list("path" = /obj/item/clothing/gloves/roguetown/fingerless_leather/muffle_matthios, "cooldown" = 5 MINUTES, "devotion" = 100, "rank" = SKILL_LEVEL_JOURNEYMAN, "category" = "Gilded Tools", "lines" = list("#Hands of trade, be silent.")),
		"Gilded Muffled Boots" = list("path" = /obj/item/clothing/shoes/roguetown/boots/muffle_matthios, "cooldown" = 5 MINUTES, "devotion" = 100, "rank" = SKILL_LEVEL_APPRENTICE, "category" = "Gilded Tools", "lines" = list("#Steps unheard, as I walk in thy shadow.")),
		"Gilded Lockpicking Specs" = list("path" = /obj/item/clothing/mask/rogue/spectacles/matthios, "cooldown" = -1, "devotion" = 200, "rank" = SKILL_LEVEL_EXPERT, "category" = "Gilded Tools", "lines" = list("#Guide my sight, O Matthios.")),
		"Gilded Chains" = list("path" = /obj/item/rope/chain/matthios, "cooldown" = 10 MINUTES, "devotion" = 200, "rank" = SKILL_LEVEL_JOURNEYMAN, "category" = "Gilded Tools", "lines" = list("Matthios! Chains for the tyrants!")),
		"Gilded Amulet of Matthios" = list("path" = /obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/gilded, "cooldown" = 1 MINUTES, "devotion" = 50, "rank" = SKILL_LEVEL_NONE, "category" = "Gilded Tools", "lines" = list("#Matthios, let thine will be done.")),
		"Vial of Firstlaw" = list("path" = /obj/item/matthios_canister/firstlaw, "cooldown" = 1 MINUTES, "devotion" = 75, "rank" = SKILL_LEVEL_NOVICE, "category" = "Malchem Vials", "lines" = list("#Matthios, provide the base!")),
		"Vial of Kingsfeast Base" = list("path" = /obj/item/matthios_canister/kingsfeast, "cooldown" = 2 MINUTES, "devotion" = 25, "rank" = SKILL_LEVEL_NOVICE, "category" = "Malchem Vials", "lines" = list("#Matthios, provide the base!")),
		"Vial of Kingswine Base" = list("path" = /obj/item/matthios_canister/kingswine, "cooldown" = 2 MINUTES, "devotion" = 25, "rank" = SKILL_LEVEL_NOVICE, "category" = "Malchem Vials", "lines" = list("#Matthios, provide the base!")),
		"Vial of Goodnite Base" = list("path" = /obj/item/matthios_canister/goodnite, "cooldown" = 2 MINUTES, "devotion" = 50, "rank" = SKILL_LEVEL_APPRENTICE, "category" = "Malchem Vials", "lines" = list("#Matthios, provide the base!")),
		"Vial of Warsmith Base" = list("path" = /obj/item/matthios_canister/warsmith, "cooldown" = 2 MINUTES, "devotion" = 50, "rank" = SKILL_LEVEL_JOURNEYMAN, "category" = "Malchem Vials", "lines" = list("#Matthios, provide the base!")),
		"Vial of Lyfestruth Base" = list("path" = /obj/item/matthios_canister/lyfestruth, "cooldown" = 30 MINUTES, "devotion" = 100, "rank" = SKILL_LEVEL_EXPERT, "category" = "Malchem Vials", "lines" = list("#Matthios, provide the base!")),
	)
	var/list/item_cooldowns = list()

/obj/effect/proc_holder/spell/self/freemans_tools/cast(mob/living/carbon/human/user = usr)
	if(!istype(user, /mob/living/carbon/human))
		return FALSE
	var/mob/living/carbon/human/human = user
	var/skill = human.get_skill_level(associated_skill)
	var/list/categories = list("Rogue Arts", "Gilded Tools", "Malchem Vials")
	var/category = input_translation_choice(human, "选择门类", name, categories, list("Rogue Arts" = "游荡者技艺", "Gilded Tools" = "鎏金工具", "Malchem Vials" = "秘炼药瓶"))
	if(!category)
		return FALSE

	var/list/available = list()
	for(var/option_name in options)
		var/list/entry = options[option_name]
		if(skill < entry["rank"] || entry["category"] != category)
			continue
		var/cooldown_end = item_cooldowns[option_name]
		var/devotion = entry["devotion"]
		var/display_name = get_freeman_tool_display(option_name)
		if(cooldown_end == -1)
			display_name += "（不可用）"
		else if(cooldown_end && world.time < cooldown_end)
			display_name += "（剩余 [round((cooldown_end - world.time) / 10, 1)] 秒，需 [devotion] 虔诚）"
		else
			display_name += "（需 [devotion] 虔诚）"
		available[display_name] = option_name
	if(!available.len)
		to_chat(human, span_warning("这一门类中还没有你能祈求的工具。"))
		return FALSE

	var/selected_display = tgui_input_list(human, "选择要祈求的工具", name, available)
	if(!selected_display)
		return FALSE
	var/selected = available[selected_display]
	var/list/entry = options[selected]
	var/cooldown = item_cooldowns[selected]
	if(cooldown == -1 || (cooldown && world.time < cooldown))
		to_chat(human, span_warning("现在还不能再次祈求[get_freeman_tool_display(selected)]。"))
		return FALSE

	var/cost = entry["devotion"]
	if(cost)
		if(!human.devotion)
			to_chat(human, span_warning("你与马西奥斯的联系太过微弱，尚不足以求得这件工具。"))
			return FALSE
		devotion_cost = cost
		var/can_pay = human.devotion.check_devotion(src)
		devotion_cost = 0
		if(!can_pay)
			to_chat(human, span_warning("你与马西奥斯的联系太过微弱，尚不足以求得这件工具。"))
			return FALSE
	var/item_path = entry["path"]
	var/obj/item/item = new item_path(human.drop_location())
	if(!item)
		return FALSE
	human.put_in_hands(item)
	var/list/lines = entry["lines"]
	human.say(get_freeman_tool_display(pick(lines)), language = /datum/language/common)
	if(cost)
		human.devotion.update_devotion(-cost)
	var/cooldown_duration = entry["cooldown"]
	item_cooldowns[selected] = cooldown_duration == -1 ? -1 : world.time + cooldown_duration
	return TRUE
