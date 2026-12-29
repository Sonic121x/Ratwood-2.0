/datum/crafting_recipe/roguetown/ceramics
	abstract_type = /datum/crafting_recipe/roguetown/ceramics
	skillcraft = /datum/skill/craft/ceramics
	hides_from_crafting_menu = TRUE
	display_category = ITEM_CAT_POTTERY

/datum/crafting_recipe/roguetown/ceramics/clay
	structurecraft = /obj/structure/fluff/ceramicswheel
	hides_from_books = TRUE

/datum/crafting_recipe/roguetown/ceramics/glass
	tools = list(/obj/item/rogueweapon/blowrod)
	structurecraft = /obj/machinery/light/rogue/smelter

/datum/crafting_recipe/roguetown/ceramics/clay/claycup
	name = "未上釉陶罐，可染色"
	result = list(/obj/item/natural/clay/claycup)
	reqs = list(/obj/item/natural/clay = 1)
	craftdiff = 0

/datum/crafting_recipe/roguetown/ceramics/clay/claybrick
	name = "未烧制黏土砖 ×2"
	result = list(/obj/item/natural/clay/claybrick, /obj/item/natural/clay/claybrick)
	reqs = list(/obj/item/natural/clay = 1)
	craftdiff = 0

/datum/crafting_recipe/roguetown/ceramics/clay/claybottle
	name = "未上釉陶瓶，可染色"
	result = list(/obj/item/natural/clay/claybottle)
	reqs = list(/obj/item/natural/clay = 1)
	craftdiff = 0
/datum/crafting_recipe/roguetown/ceramics/clay/clayvase
	name = "未上釉陶花瓶，可染色"
	result = list(/obj/item/natural/clay/clayvase)
	reqs = list(/obj/item/natural/clay = 2)
	craftdiff = 0
/datum/crafting_recipe/roguetown/ceramics/clay/clayfancyvase
	name = "未上釉华美陶花瓶，可染色"
	result = list(/obj/item/natural/clay/clayfancyvase)
	reqs = list(/obj/item/natural/clay = 2)
	craftdiff = 0

/datum/crafting_recipe/roguetown/ceramics/clay/teapot
	name = "生坯茶壶"
	result = list(/obj/item/natural/clay/rawteapot)
	reqs = list(/obj/item/natural/clay = 2)
	craftdiff = 0

/datum/crafting_recipe/roguetown/ceramics/clay/teacup
	name = "生坯茶杯"
	result = list(/obj/item/natural/clay/rawteacup)
	reqs = list(/obj/item/natural/clay = 1)
	craftdiff = 0

/datum/crafting_recipe/roguetown/ceramics/glassraw
	name = "玻璃料"
	tools = list(/obj/item/reagent_containers/glass/mortar, /obj/item/pestle)
	result = list(/obj/item/natural/clay/glassbatch)
	reqs = list(/obj/item/natural/clay = 2, /obj/item/ash = 2, /obj/item/alch/stonedust = 1)
	craftdiff = 0
	hides_from_books = TRUE

/* Handbook entries organized by category */
/datum/crafting_recipe/roguetown/ceramics/handbook_materials
	name = "陶瓷材料"
	structurecraft = null
	craftdiff = 0
	category = "陶瓷材料"
	hides_from_books = TRUE

