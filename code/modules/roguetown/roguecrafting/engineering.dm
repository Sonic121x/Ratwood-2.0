/datum/crafting_recipe/roguetown/engineering
	abstract_type = /datum/crafting_recipe/roguetown/engineering
	display_category = ITEM_CAT_ENG_MISC

/datum/crafting_recipe/roguetown/engineering/coolingtable
	name = "冷却桌"
	result = /obj/structure/table/cooling
	reqs = list(/obj/item/grown/log/tree/small = 1,
				/obj/item/ingot/iron = 1,
				/obj/item/roguegear/bronze = 1)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4
	display_category = ITEM_CAT_ENG_MACHINERY

/datum/crafting_recipe/roguetown/engineering/potionseller
	name = "药剂商（贩售摊）"
	result = /obj/structure/roguemachine/potionseller/crafted
	reqs = list(/obj/item/grown/log/tree/small = 1,
				/obj/item/ingot/iron = 1,
				/obj/item/natural/glass = 1,
				/obj/item/roguegear/bronze = 1)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4
	display_category = ITEM_CAT_ENG_MACHINERY

/datum/crafting_recipe/roguetown/engineering/peddlercart
	name = "货郎推车"
	result = /obj/structure/roguemachine/vendor/mobile/crafted
	reqs = list(/obj/item/grown/log/tree/small = 1,
				/obj/item/ingot/iron = 1,
				/obj/item/natural/glass = 1,
				/obj/item/roguegear/bronze = 2)
	verbage_simple = "engineer"
	verbage = "engineers"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4
	display_category = ITEM_CAT_ENG_MACHINERY

/datum/crafting_recipe/roguetown/engineering/potioncart
	name = "药剂推车"
	result = /obj/structure/roguemachine/potionseller/mobile/crafted
	reqs = list(/obj/item/grown/log/tree/small = 1,
				/obj/item/ingot/iron = 1,
				/obj/item/natural/glass = 2,
				/obj/item/roguegear/bronze = 2)
	verbage_simple = "engineer"
	verbage = "engineers"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4
	display_category = ITEM_CAT_ENG_MACHINERY

/datum/crafting_recipe/roguetown/engineering/lever
	name = "拉杆"
	result = /obj/structure/lever
	reqs = list(/obj/item/roguegear/bronze = 1)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	display_category = ITEM_CAT_ENG_TRIGGERS

/datum/crafting_recipe/roguetown/engineering/trapdoor
	name = "地板活门"
	result = /obj/structure/floordoor
	reqs = list(/obj/item/grown/log/tree/small = 1,
					/obj/item/roguegear/bronze = 1)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 2
	display_category = ITEM_CAT_ENG_CONSTRUCTION

/datum/crafting_recipe/roguetown/engineering/bars
	name = "铁栏杆"
	result = /obj/structure/bars
	reqs = list(/obj/item/ingot/iron = 1)
	verbage_simple = "装配"
	verbage = "装配"
	ignoredensity = TRUE
	skillcraft = /datum/skill/craft/engineering
	display_category = ITEM_CAT_ENG_CONSTRUCTION

/datum/crafting_recipe/roguetown/engineering/bars/cemetery
	name = "铁栏杆（墓园款）"
	result = /obj/structure/bars/cemetery
	reqs = list(/obj/item/ingot/iron = 1)
	verbage_simple = "装配"
	verbage = "装配"
	ignoredensity = TRUE
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 1

/datum/crafting_recipe/roguetown/engineering/shopbars
	name = "铁栏杆（店铺款）"
	result = /obj/structure/bars/shop
	reqs = list(/obj/item/ingot/iron = 1)
	verbage_simple = "装配"
	verbage = "装配"
	ignoredensity = TRUE
	skillcraft = /datum/skill/craft/engineering
	display_category = ITEM_CAT_ENG_CONSTRUCTION

