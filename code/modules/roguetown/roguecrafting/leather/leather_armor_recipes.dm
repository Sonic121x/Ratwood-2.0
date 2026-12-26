/datum/crafting_recipe/roguetown/leather/armor
	abstract_type = /datum/crafting_recipe/roguetown/leather/armor
	category = "护甲"

/datum/crafting_recipe/roguetown/leather/armor/lgorget
	name = "硬化皮革护喉"
	result = /obj/item/clothing/neck/roguetown/leather
	reqs = list(/obj/item/natural/hide/cured = 1,
				/obj/item/natural/fibers = 1)
	craftdiff = 4
	display_category = ITEM_CAT_ARMOR_NECK

/datum/crafting_recipe/roguetown/leather/armor/heavybracers
	name = "硬化皮臂甲"
	result = /obj/item/clothing/wrists/roguetown/bracers/leather/heavy
	reqs = list(/obj/item/natural/hide/cured = 2,
				/obj/item/natural/fibers = 1)
	craftdiff = 4
	display_category = ITEM_CAT_ARMOR_BRACERS

/datum/crafting_recipe/roguetown/leather/armor/bracers
	name = "皮臂甲"
	result = /obj/item/clothing/wrists/roguetown/bracers/leather
	reqs = list(/obj/item/natural/hide/cured = 1)
	sellprice = 10
	craftdiff = 2
	display_category = ITEM_CAT_ARMOR_BRACERS

/datum/crafting_recipe/roguetown/leather/armor/pants
	name = "皮裤"
	result = /obj/item/clothing/under/roguetown/trou/leather
	reqs = list(/obj/item/natural/hide/cured = 2)
	sellprice = 10
	craftdiff = 2
	display_category = ITEM_CAT_ARMOR_LEGS

/datum/crafting_recipe/roguetown/leather/armor/kneelpads
	name = "皮革护膝"
	result = /obj/item/clothing/under/roguetown/trou/leathertights/kneelpads
	reqs = list(/obj/item/natural/hide/cured = 2,
				/obj/item/reagent_containers/food/snacks/tallow = 1,
				/obj/item/natural/fibers = 1)
	sellprice = 10
	craftdiff = 3
	display_category = ITEM_CAT_ARMOR_LEGS

/datum/crafting_recipe/roguetown/leather/armor/volfhelm
	name = "沃尔夫头盔"
	result = list(/obj/item/clothing/head/roguetown/helmet/leather/volfhelm)
	reqs = list(/obj/item/natural/hide/cured = 1, /obj/item/natural/fur/wolf = 1, /obj/item/natural/head/volf = 1)
	sellprice = 20
	craftdiff = 2
	display_category = ITEM_CAT_ARMOR_HELMETS

/datum/crafting_recipe/roguetown/leather/armor/volfmantle
	name = "沃尔夫披肩"
	result = /obj/item/clothing/cloak/volfmantle
	reqs = list(
		/obj/item/natural/hide/cured = 2,
		/obj/item/natural/head/volf = 1)
	display_category = ITEM_CAT_TAILOR_MISC

/datum/crafting_recipe/roguetown/leather/armor/saigahelm
	name = "赛加骨盔"
	result = list(/obj/item/clothing/head/roguetown/helmet/leather/saiga)
	reqs = list(/obj/item/natural/hide/cured = 1, /obj/item/natural/hide = 2, /obj/item/natural/head/saiga = 1)
	sellprice = 20
	craftdiff = 2
	display_category = ITEM_CAT_ARMOR_HELMETS

/datum/crafting_recipe/roguetown/leather/armor/heavy_leather_pants
	name = "硬化皮裤"
	result = list(/obj/item/clothing/under/roguetown/heavy_leather_pants)
	reqs = list(
		/obj/item/natural/hide/cured = 3,
		/obj/item/reagent_containers/food/snacks/tallow = 1,
		/obj/item/natural/fibers = 1,
		)
	sellprice = 20
	craftdiff = 4
	display_category = ITEM_CAT_ARMOR_LEGS

/datum/crafting_recipe/roguetown/leather/armor/heavy_leather_pants/shorts
	name = "硬化皮短裤"
	result = list(/obj/item/clothing/under/roguetown/heavy_leather_pants/shorts)
	reqs = list(
		/obj/item/natural/hide/cured = 2, //they cover less, you see
		/obj/item/reagent_containers/food/snacks/tallow = 1,
		/obj/item/natural/fibers = 1,
		)
	sellprice = 20
	craftdiff = 3
	display_category = ITEM_CAT_ARMOR_LEGS

/datum/crafting_recipe/roguetown/leather/armor/helmet/advanced
	name = "硬化皮革头盔"
	result = /obj/item/clothing/head/roguetown/helmet/leather/advanced
	reqs = list(/obj/item/natural/hide/cured = 1,
				/obj/item/natural/fibers = 1,
				/obj/item/reagent_containers/food/snacks/tallow = 1)
	craftdiff = 4
	display_category = ITEM_CAT_ARMOR_HELMETS

/datum/crafting_recipe/roguetown/leather/armor/armor
	name = "皮甲"
	result = /obj/item/clothing/suit/roguetown/armor/leather
	reqs = list(/obj/item/natural/hide/cured = 2)
	craftdiff = 2
	display_category = ITEM_CAT_ARMOR_LIGHT

/datum/crafting_recipe/roguetown/leather/armor/cuirass
	name = "皮胸甲"
	result = /obj/item/clothing/suit/roguetown/armor/leather/cuirass
	reqs = list(/obj/item/natural/hide/cured = 2)
	craftdiff = 2
	display_category = ITEM_CAT_ARMOR_LIGHT

