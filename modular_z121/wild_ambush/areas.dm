/area/rogue
	var/list/z121_ambush_tables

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
		z121_extend_ambush(cultist, viper, new /datum/ambush_config/z121_manticore, new /datum/ambush_config/z121_bulette)
	else if(type in marsh)
		z121_extend_ambush(ghoul, viper, new /datum/ambush_config/z121_manticore, new /datum/ambush_config/z121_displacer)
	else if(type in undergrove)
		z121_extend_ambush(ghoul, cultist, new /datum/ambush_config/z121_bulette, new /datum/ambush_config/z121_displacer)