/datum/crafting_recipe/roguetown/engineering/distiller
	name = "铜制蒸馏器"
	result = /obj/structure/fermentation_keg/distiller
	reqs = list(/obj/item/ingot/copper = 2, /obj/item/reagent_containers/glass/bucket/pot/stone = 1)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 1 // so if above average int you can craft it without having to dedicate to artificering shit.
	display_category = ITEM_CAT_ENG_MACHINERY

/datum/crafting_recipe/roguetown/engineering/freedomchair
	name = "自由机"
	result = /obj/structure/chair/freedomchair/crafted
	reqs = list(/obj/item/ingot/gold = 1, /obj/item/roguegear/bronze = 3)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4
	display_category = ITEM_CAT_ENG_MACHINERY

/datum/crafting_recipe/roguetown/engineering/passage
	name = "铁栏杆（通道）"
	result = /obj/structure/bars/passage
	reqs = list(/obj/item/ingot/iron = 1,
					/obj/item/roguegear/bronze = 1)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 2
	display_category = ITEM_CAT_ENG_CONSTRUCTION

/datum/crafting_recipe/roguetown/engineering/passage/TurfCheck(mob/user, turf/T)
	if(istype(T,/turf/open/transparent/openspace))
		return FALSE
	if(istype(T,/turf/open/lava))
		return FALSE
	if(istype(T,/turf/open/water))
		return FALSE
	return ..()

/datum/crafting_recipe/roguetown/engineering/shutters
	name = "铁栏杆（百叶窗）"
	result = /obj/structure/bars/passage/shutter
	reqs = list(/obj/item/ingot/iron = 1,
					/obj/item/roguegear/bronze = 1)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 2
	display_category = ITEM_CAT_ENG_CONSTRUCTION

/datum/crafting_recipe/roguetown/engineering/shutters/TurfCheck(mob/user, turf/T)
	if(istype(T,/turf/open/transparent/openspace))
		return FALSE
	if(istype(T,/turf/open/lava))
		return FALSE
	if(istype(T,/turf/open/water))
		return FALSE
	return ..()

//crossbows, crossbow bolts, and specialized arrows and bolts
//adding in crossbows and bolts at a reduced cost and seeing if this upsets any balance. If it works I may add in other bows and arrows using planks
/datum/crafting_recipe/roguetown/engineering/crossbow
	name = "十字弩"
	result = /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow
	reqs = list(/obj/item/ingot/steel = 1, /obj/item/natural/fibers = 1, /obj/item/natural/wood/plank = 2)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 3
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/slurbow
	name = "轻弩"
	result = /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/slurbow
	reqs = list(/obj/item/ingot/steel = 2, /obj/item/natural/fibers = 1, /obj/item/natural/wood/plank = 2)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/twentybolts
	name = "弩矢 ×20"
	reqs = list(/obj/item/natural/wood/plank = 3, /obj/item/ingot/iron)
	result = list(/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt,
						/obj/item/ammo_casing/caseless/rogue/bolt
					)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 3
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/bronzeboltstwenty
	name = "青铜弩矢 ×20"
	reqs = list(/obj/item/natural/wood/plank = 3, /obj/item/ingot/bronze)
	result = list(/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze,
						/obj/item/ammo_casing/caseless/rogue/bolt/bronze
					)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 3
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/heavyboltsten
	name = "重型弩矢 ×10"
	reqs = list(/obj/item/natural/wood/plank = 4, /obj/item/ingot/iron = 2)
	result = list(/obj/item/ammo_casing/caseless/rogue/heavy_bolt,
					/obj/item/ammo_casing/caseless/rogue/heavy_bolt,
					/obj/item/ammo_casing/caseless/rogue/heavy_bolt,
					/obj/item/ammo_casing/caseless/rogue/heavy_bolt,
					/obj/item/ammo_casing/caseless/rogue/heavy_bolt,
					/obj/item/ammo_casing/caseless/rogue/heavy_bolt,
					/obj/item/ammo_casing/caseless/rogue/heavy_bolt,
					/obj/item/ammo_casing/caseless/rogue/heavy_bolt,
					/obj/item/ammo_casing/caseless/rogue/heavy_bolt,
					/obj/item/ammo_casing/caseless/rogue/heavy_bolt
				)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 3
	display_category = ITEM_CAT_ENG_COMBAT

