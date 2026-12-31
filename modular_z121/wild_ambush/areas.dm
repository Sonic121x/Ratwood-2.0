// 按实际区域类型匹配，防止继承同一伏击表的营地、哨卡和巢穴也加入新遭遇。
/area/rogue/Initialize()
	. = ..()
	if(!length(ambush_mobs))
		return

	var/static/list/woodland = list(
		/area/rogue/outdoors/woods,
		/area/rogue/outdoors/woods/north,
		/area/rogue/outdoors/woods/northeast,
		/area/rogue/outdoors/woods/northwest,
		/area/rogue/outdoors/woods/south,
		/area/rogue/outdoors/woods/southeast,
		/area/rogue/outdoors/woods/southwest,
		/area/rogue/outdoors/woods/grim/north,
		/area/rogue/outdoors/woods/grim/northeast,
		/area/rogue/outdoors/woods/grim/northwest,
		/area/rogue/outdoors/woods/grim/south,
		/area/rogue/outdoors/woods/grim/southeast,
		/area/rogue/outdoors/woods/grim/southwest,
		/area/rogue/outdoors/woodsrat/north,
		/area/rogue/outdoors/woodsrat/south,
	)
	var/static/list/marsh = list(
		/area/rogue/outdoors/bog,
		/area/rogue/outdoors/bog/north,
		/area/rogue/outdoors/bog/south,
		/area/rogue/outdoors/bog/north/grim,
		/area/rogue/outdoors/bog/north/grim/ne,
		/area/rogue/outdoors/bog/south/grim,
		/area/rogue/outdoors/bog/south/grim/se,
		/area/rogue/outdoors/bograt/north,
		/area/rogue/outdoors/bograt/south,
		/area/rogue/outdoors/bograt/west,
		/area/rogue/outdoors/bograt/sunken,
	)
	var/static/list/undergrove = list(
		/area/rogue/under/cavewet,
		/area/rogue/under/cavewet/bogcaves,
		/area/rogue/under/cavewet/bogcaves/central,
		/area/rogue/under/cavewet/bogcaves/north,
		/area/rogue/under/cavewet/bogcaves/south,
		/area/rogue/under/cavewet/bogcaves/west,
	)

	var/ghoul = /mob/living/carbon/human/species/human/northern/z121_ghoul
	var/cultist = /mob/living/carbon/human/species/human/northern/z121_cultist
	var/viper = /mob/living/simple_animal/hostile/retaliate/rogue/z121_viper
	if(type in woodland)
		z121_extend_ambush(cultist, viper)
	else if(type in marsh)
		z121_extend_ambush(ghoul, viper)
	else if(type in undergrove)
		z121_extend_ambush(ghoul, cultist)

/area/rogue/proc/z121_extend_ambush(first_type, second_type)
	if(!length(ambush_mobs) || (first_type in ambush_mobs) || (second_type in ambush_mobs))
		return

	// 浅拷贝保留原有编队 datum 的身份。与 pickweight 一致，未指定权重和零权重均按 1 计。
	var/list/extended = ambush_mobs.Copy()
	var/total = 0
	for(var/entry in ambush_mobs)
		var/weight = ambush_mobs[entry]
		if(!weight)
			weight = 1
		if(!isnum(weight) || weight < 1 || round(weight) != weight)
			return
		total += weight
		extended[entry] = 18 * weight

	// 原队伍合计 18W，每个新候选 W，保持整数抽取和原队伍间的相对权重。
	extended[first_type] = total
	extended[second_type] = total
	ambush_mobs = extended
