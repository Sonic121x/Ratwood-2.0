/// Research accepts exact material types. Several other magical items have a tier too.
/proc/noc_sample_value(material_type)
	var/static/list/values = list(
		/obj/item/magic/infernal/ash = 1, /obj/item/magic/fae/dust = 1, /obj/item/magic/elemental/mote = 1,
		/obj/item/magic/infernal/fang = 2, /obj/item/magic/fae/scale = 2, /obj/item/magic/elemental/shard = 2,
		/obj/item/magic/infernal/core = 3, /obj/item/magic/fae/core = 3, /obj/item/magic/elemental/fragment = 3,
		/obj/item/magic/infernal/flame = 4, /obj/item/magic/fae/essence = 4, /obj/item/magic/elemental/relic = 4,
		/obj/item/magic/melded/t1 = 4, /obj/item/magic/melded/t2 = 8, /obj/item/magic/melded/t3 = 12, /obj/item/magic/melded/t4 = 16,
	)
	return values[material_type] || 0

/// Immutable descriptions shared across circles. Progress and inventory never live here.
/datum/noc_recipe
	var/school
	var/tier
	var/title
	var/product
	var/lesson
	var/list/ingredients
	var/yield_count = 1

/datum/noc_recipe/New(school_name, level, result_type, list/cost, spell_type)
	school = school_name
	tier = level
	product = result_type
	lesson = spell_type
	ingredients = cost
	var/obj/item/output = result_type
	title = initial(output.name)
	if(lesson)
		var/datum/action/cooldown/spell/spell = lesson
		title = "[initial(spell.name)]教学卷轴"

/proc/noc_catalog()
	var/static/list/catalog
	if(catalog)
		return catalog
	catalog = list()
	var/list/enchantments = list(
		/datum/runeritual/enchanting/woodcut = 1, /datum/runeritual/enchanting/mining = 1,
		/datum/runeritual/enchanting/xylix = 1, /datum/runeritual/enchanting/unbreaking = 1, /datum/runeritual/enchanting/smithing = 1,
		/datum/runeritual/enchanting/light = 2, /datum/runeritual/enchanting/revealing = 2,
		/datum/runeritual/enchanting/nightvision = 2, /datum/runeritual/enchanting/holding = 2,
		/datum/runeritual/enchanting/featherstep = 3, /datum/runeritual/enchanting/trekk = 3,
		/datum/runeritual/enchanting/climbing = 3, /datum/runeritual/enchanting/fireresist = 3,
	)
	for(var/ritual_type in enchantments)
		var/datum/runeritual/ritual = new ritual_type
		var/list/cost = list()
		var/all_single = TRUE
		for(var/material in ritual.required_atoms)
			var/count = ritual.required_atoms[material]
			cost[material] = CEILING(count / 2, 1)
			if(count > 1)
				all_single = FALSE
		var/datum/noc_recipe/recipe = new("附魔学", enchantments[ritual_type], ritual.result_atoms[1], cost)
		recipe.yield_count = all_single ? 2 : 1
		catalog["[ritual_type]"] = recipe
		qdel(ritual)

	var/list/lessons = list(
		list(/datum/action/cooldown/spell/conjure_instrument, /datum/action/cooldown/spell/z121/self/illusory_food,
			/datum/action/cooldown/spell/z121/invoked/cleaning, /datum/action/cooldown/spell/light,
			/datum/action/cooldown/spell/z121/invoked/thermal_balance,
			/datum/action/cooldown/spell/z121/self/illusory_attire, /datum/action/cooldown/spell/z121/invoked/clearwater_spring),
		list(/datum/action/cooldown/spell/z121/targeted/conjure_item/summon_magic_bedroll, /datum/action/cooldown/spell/create_campfire,
			/datum/action/cooldown/spell/message, /datum/action/cooldown/spell/z121/self/storage_spell, /datum/action/cooldown/spell/z121/invoked/dash,
			/datum/action/cooldown/spell/levitation, /datum/action/cooldown/spell/projectile/repel,
			/datum/action/cooldown/spell/projectile/waterbolt, /datum/action/cooldown/spell/z121/invoked/anti_spoil),
		list(/datum/action/cooldown/spell/z121/invoked/projectile/mini_magic_missile, /datum/action/cooldown/spell/mending,
			/datum/action/cooldown/spell/lesser_knock, /datum/action/cooldown/spell/fridigitation, /datum/action/cooldown/spell/darkvision),
		list(/datum/action/cooldown/spell/z121/invoked/shrink, /datum/action/cooldown/spell/z121/invoked/projectile/aphrodisiac),
	)
	var/list/inks = list(
		list(/obj/item/magic/melded/t1 = 1),
		list(/obj/item/magic/melded/t1 = 1),
		list(/obj/item/magic/melded/t2 = 1),
		list(/obj/item/magic/melded/t4 = 1, /obj/item/magic/melded/t3 = 1),
	)
	for(var/level in 1 to length(lessons))
		var/list/cost = inks[level]
		cost[/obj/item/paper/scroll] = 1
		cost[/obj/item/rogueore/cinnabar] = 1
		for(var/spell_type in lessons[level])
			catalog["[spell_type]"] = new /datum/noc_recipe("咒文学", level, /obj/item/noc_lesson, cost, spell_type)

	var/list/wonders = list(
		new /datum/noc_recipe("奇物学", 1, /obj/item/reagent_containers/glass/bottle/waterskin/noc/water, list(/obj/item/reagent_containers/glass/bottle/waterskin = 1, /obj/item/magic/melded/t1 = 3, /obj/item/reagent_containers/food/snacks/grown/manabloom = 1)),
		new /datum/noc_recipe("奇物学", 2, /obj/item/scrying, list(/obj/item/natural/glass = 1, /obj/item/magic/melded/t2 = 3, /obj/item/magic/obsidian = 1)),
		new /datum/noc_recipe("奇物学", 2, /obj/item/teleport_stone, list(/obj/item/natural/stone = 1, /obj/item/magic/melded/t2 = 3, /obj/item/ingot/aaslag = 1)),
	)
	var/list/bag_cost = list(/obj/item/reagent_containers/glass/bottle/waterskin = 1, /obj/item/magic/melded/t3 = 3, /obj/item/reagent_containers/food/snacks/grown/manabloom = 2)
	for(var/bag in list(/obj/item/reagent_containers/glass/bottle/waterskin/noc/milk, /obj/item/reagent_containers/glass/bottle/waterskin/noc/tea))
		wonders += new /datum/noc_recipe("奇物学", 3, bag, bag_cost)
	var/list/rings = list(/obj/item/clothing/ring/statonyx = /obj/item/roguegem/onyxa, /obj/item/clothing/ring/statrontz = /obj/item/roguegem/ruby, /obj/item/clothing/ring/statamythortz = /obj/item/roguegem/amethyst)
	for(var/ring in rings)
		var/list/cost = list(/obj/item/ingot/gold = 1, /obj/item/magic/melded/t4 = 4)
		cost[rings[ring]] = 1
		wonders += new /datum/noc_recipe("奇物学", 4, ring, cost)
	for(var/datum/noc_recipe/recipe as anything in wonders)
		catalog["[recipe.product]"] = recipe
	return catalog