//pyro arrow crafting, from stonekeep
/datum/crafting_recipe/roguetown/engineering/pyrobolt
	name = "燃火弩矢"
	result = /obj/item/ammo_casing/caseless/rogue/bolt/pyro
	reqs = list(/obj/item/ammo_casing/caseless/rogue/bolt = 1,
				/obj/item/reagent_containers/food/snacks/grown/rogue/fyritius = 1)
	structurecraft = /obj/machinery/artificer_table
	craftdiff = 1
	skillcraft = /datum/skill/craft/engineering
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/pyrobolt_five
	name = "燃火弩矢 ×5"
	result = list(
				/obj/item/ammo_casing/caseless/rogue/bolt/pyro,
				/obj/item/ammo_casing/caseless/rogue/bolt/pyro,
				/obj/item/ammo_casing/caseless/rogue/bolt/pyro,
				/obj/item/ammo_casing/caseless/rogue/bolt/pyro,
				/obj/item/ammo_casing/caseless/rogue/bolt/pyro
				)
	reqs = list(/obj/item/ammo_casing/caseless/rogue/bolt = 5,
				/obj/item/reagent_containers/food/snacks/grown/rogue/fyritius = 5)
	structurecraft = /obj/machinery/artificer_table
	craftdiff = 1
	skillcraft = /datum/skill/craft/engineering
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/pyroarrow
	name = "燃火箭"
	result = /obj/item/ammo_casing/caseless/rogue/arrow/pyro
	reqs = list(/obj/item/ammo_casing/caseless/rogue/arrow/iron = 1,
				/obj/item/reagent_containers/food/snacks/grown/rogue/fyritius = 1)
	structurecraft = /obj/machinery/artificer_table
	craftdiff = 1
	skillcraft = /datum/skill/craft/engineering
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/pyroarrow_five
	name = "燃火箭 ×5"
	result = list(
				/obj/item/ammo_casing/caseless/rogue/arrow/pyro,
				/obj/item/ammo_casing/caseless/rogue/arrow/pyro,
				/obj/item/ammo_casing/caseless/rogue/arrow/pyro,
				/obj/item/ammo_casing/caseless/rogue/arrow/pyro,
				/obj/item/ammo_casing/caseless/rogue/arrow/pyro
				)
	reqs = list(/obj/item/ammo_casing/caseless/rogue/arrow/iron = 5,
				/obj/item/reagent_containers/food/snacks/grown/rogue/fyritius = 5)
	structurecraft = /obj/machinery/artificer_table
	craftdiff = 1
	skillcraft = /datum/skill/craft/engineering
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/smokepowder
	name = "火药瓶"
	result = /obj/item/powderflask
	reqs = list(/obj/item/natural/hide/cured = 2, /obj/item/alch/firedust = 2, /obj/item/alch/coaldust = 2)
	craftdiff = 4
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering

/datum/crafting_recipe/roguetown/engineering/minershelmet
	name = "加固矿工盔"
	result = /obj/item/clothing/head/roguetown/helmet/kettle/minershelm
	reqs = list(/obj/item/flashlight/flare/torch/lantern/bronzelamptern = 1, /obj/item/clothing/head/roguetown/articap = 1,/obj/item/roguegear/bronze = 1)
	craftdiff = 2
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering

/datum/crafting_recipe/roguetown/structure/pressure_plate
	name = "压力板"
	result = /obj/structure/pressure_plate
	reqs = list(/obj/item/roguegear/bronze = 1, /obj/item/natural/wood/plank = 2)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 2
	display_category = ITEM_CAT_ENG_TRIGGERS

