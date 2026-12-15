/datum/reagent/consumable/maizewash
	name = "玉米醪"
	color = "#7e7d70"

/datum/reagent/consumable/ethanol/whiskey
	name = "威士忌"
	description = "啊，威士忌。还有什么比这更地道的本地风味？"
	color = "#D59A6F"
	boozepwr = 60
	taste_description = "淡淡的甜味、木香和久久不散的灼热感"
	quality = DRINK_VERYGOOD

/datum/reagent/consumable/ethanol/fyreball
	name = "焰球威士忌"
	description = "有人往威士忌里加了焰蕊花蜜和各种香料，让酒劲更冲。这究竟是胆识还是愚蠢，得看你问谁。也有人觉得原本就够烈了。"
	color = "#e6813a"
	boozepwr = 80
	taste_description = "鲜明的橡木甜香和暖意，一阵强烈的刺痛转瞬即逝"
	quality = DRINK_VERYGOOD

/datum/reagent/consumable/ethanol/fyreball/on_mob_life(mob/living/carbon/drinker)
	drinker.apply_status_effect(/datum/status_effect/buff/fyreball)
	if(HAS_TRAIT(drinker, TRAIT_CRACKHEAD))
		drinker.adjustToxLoss(0.2, 0)
	else
		drinker.adjustFireLoss(1, 0)
	..()
	. = 1

/datum/reagent/consumable/ethanol/fyreball/on_mob_end_metabolize(mob/living/drinker)
	drinker.remove_status_effect(/datum/status_effect/buff/fyreball)

/datum/reagent/consumable/ethanol/fyrmenty
	name = "焰蕊谷酒"
	description = "异域的草本谷物酒。留住了焰蕊的暖意，去掉了那股灼痛。凛冽冬夜里，喝上一杯正好安睡。极易燃烧。"
	color = "#e4a171"
	boozepwr = 100
	taste_description = "一丝清甜，很快便只剩暖意，舌头也尝不出味了"
	quality = DRINK_VERYGOOD

/datum/reagent/consumable/ethanol/spicedwine
	name = "香料果酒"
	boozepwr = 10
	taste_description = "浓烈的香气，舌尖泛甜，嘴唇发麻"
	color = "#a11a00"
	quality = DRINK_GOOD

/datum/reagent/consumable/ethanol/spicedwine/on_mob_life(mob/living/carbon/drinker)
	if(volume > 0.99)
		drinker.adjustBruteLoss(-0.2	* REAGENTS_EFFECT_MULTIPLIER, 0)
		drinker.adjustFireLoss(-0.2	* REAGENTS_EFFECT_MULTIPLIER, 0)
	..()

/datum/reagent/consumable/ethanol/spicedwine/aged
	name = "陈年香料果酒"
	boozepwr = 20
	taste_description = "浓郁的香辛味，让人想起雪花纷飞的节庆之夜"
	color = "#961800"
	quality = DRINK_VERYGOOD

/datum/reagent/consumable/ethanol/spicedwine/aged/on_mob_life(mob/living/carbon/drinker)
	if(volume > 0.99)
		drinker.adjustBruteLoss(-0.4	* REAGENTS_EFFECT_MULTIPLIER, 0)
		drinker.adjustFireLoss(-0.4	* REAGENTS_EFFECT_MULTIPLIER, 0)
	..()

/datum/reagent/consumable/ethanol/spicedwine/delectable
	name = "醇美香料果酒"
	boozepwr = 40
	taste_description = "美妙的馥郁甜香，随后心头涌起熟悉的暖意"
	color = "#821500"
	quality = DRINK_FANTASTIC

/datum/reagent/consumable/ethanol/spicedwine/delectable/on_mob_life(mob/living/carbon/drinker)
	if(volume > 0.99)
		drinker.adjustBruteLoss(-0.7	* REAGENTS_EFFECT_MULTIPLIER, 0)
		drinker.adjustFireLoss(-0.7	* REAGENTS_EFFECT_MULTIPLIER, 0)
	..()

/datum/reagent/consumable/ethanol/cider/ambrosia
	name = "仙馔苹果酒"
	boozepwr = 100
	taste_description = "神赐的欢愉中透着苹果的清甜，接着额头仿佛挨了一记重锤"
	color = "#FFD700"
	quality = DRINK_FANTASTIC

