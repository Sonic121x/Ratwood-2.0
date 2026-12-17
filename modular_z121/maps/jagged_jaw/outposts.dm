// Azure Peak 799a487c. The coast is one three-level map shared by the three camps.
/area/rogue/under/wretch/temple/pilgrim
	name = "废弃大教堂"
	ceiling_protected = TRUE
	droning_sound = 'sound/music/unholy.ogg'
	droning_sound_dusk = 'sound/music/unholy.ogg'

// Keep the woods ancestry for the forest generator, without mainland threat rolls.
/area/rogue/outdoors/woods/wretch_lair
	name = "弃民海岸"
	first_time_text = "弃民海岸"
	detail_text = ""
	warden_area = FALSE
	ambush_times = null
	ambush_mobs = null
	threat_region = ""

/area/rogue/indoors/eventarea/multiz
	name = "弃民海岸活动区"

// The original signs indicate directions, not the name of the current realm.
/obj/structure/fluff/customsign/arrow/pilgrim
	pixel_y = 0
	density = TRUE
	anchored = TRUE
	layer = ABOVE_MOB_LAYER
	plane = GAME_PLANE_UPPER

/obj/structure/closet/crate/chest/wicker/bait
	name = "鱼饵篮"

/obj/structure/closet/crate/chest/wicker/bait/PopulateContents()
	for(var/i in 1 to 6)
		new /obj/item/natural/worms(src)

// Retain the manor decorations without introducing a supply of salvageable alloy.
/obj/item/roguestatue/decrepit/pilgrim
	sellprice = 0
	smeltresult = null

/obj/item/roguestatue/pilgrim
	icon = 'modular_z121/maps/jagged_jaw/outpost_valuables.dmi'
	icon_state = "elven_bronze"
	name = "青铜精灵图腾"
	desc = "青铜铸成的精灵图腾，纹路在光下熠熠生辉。"
	sellprice = 0

/obj/item/roguestatue/pilgrim/bronze_scale
	name = "青铜天平"
	desc = "一架用来称量物品的青铜天平。"
	icon_state = "scale_bronze"

/obj/item/roguestatue/pilgrim/gold_scale
	name = "黄金天平"
	desc = "一架用黄金铸成的精巧天平。"
	icon_state = "scale_gold"

/obj/item/roguestatue/pilgrim/obelisk
	name = "黄金方尖碑"
	desc = "一座黄金铸成的小方尖碑。"
	icon_state = "obelisk_gold"

/obj/structure/fluff/walldeco/psybanner/zizo
	name = "齐佐派旗帜"
	desc = "旗面上绣着齐佐的倒十字。只有在远离教会耳目的地方，才有人敢将它公然悬起。"
	icon = 'modular_z121/maps/jagged_jaw/outpost_banners.dmi'
	icon_state = "zizobanner_purple"

/obj/structure/fluff/walldeco/psybanner/zizo/red
	icon_state = "zizobanner_red"

/obj/structure/fluff/walldeco/psybanner/tennite/red
	name = "十神旗帜"
	desc = "十字之上绣着圆环，象征对十神一视同仁的敬奉。"
	icon = 'modular_z121/maps/jagged_jaw/outpost_banners.dmi'
	icon_state = "unibanner_red"

/obj/structure/fluff/walldeco/psybanner/astrata/red
	name = "阿斯特拉塔旗帜"
	desc = "细密的织物上绣着阿斯特拉塔的六芒十字。"
	icon = 'modular_z121/maps/jagged_jaw/outpost_banners.dmi'
	icon_state = "astratabanner_red"