/datum/crafting_recipe/roguetown/structure/activator
	name = "工程师发射器"
	result = /obj/structure/englauncher
	reqs = list(/obj/item/roguegear/bronze = 1, /obj/item/natural/wood/plank = 4, /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow = 1)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4
	display_category = ITEM_CAT_ENG_MACHINERY

/datum/crafting_recipe/roguetown/engineering/smither
	name = "自动铁砧"
	result = /obj/structure/autosmither
	reqs = list(
		/obj/item/roguegear/bronze = 4,
		/obj/item/ingot/steel = 2,
		/obj/item/natural/wood/plank = 4,
	)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4

/datum/crafting_recipe/roguetown/engineering/infernalengine
	name = "炼狱引擎"
	req_table = FALSE
	result = /obj/structure/infernalengine
	reqs = list(
		/obj/item/magic/infernal/core = 1,
		/obj/item/ingot/steel = 1,
	)
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4

/datum/crafting_recipe/roguetown/engineering/autogrinder
	name = "自动磨坊"
	category = "Rotational"
	result = /obj/structure/autogrinder
	reqs = list(
		/obj/item/roguegear/bronze = 3,
		/obj/item/ingot/iron = 2,
		/obj/item/natural/wood/plank = 4,
		/obj/item/natural/stone = 4,
	)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4

/datum/crafting_recipe/roguetown/engineering/windmill
	name = "风车"
	result = /obj/structure/windmill
	reqs = list(
		/obj/item/natural/wood/plank = 4,
		/obj/item/natural/cloth = 2,
		/obj/item/grown/log/tree/stick = 2,
	)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	tools = list(/obj/item/rogueweapon/huntingknife = 1)
	craftdiff = 4

//rotational and minecart parts
/datum/crafting_recipe/roguetown/engineering/shaft
	name = "工造传动轴 ×8"
	category = "传动"
	result = list(/obj/item/rotation_contraption/shaft,
				  /obj/item/rotation_contraption/shaft,
				  /obj/item/rotation_contraption/shaft,
				  /obj/item/rotation_contraption/shaft,
				  /obj/item/rotation_contraption/shaft,
				  /obj/item/rotation_contraption/shaft,
				  /obj/item/rotation_contraption/shaft,
				  /obj/item/rotation_contraption/shaft)
	reqs = list(/obj/item/grown/log/tree/small = 1)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	tools = list(/obj/item/rogueweapon/huntingknife = 1)
	craftdiff = 4
	display_category = ITEM_CAT_ENG_MACHINERY

/datum/crafting_recipe/roguetown/engineering/stickshaft
	name = "工造传动轴 ×2"
	category = "传动"
	result = list(/obj/item/rotation_contraption/shaft,
				  /obj/item/rotation_contraption/shaft)
	reqs = list(/obj/item/grown/log/tree/stick = 2)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	tools = list(/obj/item/rogueweapon/huntingknife = 1)
	craftdiff = 4
	display_category = ITEM_CAT_ENG_MACHINERY

/datum/crafting_recipe/roguetown/engineering/cog
	name = "齿轮 ×6（木制传动部件）"
	category = "传动"
	result = list(/obj/item/rotation_contraption/cog, /obj/item/rotation_contraption/cog, /obj/item/rotation_contraption/cog, /obj/item/rotation_contraption/cog, /obj/item/rotation_contraption/cog, /obj/item/rotation_contraption/cog)
	reqs = list(/obj/item/grown/log/tree/small = 1, /obj/item/roguegear/wood/basic = 2, /obj/item/natural/wood/plank = 2)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	tools = list(/obj/item/rogueweapon/huntingknife = 1)
	craftdiff = 3
	display_category = ITEM_CAT_ENG_MACHINERY


/datum/crafting_recipe/roguetown/engineering/waterwheel
	name = "水车 ×2（木制传动部件）"
	category = "传动"
	result = list(/obj/item/rotation_contraption/waterwheel, /obj/item/rotation_contraption/waterwheel)
	reqs = list(/obj/item/natural/wood/plank = 3)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	tools = list(/obj/item/rogueweapon/huntingknife = 1)
	craftdiff = 3
	display_category = ITEM_CAT_ENG_MACHINERY

