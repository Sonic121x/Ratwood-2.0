// Ship layout and sprites from Monkestation/Vanderlin, e10440c83f07d1f21f11790e4b8cc10937cd4ebc.
// Covus Cruiser by quackjack (Caustic Cove #103), adapted by dwasint (#3514), remade by Syndro101 (#4663).

// 首次登船时 SSdroning 会先比较当前曲目与客户端上次播放的曲目，预填当前曲目以免两者均为空。
#define VOYAGER_SHIP_AUDIO(track) \
	droning_sound = track; \
	droning_sound_current = track; \
	droning_sound_dusk = null; \
	droning_sound_night = null; \
	ambientsounds = AMB_BOAT; \
	ambientnight = AMB_BOAT

/area/rogue/outdoors/town/voyager
	name = "上甲板"
	first_time_text = "上甲板"
	detail_text = null
	deathsight_message = "海风掠过的上甲板"
	VOYAGER_SHIP_AUDIO('modular_z121/maps/voyager/sound/topdeckdrone.ogg')

/area/rogue/indoors/town/voyager
	name = "中甲板"
	first_time_text = "中甲板"
	detail_text = null
	deathsight_message = "水手往来穿梭的中甲板"
	VOYAGER_SHIP_AUDIO('modular_z121/maps/voyager/sound/topdeckdrone.ogg')

/area/rogue/indoors/town/manor/voyager
	name = "贵族舱"
	first_time_text = "贵族舱"
	detail_text = null
	deathsight_message = "铺着厚实地毯的贵族舱"
	VOYAGER_SHIP_AUDIO('modular_z121/maps/voyager/sound/nobledeckdrone.ogg')

/area/rogue/indoors/town/cell/voyager
	name = "船牢"
	first_time_text = "船牢"
	detail_text = null
	deathsight_message = "铁锁随浪作响的船牢"
	VOYAGER_SHIP_AUDIO('modular_z121/maps/voyager/sound/shipbrig.ogg')

#undef VOYAGER_SHIP_AUDIO

/area/rogue/indoors/town/church/voyager_inquisition
	name = "宗教审判所"
	first_time_text = "宗教审判所"
	detail_text = null
	deathsight_message = "船上宗教审判所的门后"

/turf/open/floor/rogue/ruinedwood/voyager_two
	icon = 'modular_z121/maps/voyager/icons/wood.dmi'
	icon_state = "wooden_floor2"

/turf/open/floor/rogue/ruinedwood/voyager_darker
	color = "#d9c9b0"

/turf/open/floor/rogue/metal/voyager_alt
	icon_state = "plating2"

/turf/open/floor/rogue/church/voyager_purple
	icon = 'modular_z121/maps/voyager/icons/church.dmi'
	icon_state = "church-purple"

/turf/open/floor/rogue/churchrough/voyager_purple
	name = "粗面瓷砖地板"
	icon = 'modular_z121/maps/voyager/icons/church.dmi'
	icon_state = "church-purple_rough"

/turf/open/floor/rogue/tile/voyager_diamond
	name = "菱纹地砖"
	desc = "地砖拼成一排排菱形花纹。"
	icon = 'modular_z121/maps/voyager/icons/tile.dmi'
	icon_state = "dia_tile2"

/obj/effect/decal/voyager_edge
	name = "船板边缘"
	icon = 'modular_z121/maps/voyager/icons/misc.dmi'
	icon_state = "borderfall"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_OPEN_TURF_LAYER
	turf_loc_check = FALSE

/obj/structure/carpet/voyager_green
	name = "绿色地毯"
	icon = 'modular_z121/maps/voyager/icons/carpet_green.dmi'
	icon_state = "carpet_green"
	canSmoothWith = list(/obj/structure/carpet/voyager_green)

/obj/structure/carpet/voyager_purple
	name = "紫色地毯"
	icon = 'modular_z121/maps/voyager/icons/carpet_purple.dmi'
	icon_state = "carpet_purple"
	canSmoothWith = list(/obj/structure/carpet/voyager_purple)

/obj/structure/carpet/voyager_red
	name = "红色地毯"
	icon = 'modular_z121/maps/voyager/icons/carpet_red.dmi'
	icon_state = "carpet_red"
	canSmoothWith = list(/obj/structure/carpet/voyager_red)

/obj/structure/roguetent/voyager
	density = FALSE
	opacity = FALSE
	icon_state = "tent_door0"

/obj/structure/voyager_clothesline
	parent_type = /obj/structure/rack/rogue
	name = "晾衣架"
	desc = "海风吹过，架上的衣物随风摆动。"
	icon = 'modular_z121/maps/voyager/icons/ship_structure.dmi'
	icon_state = "dryclothes"
	anchored = TRUE

/obj/structure/voyager_pipe
	name = "水管"
	icon = 'modular_z121/maps/voyager/icons/pipes.dmi'
	icon_state = "base"
	anchored = TRUE
	density = FALSE

/obj/structure/voyager_pipe/vent
	name = "排水口"
	icon = 'modular_z121/maps/voyager/icons/water_vent.dmi'
	icon_state = "pipevent"

// Mooring is handled at the helm. The ship's winch must not link to a portcullis.
/obj/structure/voyager_anchor
	name = "起锚绞盘"
	desc = "沉重的铁锚抓牢海床，锚链便能将船系在原地。停靠和离港由船舵处的舵手掌管。"
	icon = 'icons/roguetown/misc/structure.dmi'
	icon_state = "winch"
	density = TRUE
	anchored = TRUE
	max_integrity = 0

// These boards span open space. Both walking and climbing use the vertical passage flags.
/obj/structure/voyager_plank
	name = "跳板"
	desc = "从船舷伸出的厚实木板。"
	icon = 'modular_z121/maps/voyager/icons/misc.dmi'
	icon_state = "plank"
	anchored = TRUE
	density = FALSE
	plane = GAME_PLANE_LOWER
	layer = TABLE_LAYER
	obj_flags = CAN_BE_HIT | BLOCK_Z_OUT_DOWN | BLOCK_Z_IN_UP

/obj/structure/roguemachine/vendor/voyager
	name = "船上客房钥匙售卖机"
	keycontrol = "tavern"
	will_hawk = FALSE

/obj/structure/roguemachine/vendor/voyager/Initialize(mapload)
	. = ..()
	stock_new(list(/obj/item/roguekey/roomi, /obj/item/roguekey/roomii, /obj/item/roguekey/roomiii), 20)
	stock_new(list(/obj/item/roguekey/fancyroomi), 60)
	update_icon()