/datum/crafting_recipe/roguetown/ceramics/handbook_materials/kneaded_clay
	name = "揉制黏土（陶艺配方）"
	result = list(/obj/item/natural/clay/kneaded)
	reqs = list(/obj/item/natural/clay = 2)
	tools = list(/obj/item/reagent_containers)
	req_table = TRUE
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_materials/refined_clay
	name = "精炼黏土"
	result = list(/obj/item/natural/clay/refined)
	reqs = list(/obj/item/natural/clay/kneaded = 1, /obj/item/ash = 2, /obj/item/natural/dirtclod/sand = 1)
	tools = list(/obj/item/reagent_containers)
	req_table = TRUE
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_materials/glass_clay
	name = "玻璃料"
	result = list(/obj/item/natural/clay/glassbatch)
	reqs = list(/obj/item/natural/clay = 2, /obj/item/ash = 2, /obj/item/alch/stonedust = 1)
	tools = list(/obj/item/reagent_containers/glass/mortar, /obj/item/pestle)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery
	name = "陶器"
	structurecraft = null
	craftdiff = 0
	category = "陶器"
	hides_from_books = TRUE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery/claycup
	name = "未上釉陶罐"
	result = list(/obj/item/natural/clay/claycup)
	reqs = list(/obj/item/natural/clay = 1)
	craftdiff = 0
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery/claybrick
	name = "未烧制黏土砖 ×2"
	result = list(/obj/item/natural/clay/claybrick, /obj/item/natural/clay/claybrick)
	reqs = list(/obj/item/natural/clay = 1)
	craftdiff = 0
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery/claybottle
	name = "未上釉陶瓶"
	result = list(/obj/item/natural/clay/claybottle)
	reqs = list(/obj/item/natural/clay = 1)
	craftdiff = 0
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery/clayvase
	name = "未上釉陶花瓶"
	result = list(/obj/item/natural/clay/clayvase)
	reqs = list(/obj/item/natural/clay = 2)
	craftdiff = 0
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery/clayfancyvase
	name = "未上釉华美陶花瓶"
	result = list(/obj/item/natural/clay/clayfancyvase)
	reqs = list(/obj/item/natural/clay = 2)
	craftdiff = 0
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery/teapot
	name = "生坯茶壶"
	result = list(/obj/item/natural/clay/rawteapot)
	reqs = list(/obj/item/natural/clay = 2)
	craftdiff = 0
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery/teacup
	name = "生坯茶杯"
	result = list(/obj/item/natural/clay/rawteacup)
	reqs = list(/obj/item/natural/clay = 1)
	craftdiff = 0
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery/claystatue_1
	name = "陶制雕像（样式 I）"
	result = list(/obj/item/roguestatue/clay/design1)
	reqs = list(/obj/item/natural/clay = 3)
	craftdiff = 0
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery/claystatue_2
	name = "陶制雕像（样式 II）"
	result = list(/obj/item/roguestatue/clay/design2)
	reqs = list(/obj/item/natural/clay = 3)
	craftdiff = 0
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery/claystatue_3
	name = "陶制雕像（样式 III）"
	result = list(/obj/item/roguestatue/clay/design3)
	reqs = list(/obj/item/natural/clay = 3)
	craftdiff = 0
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery/claystatue_4
	name = "陶制雕像（样式 IV）"
	result = list(/obj/item/roguestatue/clay/design4)
	reqs = list(/obj/item/natural/clay = 3)
	craftdiff = 0
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery/claystatue_5
	name = "陶制雕像（样式 V）"
	result = list(/obj/item/roguestatue/clay/design5)
	reqs = list(/obj/item/natural/clay = 3)
	craftdiff = 0
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_clay_pottery/jarhelm
	name = "陶罐（大号）"
	result = list(/obj/item/clothing/head/roguetown/helmet/heavy/jar)
	reqs = list(/obj/item/natural/clay = 3)
	craftdiff = 5
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery
	name = "瓷器"
	structurecraft = null
	craftdiff = 0
	category = "瓷器"
	hides_from_books = TRUE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/cameo
	name = "生坯瓷浮雕"
	result = list(/obj/item/natural/clay/porcelain/cameo)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/figurine
	name = "生坯瓷小像"
	result = list(/obj/item/natural/clay/porcelain/figurine)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/fish
	name = "生坯瓷鱼像"
	result = list(/obj/item/natural/clay/porcelain/fish)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/tablet
	name = "生坯瓷板"
	result = list(/obj/item/natural/clay/porcelain/tablet)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/vase
	name = "生坯瓷花瓶"
	result = list(/obj/item/natural/clay/porcelain/vase)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/fork
	name = "生坯瓷叉"
	result = list(/obj/item/natural/clay/porcelain/fork)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/spoon
	name = "生坯瓷匙"
	result = list(/obj/item/natural/clay/porcelain/spoon)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/bowl
	name = "生坯瓷碗"
	result = list(/obj/item/natural/clay/porcelain/bowl)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/cup
	name = "生坯瓷茶杯"
	result = list(/obj/item/natural/clay/porcelain/cup)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/platter
	name = "生坯瓷托盘"
	result = list(/obj/item/natural/clay/porcelain/platter)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/teapot
	name = "生坯瓷茶壶"
	result = list(/obj/item/natural/clay/porcelain/teapot)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/bust
	name = "生坯瓷半身像"
	result = list(/obj/item/natural/clay/porcelain/bust)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/fancy_vase
	name = "生坯华美瓷花瓶"
	result = list(/obj/item/natural/clay/porcelain/fancyvase)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/comb
	name = "生坯瓷梳"
	result = list(/obj/item/natural/clay/porcelain/comb)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/duck
	name = "生坯瓷鸭"
	result = list(/obj/item/natural/clay/porcelain/duck)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/fancy_cup
	name = "生坯华美瓷杯"
	result = list(/obj/item/natural/clay/porcelain/fancycup)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/fancy_ceramic_cup
	name = "生坯华美茶杯"
	result = list(/obj/item/natural/clay/porcelain/fancyteacup)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/fancy_ceramic_teapot
	name = "生坯华美茶壶"
	result = list(/obj/item/natural/clay/porcelain/fancyteapot)
	reqs = list(/obj/item/natural/clay/refined = 2)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/decorative_ceramic_teapot
	name = "生坯装饰茶壶"
	result = list(/obj/item/natural/clay/porcelain/decorativeteapot)
	reqs = list(/obj/item/natural/clay/refined = 2)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/mask
	name = "生坯瓷面具"
	result = list(/obj/item/natural/clay/porcelain/mask)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/urn
	name = "生坯瓷瓮"
	result = list(/obj/item/natural/clay/porcelain/urn)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/statue
	name = "生坯瓷雕像"
	result = list(/obj/item/natural/clay/porcelain/statue)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/obelisk
	name = "生坯瓷方尖碑"
	result = list(/obj/item/natural/clay/porcelain/obelisk)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/turtle
	name = "生坯瓷龟雕"
	result = list(/obj/item/natural/clay/porcelain/turtle)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/bauble
	name = "生坯瓷饰物"
	result = list(/obj/item/natural/clay/porcelain/bauble)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/ring
	name = "生坯瓷戒"
	result = list(/obj/item/natural/clay/porcelain/ring)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/amulet
	name = "生坯瓷护符"
	result = list(/obj/item/natural/clay/porcelain/amulet)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_porcelain_pottery/rungu
	name = "生坯瓷伦古棍"
	result = list(/obj/item/natural/clay/porcelain/rungu)
	reqs = list(/obj/item/natural/clay/refined = 1)
	hides_from_books = FALSE

