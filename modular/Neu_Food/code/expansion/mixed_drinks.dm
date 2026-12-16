/datum/reagent/consumable/juice
	name = "果汁"
	quality = DRINK_GOOD
	metabolization_rate = 0.5 * REAGENTS_METABOLISM
	overdose_threshold = null
	reagent_state = LIQUID
	hydration_factor = 10

/datum/reagent/consumable/juice/lemon
	name = "鲜榨柠檬汁"
	description = "柠檬压榨出的清甜果汁。"
	color = "#FFFF00"
	quality = DRINK_NICE
	taste_description = "柑橘的清甜"
	metabolization_rate = 0.8 * REAGENTS_METABOLISM
	hydration_factor = 8

/datum/reagent/consumable/juice/lime
	name = "鲜榨青柠汁"
	description = "青柠压榨出的酸甜果汁。"
	color = "#00FF00"
	quality = DRINK_NICE
	taste_description = "柑橘的酸味"
	metabolization_rate = 0.8 * REAGENTS_METABOLISM
	hydration_factor = 8

/datum/reagent/consumable/juice/tomato
	name = "鲜榨番茄汁"
	description = "番茄压榨出的酸爽汁液，比起浇在菜上，更适合拿来调饮料。"
	color = "#CD5320"
	quality = DRINK_NICE
	taste_description = "酸爽的番茄味"
	metabolization_rate = 0.8 * REAGENTS_METABOLISM
	hydration_factor = 8

/datum/reagent/consumable/juice/strawberry
	name = "鲜榨草莓汁"
	description = "草莓压榨出的果汁，甜得惊人。"
	color = "#9A1B00"
	quality = DRINK_NICE
	taste_description = "浓得化不开的甜味"

/datum/reagent/consumable/juice/pear
	name = "鲜榨梨汁"
	description = "鲜梨压榨出的果汁，微酸，甜中带苦。"
	color = "#D2B48C"
	taste_description = "略带酸味的清甜"

/datum/reagent/consumable/juice/apple
	name = "鲜榨苹果汁"
	description = "苹果压榨出的果汁，清甜爽口。"
	color = "#E0BE6D"
	taste_description = "爽口的苹果味"

/datum/reagent/consumable/juice/plum
	name = "鲜榨李子汁"
	description = "李子压榨出的果汁，酸味十足，回味苦甜。"
	color = "#8B008B"
	taste_description = "浓酸中透着一点甜"

/datum/reagent/consumable/juice/blackberry
	name = "鲜榨黑莓汁"
	description = "黑莓压榨出的果汁，酸中带甜。"
	color = "#272C3F"
	taste_description = "微酸而浓甜"

/datum/reagent/consumable/juice/raspberry
	name = "鲜榨覆盆子汁"
	description = "覆盆子压榨出的果汁，清甜微酸。"
	color = "#A01600"
	taste_description = "淡淡的酸甜味"

/datum/reagent/consumable/juice/jackberry
	name = "鲜榨杰克莓汁"
	description = "用谷地人最爱的杰克莓搅榨而成的果汁。"
	color = "#4A3D63"
	taste_description = "纯正的果香"

/datum/reagent/consumable/juice/orange
	name = "鲜榨橘子汁"
	description = "橘子压榨出的果汁，酸爽提神。"
	color = "#FFA500"
	taste_description = "柑橘的清甜"
	hydration_factor = 12

/datum/reagent/consumable/virgin_drink
	name = "无酒精饮品"
	quality = DRINK_VERYGOOD
	metabolization_rate = 0.5 * REAGENTS_METABOLISM
	overdose_threshold = null
	reagent_state = LIQUID
	hydration_factor = 15

/datum/reagent/consumable/virgin_drink/lemonade
	name = "柠檬水"
	description = "清甜里透着微酸，喝一口就是夏天。"
	color = "#FFFEEE"
	taste_description = "酸甜的滋味"
	hydration_factor = 14

