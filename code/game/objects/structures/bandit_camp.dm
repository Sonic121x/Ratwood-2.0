// Set dressing for the bandit camp: the gang's standard and wall banner, and a ruined throne that Matthios whispers through.

/obj/structure/fluff/brigand_standard
	name = "自由民大旗"
	desc = "歪斜的旗杆上挂着一面破旗，旗布是用抢来的华服缝成的。此旗所到之处，自由民不奉任何人为主。"
	icon = 'icons/roguetown/misc/tallstructure.dmi'
	icon_state = "brigand_standard"
	layer = BELOW_OBJ_LAYER
	resistance_flags = FLAMMABLE
	max_integrity = 100
	destroy_sound = 'sound/combat/hits/onwood/destroyfurniture.ogg'
	attacked_sound = list('sound/combat/hits/onwood/woodimpact (1).ogg','sound/combat/hits/onwood/woodimpact (2).ogg')

/// The standard's cloth without its pole, hung on a wall. Map it on the tile below the wall with pixel_y = 32, like the other wall banners.
/obj/structure/fluff/walldeco/brigand_banner
	name = "自由民挂旗"
	desc = "自由民把这面破烂虫蛀的旗帜钉在这里，宣告此地归他们所有。旗上每一道裂口，都有旁人替他们付过代价。"
	icon_state = "brigand_banner"

/// Looks and seats like the ducal throne, but is only decoration. Whoever sits in it hears Matthios.
/obj/structure/ruined_throne
	name = "残破王座"
	desc = "从某座败落的庄园里拖来的贵胄宝座，镀金早被一点点刮去换了钱。它还记得曾有国王坐在这里。"
	icon = 'icons/roguetown/misc/96x96.dmi'
	icon_state = "throne_ruined"
	density = FALSE
	can_buckle = TRUE
	pixel_x = -32
	max_integrity = 999999
	buckle_lying = FALSE
	obj_flags = NONE
	/// world.time of the sitter's next whisper
	var/next_whisper = 0
	/// The last line whispered, so it is not repeated straight away
	var/last_whisper
	/// The throne's layer while nobody sits in it, restored when they get up
	var/empty_layer
	var/static/list/whispers = list(
		"总能再多拿些……",
		"永远不够……",
		"他们个个富得流油，我们得抢过来……",
		"他们把一切都据为己有……",
		"这里曾坐着一位国王。权势消逝，唯有财富长存……",
		"让祂为你骄傲……",
		"再多些金子，我们还要更多……",
		"你是祂的选民。夺回属于我们的东西……",
	)

/obj/structure/ruined_throne/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/structure/ruined_throne/post_buckle_mob(mob/living/M)
	..()
	density = TRUE
	M.set_mob_offsets("bed_buckle", _x = 0, _y = 8)
	// Maps may raise the throne above mobs so its tall back covers what stands behind it; drop under the sitter while seated
	if(isnull(empty_layer))
		empty_layer = layer
	layer = min(empty_layer, BELOW_MOB_LAYER)
	next_whisper = world.time + 20 SECONDS
	START_PROCESSING(SSobj, src)

/obj/structure/ruined_throne/post_unbuckle_mob(mob/living/M)
	..()
	density = FALSE
	M.reset_offsets("bed_buckle")
	if(!length(buckled_mobs))
		if(!isnull(empty_layer))
			layer = empty_layer
		STOP_PROCESSING(SSobj, src)

/obj/structure/ruined_throne/process()
	if(!length(buckled_mobs))
		return PROCESS_KILL
	var/mob/living/sitter = buckled_mobs[1]
	if(sitter.stat != CONSCIOUS)
		next_whisper = world.time + 20 SECONDS
		return
	if(world.time < next_whisper)
		return
	next_whisper = world.time + rand(60, 120) SECONDS
	last_whisper = pick(whispers - last_whisper)
	to_chat(sitter, "<font color='#e6b422'><i>[last_whisper]</i></font>")
	sitter.playsound_local(get_turf(sitter), 'sound/misc/coininsert.ogg', 25, FALSE)

/// A chandelier that came down and smashed on the floor. Floor debris: it can be walked over.
/obj/structure/fluff/fallen_chandelier
	name = "坠落的吊灯"
	desc = "吊灯从天花板上脱落，重重摔碎在地。蜡烛散落在一摊摊凝固的旧蜡里。"
	icon = 'icons/roguetown/misc/tallwide.dmi'
	icon_state = "chand_fallen"
	pixel_x = -9
	layer = BELOW_OBJ_LAYER
	blade_dulling = DULLING_BASH
	attacked_sound = list('sound/combat/hits/onmetal/sheet (1).ogg')

/// A heap of fallen stone filling a single tile. Dense and not climbable, so it blocks the way.
/obj/structure/rubble
	name = "瓦砾堆"
	desc = "头顶塌了一块，碎石堆在这里，堵死了去路。"
	icon = 'icons/roguetown/misc/foliage.dmi'
	icon_state = "rubble1"
	density = TRUE
	anchored = TRUE
	opacity = FALSE
	climbable = FALSE
	layer = TABLE_LAYER
	max_integrity = 300
	blade_dulling = DULLING_BASH
	attacked_sound = 'sound/foley/hit_rock.ogg'
	destroy_sound = 'sound/foley/smash_rock.ogg'
	static_debris = list(/obj/item/natural/stone = 3)

/obj/structure/rubble/Initialize(mapload)
	. = ..()
	icon_state = "rubble[rand(1,3)]"