/* Glassware tab — items blown from heated glass using the blowing rod */
/datum/crafting_recipe/roguetown/ceramics/handbook_glassware
	name = "玻璃器皿"
	structurecraft = null
	craftdiff = 0
	category = "玻璃器皿"
	hides_from_books = TRUE

/datum/crafting_recipe/roguetown/ceramics/handbook_glassware/glass_bottle
	name = "吹制玻璃瓶"
	result = list(/obj/item/reagent_containers/glass/bottle/blown)
	reqs = list(/obj/item/natural/clay/glassbatch = 1)
	tools = list(/obj/item/rogueweapon/blowrod)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_glassware/glass_vial
	name = "吹制炼金小瓶（x2）"
	result = list(/obj/item/reagent_containers/glass/bottle/alchemical/blown)
	reqs = list(/obj/item/natural/clay/glassbatch = 1)
	tools = list(/obj/item/rogueweapon/blowrod)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_glassware/glass_statue_1
	name = "玻璃雕像（样式 I）"
	result = list(/obj/item/roguestatue/glass/design1)
	reqs = list(/obj/item/natural/clay/glassbatch = 1)
	tools = list(/obj/item/rogueweapon/blowrod)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_glassware/glass_statue_2
	name = "玻璃雕像（样式 II）"
	result = list(/obj/item/roguestatue/glass/design2)
	reqs = list(/obj/item/natural/clay/glassbatch = 1)
	tools = list(/obj/item/rogueweapon/blowrod)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_glassware/glass_statue_3
	name = "玻璃雕像（样式 III）"
	result = list(/obj/item/roguestatue/glass/design3)
	reqs = list(/obj/item/natural/clay/glassbatch = 1)
	tools = list(/obj/item/rogueweapon/blowrod)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_glassware/glass_statue_4
	name = "玻璃雕像（样式 IV）"
	result = list(/obj/item/roguestatue/glass/design4)
	reqs = list(/obj/item/natural/clay/glassbatch = 1)
	tools = list(/obj/item/rogueweapon/blowrod)
	hides_from_books = FALSE

/datum/crafting_recipe/roguetown/ceramics/handbook_glassware/glass_statue_5
	name = "玻璃雕像（样式 V）"
	result = list(/obj/item/roguestatue/glass/design5)
	reqs = list(/obj/item/natural/clay/glassbatch = 1)
	tools = list(/obj/item/rogueweapon/blowrod)
	hides_from_books = FALSE