/datum/chemical_reaction/alch/lemonade
	name = "柠檬水"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/virgin_drink/lemonade
	results = list(/datum/reagent/consumable/virgin_drink/lemonade = 4)
	required_reagents = list(/datum/reagent/water = 2, /datum/reagent/consumable/juice/lemon = 2, /datum/reagent/consumable/sugar = 1)

/datum/reagent/consumable/virgin_drink/strawberry_lemonade
	name = "草莓柠檬水"
	description = "果香馥郁，甜中带酸，仿佛一场盛夏的恋情。"
	color = "#FFD1C9"
	quality = DRINK_FANTASTIC
	taste_description = "草莓与柠檬交织的甜香"

/datum/chemical_reaction/alch/strawlemonade
	name = "草莓柠檬水"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/virgin_drink/strawberry_lemonade
	results = list(/datum/reagent/consumable/virgin_drink/strawberry_lemonade = 2)
	required_reagents = list(/datum/reagent/consumable/juice/strawberry = 1, /datum/reagent/consumable/virgin_drink/lemonade = 1)

/datum/reagent/consumable/virgin_drink/abyssors_rest
	name = "阿比索尔之眠"
	description = "带洋甘菊香气的草药、蜂蜜和少许薄荷调出的温和饮品。出门在外时最好别喝。"
	color = "#9FC4D6"
	quality = DRINK_GOOD
	taste_description = "温和的薄荷与草药香"
	metabolization_rate = 1 * REAGENTS_METABOLISM

/datum/reagent/consumable/virgin_drink/abyssors_rest/on_mob_metabolize(mob/living/carbon/drinker)
	drinker.apply_status_effect(/datum/status_effect/debuff/knockout)
	..()

/datum/chemical_reaction/alch/abyssorsrest
	name = "阿比索尔之眠"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/virgin_drink/abyssors_rest
	results = list(/datum/reagent/consumable/virgin_drink/abyssors_rest = 3)
	required_reagents = list(/datum/reagent/sleep_powder = 1, /datum/reagent/consumable/caffeine/tea = 1, /datum/reagent/consumable/honey = 1)

/datum/reagent/consumable/virgin_drink/fruit_punch
	name = "缤纷果饮"
	description = "各种水果和睦相处，调出一杯清爽至极的果饮。谁说世间没有真正的和平？"
	color = "#8A0B0B"
	quality = DRINK_FANTASTIC
	taste_description = "扑面而来的浓郁果香"
	hydration_factor = 20

/datum/chemical_reaction/alch/fruitpunch
	name = "缤纷果饮"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/virgin_drink/fruit_punch
	results = list(/datum/reagent/consumable/virgin_drink/fruit_punch = 10)
	required_reagents = list(/datum/reagent/consumable/juice/strawberry = 1, /datum/reagent/consumable/juice/lemon = 1, /datum/reagent/consumable/juice/lime = 1, /datum/reagent/consumable/juice/pear = 1, /datum/reagent/consumable/juice/plum = 1, /datum/reagent/consumable/juice/blackberry = 1, /datum/reagent/consumable/juice/raspberry = 1, /datum/reagent/consumable/juice/jackberry = 1, /datum/reagent/consumable/juice/orange = 1)

/datum/reagent/consumable/oil/seed
	name = "籽油"
	description = "种子碾碎后榨出的稀薄油脂，味道清淡，适合调制沙拉酱。"
	color = "#FFC380"

/datum/reagent/consumable/vinaigrette
	name = "油醋汁"
	description = "质地稀薄、醋味浓郁的沙拉酱汁。"
	color = "#EBE488"
	taste_description = "醋的酸味"
	nutriment_factor = 10
	hydration_factor = 5

/datum/chemical_reaction/alch/lemon_vinaigrette
	name = "柠檬油醋汁"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/vinaigrette
	results = list(/datum/reagent/consumable/vinaigrette = 5)
	required_reagents = list(/datum/reagent/consumable/oil/seed = 3, /datum/reagent/consumable/juice/lemon = 1)

/datum/chemical_reaction/alch/lime_vinaigrette
	name = "青柠油醋汁"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/vinaigrette
	results = list(/datum/reagent/consumable/vinaigrette = 5)
	required_reagents = list(/datum/reagent/consumable/oil/seed = 3, /datum/reagent/consumable/juice/lime = 1)