/datum/crafting_recipe/roguetown/engineering/large_cog
	name = "大型齿轮 ×3（木制传动部件）"
	category = "传动"
	result = list(/obj/item/rotation_contraption/large_cog, /obj/item/rotation_contraption/large_cog, /obj/item/rotation_contraption/large_cog)
	reqs = list(/obj/item/grown/log/tree/small = 1, /obj/item/roguegear/wood/basic = 2, /obj/item/natural/wood/plank = 4)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	tools = list(/obj/item/rogueweapon/huntingknife = 1)
	craftdiff = 3
	display_category = ITEM_CAT_ENG_MACHINERY

/datum/crafting_recipe/roguetown/engineering/gearbox
	name = "齿轮箱 ×2"
	category = "传动"
	result = list(/obj/item/rotation_contraption/horizontal, /obj/item/rotation_contraption/horizontal)
	reqs = list(/obj/item/roguegear/bronze = 2, /obj/item/natural/stoneblock = 2, /obj/item/natural/wood/plank = 2)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 3
	display_category = ITEM_CAT_ENG_MACHINERY

/datum/crafting_recipe/roguetown/engineering/vertical_gearbox
	name = "垂直齿轮箱 ×2"
	category = "传动"
	result = list(/obj/item/rotation_contraption/vertical, /obj/item/rotation_contraption/vertical)
	reqs = list(/obj/item/roguegear/bronze = 2, /obj/item/natural/stoneblock = 2, /obj/item/natural/wood/plank = 2)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 3
	display_category = ITEM_CAT_ENG_MACHINERY

/datum/crafting_recipe/roguetown/engineering/rails
	name = "矿车轨道 ×20"
	category = "矿车"
	result = list(/obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail,
				  /obj/item/rotation_contraption/minecart_rail)
	reqs = list(/obj/item/natural/wood/plank = 5, /obj/item/ingot/iron = 1)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 3
	display_category = ITEM_CAT_ENG_CONSTRUCTION

/datum/crafting_recipe/roguetown/engineering/railbreak
	name = "矿车制动轨 ×8"
	category = "矿车"
	result = list(/obj/item/rotation_contraption/minecart_rail/railbreak,
				  /obj/item/rotation_contraption/minecart_rail/railbreak,
				  /obj/item/rotation_contraption/minecart_rail/railbreak,
				  /obj/item/rotation_contraption/minecart_rail/railbreak,
				  /obj/item/rotation_contraption/minecart_rail/railbreak,
				  /obj/item/rotation_contraption/minecart_rail/railbreak,
				  /obj/item/rotation_contraption/minecart_rail/railbreak,
				  /obj/item/rotation_contraption/minecart_rail/railbreak)
	reqs = list(/obj/item/roguegear/bronze = 1, /obj/item/ingot/iron = 1)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 3
	display_category = ITEM_CAT_ENG_CONSTRUCTION

/datum/crafting_recipe/roguetown/engineering/minecart
	name = "矿车"
	category = "矿车"
	result = /obj/structure/closet/crate/miningcar
	reqs = list(/obj/item/grown/log/tree/small = 1, /obj/item/ingot/iron = 1, /obj/item/grown/log/tree/stick = 4, /obj/item/roguegear/bronze = 2)
	verbage_simple = "装配"
	verbage = "装配"
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 3
	display_category = ITEM_CAT_ENG_CONSTRUCTION

// ------------ Craftable Traps ----------
//trying out adding in traps, we'll start with 3 of them.



/datum/crafting_recipe/roguetown/engineering/sawbladetrap
	name = "锯盘压板陷阱"
	category = "陷阱"
	result = /obj/structure/trap/saw_blades
	reqs = list(/obj/item/roguegear/bronze = 3, /obj/item/natural/clay = 2, /obj/item/roguegem/amethyst = 2, /obj/item/alch/irondust =1, /obj/item/natural/whetstone = 1)
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 5

