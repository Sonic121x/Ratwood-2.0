/datum/crafting_recipe/roguetown/alchemy
	abstract_type = /datum/crafting_recipe/roguetown/alchemy
	req_table = FALSE
	verbage_simple = "调配"
	skillcraft = /datum/skill/craft/alchemy
	subtype_reqs = TRUE
	structurecraft = /obj/structure/fluff/alch

/datum/crafting_recipe/roguetown/alchemy/bbomb
	name = "瓶装炸弹"
	category = "台面"
	result = list(/obj/item/bomb)
	reqs = list(/obj/item/reagent_containers/glass/bottle = 1, /obj/item/ash = 2, /obj/item/rogueore/coal = 1, /obj/item/natural/cloth = 1)
	craftdiff = 2

/datum/crafting_recipe/roguetown/alchemy/ozium
	name = "奥兹姆"
	category = "台面"
	result = list(/obj/item/reagent_containers/powder/ozium)
	reqs = list(/obj/item/ash = 2, /datum/reagent/berrypoison = 2, /obj/item/reagent_containers/food/snacks/grown/rogue/swampweeddry = 1)
	craftdiff = 2

/datum/crafting_recipe/roguetown/alchemy/ozium_3x
	name = "奥兹姆 (x3)"
	category = "台面"
	result = list(/obj/item/reagent_containers/powder/ozium,
					/obj/item/reagent_containers/powder/ozium,
					/obj/item/reagent_containers/powder/ozium)
	reqs = list(/obj/item/ash = 3, /datum/reagent/berrypoison = 3, /obj/item/reagent_containers/food/snacks/grown/rogue/swampweeddry = 2)
	craftdiff = 3

/datum/crafting_recipe/roguetown/alchemy/moon
	name = "月尘"
	category = "台面"
	result = list(/obj/item/reagent_containers/powder/moondust)
	reqs = list(/obj/item/ash = 2, /obj/item/reagent_containers/food/snacks/grown/rogue/pipeweeddry = 1, /datum/reagent/berrypoison = 2)
	craftdiff = 2

/datum/crafting_recipe/roguetown/alchemy/moon_3x
	name = "月尘 (x3)"
	category = "台面"
	result = list(/obj/item/reagent_containers/powder/moondust,
					/obj/item/reagent_containers/powder/moondust,
					/obj/item/reagent_containers/powder/moondust
				)
	reqs = list(/obj/item/ash = 3, /obj/item/reagent_containers/food/snacks/grown/rogue/pipeweeddry = 2, /datum/reagent/berrypoison = 3)
	craftdiff = 3

/datum/crafting_recipe/roguetown/alchemy/salt
	name = "盐（脂肪配方）"
	category = "台面"
	result = list(/obj/item/reagent_containers/powder/salt)
	reqs = list(/obj/item/ash = 1, /datum/reagent/water = 10, /obj/item/reagent_containers/food/snacks/fat = 1)
	craftdiff = 0

/datum/crafting_recipe/roguetown/alchemy/salt_2
	name = "盐（碎肉配方）"
	category = "台面"
	result = list(/obj/item/reagent_containers/powder/salt)
	reqs = list(/obj/item/ash = 1, /datum/reagent/water = 10, /obj/item/reagent_containers/food/snacks/rogue/meat/mince = 1)
	craftdiff = 0

/datum/crafting_recipe/roguetown/alchemy/quicksilver
	name = "速银敷膏"
	category = "台面"
	result = list(/obj/item/quicksilver = 1)
	reqs = list(/obj/item/reagent_containers/food/snacks/grown/rogue/fyritius = 1, /datum/reagent/water/blessed = 45, /obj/item/natural/cloth = 1, /obj/item/alch/silverdust = 1)
	craftdiff = 4

/datum/crafting_recipe/roguetown/alchemy/quicksilver2
	name = "速银敷膏（备选配方）"
	category = "Table"
	result = list(/obj/item/quicksilver = 1)
	reqs = list(/obj/item/reagent_containers/food/snacks/grown/rogue/fyritius/bloodied = 1, /datum/reagent/water/blessed = 45, /obj/item/natural/cloth = 1)
	craftdiff = 4