/datum/reagent/consumable/ethanol/bloodymary
	name = "血腥玛丽"
	description = "对于不信奉格拉加尔的普通人来说，这或许是唯一能让血变得可口的办法。喝它合乎道德吗？仍有争议。"
	color = "#570000"
	quality = DRINK_FANTASTIC
	boozepwr = 30
	taste_description = "一点酸味，一丝柑橘香，还有些……铁锈味"
	metabolization_rate = 1 * REAGENTS_METABOLISM
	overdose_threshold = null
	hydration_factor = 15

/datum/chemical_reaction/alch/bloodymary
	name = "血腥玛丽"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/ethanol/bloodymary
	results = list(/datum/reagent/consumable/ethanol/bloodymary = 4)
	required_reagents = list(/datum/reagent/consumable/ethanol/voddena = 1, /datum/reagent/consumable/juice/tomato = 1, /datum/reagent/consumable/juice/lime = 1, /datum/reagent/blood = 1)

/datum/reagent/consumable/ethanol/dendors_favour
	name = "登多尔的眷顾"
	description = "尽是天然风味，酒劲也十足。喝下它，愿登多尔赐你祝福，免你诅咒。"
	color = "#628C58"
	quality = DRINK_FANTASTIC
	boozepwr = 40
	taste_description = "大自然的甘甜"
	metabolization_rate = 0.5 * REAGENTS_METABOLISM
	overdose_threshold = null
	hydration_factor = 15

/datum/chemical_reaction/alch/dfavour
	name = "登多尔的眷顾"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/ethanol/dendors_favour
	results = list(/datum/reagent/consumable/ethanol/dendors_favour = 2)
	required_reagents = list(/datum/reagent/consumable/ethanol/cider/pear = 1, /datum/reagent/consumable/ethanol/aurorian = 1)

/datum/reagent/consumable/ethanol/blackberry_sangria
	name = "奥塔瓦桑格利亚"
	description = "黑莓调出的酒，酸甜清爽，一喝就知道是奥塔瓦风味。简直能当甜点吃。"
	color = "#2E2047"
	quality = DRINK_FANTASTIC
	boozepwr = 40
	taste_description = "微酸的甜味"
	metabolization_rate = 0.5 * REAGENTS_METABOLISM
	overdose_threshold = null

/datum/chemical_reaction/alch/bsangria
	name = "奥塔瓦桑格利亚"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/ethanol/blackberry_sangria
	results = list(/datum/reagent/consumable/ethanol/blackberry_sangria = 2)
	required_reagents = list(/datum/reagent/consumable/juice/blackberry = 1, /datum/reagent/consumable/ethanol/blackberry = 1)

/datum/reagent/consumable/ethanol/xylix_spice
	name = "赛利克斯的辛香"
	description = "喝上一口，便是拿舌头下注。滋味呛烈，得慢慢才能品出好来。"
	color = "#EBBD1C"
	quality = DRINK_FANTASTIC
	boozepwr = 40
	taste_description = "猝不及防的酸辣味"
	metabolization_rate = 0.5 * REAGENTS_METABOLISM
	overdose_threshold = null

/datum/chemical_reaction/alch/xylix_spice
	name = "赛利克斯的辛香"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/ethanol/xylix_spice
	results = list(/datum/reagent/consumable/ethanol/xylix_spice = 2)
	required_reagents = list(/datum/reagent/consumable/juice/orange = 1, /datum/reagent/consumable/ethanol/sazdistal = 1, /datum/reagent/allspice = 1)

/datum/reagent/consumable/caffeine/coffee/milk
	name = "伊特鲁斯卡奶咖"
	description = "精心冲煮的咖啡兑上牛奶，香浓顺滑。"
	reagent_state = LIQUID
	color = "#7a5f49"
	taste_description = "浓香的焦糖味"
	metabolization_rate = REAGENTS_METABOLISM
	alpha = 200
	quality = DRINK_FANTASTIC