/datum/crafting_recipe/roguetown/engineering/flametrap
	name = "喷焰压板陷阱"
	category = "陷阱"
	result = /obj/structure/trap/flame
	reqs = list(/obj/item/roguegear/bronze = 1, /obj/item/natural/clay = 2, /obj/item/roguegem/amethyst = 2, /obj/item/alch/irondust =1, /obj/item/alch/firedust =1)
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 5

/datum/crafting_recipe/roguetown/engineering/shocktrap
	name = "雷击压板陷阱"
	category = "陷阱"
	result = /obj/structure/trap/shock
	reqs = list(/obj/item/roguegear/bronze = 1, /obj/item/natural/clay = 2, /obj/item/roguegem/amethyst = 2, /obj/item/alch/irondust =1, /obj/item/alch/magicdust =1)
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 6

// ----------- Explosive grenades and gas belchers -----------
// Mostly here to avoid having to use spark-generating 6 step recipes around impact grenades and other instant explosives

/datum/crafting_recipe/roguetown/engineering/tntbomb
	name = "爆粉棒 ×3"
	category = "爆炸物"
	result = list(/obj/item/tntstick, /obj/item/tntstick, /obj/item/tntstick)
	reqs = list(/obj/item/paper = 3, /obj/item/alch/coaldust = 2, /obj/item/compost = 2, /obj/item/natural/fibers = 1)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 3
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/satchelbomb
	name = "爆粉挎包"
	category = "爆炸物"
	result = /obj/item/satchel_bomb
	reqs = list(/obj/item/storage/backpack/rogue/satchel = 1, /obj/item/tntstick = 3, /obj/item/alch/firedust = 1, /obj/item/natural/fibers = 1)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 3
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/impactexplosive
	name = "碰炸手雷 ×3"
	category = "爆炸物"
	result = list(/obj/item/impact_grenade/explosion,
				 /obj/item/impact_grenade/explosion,
				 /obj/item/impact_grenade/explosion)
	reqs = list(/obj/item/natural/clay = 1, /obj/item/paper = 1, /obj/item/alch/coaldust = 1, /obj/item/alch/firedust = 1, /obj/item/reagent_containers/food/snacks/grown/rogue/fyritius = 1)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/signalflare
	name = "信号弹筒 ×4"
	category = "Ranged"
	result = list(/obj/item/signal_flare,
				  /obj/item/signal_flare,
				  /obj/item/signal_flare,
				  /obj/item/signal_flare)
	reqs = list(/obj/item/natural/clay = 1, /obj/item/paper = 1, /obj/item/alch/coaldust = 1, /obj/item/alch/firedust = 1, /obj/item/reagent_containers/food/snacks/grown/rogue/fyritius = 1)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 3

