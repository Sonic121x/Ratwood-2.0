// 仅在首次死亡时建立本只尸体的产物表。原生 butcher() 每切完一项就从普通表中移除。
/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/lock_harvest()
	return

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/manticore/lock_harvest()
	set_harvest_yields(3, 2, /obj/item/natural/z121_manticore_spike)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette/lock_harvest()
	set_harvest_yields(4, 2, /obj/item/natural/z121_bulette_plate, shell_intact() ? 2 : 1)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer/lock_harvest()
	set_harvest_yields(2, 1, /obj/item/natural/fur/z121_displacer)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/set_harvest_yields(steaks, hides, material_type, material_count = 1)
	butcher_results = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/steak = steaks,
		/obj/item/natural/hide = hides,
		/obj/item/alch/sinew = 2,
		/obj/item/alch/viscera = 1,
	)
	botched_butcher_results = list()
	perfect_butcher_results = list()
	for(var/item_type in butcher_results)
		botched_butcher_results[item_type] = max(0, butcher_results[item_type] - 1)
		perfect_butcher_results[item_type] = butcher_results[item_type] + 1

	// 特殊材料失手时损毁，完美切割也不能额外复制甲片。
	butcher_results[material_type] = material_count
	perfect_butcher_results[material_type] = material_count

/obj/item/natural/z121_manticore_spike
	name = "蝎尾狮尾刺"
	desc = "从蝎尾狮尾端取下的硬刺。深色的刺尖向内弯曲，粗大的根部可以研磨成骨粉。"
	icon = 'modular_z121/wild_ambush/elites/icons/materials.dmi'
	icon_state = "spike"
	w_class = WEIGHT_CLASS_SMALL

/datum/alch_grind_recipe/z121_manticore_spike
	name = "骨粉 ×2（蝎尾狮尾刺）"
	valid_input = /obj/item/natural/z121_manticore_spike
	valid_outputs = list(/obj/item/alch/bonemeal = 2)

/obj/item/natural/z121_bulette_plate
	name = "鲨蜥兽甲片"
	desc = "鲨蜥兽背部厚重的骨白色甲片。沿着层纹下凿，可以取出两块适合雕刻的甲壳原料。"
	icon = 'modular_z121/wild_ambush/elites/icons/materials.dmi'
	icon_state = "plate"
	w_class = WEIGHT_CLASS_SMALL

// 继承普通甲壳的凿子、雕刻难度和两份甲壳原料产出，仅更换输入。
/datum/crafting_recipe/roguetown/gemcarving/chitin/rawchitin/z121_bulette_plate
	name = "雕刻甲壳 ×2（鲨蜥兽甲片）"
	reqs = list(/obj/item/natural/z121_bulette_plate = 1)

/obj/item/natural/fur/z121_displacer
	name = "移位兽毛皮"
	desc = "紫黑的绒毛边缘泛着一圈淡紫色的光泽。缝制衣物时可当作普通毛皮使用。"
	icon = 'modular_z121/wild_ambush/elites/icons/materials.dmi'
	icon_state = "fur"
	color = null