/datum/reagent/consumable/ethanol/cider/ambrosia/on_mob_life(mob/living/carbon/drinker)
	if(ishuman(drinker))
		if(drinker.get_blood_volume() < BLOOD_VOLUME_NORMAL)
			drinker.set_blood_volume(min(drinker.get_blood_volume() + 20, BLOOD_VOLUME_NORMAL))
	var/list/wounds = drinker.get_wounds()
	if(length(wounds))
		drinker.heal_wounds(4)
	if(volume > 0.99)
		drinker.adjustBruteLoss(-5	* REAGENTS_EFFECT_MULTIPLIER, 0)
		drinker.adjustFireLoss(-5	* REAGENTS_EFFECT_MULTIPLIER, 0)
		drinker.adjustOxyLoss(-5, 0)
		drinker.adjustOrganLoss(ORGAN_SLOT_BRAIN, -5	* REAGENTS_EFFECT_MULTIPLIER)
		drinker.adjustCloneLoss(-5	* REAGENTS_EFFECT_MULTIPLIER, 0)
		drinker.adjustOrganLoss(ORGAN_SLOT_EYES, -5 * REAGENTS_EFFECT_MULTIPLIER)
	..()

/datum/reagent/consumable/ethanol/nocmash
	name = "诺克原酒"
	description = "加了谷物的粗蒸馏酒。还得和沼泽草一起再蒸馏一次，才是那臭名昭著的诺克私酿。"
	boozepwr = 55
	taste_description = "未稀释的烈酒，带着一丝麦香"
	color = "#b8d4d6"

/datum/reagent/medicine/zarum/bog
	name = "蜜酿药用鱼醋"
	description = "用鱼内脏、醋和蜂蜜发酵的酱汁，能逐渐恢复各类损伤，味道竟也相当不错。"
	color = "#dd9700"
	taste_description = "酸甜的蜂蜜裹着鱼鲜味"
	scent_description = "甜中带冲的发酵气味"

/datum/reagent/medicine/zarum
	name = "药用鱼醋"
	description = "用鱼内脏和醋发酵的酱汁，能逐渐恢复各类损伤。"
	reagent_state = LIQUID
	color = "#891305"
	metabolization_rate = 0.4
	taste_description = "浓得让人直抿嘴的鱼腥味"
	scent_description = "刺鼻的发酵气味"
	taste_mult = 8

/datum/reagent/medicine/zarum/on_mob_life(mob/living/carbon/drinker)
	if(ishuman(drinker))
		if(drinker.get_blood_volume() < BLOOD_VOLUME_NORMAL)
			drinker.set_blood_volume(min(drinker.get_blood_volume() + 10, BLOOD_VOLUME_NORMAL))
	var/list/wounds = drinker.get_wounds()
	if(length(wounds))
		drinker.heal_wounds(4)
	if(volume > 0.99)
		drinker.adjustBruteLoss(-1.5	* REAGENTS_EFFECT_MULTIPLIER, 0)
		drinker.adjustFireLoss(-1.5	* REAGENTS_EFFECT_MULTIPLIER, 0)
		drinker.adjustOxyLoss(-1.25, 0)
		drinker.adjustOrganLoss(ORGAN_SLOT_BRAIN, -3	* REAGENTS_EFFECT_MULTIPLIER)
		drinker.adjustCloneLoss(-1.5	* REAGENTS_EFFECT_MULTIPLIER, 0)
		drinker.adjustOrganLoss(ORGAN_SLOT_EYES, -1 * REAGENTS_EFFECT_MULTIPLIER)
	..()

/obj/item/reagent_containers/glass/bottle/brewing_bottle/winespiced
/obj/item/reagent_containers/glass/bottle/brewing_bottle/nocmash
/obj/item/reagent_containers/glass/bottle/brewing_bottle/nocshine
/obj/item/reagent_containers/glass/bottle/brewing_bottle/fermentedcrab
/obj/item/reagent_containers/glass/bottle/brewing_bottle/whiskey
/obj/item/reagent_containers/glass/bottle/brewing_bottle/fyreball
/obj/item/reagent_containers/glass/bottle/brewing_bottle/fyrmenty

/datum/brewing_recipe/cider/ambrosia
	name = "仙馔苹果酒"
	category = "果酒"
	bottle_name = "仙馔苹果酒"
	bottle_desc = "一瓶泛着微弱金光的苹果酒，凝聚着神果的精华。即便千杯不倒的酒豪也会嫌它烈得离谱。"
	reagent_to_brew = /datum/reagent/consumable/ethanol/cider/ambrosia
	output_bottle_type = /obj/item/reagent_containers/glass/bottle/brewing_bottle
	needed_reagents = list(/datum/reagent/water = 198)
	needed_crops = list(/obj/item/reagent_containers/food/snacks/grown/apple/gold = 1, /obj/item/reagent_containers/food/snacks/sugar = 5)
	brewed_amount = 2
	brew_time = 15 MINUTES
	sell_value = 200

