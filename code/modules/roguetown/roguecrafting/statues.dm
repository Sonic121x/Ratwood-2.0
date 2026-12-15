
// /datum/crafting_recipe/roguetown/structure
// 	abstract_type = /datum/crafting_recipe/roguetown/structure
// 	req_table = FALSE
// 	subtype_reqs = TRUE
// 	craftsound = 'sound/foley/Building-01.ogg'
// 	verbage_simple = "construct"
// 	verbage = "constructs"

// /datum/crafting_recipe/roguetown/structure/TurfCheck(mob/user, turf/T)
// 	if(istype(T,/turf/open/transparent/openspace))
// 		return FALSE
// 	if(istype(T, /turf/open/water))
// 		return FALSE
// 	return ..()

/datum/crafting_recipe/roguetown/structure/statue
	reqs = list(/obj/item/natural/stone = 4)
	verbage_simple = "建造"
	verbage = "建造"
	skillcraft = /datum/skill/craft/masonry
	craftdiff = 4

/datum/crafting_recipe/roguetown/structure/statue/woman
	name = "雕像（女士）"
	result = /obj/structure/fluff/statue/femalestatue

/datum/crafting_recipe/roguetown/structure/statue/woman
	name = "森林之灵雕像（坐姿）"
	result = /obj/structure/fluff/statue/femalestatue2

/datum/crafting_recipe/roguetown/structure/statue/aasimar
	name = "崩裂的雕像（亚斯玛尔）"
	result = /obj/structure/fluff/statue/aasimar

/datum/crafting_recipe/roguetown/structure/statue/tiefling
	name = "精灵雕像（提夫林造型）"
	result = /obj/structure/fluff/statue/small
	reqs = list(/obj/item/natural/stone = 2)

/datum/crafting_recipe/roguetown/structure/statue/gargoyle
	name = "石像鬼雕像"
	result = /obj/structure/fluff/statue/gargoyle
	reqs = list(/obj/item/natural/stone = 2)

/datum/crafting_recipe/roguetown/structure/statue/knight
	name = "圣堂武士雕像（朝左）"
	result = /obj/structure/fluff/statue/knight

/datum/crafting_recipe/roguetown/structure/statue/knightr
	name = "圣堂武士雕像（朝右）"
	result = /obj/structure/fluff/statue/knight/r

/datum/crafting_recipe/roguetown/structure/statue/knightalt
	name = "骑士雕像（高大，朝左）"
	result = /obj/structure/fluff/statue/knightalt

/datum/crafting_recipe/roguetown/structure/statue/knightaltr
	name = "骑士雕像（高大，朝右）"
	result = /obj/structure/fluff/statue/knightalt/r

/datum/crafting_recipe/roguetown/structure/statue/hooded
	name = "天使雕像（兜帽）"
	result = /obj/structure/fluff/statue
	reqs = list(/obj/item/natural/stone = 3)

/datum/crafting_recipe/roguetown/structure/statue/grand
	reqs = list(/obj/item/natural/stone = 4, /obj/item/ingot/gold)
	craftdiff = 5

/datum/crafting_recipe/roguetown/structure/statue/grand/valmora
	name = "圣瓦莫拉雕像"
	result = /obj/structure/fluff/statue/valmora

/datum/crafting_recipe/roguetown/structure/statue/grand/astrata
	name = "装饰华美的阿斯特拉塔雕像"
	result = /obj/structure/fluff/statue/astrata/gold

/datum/crafting_recipe/roguetown/structure/statue/grand/eora
	name = "伊欧拉雕像"
	result = /obj/structure/fluff/statue/eora

/datum/crafting_recipe/roguetown/structure/statue/grand/noc
	name = "诺克雕像"
	result = /obj/structure/fluff/statue/noc

/datum/crafting_recipe/roguetown/structure/statue/grand/abyssor
	name = "阿比索尔雕像"
	result = /obj/structure/fluff/statue/abyssor
	reqs = list(/obj/item/natural/stone = 5)
	craftdiff = 5

/datum/crafting_recipe/roguetown/structure/statue/grand/abyssor/dolomite
	name = "阿比索尔雕像（白云石）"
	result = /obj/structure/fluff/statue/abyssor/dolomite

/datum/crafting_recipe/roguetown/structure/statue/noc_reclining
	name = "诺克卧像"
	result = /obj/structure/fluff/statue/noc/reclining
	reqs = list(/obj/item/natural/stone = 2, /obj/item/ingot/silver = 1)
	craftdiff = 3

/datum/crafting_recipe/roguetown/structure/statue/noc_standing
	name = "诺克立像"
	result = /obj/structure/fluff/statue/noc/standing
	reqs = list(/obj/item/natural/stone = 2, /obj/item/ingot/silver = 1)
	craftdiff = 3