/datum/crafting_recipe/roguetown/alchemy/qsabsolution
	name = "赦罪银"
	category = "转化"
	req_table = FALSE
	result = list(/obj/item/quicksilver/luxinfused = 1)
	reqs = list(/datum/reagent/water/blessed = 45, /obj/item/alch/silverdust = 1)
	craftdiff = 0
	verbage_simple = "转化"
	structurecraft = null
	always_availible = FALSE

/datum/crafting_recipe/roguetown/alchemy/transisdust
	name = "碎晶粉"
	category = "台面"
	result = list(/obj/item/alch/transisdust)
	reqs = list(/obj/item/herbseed/taraxacum = 1, /obj/item/herbseed/euphrasia = 1, /obj/item/herbseed/hypericum = 1, /obj/item/herbseed/salvia = 1)
	craftdiff = 3

/datum/crafting_recipe/roguetown/alchemy/menthazig
	name = "薄荷卷烟"
	category = "台面"
	result = list(/obj/item/clothing/mask/cigarette/rollie/mentha)
	reqs = list(/obj/item/clothing/mask/cigarette/rollie/nicotine = 1, /obj/item/alch/mentha = 1)
	craftdiff = 1

/datum/crafting_recipe/roguetown/alchemy/curerot
	name = "炼金小瓶（腐烂治疗药剂）"
	category = "台面"
	result = list(/obj/item/reagent_containers/glass/bottle/alchemical/rogue/rotcure = 1)
	reqs = list(/obj/item/reagent_containers/glass/bottle/alchemical = 1, /obj/item/reagent_containers/food/snacks/grown/rogue/fyritius = 1, /obj/item/alch/golddust = 1, /obj/item/alch/viscera = 2)
	craftdiff = 5	//Master-level

/datum/crafting_recipe/roguetown/alchemy/paralytic_venom
	name = "炼金小瓶（活化麻痹毒液）"
	category = "台面"
	result = list(/obj/item/reagent_containers/glass/bottle/alchemical/spidervenom_paralytic = 1)
	reqs = list(/obj/item/reagent_containers/spidervenom_inert = 2, /obj/item/reagent_containers/powder/moondust, /obj/item/reagent_containers/glass/bottle/alchemical)
	craftdiff = 5
	verbage_simple = "调配"

/datum/crafting_recipe/roguetown/alchemy/revival_potion
	name = "一瓶 伊欧拉 灵膏"
	category = "台面"
	result = list(/obj/item/reagent_containers/glass/bottle/revival = 1)
	reqs = list(/obj/item/reagent_containers/food/snacks/eoran_aril/auric = 1,
				/obj/item/alch/viscera = 2,
				/obj/item/reagent_containers/glass/bottle/alchemical,
				/obj/item/reagent_containers/spidervenom_inert = 1,
				/obj/item/alch/horn = 1)
	craftdiff = 5
	verbage_simple = "调配"

/datum/crafting_recipe/roguetown/alchemy/revival_potion_spider
	name = "一瓶 伊欧拉 灵膏（蛛毒配方）"
	category = "台面"
	result = list(/obj/item/reagent_containers/glass/bottle/revival = 1)
	reqs = list(/obj/item/reagent_containers/food/snacks/eoran_aril/auric = 1,
				/obj/item/alch/viscera = 2,
				/obj/item/reagent_containers/glass/bottle/alchemical,
				/obj/item/reagent_containers/spidervenom_inert = 3)
	craftdiff = 5
	verbage_simple = "调配"

/// bottle craft

/datum/crafting_recipe/roguetown/alchemy/glassbottles
	name = "炼金小瓶 ×6"
	category = "容器"
	result = list(/obj/item/reagent_containers/glass/bottle/alchemical, /obj/item/reagent_containers/glass/bottle/alchemical, /obj/item/reagent_containers/glass/bottle/alchemical, /obj/item/reagent_containers/glass/bottle/alchemical, /obj/item/reagent_containers/glass/bottle/alchemical, /obj/item/reagent_containers/glass/bottle/alchemical)
	reqs = list(/obj/item/natural/stone = 1, /obj/item/natural/dirtclod = 1)
	craftdiff = 1
	verbage_simple = "制作"