/datum/crafting_recipe/roguetown/engineering/impactsmoke
	name = "喷气器 ×3"
	category = "爆炸物"
	result = list(/obj/item/impact_grenade/smoke,
				  /obj/item/impact_grenade/smoke,
				  /obj/item/impact_grenade/smoke,)
	reqs =  list(/obj/item/smokeshell = 3, /obj/item/alch/coaldust = 1, /obj/item/ash = 1, /datum/reagent/water = 48)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/impactpoisonsmoke
	name = "毒气喷气器 ×3"
	category = "爆炸物"
	result = list(/obj/item/impact_grenade/smoke/poison_gas,
				 /obj/item/impact_grenade/smoke/poison_gas,
				 /obj/item/impact_grenade/smoke/poison_gas)
	reqs = list(/obj/item/smokeshell = 3, /obj/item/alch/coaldust = 1, /obj/item/ash = 1, /datum/reagent/berrypoison = 5, /obj/item/alch/airdust = 1, /datum/reagent/water = 48)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/impactfiresmoke
	name = "燃烧喷气器 ×3"
	category = "爆炸物"
	result = list(/obj/item/impact_grenade/smoke/fire_gas,
				 /obj/item/impact_grenade/smoke/fire_gas,
				 /obj/item/impact_grenade/smoke/fire_gas)
	reqs = list(/obj/item/smokeshell = 3, /obj/item/alch/coaldust = 2, /obj/item/ash = 1, /obj/item/alch/firedust = 1, /obj/item/alch/solardust = 1, /datum/reagent/water = 48)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/impactblindingsmoke
	name = "致盲喷气器 ×3"
	category = "爆炸物"
	result = list(/obj/item/impact_grenade/smoke/blind_gas,
				 /obj/item/impact_grenade/smoke/blind_gas,
				 /obj/item/impact_grenade/smoke/blind_gas)
	reqs = list(/obj/item/smokeshell = 3, /obj/item/alch/coaldust = 1, /obj/item/ash = 1, /obj/item/reagent_containers/food/snacks/rogue/veg/onion_sliced = 1, /obj/item/natural/dirtclod = 1, /datum/reagent/water = 48)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/impactmutesmoke
	name = "静默喷气器 ×3"
	category = "爆炸物"
	result = list(/obj/item/impact_grenade/smoke/mute_gas,
				 /obj/item/impact_grenade/smoke/mute_gas,
				 /obj/item/impact_grenade/smoke/mute_gas)
	reqs = list(/obj/item/smokeshell = 3, /obj/item/alch/coaldust = 1, /obj/item/ash = 1, /obj/item/alch/irondust = 1, /obj/item/rogueore/cinnabar = 1, /datum/reagent/water = 48)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/impacthealingsmoke
	name = "疗愈喷气器 ×3"
	category = "爆炸物"
	result = list(/obj/item/impact_grenade/smoke/healing_gas,
				 /obj/item/impact_grenade/smoke/healing_gas,
				 /obj/item/impact_grenade/smoke/healing_gas)
	reqs = list(/obj/item/smokeshell = 3, /obj/item/alch/coaldust = 1, /obj/item/ash = 1, /obj/item/alch/viscera = 1, /obj/item/alch/bonemeal = 1, /datum/reagent/water = 48)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 4 
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/ramrod
	name = "装药杆"
	category = "Explosives"
	result = /obj/item/rogueweapon/woodstaff/quarterstaff/bombard_sponge
	reqs = list(/obj/item/rogueweapon/woodstaff/quarterstaff = 1, /obj/item/natural/cloth = 2)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 2
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/highexplosiveimpact
	name = "高爆臼炮装药"
	category = "Explosives"
	result = /obj/item/cannonball/explosive
	reqs = list(/obj/item/tntstick = 2, /obj/item/alch/coaldust = 1, /obj/item/paper = 4)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 5
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/canistershotimpact
	name = "榴霰臼炮装药"
	category = "Explosives"
	result = /obj/item/cannonball/canister
	reqs = list(/obj/item/ammo_casing/caseless/bullet/grapeshot = 3, /obj/item/alch/coaldust = 2, /obj/item/paper = 4)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 5
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/smokeimpact
	name = "烟幕臼炮装药"
	category = "Explosives"
	result = /obj/item/cannonball/smoke
	reqs = list(/obj/item/bomb/smoke = 3, /obj/item/alch/coaldust = 2, /obj/item/paper = 4)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 5
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/flareimpact
	name = "照明臼炮装药"
	category = "Explosives"
	result = /obj/item/cannonball/flare
	reqs = list(/obj/item/rogueore/cinnabar = 2, /obj/item/alch/coaldust = 1, /obj/item/paper = 4)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 5
	display_category = ITEM_CAT_ENG_COMBAT

/datum/crafting_recipe/roguetown/engineering/incendiaryimpact
	name = "燃烧臼炮装药"
	category = "Explosives"
	result = /obj/item/cannonball/incendiary
	reqs = list(/obj/item/alch/coaldust = 4, /obj/item/paper = 4)
	structurecraft = /obj/machinery/artificer_table
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 5
	display_category = ITEM_CAT_ENG_COMBAT