/datum/brewing_recipe/fermentedcrab
	name = "发酵蟹酿"
	category = "其他"
	bottle_name = "发酵蟹酿"
	bottle_desc = "拿螃蟹酿的。就这么一桶，能让妓院一周的进账翻到三倍。男人以为自己不行了，抿上一口，五分钟后又能再战。"
	reagent_to_brew = /datum/reagent/fermented_crab
	output_bottle_type = /obj/item/reagent_containers/glass/bottle/brewing_bottle/fermentedcrab
	needed_reagents = list(/datum/reagent/water = 198)
	needed_items = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/crab = 2,
		/obj/item/reagent_containers/food/snacks/sugar = 2,
		/obj/item/alch/viscera = 1,
		/obj/item/alch/valeriana = 1,
	)
	brewed_amount = 2
	brew_time = 7 MINUTES
	sell_value = 100

/datum/brewing_recipe/zarum
	name = "发酵药用鱼醋"
	category = "其他"
	bottle_name = "药用鱼醋"
	bottle_desc = "鱼腥扑鼻，却蕴着炼金术的妙趣。它是精炼生命之血的古老前身，如今多半兑稀了当鲜味酱汁用。也不知是幸是祸，这一批没打算兑水。"
	reagent_to_brew = /datum/reagent/medicine/zarum
	needed_reagents = list(/datum/reagent/water = 198)
	needed_items = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/fish = 3,
		/obj/item/reagent_containers/food/snacks/sugar = 1,
		/obj/item/reagent_containers/powder/salt = 1,
		/obj/item/alch/calendula = 1,
	)
	brewed_amount = 2
	brew_time = 15 MINUTES
	sell_value = 100

/datum/brewing_recipe/zarum/bog
	name = "发酵蜜酿药用鱼醋"
	category = "其他"
	bottle_name = "蜜酿药用鱼醋"
	bottle_desc = "从恐惧沼泽学来的药用鱼醋变种。蜘蛛蜜缓和了醋的刺激，添了醇厚的甜味，还能加快发酵。喝起来容易了，至于原料有多难找、想多酿几桶有多难，就不必多说了。"
	reagent_to_brew = /datum/reagent/medicine/zarum/bog
	needed_reagents = list(/datum/reagent/water = 198)
	needed_items = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/fish = 3,
		/obj/item/reagent_containers/food/snacks/rogue/honey/spider = 1,
		/obj/item/reagent_containers/powder/salt = 1,
		/obj/item/alch/calendula = 1,
	)
	brewed_amount = 3
	brew_time = 8 MINUTES
	sell_value = 100

/datum/brewing_recipe/fyritiusnectar
	name = "焰蕊草酿"
	category = "其他"
	bottle_name = "焰蕊花蜜"
	bottle_desc = "一瓶焰蕊花蜜，摸着温热，闻起来像熏炉。"
	reagent_to_brew = /datum/reagent/toxin/fyritiusnectar
	needed_reagents = list(/datum/reagent/water = 198)
	needed_items = list(/obj/item/reagent_containers/food/snacks/grown/rogue/fyritius = 6)
	brewed_amount = 3
	brew_time = 1 MINUTES
	sell_value = 60

/datum/brewing_recipe/fyrmenty
	name = "焰蕊谷酒"
	category = "谷物"
	bottle_name = "焰蕊谷酒"
	bottle_desc = "一瓶异域的草本谷物酒。喝得出焰蕊的热度，却不会真的灼伤人。极易燃烧。"
	reagent_to_brew = /datum/reagent/consumable/ethanol/fyrmenty
	output_bottle_type = /obj/item/reagent_containers/glass/bottle/brewing_bottle/fyrmenty
	pre_reqs = /datum/reagent/toxin/fyritiusnectar
	needed_items = list(/obj/item/reagent_containers/food/snacks/grown/berries/rogue = 2,
						/obj/item/reagent_containers/food/snacks/grown/oat = 4)
	brewed_amount = 3
	brew_time = 2 MINUTES
	sell_value = 90
	heat_required = 380

/datum/brewing_recipe/maizewash
	name = "玉米醪"
	category = "其他"
	bottle_name = "玉米醪"
	bottle_desc = "一瓶玉米醪。怎么这就装瓶了？还没酿成酒呢。"
	reagent_to_brew = /datum/reagent/consumable/maizewash
	needed_reagents = list(/datum/reagent/water = 198)
	needed_items = list(/obj/item/reagent_containers/powder/cornmeal = 6)
	brewed_amount = 6
	brew_time = 2 MINUTES
	sell_value = 60

/datum/brewing_recipe/whiskey
	name = "威士忌"
	category = "烈酒"
	bottle_name = "威士忌"
	bottle_desc = "一瓶本地蒸馏的威士忌。带着橡木甜香，后劲十足。"
	reagent_to_brew = /datum/reagent/consumable/ethanol/whiskey
	output_bottle_type = /obj/item/reagent_containers/glass/bottle/brewing_bottle/whiskey
	pre_reqs = /datum/reagent/consumable/maizewash
	brewed_amount = 4
	brew_time = 4 MINUTES
	sell_value = 100
	heat_required = 380