/datum/chemical_reaction/alch/etruccino
	name = "伊特鲁斯卡奶咖"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/caffeine/coffee/milk
	results = list(/datum/reagent/consumable/caffeine/coffee/milk = 2)
	required_reagents = list(/datum/reagent/consumable/caffeine/coffee = 1, /datum/reagent/consumable/milk = 1)

/datum/reagent/consumable/caffeine/coffee/milk/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	if(drinker.mob_biotypes & MOB_BEAST)
		drinker.adjustFireLoss(-0.1	* REAGENTS_EFFECT_MULTIPLIER)
	else
		drinker.adjustBruteLoss(-0.3	* REAGENTS_EFFECT_MULTIPLIER)
		drinker.adjustFireLoss(-0.3	* REAGENTS_EFFECT_MULTIPLIER)
		drinker.adjustOxyLoss(-0.15, 0)
		var/list/our_wounds = drinker.get_wounds()
		if(LAZYLEN(our_wounds))
			var/upd = drinker.heal_wounds(1)
			if(upd)
				drinker.update_damage_overlays()

/datum/reagent/consumable/caffeine/coffee/cheese
	name = "结块的伊特鲁斯卡奶咖"
	description = "一杯咖啡，里面加了……奶酪？什么？谁把奶酪当成了牛奶？"
	reagent_state = LIQUID
	color = "#aa894c"
	taste_description = "浓香的……结块的焦糖味——那是奶酪吗？"
	metabolization_rate = REAGENTS_METABOLISM
	alpha = 200
	quality = DRINK_GOOD

/datum/chemical_reaction/alch/lumpyetruccino
	name = "结块的伊特鲁斯卡奶咖"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/caffeine/coffee/cheese
	results = list(/datum/reagent/consumable/caffeine/coffee/cheese = 2)
	required_reagents = list(/datum/reagent/consumable/caffeine/coffee = 1, /datum/reagent/consumable/soup/stew/thickcheese = 1)

/datum/reagent/consumable/caffeine/tea/milk
	name = "奶茶"
	description = "热茶里添了醇香的牛奶，喝起来十分清爽。"
	reagent_state = LIQUID
	color = "#768b70"
	taste_description = "柔滑浓郁的青草香"
	metabolization_rate = REAGENTS_METABOLISM
	alpha = 173
	quality = DRINK_FANTASTIC

/datum/chemical_reaction/alch/milktea
	name = "奶茶"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/caffeine/tea/milk
	results = list(/datum/reagent/consumable/caffeine/tea/milk = 2)
	required_reagents = list(/datum/reagent/consumable/caffeine/tea = 1, /datum/reagent/consumable/milk = 1)

/datum/reagent/consumable/caffeine/tea/milk/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	if(drinker.mob_biotypes & MOB_BEAST)
		drinker.adjustFireLoss(-0.1	* REAGENTS_EFFECT_MULTIPLIER)
	else
		drinker.adjustBruteLoss(-0.3	* REAGENTS_EFFECT_MULTIPLIER)
		drinker.adjustFireLoss(-0.3	* REAGENTS_EFFECT_MULTIPLIER)
		drinker.adjustOxyLoss(-0.15, 0)
		var/list/our_wounds = drinker.get_wounds()
		if(LAZYLEN(our_wounds))
			var/upd = drinker.heal_wounds(1)
			if(upd)
				drinker.update_damage_overlays()

/datum/reagent/consumable/ollie_oil
	name = "橄榄油"
	description = "橄榄榨出的青绿色油脂，带着辛香。"
	color = "#555f41"
	taste_description = "辛香的油脂味"

/datum/chemical_reaction/alch/ollie_vinaigrette
	name = "橄榄油醋汁"
	mix_sound = 'sound/items/fillbottle.ogg'
	id = /datum/reagent/consumable/vinaigrette
	results = list(/datum/reagent/consumable/vinaigrette = 5)
	required_reagents = list(/datum/reagent/consumable/ollie_oil = 3, /datum/reagent/consumable/juice/lemon = 1)
