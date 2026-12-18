// Island sites and inhabitants, adapted from Monkestation/Vanderlin e10440c.
// 模板使用相对高度。部分房屋带一层或两层地下室，不能统一从地表起放。
/datum/voyager_island/proc/generate_features(list/reserved)
	var/list/sites = list("abandonedcampsite", "abandoned_camp")
	switch(biome)
		if("Plains")
			sites += list("strawberrypatch", "blackberrybushes", "flowerfield", "salviafountain", "wishtree")
		if("Tundra")
			sites += "hotspring"
	var/site = pick_n_take(sites)
	if(!place_feature(site, rand(25, 26), rand(33, 35), 0, reserved))
		return FALSE
	if(length(sites) && prob(60))
		sites -= "wishtree"
		if(length(sites) && !place_feature(pick(sites), 63, 43, 0, reserved))
			return FALSE
	if(difficulty < 3)
		return TRUE

	var/static/list/basements = list(
		"house_1" = 0, "house_2" = -1, "house_3" = 0, "house_4" = -2,
		"wood_house_1" = -1, "wood_house_2" = -1, "wood_house_3" = -2, "wood_house_4" = 0,
		"stone_house_1" = 0, "stone_house_2" = 0, "stone_house_3" = 0, "stone_house_4" = 0,
	)
	var/list/buildings = basements.Copy()
	var/settler = pick(/mob/living/carbon/human/species/orc/npc/footsoldier, /mob/living/carbon/human/species/goblin/npc, /mob/living/carbon/human/species/skeleton/npc)
	for(var/column in list(30, 44, 58))
		var/house = pick_n_take(buildings)
		if(!place_feature(house, column, 59, basements[house], reserved))
			return FALSE

	for(var/obj/effect/landmark/node in GLOB.landmarks_list.Copy())
		if(!contains(node))
			continue
		if(istype(node, /obj/effect/landmark/settlement_road_node))
			join_road(node.x - bottom_left.x, node.y - bottom_left.y, reserved)
			qdel(node)
		else if(istype(node, /obj/effect/landmark/settlement_mob_spawn))
			var/turf/spot = get_turf(node)
			if(!spot.density && !istype(spot, /turf/open/transparent/openspace))
				new settler(spot)
			qdel(node)
	return TRUE

// 从门外的路标沿房屋边缘走到主路，避免用路面覆盖房内设施和楼梯。
/datum/voyager_island/proc/join_road(column, row, list/reserved)
	var/lane = column
	if(row > 59)
		// 北门沿本宅东侧绕行，东门直接向外接出一格。
		if(!reserved[tile_at(column, row + 1)])
			row++
		while(lane < 71 && reserved[tile_at(lane, row - 1)])
			lane++
		for(var/i in column to lane)
			pave(i, row, reserved)
	for(var/j in 56 to row)
		pave(lane, j, reserved)
	for(var/i in min(48, lane) to max(48, lane))
		pave(i, 56, reserved)

/datum/voyager_island/proc/pave(column, row, list/reserved)
	var/turf/tile = tile_at(column, row)
	if(!reserved[tile] && istype(tile, /turf/open/floor/rogue))
		new /turf/open/floor/rogue/dirt/road(tile)
		reserved[tile] = TRUE

/datum/voyager_island/proc/populate(list/reserved)
	var/tree = /obj/structure/flora/roguetree
	var/brush = /obj/structure/flora/roguegrass
	var/list/fauna = list(/mob/living/simple_animal/hostile/retaliate/rogue/goat, /mob/living/simple_animal/hostile/retaliate/rogue/chicken)
	switch(biome)
		if("Desert")
			tree = /obj/structure/flora/roguetree/palm
			brush = /obj/structure/flora/roguegrass/desertgrass
			fauna = list(/mob/living/simple_animal/hostile/retaliate/rogue/camel, /mob/living/simple_animal/hostile/retaliate/rogue/goatmale)
			if(difficulty >= 2)
				fauna += /mob/living/simple_animal/hostile/retaliate/rogue/hyena
		if("Tundra")
			tree = /obj/structure/flora/roguetree/pine
			fauna += /mob/living/simple_animal/hostile/retaliate/rogue/saiga
			if(difficulty >= 2)
				fauna += /mob/living/simple_animal/hostile/retaliate/rogue/wolf
		if("Fleshy")
			tree = /obj/structure/flora/roguetree/burnt
			brush = /obj/structure/flora/roguegrass/thorn_bush
			fauna = list(/mob/living/simple_animal/hostile/retaliate/rogue/bigrat)
			if(difficulty >= 2)
				fauna += /mob/living/simple_animal/hostile/retaliate/rogue/spider
		else
			fauna += list(/mob/living/simple_animal/hostile/retaliate/rogue/cow, /mob/living/simple_animal/hostile/retaliate/rogue/trufflepig)
			if(difficulty >= 2)
				fauna += /mob/living/simple_animal/hostile/retaliate/rogue/boar
	if(difficulty == 4)
		fauna += /mob/living/simple_animal/hostile/retaliate/rogue/direbear

	// 水边、长梯和主路保持通畅；地下生物只放在未被房屋、遗迹占用的空地上。
	for(var/column in 1 to 96)
		for(var/row in 1 to 96)
			if((column >= 41 && column <= 51 && row <= 22) || (abs(column - 48) <= 2 && row <= 57))
				continue
			var/turf/tile = tile_at(column, row)
			if(!reserved[tile] && istype(tile, /turf/open/floor/rogue))
				if(istype(tile, /turf/open/floor/rogue/sand))
					if(prob(1))
						new /obj/item/natural/stone(tile)
				else if(prob(8))
					var/plant = pick(35; tree, 40; brush, 15; /obj/structure/flora/roguegrass/bush, 10; /obj/structure/flora/roguegrass/herb/random)
					new plant(tile)
				else if(difficulty && prob(0.12 + 0.05 * difficulty))
					var/animal = pick(fauna)
					new animal(tile)
			if(matthios_fragment)
				continue
			for(var/depth in -2 to -1)
				var/turf/cavern = tile_at(column, row, depth)
				if(reserved[cavern] || !istype(cavern, /turf/open/floor/rogue))
					continue
				if(prob(depth == -2 ? 3 : 1))
					new /obj/structure/flora/tinymushrooms(cavern)
				else if(difficulty && prob(0.03 * difficulty))
					var/creature = pick(/mob/living/simple_animal/hostile/retaliate/rogue/bigrat, /mob/living/simple_animal/hostile/retaliate/rogue/spider)
					new creature(cavern)
		CHECK_TICK