/datum/brewing_recipe/fyreball
	name = "焰球威士忌"
	category = "烈酒"
	bottle_name = "焰球威士忌"
	bottle_desc = "疯子调出来的香料烈酒。都说威士忌能暖胃，焰球倒真能让胃里烧起来。"
	reagent_to_brew = /datum/reagent/consumable/ethanol/fyreball
	output_bottle_type = /obj/item/reagent_containers/glass/bottle/brewing_bottle/fyreball
	pre_reqs = /datum/reagent/consumable/maizewash
	needed_items = list(/obj/item/reagent_containers/food/snacks/grown/rogue/fyritius = 4,
						/obj/item/reagent_containers/food/snacks/sugar = 1,
						/obj/item/reagent_containers/food/snacks/pumpkinspice = 1)
	brewed_amount = 4
	brew_time = 4 MINUTES
	sell_value = 150
	heat_required = 380

/datum/brewing_recipe/nocmash
	name = "诺克原酒"
	category = "谷物"
	bottle_name = "诺克原酒"
	bottle_desc = "一瓶加了谷物的辛烈蒸馏酒。离诺克私酿还差一道工序。"
	reagent_to_brew = /datum/reagent/consumable/ethanol/nocmash
	output_bottle_type = /obj/item/reagent_containers/glass/bottle/brewing_bottle/nocmash
	pre_reqs = /datum/reagent/consumable/ethanol/voddena
	needed_items = list(/obj/item/reagent_containers/food/snacks/grown/wheat = 6)
	brewed_amount = 4
	brew_time = 5 MINUTES
	sell_value = 20
	heat_required = 370
	helpful_hints = "将沃德娜（酿造菜单中的“伏特加”）和小麦一起蒸馏。酿成诺克私酿需要两次蒸馏，这是第一次。"

/datum/brewing_recipe/nocshine
	name = "诺克私酿"
	category = "烈酒"
	bottle_name = "诺克私酿"
	bottle_desc = "瓶身没有标签，里面的酒却是惹眼的蓝绿色。酒劲极烈，甚至能清洗伤口。据说它能强健体魄，也能摧毁心智。"
	reagent_to_brew = /datum/reagent/consumable/ethanol/nocshine
	output_bottle_type = /obj/item/reagent_containers/glass/bottle/brewing_bottle/nocshine
	pre_reqs = /datum/reagent/consumable/ethanol/nocmash
	needed_items = list(/obj/item/reagent_containers/food/snacks/grown/rogue/swampweed = 6)
	brewed_amount = 4
	brew_time = 6 MINUTES
	sell_value = 160
	heat_required = 370
	helpful_hints = "将诺克原酒和沼泽草一起蒸馏。"

/datum/brewing_recipe/winespiced
	name = "香料果酒"
	category = "果酒"
	bottle_name = "香料果酒"
	bottle_desc = "一瓶本地酿的香料杰克莓酒。按传统只在节日饮用，其实一年四季都一样醇厚芬芳。矮人母亲们坚称，孩子有点小病小伤，喝它最灵。"
	reagent_to_brew = /datum/reagent/consumable/ethanol/spicedwine
	output_bottle_type = /obj/item/reagent_containers/glass/bottle/brewing_bottle/winespiced
	needed_reagents = list(/datum/reagent/water = 198)
	needed_crops = list(/obj/item/reagent_containers/food/snacks/grown/berries/rogue = 2, /obj/item/reagent_containers/food/snacks/grown/fruit/tangerine = 1,
						/obj/item/reagent_containers/food/snacks/sugar = 1, /obj/item/reagent_containers/food/snacks/pumpkinspice = 1, /obj/item/reagent_containers/food/snacks/grown/nut = 1)
	brewed_amount = 5
	brew_time = 5 MINUTES
	sell_value = 150

	ages = TRUE
	age_times = list(
		/datum/reagent/consumable/ethanol/spicedwine/aged = 15 MINUTES,
		/datum/reagent/consumable/ethanol/spicedwine/delectable = 30 MINUTES
	)

/datum/brewing_recipe/ollie_oil
	name = "橄榄油"
	category = "其他"
	bottle_name = "橄榄油"
	bottle_desc = "一瓶橄榄榨出的青绿色油脂，带着辛香。"
	reagent_to_brew = /datum/reagent/consumable/ollie_oil
	needed_crops = list(/obj/item/reagent_containers/food/snacks/grown/fruit/ollie = 4)
	brewed_amount = 2
	brew_time = 1 MINUTES
	sell_value = 30