/datum/crafting_recipe/roguetown/alchemy/glassbottles2
	name = "瓶子 ×3"
	category = "容器"
	result = list(/obj/item/reagent_containers/glass/bottle, /obj/item/reagent_containers/glass/bottle, /obj/item/reagent_containers/glass/bottle)
	reqs = list(/obj/item/natural/stone = 1, /obj/item/natural/dirtclod = 1)
	craftdiff = 1
	verbage_simple = "制作"

/// transmutation

/datum/crafting_recipe/roguetown/alchemy/distill
	name = "瓶子（蒸馏水）"
	category = "转化"
	result = list(/obj/item/reagent_containers/glass/bottle/rogue/water = 1)
	reqs = list(/obj/item/reagent_containers/glass/bottle = 1, /datum/reagent/water/gross = 48)
	craftdiff = 1

/datum/crafting_recipe/roguetown/alchemy/w2w
	name = "葡萄酒瓶（由水转化）"
	category = "转化"
	result = list(/obj/item/reagent_containers/glass/bottle/rogue/wine = 1)
	reqs = list(/obj/item/reagent_containers/glass/bottle = 1, /datum/reagent/water = 48)
	craftdiff = 3 //WHO THE FUCK THOUGHT SETTING THIS AT 2 WAS A GOOD IDEA? MAKE IT MAKE SENSE.
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/g2wes
	name = "西池烟叶（由谷物转化）"
	category = "转化"
	result = list(/obj/item/reagent_containers/food/snacks/grown/rogue/pipeweed = 1)
	reqs = list(/obj/item/reagent_containers/food/snacks/grown/wheat = 2)
	craftdiff = 3
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/w2swa
	name = "沼泽烟叶（由西池烟叶转化）"
	category = "转化"
	result = list(/obj/item/reagent_containers/food/snacks/grown/rogue/swampweed = 1)
	reqs = list(/obj/item/reagent_containers/food/snacks/grown/rogue/pipeweed = 2)
	craftdiff = 3
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/f2gra
	name = "小麦谷粒（由纤维转化）"
	category = "转化"
	result = list(/obj/item/reagent_containers/food/snacks/grown/wheat = 1)
	reqs = list(/obj/item/natural/fibers = 4)
	craftdiff = 3
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/b2app
	name = "苹果（由浆果转化）"
	category = "转化"
	result = list(/obj/item/reagent_containers/food/snacks/grown/apple = 1)
	reqs = list(/obj/item/reagent_containers/food/snacks/grown/berries/rogue = 2)
	craftdiff = 3
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/c2sto
	name = "石头（由黏土转化）"
	category = "转化"
	result = list(/obj/item/natural/stone = 1)
	reqs = list(/obj/item/natural/clay = 2)
	craftdiff = 2
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/s2cto
	name = "黏土（由石头转化）"
	category = "Transmutation"
	result = list(/obj/item/natural/clay = 2)
	reqs = list(/obj/item/natural/stone = 1)
	craftdiff = 2
	verbage_simple = "转化"
	