/datum/crafting_recipe/roguetown/leather/armor/hidearmor
	name = "兽皮甲"
	result = /obj/item/clothing/suit/roguetown/armor/leather/hide
	reqs = list(/obj/item/natural/hide/cured = 1,
				/obj/item/natural/fur = 1)
	craftdiff = 2
	display_category = ITEM_CAT_ARMOR_LIGHT

/datum/crafting_recipe/roguetown/leather/armor/heavy_leather_armor
	name = "硬化皮甲"
	result = /obj/item/clothing/suit/roguetown/armor/leather/heavy
	reqs = list(
		/obj/item/natural/hide/cured = 3,
		/obj/item/reagent_containers/food/snacks/tallow = 1,
		/obj/item/natural/fibers = 1)
	craftdiff = 4
	display_category = ITEM_CAT_ARMOR_LIGHT

/datum/crafting_recipe/roguetown/leather/armor/freivest
	name = "击剑夹克"	//Expensive on purpose.
	result = /obj/item/clothing/suit/roguetown/armor/leather/heavy/freifechter
	reqs = list(
		/obj/item/natural/hide/cured = 4,
		/obj/item/reagent_containers/food/snacks/tallow = 2,
		/obj/item/natural/fibers = 4
	)
	craftdiff = 4
	display_category = ITEM_CAT_ARMOR_LIGHT

/datum/crafting_recipe/roguetown/leather/armor/heavy_leather_armor/coat
	name = "硬化皮大衣"
	result = /obj/item/clothing/suit/roguetown/armor/leather/heavy/coat
	reqs = list(
		/obj/item/natural/hide/cured = 4,
		/obj/item/reagent_containers/food/snacks/tallow = 1,
		/obj/item/natural/fibers = 1)
	craftdiff = 5
	display_category = ITEM_CAT_ARMOR_LIGHT

/datum/crafting_recipe/roguetown/leather/armor/heavy_leather_armor/jacket
	name = "硬化皮夹克"
	result = /obj/item/clothing/suit/roguetown/armor/leather/heavy/jacket
	reqs = list(
		/obj/item/natural/hide/cured = 3,
		/obj/item/reagent_containers/food/snacks/tallow = 1,
		/obj/item/natural/fibers = 1)
	craftdiff = 4
	display_category = ITEM_CAT_ARMOR_LIGHT

/datum/crafting_recipe/roguetown/leather/armor/helmet
	name = "皮革头盔"
	result = /obj/item/clothing/head/roguetown/helmet/leather
	reqs = list(/obj/item/natural/hide/cured = 1)
	craftdiff = 2
	display_category = ITEM_CAT_ARMOR_HELMETS

/datum/crafting_recipe/roguetown/leather/studhood
	name = "衬垫皮革兜帽"
	result = /obj/item/clothing/head/roguetown/helmet/leather/armorhood
	reqs = list(/obj/item/natural/hide/cured = 2,
		/obj/item/natural/fibers = 1)
	craftdiff = 4
	display_category = ITEM_CAT_ARMOR_HELMETS

/datum/crafting_recipe/roguetown/leather/armor/duelcoat
	name = "皮大衣"
	result = /obj/item/clothing/armor/leather/jacket/leathercoat/duelcoat
	reqs = list(
		/obj/item/natural/hide/cured = 4,
		/obj/item/reagent_containers/food/snacks/tallow = 1,
		/obj/item/natural/fibers = 1)
	craftdiff = 5
	display_category = ITEM_CAT_ARMOR_LIGHT

//lewd stuff
/datum/crafting_recipe/roguetown/leather/armor/horsey
	abstract_type = /datum/crafting_recipe/roguetown/leather/armor/horsey

/datum/crafting_recipe/roguetown/leather/armor/horsey/corset
	name = "束带胸衣"
	result = /obj/item/clothing/suit/roguetown/armor/leather/studded/bikini/horsey
	reqs = list(/obj/item/natural/hide/cured = 2,
				/obj/item/natural/fibers = 1)
	craftdiff = 3
	display_category = ITEM_CAT_ARMOR_LIGHT

/datum/crafting_recipe/roguetown/leather/armor/horsey/armharness
	name = "手臂束具"
	result = /obj/item/clothing/gloves/roguetown/leather/horsey
	reqs = list(/obj/item/natural/hide/cured = 2,
				/obj/item/natural/fibers = 1)
	craftdiff = 3
	display_category = ITEM_CAT_TAILOR_MISC

/datum/crafting_recipe/roguetown/leather/armor/horsey/legharness
	name = "腿部束具"
	result = /obj/item/clothing/shoes/roguetown/boots/horsey
	reqs = list(/obj/item/natural/hide/cured = 2,
				/obj/item/natural/fibers = 1)
	craftdiff = 3
	display_category = ITEM_CAT_TAILOR_MISC

/datum/crafting_recipe/roguetown/leather/armor/horsey/headbit
	name = "头部嚼具"
	result = /obj/item/clothing/head/roguetown/horsey
	reqs = list(/obj/item/natural/hide/cured = 1,
				/obj/item/natural/fibers = 1)
	craftdiff = 2
	display_category = ITEM_CAT_TAILOR_MISC

/datum/crafting_recipe/roguetown/leather/armor/horsey/blinders
	name = "头部遮眼具"
	result = /obj/item/clothing/mask/rogue/horsey
	reqs = list(/obj/item/natural/hide/cured = 1,
				/obj/item/natural/fibers = 1)
	craftdiff = 2
	display_category = ITEM_CAT_TAILOR_MISC