/datum/crafting_recipe/roguetown/alchemy/s2coa
	name = "煤炭（由石头转化）"
	category = "转化"
	result = list(/obj/item/rogueore/coal = 1)
	reqs = list(/obj/item/natural/stone = 4)
	craftdiff = 4
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/g2top
	name = "托珀石（由黄金转化）"
	category = "转化"
	result = list(/obj/item/roguegem/yellow = 1)
	reqs = list(/obj/item/rogueore/gold = 2, /obj/item/natural/stone = 1)
	craftdiff = 5
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/t2gem
	name = "翠晶（由托珀石转化）"
	category = "转化"
	result = list(/obj/item/roguegem/green = 1)
	reqs = list(/obj/item/roguegem/yellow = 1, /obj/item/rogueore/gold = 2)
	craftdiff = 5
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/g2saf
	name = "蓝晶（由翠晶转化）"
	category = "转化"
	result = list(/obj/item/roguegem/violet = 1)
	reqs = list(/obj/item/roguegem/green = 1, /obj/item/rogueore/gold = 2)
	craftdiff = 5
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/s2blo
	name = "石英（由蓝晶转化）"
	category = "转化"
	result = list(/obj/item/roguegem/blue = 1)
	reqs = list(/obj/item/roguegem/violet = 1, /obj/item/rogueore/gold = 2)
	craftdiff = 5
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/r2dia
	name = "多佩尔石（由石英转化）"
	category = "转化"
	result = list(/obj/item/roguegem/diamond = 1)
	reqs = list(/obj/item/roguegem/blue = 2, /obj/item/rogueore/gold = 2)
	craftdiff = 5
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/d2ros
	name = "钢铁之谜（由多佩尔石转化）" /// holy grail requires legendary. (sell price on average is 350. rontz and diamond worth 100 each. you get to legndary you deserve 150-200 profit)
	category = "转化"
	result = list(/obj/item/riddleofsteel = 1)
	reqs = list(/obj/item/roguegem/diamond = 2, /obj/item/rogueore/iron = 1, /obj/item/rogueore/coal = 1)
	craftdiff = 6
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/frankenbrew
	name = "一瓶复活灵药 ×2"
	category = "台面"
	result = list(
		/obj/item/reagent_containers/glass/bottle/frankenbrew,
		/obj/item/reagent_containers/glass/bottle/frankenbrew
	)
	reqs = list(
		/obj/item/reagent_containers/glass/bottle = 2,
		/obj/item/reagent_containers/food/snacks/grown/manabloom = 1,
		/obj/item/reagent_containers/lux = 1,
		/obj/item/alch/calendula = 1,
		/datum/reagent/water = 98
	)
	craftdiff = 4
	verbage_simple = "调配"

/datum/crafting_recipe/roguetown/alchemy/frankenbrew_impure
	name = "一瓶复活灵药（不纯灵辉配方）"
	category = "台面"
	result = list(
		/obj/item/reagent_containers/glass/bottle/frankenbrew,
		/obj/item/reagent_containers/glass/bottle/frankenbrew
	)
	reqs = list(
		/obj/item/reagent_containers/glass/bottle = 2,
		/obj/item/reagent_containers/food/snacks/grown/manabloom = 1,
		/obj/item/reagent_containers/lux_impure = 1,
		/obj/item/alch/calendula = 1,
		/datum/reagent/water = 98
	)
	craftdiff = 4
	verbage_simple = "调配"
	required_tech_node = "LUX_FILTRATION"
	tech_unlocked = FALSE

/datum/crafting_recipe/roguetown/alchemy/skysugarbase
	name = "天糖灵药原液"
	category = "Transmutation"
	result = list(/obj/item/reagent_containers/food/snacks/grown/fruit/blackberry/skysugarbase = 1)
	reqs = list(/obj/item/reagent_containers/food/snacks/rogue/raisins/blackberry = 1, /obj/item/reagent_containers/lux_impure = 1, /obj/item/reagent_containers/powder/starsugar = 1)
	craftdiff = 5 //Better hope you've been practicing!
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/skysugar
	name = "天糖 ×3（由天糖晶砖转化）"
	category = "Transmutation"
	result = list(/obj/item/reagent_containers/powder/starsugar/skysugar,
					/obj/item/reagent_containers/powder/starsugar/skysugar,
					/obj/item/reagent_containers/powder/starsugar/skysugar)
	reqs = list(/obj/item/reagent_containers/food/snacks/grown/skysugarslab = 1)
	craftdiff = 1 //Hard part's done. Time to break it up!
	verbage_simple = "转化"

/datum/crafting_recipe/roguetown/alchemy/bandage
	name = "绷带（炼金）"
	result = list(/obj/item/natural/cloth/bandage)
	reqs = list(
		/obj/item/natural/cloth = 1,
		/obj/item/alch/bonemeal = 1,
		)
	craftdiff = 2

/datum/crafting_recipe/roguetown/alchemy/glut
	name = "血钻（由豺狼人肉转化）"
	craftdiff = 4
	result = list(
		/obj/item/roguegem/blood_diamond
		)
	reqs = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/steak/gnoll = 2,
		)
	subtype_reqs = TRUE

/datum/crafting_recipe/roguetown/alchemy/gnoll_flesh
	name = "生豺狼人肉（由血钻转化）"
	craftdiff = 4
	result = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/steak/gnoll
		)
	reqs = list(
		/obj/item/roguegem/blood_diamond = 2,
		)
	subtype_reqs = TRUE
