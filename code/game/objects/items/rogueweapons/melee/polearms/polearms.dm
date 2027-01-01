//intent datums ฅ^•ﻌ•^ฅ

/datum/intent/priest_smite
	name = "电击"
	blade_class = null
	desc = "电击目标。仅在教堂内生效。"
	icon_state = "inuse"
	tranged = TRUE
	noaa = TRUE

/datum/intent/priest_silence
	name = "缄默"
	desc = "有时候，为了进行一场明智的交谈，不得不采取些极端手段。"
	blade_class = null
	icon_state = "inuse"
	tranged = TRUE
	noaa = TRUE

/datum/intent/spear/thrust
	name = "突刺"
	blade_class = BCLASS_STAB
	attack_verb = list("突刺")
	animname = "stab"
	desc = "刺击目标。必须相距两格才能发挥应有的穿透力。"
	icon_state = "instab"
	reach = 2
	clickcd = CLICK_CD_CHARGED
	warnie = "mobwarning"
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	penfactor = PEN_HEAVY
	item_d_type = "stab"
	effective_range = 2
	effective_range_type = EFF_RANGE_EXACT

/datum/intent/spear/thrust/bad
	name = "弱势突刺"
	penfactor = PEN_LIGHT
	damfactor = 1
	desc = "用并非为刺击设计的长柄武器勉强突刺。不受有效距离限制，但只能刺穿最薄弱的布甲。"
	effective_range = null
	effective_range_type = EFF_RANGE_NONE

/datum/intent/spear/thrust/oneh
	name = "单手突刺"
	reach = 1
	swingdelay = 4
	penfactor = PEN_MEDIUM
	clickcd = CLICK_CD_RESIST
	effective_range = null
	effective_range_type = EFF_RANGE_NONE
	sharpness_penalty = 3

/datum/intent/spear/thrust/militia
	penfactor = PEN_MEDIUM

/datum/intent/spear/thrust/pike		//EXPERIMENTAL
	name = "长枪远刺"
	desc = "握住长枪的末端向前突刺，攻击距离远超寻常长矛。仅在相距三步时发挥完整威力。"
	damfactor = 1.15
	reach = 3
	effective_range = 3
	clickcd = CLICK_CD_CHARGED + 1
	swingdelay = 1.5

/datum/intent/spear/thrust/pike/skewer		//EXPERIMENTAL
	name = "长枪冲刺"
	desc = "握住长枪靠近枪尖的位置，借全身之力向前冲刺，造成毁灭性的伤害。"
	clickcd = CLICK_CD_HEAVY + 4
	swingdelay = 6
	damfactor = 1.5
	penfactor = PEN_MEDIUM
	reach = 2
	effective_range = 2
	icon_state = "inlance"
	attack_verb = list("枪刺", "贯穿", "刺穿")


/datum/intent/spear/thrust/blunted
	penfactor = PEN_NONE
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR

/datum/intent/spear/bash
	name = "猛砸"
	blade_class = BCLASS_BLUNT
	penfactor = PEN_NONE
	icon_state = "inbash"
	attack_verb = list("猛砸", "打击")
	damfactor = NONBLUNT_BLUNT_DAMFACTOR
	item_d_type = "blunt"
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR

// Eaglebeak has a decent bash with range
/datum/intent/spear/bash/eaglebeak
	name = "卢塞恩锤猛砸"
	damfactor = 1
	desc = "猛击目标的头部。相距两格时有效。"
	reach = 2

/datum/intent/spear/bash/ranged
	reach = 2

/datum/intent/spear/cut
	name = "劈斩"
	blade_class = BCLASS_CUT
	attack_verb = list("切开", "挥砍")
	icon_state = "incut"
	damfactor = 0.8
	desc = "用矛尖笨拙地劈砍目标。相距两格时没有攻击惩罚。"
	hitsound = list('sound/combat/hits/bladed/genslash (1).ogg', 'sound/combat/hits/bladed/genslash (2).ogg', 'sound/combat/hits/bladed/genslash (3).ogg')
	reach = 2
	item_d_type = "slash"

/datum/intent/spear/cut/oneh
	name = "单手劈斩"
	reach = 1
	swingdelay = 4
	sharpness_penalty = 2

/datum/intent/spear/cut/halberd
	desc = "将利刃与尖头合为一体，以令人敬畏的威力劈砍目标。攻击距离为两格，伤害高于普通劈砍。"
	damfactor = 1.2

/datum/intent/spear/cut/scythe
	reach = 3
	desc = "收割。相距两格或更远时有效。"
	damfactor = 1
	effective_range = 2
	effective_range_type = EFF_RANGE_ABOVE

/datum/intent/spear/cut/bardiche/cleave
	name = "裂斩"
	icon_state = "incleave"
	attack_verb = list("劈开", "斩穿")
	clickcd = CLICK_CD_MASSIVE
	damfactor = 1.0
	cleave = /datum/cleave_pattern/forward_cleave
	desc = "一记劈斩，会连第一个目标身后的第二个目标一并斩开。"

/datum/intent/spear/cut/bardiche/cleave/chop
	name = "劈裂重斩"
	blade_class = BCLASS_CHOP
	attack_verb = list("劈砍", "猛劈")
	animname = "chop"
	desc = "一记劈斩，会连第一个目标身后的第二个目标一并斩开。穿透力较弱。"
	hitsound = list('sound/combat/hits/bladed/genchop (1).ogg', 'sound/combat/hits/bladed/genchop (2).ogg', 'sound/combat/hits/bladed/genchop (3).ogg')
	penfactor = 35
	item_d_type = "slash"

/datum/intent/spear/cut/bardiche
	damfactor = 1.2
	chargetime = 0

/datum/intent/spear/cut/glaive
	damfactor = 1.2
	chargetime = 0

/datum/intent/spear/cut/glaive/sweep
	name = "横扫斩"
	icon_state = "insweep"
	attack_verb = list("横扫", "横斩")
	clickcd = CLICK_CD_GLACIAL
	cleave = /datum/cleave_pattern/horizontal_sweep
	desc = "一记横扫，会斩开身前的所有目标。"

/datum/intent/spear/cast
	name = "投掷"
	chargetime = 0
	noaa = TRUE
	misscost = 0
	icon_state = "inuse"
	no_attack = TRUE

/datum/intent/spear/cut/naginata
	damfactor = 1.2
	chargetime = 0

/datum/intent/spear/cut/naginata/sweep
	name = "横扫斩"
	icon_state = "insweep"
	attack_verb = list("横扫", "横斩")
	clickcd = CLICK_CD_GLACIAL
	cleave = /datum/cleave_pattern/horizontal_sweep
	desc = "一记横扫，会斩开身前的所有目标。"

/datum/intent/sword/bash
	name = "十字护手砸击"
	blade_class = BCLASS_BLUNT
	desc = "用剑的十字护手猛击目标。"
	icon_state = "inbash"
	attack_verb = list("猛砸", "打击")
	penfactor = PEN_NONE
	damfactor = 1.1
	clickcd = 15
	swingdelay = 2
	item_d_type = "blunt"
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR

/datum/intent/rend
	name = "撕裂"
	icon_state = "inrend"
	attack_verb = list("撕裂", "劈开")
	animname = "chop"
	blade_class = BCLASS_CHOP
	hitsound = list('sound/combat/hits/bladed/genchop (1).ogg', 'sound/combat/hits/bladed/genchop (2).ogg', 'sound/combat/hits/bladed/genchop (3).ogg')
	reach = 1
	swingdelay = 1 SECONDS
	swingdelay_type = SWINGDELAY_PENALTY
	penfactor = PEN_NONE
	damfactor = 2.5
	clickcd = CLICK_CD_CHARGED
	no_early_release = TRUE
	item_d_type = "slash"
	misscost = 10
	intent_intdamage_factor = 0.05
	demolition_mod = 0.05


/datum/intent/rend/reach
	name = "长距撕裂"
	penfactor = PEN_NONE
	misscost = 5
	desc = "从远处撕裂裸露的血肉。仅在恰好相距两格时有效。"
	clickcd = CLICK_CD_HEAVY
	damfactor = 2
	reach = 2
	effective_range = 2
	effective_range_type = EFF_RANGE_EXACT

/datum/intent/rend/apophis
	damfactor = 2.2
	intent_intdamage_factor = 0.2

/datum/intent/rend/reach/partizan
	name = "撕裂突刺"
	attack_verb = list("刺穿")
	blade_class = BCLASS_STAB
	desc = "贯穿裸露的血肉。对护甲毫无作用。"
	damfactor = 1.8//It's a heavy stab. Not a chop.
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	item_d_type = "stab"
	intent_intdamage_factor = 0.1//You're not chopping, unlike a standard rend.

/datum/intent/spear/bash/ranged/quarterstaff
	damfactor = 1

/datum/intent/spear/thrust/quarterstaff
	blade_class = BCLASS_BLUNT
	hitsound = list('sound/combat/hits/blunt/bluntsmall (1).ogg', 'sound/combat/hits/blunt/bluntsmall (2).ogg')
	penfactor = PEN_NONE
	damfactor = 1.3 // Adds up to be slightly stronger than an unenhanced ebeak strike.
	clickcd = CLICK_CD_CHARGED

//polearm objs ฅ^•ﻌ•^ฅ

/obj/item/rogueweapon/woodstaff
	force = 10
	force_wielded = 15
	possible_item_intents = list(SPEAR_BASH)
	gripped_intents = list(SPEAR_BASH,/datum/intent/mace/smash/wood)
	name = "木杖"
	desc = "一根结实可靠的手杖，能让人轻松穿越崎岖地形、减轻伤腿负担，或稳稳挡开来袭打击。很适合乞丐、朝圣者和法师。"
	icon_state = "woodstaff"
	icon = 'icons/roguetown/weapons/64.dmi'
	wlength = WLENGTH_LONG
	w_class = WEIGHT_CLASS_BULKY
	slot_flags = ITEM_SLOT_BACK
	sharpness = IS_BLUNT
	walking_stick = TRUE
	pixel_y = -16
	pixel_x = -16
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	wdefense = 5
	wdefense_wbonus = 8	//13 when wielded.
	bigboy = TRUE
	gripsprite = TRUE
	associated_skill = /datum/skill/combat/staves
	anvilrepair = /datum/skill/craft/carpentry
	resistance_flags = FLAMMABLE

/// How many tiles ahead a staff tap reaches.
#define STAFF_TAP_REACH 3
/// How many lanes a staff tap sweeps to each side of the one straight ahead.
#define STAFF_TAP_SWEEP 1
/// How far away a blind listener can hear a staff tap and picture what it struck.
#define STAFF_TAP_HEARING 7
/// A tapped tile with nothing that stops the tap.
#define STAFF_TAP_CLEAR 0
/// A tapped tile that stops the tap, like a wall or closed door.
#define STAFF_TAP_BLOCKED 1
/// A tapped tile with no ground, like a hole or the top of a stairwell.
#define STAFF_TAP_DROP 2

// Lets the blind feel things out of arm's reach by poking them with a staff, outside of combat mode.
// Anything within arm's reach is used as normal, so the staff can still be set on tables or put away.
/obj/item/rogueweapon/woodstaff/pre_attack(atom/target, mob/living/user, params)
	// Anyone who cannot see can feel their way like this, eyeless or born blind.
	if(!(HAS_TRAIT(user, TRAIT_BLIND) || HAS_TRAIT(user, TRAIT_BLIND_SENSES)) || user.cmode || user.Adjacent(target))
		return ..()
	user.changeNext_move(CLICK_CD_MELEE)
	var/description = target.get_touch_description(user)
	user.visible_message(span_notice("[user]用[user.p_their()][name]探了探[target.building_label_display("name", "[target]")]。"), span_notice(description))
	SEND_SIGNAL(user, COMSIG_MOB_SENSE_ECHOES, list(build_blind_echo(target)))
	return TRUE

/// Right-clicking a staff in hand taps the ground ahead.
/obj/item/rogueweapon/woodstaff/rmb_self(mob/user)
	if(has_altgrip_modes() || !isliving(user))
		return ..()
	tap_ahead(user)

/**
 * Right-clicking the ground with a staff in hand turns toward the spot and taps that way.
 *
 * Combat mode, and floors within reach that have their own right-click like water, are left to their usual right-click.
 * The click delay already spaces out taps.
 */
/obj/item/rogueweapon/woodstaff/rmb_on_turf(turf/target, mob/user)
	if(!isliving(user) || user.cmode || has_altgrip_modes())
		return FALSE
	if(!isfloorturf(target) && user.Adjacent(target))
		return FALSE
	if(target != get_turf(user))
		user.face_atom(target)
	tap_ahead(user)
	return TRUE

/**
 * Sweeps the ground in a short, three-tile-wide band just past what the blind can sense on their own.
 *
 * Every blind mob in earshot, the user included, briefly sees an outline of the walls,
 * doors and furniture the tap struck. A sighted person tapping can guide the blind this way.
 */
/obj/item/rogueweapon/woodstaff/proc/tap_ahead(mob/living/user)
	var/turf/origin = get_turf(user)
	if(!origin)
		return
	user.changeNext_move(CLICK_CD_MELEE)
	playsound(origin, 'sound/misc/woodhit.ogg', 35, TRUE, -2)
	user.visible_message(span_notice("[user]用[user.p_their()][name]轻敲前方的地面。"), \
		span_notice("我用[name]轻敲前方的地面。"))

	var/facing = user.dir
	var/list/echoes = list()
	var/found_drop = FALSE
	var/found_stairs_down = FALSE
	for(var/lane_offset in -STAFF_TAP_SWEEP to STAFF_TAP_SWEEP)
		var/turf/lane_turf = origin
		// The side lanes start beside the user, so a wall at their shoulder still answers and stops the sweep that way.
		var/side_dir = turn(facing, lane_offset > 0 ? -90 : 90)
		var/lane_open = TRUE
		for(var/tiles_aside in 1 to abs(lane_offset))
			lane_turf = get_step(lane_turf, side_dir)
			if(!lane_turf || tap_turf(lane_turf, echoes) != STAFF_TAP_CLEAR)
				lane_open = FALSE
				break
		if(!lane_open)
			continue
		for(var/tiles_out in 1 to STAFF_TAP_REACH)
			lane_turf = get_step(lane_turf, facing)
			if(!lane_turf)
				break
			var/tap_result = tap_turf(lane_turf, echoes)
			if(tap_result == STAFF_TAP_DROP)
				var/turf/below = GET_TURF_BELOW(lane_turf)
				if(below && (locate(/obj/structure/stairs) in below))
					found_stairs_down = TRUE
				else
					found_drop = TRUE
			if(tap_result != STAFF_TAP_CLEAR)
				break

	broadcast_blind_echoes(origin, echoes, STAFF_TAP_HEARING)
	if(!(HAS_TRAIT(user, TRAIT_BLIND) || HAS_TRAIT(user, TRAIT_BLIND_SENSES)))
		return
	if(found_stairs_down)
		to_chat(user, span_notice("我用[name]探到前方有向下的台阶。"))
	if(found_drop)
		to_chat(user, span_warning("我的[name]探了个空，前面是悬空的！"))

/// Adds echoes for whatever the tap strikes on this tile, and returns whether the tap goes on past it.
/obj/item/rogueweapon/woodstaff/proc/tap_turf(turf/tapped, list/echoes)
	if(isopenspace(tapped))
		return STAFF_TAP_DROP
	if(isclosedturf(tapped) || tapped.density)
		echoes += build_blind_echo(tapped)
		return STAFF_TAP_BLOCKED
	. = STAFF_TAP_CLEAR
	for(var/obj/structure/thing in tapped)
		if(thing.invisibility || thing.alpha < 50)
			continue
		if(!thing.density && !istype(thing, /obj/structure/stairs))
			continue
		echoes += build_blind_echo(thing)
		if(thing.opacity)
			. = STAFF_TAP_BLOCKED

#undef STAFF_TAP_REACH
#undef STAFF_TAP_SWEEP
#undef STAFF_TAP_HEARING
#undef STAFF_TAP_CLEAR
#undef STAFF_TAP_BLOCKED
#undef STAFF_TAP_DROP

/obj/item/rogueweapon/woodstaff/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -6,"sy" = -1,"nx" = 8,"ny" = 0,"wx" = -4,"wy" = 0,"ex" = 2,"ey" = 1,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -38,"sturn" = 37,"wturn" = 32,"eturn" = -23,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 4,"sy" = -2,"nx" = -3,"ny" = -2,"wx" = -5,"wy" = -1,"ex" = 3,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 7,"sturn" = -7,"wturn" = 16,"eturn" = -22,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/woodstaff/wise
	name = "智者法杖"
	desc = "一根用来驱赶荒狼的法杖……"

/obj/item/rogueweapon/woodstaff/aries
	name = "牧者权杖"
	desc = "羊群最好由坚定之手引导。坚定、且能射出电流的手。仅在教堂内生效。"
	force = 25
	force_wielded = 28
	icon_state = "aries"
	icon = 'icons/roguetown/weapons/misc32.dmi'
	pixel_y = 0
	pixel_x = 0
	possible_item_intents = list(SPEAR_BASH, /datum/intent/priest_smite, /datum/intent/priest_silence)
	gripped_intents = list(SPEAR_BASH, /datum/intent/mace/smash/wood, /datum/intent/priest_smite, /datum/intent/priest_silence)
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	bigboy = FALSE
	gripsprite = FALSE
	gripped_intents = null
	COOLDOWN_DECLARE(scepter)

/obj/item/rogueweapon/woodstaff/aries/afterattack(atom/target, mob/user, flag)
	. = ..()
	if(get_dist(user, target) > 7)
		return

	user.changeNext_move(CLICK_CD_MELEE)

	if(ishuman(user))
		var/mob/living/carbon/human/HU = user

		if(HU.job != "Bishop")
			to_chat(user, "<font color='yellow'>这不属于你。</font>")
			return

		if(ishuman(target))
			var/mob/living/carbon/human/H = target
			var/area/rogue/target_area = get_area(H)

			if(!target_area.holy_area)
				to_chat(user, span_danger("这根法杖不能对教堂外的目标使用！"))
				return

			if(H == HU)
				return

			if(!COOLDOWN_FINISHED(src, scepter))
				to_chat(user, span_danger("[src]还没准备好！还剩 [round(COOLDOWN_TIMELEFT(src, scepter) / 10, 1)] 秒！"))
				return

			if(!(H in SStreasury.bank_accounts))
				to_chat(user, span_danger("目标必须拥有神经锁账户！")) //no stunlocking antags sorry buddy
				return

			if(HAS_TRAIT(H, TRAIT_LUX_FREAK))
				to_chat(src, span_warning("[H]抵抗了施加于灵魂的神罚！"))
				return
			
			if(HAS_TRAIT(H, TRAIT_INQUISITION))
				to_chat(src, span_warning("该死的奥塔瓦符文阵削弱了施加于其使者的神罚！"))
				return

			if(HAS_TRAIT(H, TRAIT_HERESIARCH))
				to_chat(user, span_warning("此人的守护神庇护着他们，使其免受压制。"))
				return

			if(istype(user.used_intent, /datum/intent/priest_smite))
				HU.visible_message(span_warning("[HU]用[src]惩击了[H]！"))
				user.Beam(target,icon_state="lightning[rand(1,12)]",time=5)
				H.electrocute_act(5, src)
				COOLDOWN_START(src, scepter, 10 SECONDS)
				H.adjust_fire_stacks(3, /datum/status_effect/fire_handler/fire_stacks/sunder/blessed)
				H.ignite_mob()
				to_chat(H, span_danger("我遭到了神力的惩击！"))
				return

			if(istype(user.used_intent, /datum/intent/priest_silence))
				HU.visible_message("<span class='warning'>[HU]用[src]让[H]失声了。</span>")
				H.set_silence(20 SECONDS)
				COOLDOWN_START(src, scepter, 5 SECONDS)
				to_chat(H, "<span class='danger'>神力令我噤声！</span>")
				return

/obj/item/rogueweapon/woodstaff/aries/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -6,"sy" = 2,"nx" = 8,"ny" = 2,"wx" = -4,"wy" = 2,"ex" = 1,"ey" = 2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -38,"sturn" = 300,"wturn" = 32,"eturn" = -23,"nflip" = 0,"sflip" = 100,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 4,"sy" = -2,"nx" = -3,"ny" = -2,"wx" = -5,"wy" = -1,"ex" = 3,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 7,"sturn" = -7,"wturn" = 16,"eturn" = -22,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)


/obj/item/rogueweapon/spear
	force = 20
	force_wielded = 30
	possible_item_intents = list(SPEAR_THRUST_1H, SPEAR_CUT_1H)
	gripped_intents = list(SPEAR_THRUST, SPEAR_CUT, SPEAR_BASH)
	name = "长矛"
	desc = "这是至今仍在使用的最古老武器之一，仅次于棍棒。由于矛杆缺乏加固，它很容易被硬生生劈断。"
	icon_state = "spear"
	icon = 'icons/roguetown/weapons/64.dmi'
	pixel_y = -16
	pixel_x = -16
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	bigboy = TRUE
	gripsprite = TRUE
	wlength = WLENGTH_GREAT
	w_class = WEIGHT_CLASS_BULKY
	minstr = 8
	max_blade_int = 180
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/iron
	associated_skill = /datum/skill/combat/polearms
	walking_stick = TRUE
	wdefense = 5
	thrown_bclass = BCLASS_STAB
	throwforce = 25
	resistance_flags = FLAMMABLE
	special = /datum/special_intent/polearm_backstep

/obj/item/rogueweapon/spear/ancient
	name = "远古长矛"
	desc = "一根扭曲虬结的长杆，顶端镶着打磨光亮的吉尔青铜。你的呼吸一滞，指节也不自觉攥紧了矛杆；你仿佛窥见了尚未来临之事，却又无法将其留在脑海。若真知晓这个垂死世界的命运，任何人都会为之发狂。"
	icon_state = "ancient_spear"
	smeltresult = /obj/item/ingot/aaslag

/obj/item/rogueweapon/spear/ancient/decrepit
	name = "朽败长矛"
	desc = "一根腐朽的长杆，末端装着磨损开裂的青铜矛头。它诞生于石器之后、剑刃之前，是那场即将吞没祂之世界的暴力序章。"
	force = 13
	force_wielded = 22
	max_integrity = 120
	blade_dulling = DULLING_SHAFT_CONJURED
	color = "#bb9696"
	anvilrepair = null
	randomize_blade_int_on_init = TRUE

/obj/item/rogueweapon/spear/trident
	// Better one handed & throwing weapon, flimsier.
	name = "青铜三叉戟"
	desc = "一柄来自海上的青铜三叉戟，带钩的尖齿正是为了刺穿游鱼而造。握在手里重心平衡，仿佛随时都能轻松掷出。"
	icon_state = "bronzetri"
	force = 25
	force_wielded = 20
	wdefense = 4
	max_blade_int = 175
	max_integrity = 225
	throwforce = 30
	possible_item_intents = list(SPEAR_THRUST_1H, SPEAR_BASH, SPEAR_CAST)
	fishingMods=list(
		"commonFishingMod" = 0.8,
		"rareFishingMod" = 1.4,
		"treasureFishingMod" = 0,
		"trashFishingMod" = 0,
		"dangerFishingMod" = 0.9,
		"ceruleanFishingMod" = 0, // 1 on cerulean aril, 0 on everything else
	)

/obj/item/rogueweapon/spear/trident/afterattack(obj/target, mob/user, proximity)
	var/sl = user.get_skill_level(/datum/skill/labor/fishing)
	var/ft = 150
	var/fpp =  130 - (40 + (sl * 15))
	var/frwt = list(/turf/open/water/river, /turf/open/water/cleanshallow, /turf/open/water/pond)
	var/salwt_coast = list(/turf/open/water/ocean)
	var/salwt_deep = list(/turf/open/water/ocean/deep)
	var/mud = list(/turf/open/water/swamp, /turf/open/water/swamp/deep)
	if(istype(target, /turf/open/water))
		if(user.used_intent.type == SPEAR_CAST && !user.doing)
			if(target in range(user,3))
				user.visible_message("<span class='warning'>[user]开始寻找鱼了！</span>", \
									"<span class='notice'>我开始寻找能用叉刺中的鱼。</span>")
				playsound(src.loc, 'sound/items/fishing_plouf.ogg', 100, TRUE)
				ft -= (sl * 20)
				ft = max(20,ft)
				if(do_after(user,ft, target = target))
					var/fishchance = 100
					if(user.mind)
						if(!sl)
							fishchance -= 50
						else
							fishchance -= fpp
					var/mob/living/fisherman = user
					if(prob(fishchance))
						var/A
						if(target.type in frwt)
							A = pickweightAllowZero(createFreshWaterFishWeightListModlist(fishingMods))
						else if(target.type in salwt_coast)
							A = pickweightAllowZero(createCoastalSeaFishWeightListModlist(fishingMods))
						else if(target.type in salwt_deep)
							A = pickweightAllowZero(createDeepSeaFishWeightListModlist(fishingMods))
						else if(target.type in mud)
							A = pickweightAllowZero(createMudFishWeightListModlist(fishingMods))
						if(A)
							var/ow = 30 + (sl * 10)
							to_chat(user, "<span class='notice'>你看见有什么东西了！</span>")
							playsound(src.loc, 'sound/items/fishing_plouf.ogg', 100, TRUE)
							if(!do_after(user,ow, target = target))
								if(ismob(A))
									var/mob/M = A
									if(M.type in subtypesof(/mob/living/simple_animal/hostile))
										new M(target)
									else
										new M(user.loc)
									user.mind.add_sleep_experience(/datum/skill/labor/fishing, fisherman.STAINT*2)
								else
									new A(user.loc)
									teleport_to_dream(user, 10000, 1)
									to_chat(user, "<span class='warning'>快把它拉上来！</span>")
									user.mind.add_sleep_experience(/datum/skill/labor/fishing, round(fisherman.STAINT, 2), FALSE)
									record_featured_stat(FEATURED_STATS_FISHERS, fisherman)
									GLOB.azure_round_stats[STATS_FISH_CAUGHT]++
									playsound(src.loc, 'sound/items/Fish_out.ogg', 100, TRUE)
							else
								to_chat(user, "<span class='warning'>该死，让它跑了……下次我得记得<b>猛地一拉</b>。</span>")
					else
						to_chat(user, "<span class='warning'>连一条鱼都没有……</span>")
						user.mind.add_sleep_experience(/datum/skill/labor/fishing, fisherman.STAINT/2)
				else
					to_chat(user, "<span class='warning'>想叉鱼就得站着别动。</span>")
			update_icon()

/obj/item/rogueweapon/spear/psyspear
	name = "普赛顿银矛"
	desc = "一柄装饰华美的长矛，表面覆着用于礼仪的银层。倒钩轻刺你的掌心，而在那一瞬间，你仿佛看见了满目猩红。永远别忘了，普赛顿为何而泣。"
	icon_state = "psyspear"
	force = 20
	force_wielded = 30
	minstr = 11
	wdefense = 6
	resistance_flags = FIRE_PROOF	//It's meant to be smacked by a "lamptern", and is special enough to warrant overriding the spear weakness
	is_silver = TRUE
	smeltresult = /obj/item/ingot/silverblessed

/obj/item/rogueweapon/spear/psyspear/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 50,\
		added_int = 50,\
		added_def = 2,\
	)

/obj/item/rogueweapon/spear/psyspear/old
	name = "坚忍长矛"
	desc = "一柄华美长矛，表面的银饰已因久置而失去光泽。即便这柄武器不再受祂眷顾，祂仍会引导信徒的手。"
	icon_state = "psyspear"
	force = 25
	force_wielded = 25
	is_silver = FALSE
	smeltresult = /obj/item/ingot/steel
	color = COLOR_FLOORTILE_GRAY

/obj/item/rogueweapon/spear/psyspear/old/ComponentInitialize()
	return

/obj/item/rogueweapon/spear/silver
	name = "银矛"
	desc = "一根带翼横档的长杆，顶端装着银制矛头。它与“猎猪矛”颇为相似，但关键差别在于，它拦下的不是野猪，而是那些冲锋而来的活尸与它们扩散的恶疾。"
	icon_state = "silverspear"
	force = 15
	force_wielded = 25
	minstr = 11
	wdefense = 6
	is_silver = TRUE
	smeltresult = /obj/item/ingot/silver

/obj/item/rogueweapon/spear/silver/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_TENNITE,\
		added_force = 0,\
		added_blade_int = 50,\
		added_int = 50,\
		added_def = 2,\
	)

/obj/item/rogueweapon/spear/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -7,"sy" = 2,"nx" = 7,"ny" = 3,"wx" = -2,"wy" = 1,"ex" = 1,"ey" = 1,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -38,"sturn" = 37,"wturn" = 30,"eturn" = -30,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 5,"sy" = -3,"nx" = -5,"ny" = -2,"wx" = -5,"wy" = -1,"ex" = 3,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 7,"sturn" = -7,"wturn" = 16,"eturn" = -22,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)

/obj/item/rogueweapon/spear/bonespear
	force = 18
	force_wielded = 22
	name = "骨矛"
	desc = "一柄由骸骨拼成的长矛……"
	icon_state = "bonespear"
	pixel_y = -16
	pixel_x = -16
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	bigboy = TRUE
	gripsprite = TRUE
	wlength = WLENGTH_GREAT
	w_class = WEIGHT_CLASS_BULKY
	minstr = 6
	max_blade_int = 80
	smeltresult = null
	associated_skill = /datum/skill/combat/polearms
	walking_stick = TRUE
	wdefense = 4
	max_integrity = 60
	throwforce = 20
	special = null

/obj/item/rogueweapon/spear/billhook
	name = "钩镰枪"
	desc = "一把利落的钩刃长杆兵器。它既能把骑手从马背上拽下，也能在严整阵型中用来对抗冲来的战马。杆身上的加固结构让它更不容易被打断。"
	icon_state = "billhook"
	smeltresult = /obj/item/ingot/steel
	max_blade_int = 200
	minstr = 8
	wdefense = 6
	throwforce = 15
	special = null

/obj/item/rogueweapon/spear/billhook/zizo
	name = "阿凡泰因钩镰"
	desc = "一件扭曲的收获器具，其钩刃上滋生着晶状的恶意。它是纯粹颠 \
	覆的武器， 专为将格里莫里亚的虚假偶像拖入泥土之中而造。"
	icon = 'icons/roguetown/weapons/polearms64.dmi'
	icon_state = "zizobillhook"
	unenchantable = TRUE
	possible_item_intents = list(SPEAR_THRUST_1H, SPEAR_CUT_1H)
	gripped_intents = list(SPEAR_THRUST, SPEAR_CUT, /datum/intent/spear/cut/bardiche/cleave, /datum/intent/spear/cut/glaive/sweep)
	max_blade_int = 250
	max_integrity = 300
	force = 30
	force_wielded = 35
	wdefense = 9
	throwforce = 35
	special = /datum/special_intent/polearm_backstep

/obj/item/rogueweapon/spear/billhook/zizo/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_CABAL, "长柄武器")

/obj/item/rogueweapon/spear/improvisedbillhook
	force = 12
	force_wielded = 25
	name = "简制钩镰枪"
	desc = "看起来做得很仓促，甚至有点单薄。"
	icon_state = "billhook"
	smeltresult = /obj/item/ingot/iron
	max_blade_int = 100
	wdefense = 4
	throwforce = 10

/obj/item/rogueweapon/spear/stone
	force = 15
	force_wielded = 18
	name = "石矛"
	desc = "这柄手工长矛虽简陋，却也够用。"
	icon_state = "stonespear"
	pixel_y = -16
	pixel_x = -16
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	bigboy = TRUE
	gripsprite = TRUE
	wlength = WLENGTH_GREAT
	minstr = 6
	max_blade_int = 70
	smeltresult = null
	associated_skill = /datum/skill/combat/polearms
	walking_stick = TRUE
	wdefense = 4
	max_integrity = 50
	throwforce = 20

// Copper spear, no point to adjust force just slightly better integrity
/obj/item/rogueweapon/spear/stone/copper
	name = "铜矛"
	desc = "一柄装着铜制矛头的简易长矛。比石矛更耐用些，但也强不了太多。"
	pixel_y = 0
	pixel_x = 0
	max_integrity = 100
	icon = 'icons/roguetown/weapons/misc32.dmi'
	dam_icon = 'icons/effects/item_damage32.dmi'
	icon_state = "cspear"
	smeltresult = null

/obj/item/rogueweapon/fishspear
	force = 20
	possible_item_intents = list(SPEAR_THRUST_1H, SPEAR_BASH, SPEAR_CAST) //bash is for nonlethal takedowns, only targets limbs
	name = "渔叉"
	desc = "这柄带倒刺的双尖长矛就是专门拿来对付那些难缠游鱼的。"
	icon_state = "fishspear"
	icon = 'icons/roguetown/weapons/64.dmi'
	pixel_y = -16
	pixel_x = -16
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	bigboy = TRUE
	gripsprite = TRUE
	wlength = WLENGTH_GREAT
	w_class = WEIGHT_CLASS_BULKY
	minstr = 8
	max_blade_int = 200
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/steel
	associated_skill = /datum/skill/combat/polearms
	walking_stick = TRUE
	wdefense = 4
	thrown_bclass = BCLASS_STAB
	throwforce = 35
	resistance_flags = FLAMMABLE
	fishingMods=list(
		"commonFishingMod" = 0.8,
		"rareFishingMod" = 1.4,
		"treasureFishingMod" = 0,
		"trashFishingMod" = 0,
		"dangerFishingMod" = 1,
		"ceruleanFishingMod" = 0, // 1 on cerulean aril, 0 on everything else
	)

/obj/item/rogueweapon/fishspear/depthseek //DO NOT ADD RECIPE. MEANT TO BE AN ABYSSORITE RELIC. IDEA COURTESY OF LORDINQPLAS
	force = 45
	name = "受祝深寻者"
	desc = "一把打造精美的武器，握柄以某种巨兽骨骼雕成，尾端与首部嵌着光滑海玻璃，双叉则由精良的矮人钢锻成。顶端那枚海玻璃雕饰本身就是杰作，你能从中感到深渊般的力量正缓缓外溢。"
	icon_state = "depthseek"
	smeltresult = /obj/item/ingot/blacksteel
	max_blade_int = 2600
	wdefense = 8
	throwforce = 50

/obj/item/rogueweapon/fishspear/attack_self(mob/user)
	if(user.used_intent.type == SPEAR_CAST)
		if(user.doing)
			user.doing = 0

/obj/item/rogueweapon/fishspear/afterattack(obj/target, mob/user, proximity)
	var/sl = user.get_skill_level(/datum/skill/labor/fishing) // User's skill level
	var/ft = 160 //Time to get a catch, in ticks
	var/fpp =  130 - (40 + (sl * 15)) // Fishing power penalty based on fishing skill level
	var/frwt = list(/turf/open/water/river, /turf/open/water/cleanshallow, /turf/open/water/pond)
	var/salwt_coast = list(/turf/open/water/ocean)
	var/salwt_deep = list(/turf/open/water/ocean/deep)
	var/mud = list(/turf/open/water/swamp, /turf/open/water/swamp/deep)
	if(istype(target, /turf/open/water))
		if(user.used_intent.type == SPEAR_CAST && !user.doing)
			if(target in range(user,3))
				user.visible_message("<span class='warning'>[user]开始寻找鱼了！</span>", \
									"<span class='notice'>我开始寻找能用叉刺中的鱼。</span>")
				playsound(src.loc, 'sound/items/fishing_plouf.ogg', 100, TRUE)
				ft -= (sl * 20) //every skill lvl is -2 seconds
				ft = max(20,ft) //min of 2 seconds
				if(do_after(user,ft, target = target))
					var/fishchance = 100 // Total fishing chance, deductions applied below
					if(user.mind)
						if(!sl) // If we have zero fishing skill...
							fishchance -= 50 // 50% chance to fish base
						else
							fishchance -= fpp // Deduct a penalty the lower our fishing level is (-0 at legendary)
					var/mob/living/fisherman = user
					if(prob(fishchance)) // Finally, roll the dice to see if we fish.
						var/A
						if(target.type in frwt)
							A = pickweightAllowZero(createFreshWaterFishWeightListModlist(fishingMods))
						else if(target.type in salwt_coast)
							A = pickweightAllowZero(createCoastalSeaFishWeightListModlist(fishingMods))
						else if(target.type in salwt_deep)
							A = pickweightAllowZero(createDeepSeaFishWeightListModlist(fishingMods))
						else if(target.type in mud)
							A = pickweightAllowZero(createMudFishWeightListModlist(fishingMods))
						if(A)
							var/ow = 30 + (sl * 10) // Opportunity window, in ticks. Longer means you get more time to cancel your bait
							to_chat(user, "<span class='notice'>你看见有什么东西了！</span>")
							playsound(src.loc, 'sound/items/fishing_plouf.ogg', 100, TRUE)
							if(!do_after(user,ow, target = target))
								if(A in subtypesof(/mob/living))
									var/mob/M = A
									new M(target)
									if (!(M.type == /mob/living/simple_animal/hostile/retaliate/rogue/mudcrab))
										user.playsound_local(src, pick('sound/misc/jumpscare (1).ogg','sound/misc/jumpscare (2).ogg','sound/misc/jumpscare (3).ogg','sound/misc/jumpscare (4).ogg'), 100)
									user.mind.add_sleep_experience(/datum/skill/labor/fishing, fisherman.STAINT*2) // High risk high reward
								else
									new A(user.loc)
									teleport_to_dream(user, 10000, 1)
									to_chat(user, "<span class='warning'>快把它拉上来！</span>")
									user.mind.add_sleep_experience(/datum/skill/labor/fishing, round(fisherman.STAINT, 2), FALSE) // Level up!
									record_featured_stat(FEATURED_STATS_FISHERS, fisherman)
									record_round_statistic(STATS_FISH_CAUGHT)
									playsound(src.loc, 'sound/items/Fish_out.ogg', 100, TRUE)
							else
								to_chat(user, "<span class='warning'>该死，让它跑了……下次我得记得<b>猛地一拉</b>。</span>")
					else
						to_chat(user, "<span class='warning'>连一条鱼都没有……</span>")
						user.mind.add_sleep_experience(/datum/skill/labor/fishing, fisherman.STAINT/2) // Pity XP.
				else
					to_chat(user, "<span class='warning'>想叉鱼就得站着别动。</span>")
			update_icon()

/obj/item/rogueweapon/fishspear/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list(
					"shrink" = 0.6,
					"sx" = -6,
					"sy" = 7,
					"nx" = 6,
					"ny" = 8,
					"wx" = 0,
					"wy" = 6,
					"ex" = -1,
					"ey" = 8,
					"northabove" = 0,
					"southabove" = 1,
					"eastabove" = 1,
					"westabove" = 0,
					"nturn" = -50,
					"sturn" = 40,
					"wturn" = 50,
					"eturn" = -50,
					"nflip" = 0,
					"sflip" = 8,
					"wflip" = 8,
					"eflip" = 0,
					)
			if("wielded")
				return list(
					"shrink" = 0.6,
					"sx" = 3,
					"sy" = 1,
					"nx" = -3,
					"ny" = 1,
					"wx" = -9,
					"wy" = 1,
					"ex" = 9,
					"ey" = 1,
					"northabove" = 0,
					"southabove" = 1,
					"eastabove" = 1,
					"westabove" = 0,
					"nturn" = -30,
					"sturn" = 30,
					"wturn" = -30,
					"eturn" = 30,
					"nflip" = 8,
					"sflip" = 0,
					"wflip" = 8,
					"eflip" = 0,
					)

/obj/item/rogueweapon/halberd
	force = 15
	force_wielded = 30
	possible_item_intents = list(SPEAR_THRUST_1H, SPEAR_BASH)
	gripped_intents = list(SPEAR_THRUST, /datum/intent/spear/cut/halberd, /datum/intent/sword/chop, SPEAR_BASH)
	name = "戟斧"
	desc = "一柄钢制戟斧，几乎凝聚了长柄近战武器的全部智慧。它唯一的缺点就是昂贵，因此多半只会出现在卫兵手中。杆身加固让它格外耐用。"
	icon_state = "halberd"
	icon = 'icons/roguetown/weapons/64.dmi'
	pixel_y = -16
	pixel_x = -16
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	bigboy = TRUE
	gripsprite = TRUE
	wlength = WLENGTH_GREAT
	w_class = WEIGHT_CLASS_BULKY
	minstr = 9
	max_blade_int = 200
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/steel
	associated_skill = /datum/skill/combat/polearms
	walking_stick = TRUE
	wdefense = 6
	special = /datum/special_intent/polearm_backstep

/obj/item/rogueweapon/halberd/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -7,"sy" = 2,"nx" = 7,"ny" = 3,"wx" = -2,"wy" = 1,"ex" = 1,"ey" = 1,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -38,"sturn" = 37,"wturn" = 30,"eturn" = -30,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 5,"sy" = -3,"nx" = -5,"ny" = -2,"wx" = -5,"wy" = -1,"ex" = 3,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 7,"sturn" = -7,"wturn" = 16,"eturn" = -22,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/halberd/pestran
	name = "“脓疮之枪”"
	desc = "手术刀够不着，又得完成佩斯特拉的神圣使命时，这柄枪就派上用场了。"
	icon = 'icons/roguetown/weapons/polearms64.dmi'
	icon_state = "pestranhalberd"
	possible_item_intents = list(/datum/intent/spear/thrust/bad, SPEAR_BASH)
	gripped_intents = list(/datum/intent/spear/cut/glaive, /datum/intent/spear/cut/glaive/sweep, /datum/intent/spear/thrust, SPEAR_BASH)
	force_wielded = 35
	wdefense = 10

/obj/item/rogueweapon/spear/holysee
	name = "圣座长矛"
	desc = "一柄受过祝圣的长矛，由圣座的圣堂武士挥舞，用以将邪恶之力拒于外。它的设计平衡得近乎完美，因此即使搭配盾牌单手使用也十分高效。矛翼仿佛能捕捉最微弱的一缕日光，并将其放大成刺目的辉耀。</br>“我的诸神啊，我不惧邪恶，因为祢与我同在！”"
	icon_state = "gsspear"
	force = 25 // better in one hand. Use it with the shield.
	max_blade_int = 225
	smeltresult = /obj/item/ingot/steel
	is_silver = TRUE

/obj/item/rogueweapon/halberd/bardiche
	possible_item_intents = list(/datum/intent/spear/thrust/bad, SPEAR_BASH) //bash is for nonlethal takedowns, only targets limbs
	gripped_intents = list(/datum/intent/spear/cut/bardiche, /datum/intent/spear/cut/bardiche/cleave, /datum/intent/spear/cut/glaive/sweep, SPEAR_BASH)
	name = "长柄战斧"
	desc = "一种优美的戟斧变体。加固过的长杆让它在对抗打击时更为耐久。"
	icon_state = "bardiche"
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/iron
	max_blade_int = 200

/obj/item/rogueweapon/halberd/bardiche/ancient
	name = "远古长柄战斧"
	desc = "一柄骇人的长柄巨斧，由打磨光亮的吉尔青铜锻成。当她升格之时，这些失去主人的兵器一同沉入大地深处。阴影中的手在数个世纪里守护着这些斧刃，最终铸出了它的钢刃后继者：偃月刀。"
	icon_state = "ancient_bardiche"
	smeltresult = /obj/item/ingot/aaslag

/obj/item/rogueweapon/halberd/bardiche/ancient/decrepit
	name = "朽败长柄战斧"
	desc = "一柄气势逼人的长柄巨斧，以磨损残旧的青铜铸成。它昔日承载的崇高意义早已腐朽，如今仍存于世，只为劈碎这垂死世界上仍顽固附着的糟粕。"
	force = 12
	force_wielded = 22
	max_integrity = 180
	blade_dulling = DULLING_SHAFT_CONJURED
	color = "#bb9696"
	anvilrepair = null
	randomize_blade_int_on_init = TRUE

/obj/item/rogueweapon/halberd/bardiche/stalker
	name = "卓尔长柄战斧"
	desc = "虽然与寻常卓尔掠袭者使用的铁制长柄战斧相似，这柄优雅的长柄武器却 \
	显得更为夺目。  卓尔骑兵的长柄战斧锻造精良，重心平衡，无论是在 \
	蜘蛛背上单手挥舞，  还是徒步作战时双手持握，都能劈开敌军杂兵。"
	icon = 'icons/roguetown/weapons/polearms64.dmi'
	icon_state = "drowbardiche"
	force = 25
	force_wielded = 28//-2 force
	possible_item_intents = list(SPEAR_THRUST, /datum/intent/spear/cut/glaive, /datum/intent/axe/chop/scythe, /datum/intent/dagger/sucker_punch)
	gripped_intents = list(/datum/intent/spear/thrust, /datum/intent/spear/cut/glaive/sweep, /datum/intent/spear/cut/bardiche/cleave/chop, /datum/intent/dagger/sucker_punch)
	wdefense = 4//-2 def given how good it's intents are
	max_blade_int = 160//-40 blade integ
	smeltresult = /obj/item/ingot/steel
	slot_flags = ITEM_SLOT_BACK //Option-unique, uncraftable. Ensures the loadout doesn't implode on itself.
	equip_delay_self = 2 SECONDS
	unequip_delay_self = 2 SECONDS
	inv_storage_delay = 1 SECONDS

/obj/item/rogueweapon/halberd/bardiche/stalker/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -6,"sy" = 2,"nx" = 8,"ny" = 2,"wx" = -4,"wy" = 2,"ex" = 1,"ey" = 2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -38,"sturn" = 300,"wturn" = 32,"eturn" = -23,"nflip" = 0,"sflip" = 100,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 4,"sy" = -2,"nx" = -3,"ny" = -2,"wx" = -5,"wy" = -1,"ex" = 3,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 7,"sturn" = -7,"wturn" = 16,"eturn" = -22,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)

/obj/item/rogueweapon/halberd/blacksteel
	name = "黑钢戟"
	desc = "一柄华丽的黑钢戟。它是十六世纪骑士所能获得的最佳战争利器，尤其是 \
	在最高宫廷中吸引窈窕淑女方面。 在柄上裹一段布料以展示你的纹章。"
	icon_state = "bs_halberd"
	icon = 'icons/roguetown/weapons/polearms64.dmi'
	smeltresult = /obj/item/ingot/blacksteel
	force = 20
	force_wielded = 35
	max_blade_int = 400
	wdefense_wbonus = 3 //+3 over the traditional spear, once wielded.
	var/used = FALSE
	var/list/selection = list(
		/datum/special_intent/polearm_backstep,
		/datum/special_intent/axe_swing,
		/datum/special_intent/greatsword_swing,
		)

/obj/item/rogueweapon/halberd/blacksteel/examine(mob/user)
	. = ..()
	if(!used)
		. += span_notice("此武器的特殊招式可以更换。用空手右键点击它，即可选择一种。此操作仅可进行一次。")

/obj/item/rogueweapon/halberd/blacksteel/attack_right(mob/user)
	. = ..()
	if(used)
		return

	var/list/special_options = list()
	for(var/intent in selection)
		var/datum/special_intent/S = intent // Hate this DM quirk.
		special_options[S::name] = S

	var/choice = input(user, "选择招式", "招式") as anything in special_options
	if(choice)
		qdel(special)
		var/datum/special_intent/S = special_options[choice]
		special = new S()
		used = TRUE

/obj/item/rogueweapon/halberd/blacksteel/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/cloth) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "旗帜") as anything in GLOB.colorlist
		user.visible_message(span_warning("[user]给[src]挂上了一面旗帜。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		detail_color = GLOB.colorlist[choice]
		detail_tag = "detail"
		update_icon()

/obj/item/rogueweapon/halberd/blacksteel/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/rogueweapon/halberd/blacksteel/attack_self(mob/living/user)
	. = ..()
	update_icon()

/obj/item/rogueweapon/halberd/bardiche/scythe
	name = "盛夏镰戟"
	desc = "夏日的繁盛生机流淌在这柄镰戟的刃首之中，也正因此，它更适合播种与收割。"
	icon_state = "dendorscythe"
	gripped_intents = list(/datum/intent/spear/cut/bardiche, /datum/intent/spear/cut/bardiche/cleave, /datum/intent/spear/cut/glaive/sweep, /datum/intent/axe/chop/scythe)
	force_wielded = 33 // +3
	max_integrity = 300 // +50

/obj/item/rogueweapon/halberd/psyhalberd/relic
	name = "圣痕"
	desc = "它在一座异端城市的围城战中得名。彼时，一支由圣伊欧拉圣骑士组成的孤军手持这些银尖长柄斧，将群魔阻挡了整整四十昼夜。这件早已从废墟中寻回的圣遗物，如今再次成为无助者的壁垒。"
	icon_state = "psyhalberd"
	force = 25
	force_wielded = 25

/obj/item/rogueweapon/halberd/psyhalberd/relic/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_PSYDONIAN,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 100,\
		added_int = 100,\
		added_def = 2,\
	)

/obj/item/rogueweapon/halberd/psyhalberd
	name = "普赛顿戟斧"
	desc = "这是一种久经考验的设计，曾协助人类斩倒敌人、守护普赛顿的羊群，而今又装上了更长的刃部与一对银尖鹰喙。"
	icon_state = "silverhalberd"
	force = 15
	force_wielded = 25
	minstr = 11
	wdefense = 7
	is_silver = TRUE
	smeltresult = /obj/item/ingot/silverblessed

/obj/item/rogueweapon/halberd/psyhalberd/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 50,\
		added_int = 50,\
		added_def = 2,\
	)

/obj/item/rogueweapon/halberd/glaive
	possible_item_intents = list(/datum/intent/spear/thrust/bad, SPEAR_BASH) //bash is for nonlethal takedowns, only targets limbs
	gripped_intents = list(/datum/intent/spear/cut/glaive, /datum/intent/spear/cut/glaive/sweep, /datum/intent/spear/thrust/bad, SPEAR_BASH)
	name = "偃月刀"
	desc = "一柄装在长杆上的弧刃武器，尤其擅长防守，但制造成本不低。"
	icon_state = "glaive"
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/steel
	max_blade_int = 160
	wdefense = 9

/obj/item/rogueweapon/halberd/glaive/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -7,"sy" = 2,"nx" = 7,"ny" = 3,"wx" = -2,"wy" = 1,"ex" = 1,"ey" = 1,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -38,"sturn" = 37,"wturn" = 30,"eturn" = -30,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 3,"sy" = 4,"nx" = -1,"ny" = 4,"wx" = -8,"wy" = 3,"ex" = 7,"ey" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 15,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)
			if("onback")
				return list("shrink" = 0.5,"sx" = -1,"sy" = 2,"nx" = 0,"ny" = 2,"wx" = 2,"wy" = 1,"ex" = 0,"ey" = 1,"nturn" = 0,"sturn" = 0,"wturn" = 70,"eturn" = 15,"nflip" = 1,"sflip" = 1,"wflip" = 1,"eflip" = 1,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)

/obj/item/rogueweapon/eaglebeak
	force = 15
	force_wielded = 30
	possible_item_intents = list(/datum/intent/spear/thrust/bad)
	gripped_intents = list(/datum/intent/spear/bash/eaglebeak, /datum/intent/mace/smash/eaglebeak, /datum/intent/spear/thrust/bad, /datum/intent/mace/warhammer/pick/ranged)
	name = "钢制卢塞恩锤"
	desc = "一柄坚固钢制的卢塞恩锤。厚重的锤头足以砸裂颅骨，尖刺能贯穿头盔，枪尖则能如任何长柄武器般突刺——全都装在加固的长杆之上。以正义之力粉碎骨骼与异见。这件器物能让任何贵族听着叛徒头骨碎裂的声响而倍感悦耳。"
	icon_state = "eaglebeak"
	icon = 'icons/roguetown/weapons/64.dmi'
	pixel_y = -16
	pixel_x = -16
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	bigboy = TRUE
	gripsprite = TRUE
	wlength = WLENGTH_GREAT
	w_class = WEIGHT_CLASS_BULKY
	minstr = 11
	smeltresult = /obj/item/ingot/steel
	associated_skill = /datum/skill/combat/polearms
	sharpness = IS_BLUNT
	max_blade_int = 0
	walking_stick = TRUE
	wdefense = 5
	wbalance = WBALANCE_HEAVY
	special = /datum/special_intent/polearm_backstep

/obj/item/rogueweapon/eaglebeak/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -6,"sy" = 6,"nx" = 6,"ny" = 7,"wx" = 0,"wy" = 5,"ex" = -1,"ey" = 7,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -50,"sturn" = 40,"wturn" = 50,"eturn" = -50,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 9,"sy" = -4,"nx" = -7,"ny" = 1,"wx" = -9,"wy" = 2,"ex" = 10,"ey" = 2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 5,"sturn" = -190,"wturn" = -170,"eturn" = -10,"nflip" = 8,"sflip" = 8,"wflip" = 1,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/eaglebeak/blacksteel
	name = "黑钢卢塞恩锤"
	desc = "一柄华丽的黑钢卢塞恩锤。专为击杀板甲对手而造，它带有破甲锥尖与扩张的 \
	锤头；分别擅长刺穿与震碎合金。 在柄上裹上一段布料以展示你的纹章。"
	possible_item_intents = list(/datum/intent/spear/bash/eaglebeak, /datum/intent/mace/smash/eaglebeak, /datum/intent/spear/thrust/bad)
	gripped_intents = list(/datum/intent/spear/bash/eaglebeak, /datum/intent/mace/smash/eaglebeak, /datum/intent/spear/thrust, /datum/intent/mace/warhammer/pick/ranged)
	icon_state = "bs_eaglebeak"
	icon = 'icons/roguetown/weapons/polearms64.dmi'
	smeltresult = /obj/item/ingot/blacksteel
	force = 20
	force_wielded = 35
	wdefense_wbonus = 3 //+3 over the traditional spear, once wielded.
	max_integrity = 350 //Basic idea - blacksteel blunt weapons get more integrity, blacksteel edged weapons get more sharpness. Minimal overlap?
	var/used = FALSE
	var/list/selection = list(
		/datum/special_intent/polearm_backstep,
		/datum/special_intent/flail_sweep,
		/datum/special_intent/ground_smash
		)

/obj/item/rogueweapon/eaglebeak/blacksteel/examine(mob/user)
	. = ..()
	if(!used)
		. += span_notice("此武器的特殊招式可以更换。用空手右键点击它，即可选择一种。此操作仅可进行一次。")

/obj/item/rogueweapon/eaglebeak/blacksteel/attack_right(mob/user)
	. = ..()
	if(used)
		return

	var/list/special_options = list()
	for(var/intent in selection)
		var/datum/special_intent/S = intent // Hate this DM quirk.
		special_options[S::name] = S

	var/choice = input(user, "选择招式", "招式") as anything in special_options
	if(choice)
		qdel(special)
		var/datum/special_intent/S = special_options[choice]
		special = new S()
		used = TRUE

/obj/item/rogueweapon/eaglebeak/blacksteel/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/cloth) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "旗帜") as anything in GLOB.colorlist
		user.visible_message(span_warning("[user]给[src]挂上了一面旗帜。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		detail_color = GLOB.colorlist[choice]
		detail_tag = "detail"
		update_icon()

/obj/item/rogueweapon/eaglebeak/blacksteel/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/rogueweapon/eaglebeak/blacksteel/attack_self(mob/living/user)
	. = ..()
	update_icon()

/obj/item/rogueweapon/eaglebeak/lucerne
	name = "卢塞恩锤"
	desc = "一柄朴素的铁制卢塞恩锤。锤头、尖刺与枪尖集于一身，只需纯粹而直接的蛮力，便能粉碎骨头与反抗。杆身上的铆钉让它略微更加结实。"
	force = 12
	force_wielded = 25
	icon_state = "polehammer"
	smeltresult = /obj/item/ingot/iron
	max_blade_int = 150

/datum/intent/mace/smash/eaglebeak
	reach = 2

/obj/item/rogueweapon/spear/bronze
	name = "青铜矛"
	desc = "一根古风十足的长杆，顶端饰有青铜矛头。无论设计还是用途都十分古老，它轻盈的重量曾与前文明军团士兵高耸的巨盾相得益彰。如今虽少见于死地之外，但这种轻巧的平衡依旧让它很适合单手突刺与投掷。"
	force = 25
	force_wielded = 28
	throwforce = 30
	icon = 'icons/roguetown/weapons/polearms64.dmi'
	icon_state = "bronzespear"
	smeltresult = /obj/item/ingot/bronze
	armor_penetration = 22 //In-between a spear and javelin.
	embedding = list("embedded_pain_multiplier" = 4, "embed_chance" = 33, "embedded_fall_chance" = 2)
	max_blade_int = 225
	max_integrity = 155

/obj/item/rogueweapon/spear/bronze/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/cloth) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "旗帜") as anything in GLOB.colorlist
		user.visible_message(span_warning("[user]给[src]挂上了一面旗帜。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		detail_color = GLOB.colorlist[choice]
		detail_tag = "detail"
		update_icon()

/obj/item/rogueweapon/spear/bronze/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/rogueweapon/spear/bronze/attack_self(mob/living/user)
	. = ..()
	update_icon()

/obj/item/rogueweapon/spear/bronze/winged
	name = "青铜翼矛"
	desc = "一根古风十足的长杆，顶端饰有带翼的青铜矛头。张开的刃缘能拦下偏斜的攻势， 令咆哮 \
	的敌人无法再进一步刺入、以伤及其持握者。 </br>学者们认为，这种形制的长柄武 \
	器是为对抗维丝林尼克的海魔而造， 时间正值那个如今已被神话化的赛昂纪元崩溃之际。"
	icon_state = "bronzewingedspear"
	item_state = "bronzewingedspear"
	wdefense = 6 //Functionally the same, but with +1 DEF.

/obj/item/rogueweapon/spear/bronze/winged/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/cloth) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "旗帜") as anything in GLOB.colorlist
		user.visible_message(span_warning("[user]给[src]挂上了一面旗帜。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		detail_color = GLOB.colorlist[choice]
		detail_tag = "detail"
		update_icon()

/obj/item/rogueweapon/spear/bronze/winged/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/rogueweapon/spear/bronze/winged/attack_self(mob/living/user)
	. = ..()
	update_icon()

// these only exist for Thespian because someone at Azure didn't think to let the spear just spawn at our players feet if the hand is full... whatever, no strap is auraful
/obj/item/rogueweapon/spear/bronze/strapless
	desc = "一根古风十足的长杆，顶端饰有青铜矛头。无论设计还是用途都十分古老 \
	， 它轻盈的重量曾与前文明军团士兵高耸的巨盾相得益彰。如今虽少见于 \
	死地之外， 但这种轻巧的平衡让它很适合单手突刺与投掷。 </br> \
	这柄长矛的木纹上还系着一条细带， 让它无需巨兵背带便能收挂起来。"
	slot_flags = ITEM_SLOT_BACK //Option-unique, uncraftable. Ensures the loadout doesn't implode on itself.
	equip_delay_self = 2 SECONDS
	unequip_delay_self = 2 SECONDS
	inv_storage_delay = 1 SECONDS

/obj/item/rogueweapon/spear/bronze/winged/strapless
	desc = "一根古风十足的长杆，顶端饰有带翼的青铜矛头。张开的刃缘能拦下偏斜的攻势， 令咆哮 \
	的敌人无法再进一步刺入、以伤及其持握者。 </br>学者们认为，这种形制的长柄 \
	武器是为对抗维丝林尼克的海魔而造， 时间正值那个如今已被神话化的赛昂纪元崩溃之 \
	际。 </br>这柄长矛的木纹上还系着一条细带， 让它无需巨兵背带便能收挂起来。"
	slot_flags = ITEM_SLOT_BACK //Ditto.
	equip_delay_self = 2 SECONDS
	unequip_delay_self = 2 SECONDS
	inv_storage_delay = 1 SECONDS

// Decorative Naledi staff for loadout - regular staff with Naledi appearance
/obj/item/rogueweapon/woodstaff/decorative
	name = "装饰纳莱迪法杖"
	desc = "这根法杖仿照战学者的新月式样打造。虽然外观上颇有纳莱迪战杖的神韵，却缺少真品那种精妙平衡与奥术调谐。"
	icon_state = "naledistaff"
	possible_item_intents = list(/datum/intent/mace/strike/wood)
	gripped_intents = list(/datum/intent/mace/strike/wood)
	force = 10
	force_wielded = 15
	max_integrity = 150

//Only a 'woodenstaff' for the purpose of CDR on spells.
/obj/item/rogueweapon/woodstaff/implement/greater/sojourner
	base_implement_name = "行旅者法杖"
	name = "行旅者法杖"
	desc = "这是一柄旧普赛顿长矛残留下来的部分。它的矛尖已经磨钝，倒刺和三叉形矛首也全被拆去。 \
	如今它承担着更高贵的使命，成了行旅者施法用的法杖。不过若力气够大，仍能把钝尖狠狠干出去。"
	icon = 'icons/roguetown/weapons/64.dmi'
	icon_state = "psystaff"
	possible_item_intents = list(SPEAR_BASH, /datum/intent/special/magicarc)
	gripped_intents = list(/datum/intent/spear/thrust/blunted, /datum/intent/special/magicarc, /datum/intent/mace/smash/wood/ranged)
	force = 18
	force_wielded = 20//Worse than just using a knife, really, despite the range.
	thrown_bclass = BCLASS_STAB
	throwforce = 20
	max_integrity = 200
	max_blade_int = 180
	smeltresult = /obj/item/ingot/silverblessed
	is_silver = TRUE

/obj/item/rogueweapon/woodstaff/implement/greater/sojourner/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 50,\
		added_int = 50,\
		added_def = 2,\
	)

/obj/item/rogueweapon/woodstaff/quarterstaff
	name = "木制长杖"
	desc = "这根长杖能让任何旅途都轻松些。它结实又灵便，不论是游荡的荒狼还是街头恶棍都能一并痛打。它的长度也足以拿来施展戳刺。"
	force = 15
	force_wielded = 20
	gripped_intents = list(/datum/intent/spear/bash/ranged/quarterstaff, /datum/intent/spear/thrust/quarterstaff)
	icon_state = "quarterstaff"
	associated_skill = /datum/skill/combat/staves
	max_integrity = 250

/obj/item/rogueweapon/woodstaff/quarterstaff/iron
	name = "铁头长杖"
	desc = "一根以铁制端头加固的长杖。它比木杖更能打出伤害，而钝头也让它成了相当像样的钝击突刺兵器。还能拿来把对手的武器砸开。"
	force = 16
	force_wielded = 22
	gripped_intents = list(/datum/intent/spear/bash/ranged/quarterstaff, /datum/intent/spear/thrust/quarterstaff)
	icon_state = "quarterstaff_iron"
	wdefense = 6
	max_integrity = 350

/obj/item/rogueweapon/woodstaff/quarterstaff/steel
	name = "钢制四分杖"
	desc = "一根以钢制端头与钢环加固的四分杖，模糊了轻型卢塞恩锤与强化四分杖之间的界限。它极为耐用，足以把匪徒活活打死；也结实到足以砸断对手的武器。"
	force = 18
	force_wielded = 25
	gripped_intents = list(/datum/intent/spear/bash/ranged/quarterstaff, /datum/intent/spear/thrust/quarterstaff)
	icon_state = "quarterstaff_steel"
	wdefense = 6
	max_integrity = 450

/obj/item/rogueweapon/woodstaff/quarterstaff/blacksteel
	name = "黑钢长杖"
	desc = "一柄以黑钢端头加固的长杖。也许有人会认为，这样优雅的设计实在不适合那 \
	些通常会使用这种武器的人们； 但话说回来，我们又有什么资格评判呢？"
	force = 20
	force_wielded = 30
	icon_state = "quarterstaff_blacksteel"
	icon = 'icons/roguetown/weapons/polearms64.dmi'
	max_integrity = 500
	smeltresult = /obj/item/ingot/blacksteel
	wdefense = 7
	wdefense_wbonus = 7	//14 when wielded.

/obj/item/rogueweapon/woodstaff/quarterstaff/silver
	name = "银头长杖"
	desc = "一根以银制端头加固的长杖。这是相当新的设计，据说灵感来自纳莱迪战学者常携带的战杖。人们说它结实到连阿凡泰因砍在杖身上都不会崩出一根木刺。"
	force = 20
	force_wielded = 27
	gripped_intents = list(/datum/intent/spear/bash/ranged/quarterstaff, /datum/intent/spear/thrust/quarterstaff)
	icon_state = "quarterstaff_silver"
	max_integrity = 350
	is_silver = TRUE

/obj/item/rogueweapon/woodstaff/quarterstaff/silver/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_TENNITE,\
		added_force = 0,\
		added_blade_int = 50,\
		added_int = 50,\
		added_def = 2,\
	)

/obj/item/rogueweapon/woodstaff/quarterstaff/psy
	name = "普赛顿长杖"
	desc = "一根以银制端头加固的长杖。这是相当新的设计，据说灵感来自纳莱迪战学者常携带的战杖。人们说它结实到连阿凡泰因砍在杖身上都不会崩出一根木刺。"
	force = 20
	force_wielded = 27
	gripped_intents = list(/datum/intent/spear/bash/ranged/quarterstaff, /datum/intent/spear/thrust/quarterstaff)
	icon_state = "quarterstaff_silver"
	max_integrity = 350
	is_silver = TRUE
	smeltresult = /obj/item/ingot/silverblessed

/obj/item/rogueweapon/woodstaff/quarterstaff/psy/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 50,\
		added_int = 50,\
		added_def = 2,\
	)

/obj/item/rogueweapon/spear/partizan
	name = "帕提赞长戟"
	desc = "一种起源说法不一的沉重加固长杆兵器，形似长矛。它装有带钉杆身、钢制矛头，以及便于格挡招架的侧突结构。"
	force = 8	//Not a possible one-handed weapon. Also too heavy!
	force_wielded = 30
	possible_item_intents = list(SPEAR_BASH) //bash is for nonlethal takedowns, only targets limbs
	gripped_intents = list(SPEAR_THRUST, SPEAR_CUT, PARTIZAN_REND)
	icon_state = "partizan"
	icon = 'icons/roguetown/weapons/64.dmi'
	minstr = 12//Easily hit by knights and other dedicated combat roles
	max_blade_int = 200
	wdefense = 8 // It IS a parrying spear after all.
	wdefense_wbonus = 3	//9 when wielded. Identical to glaive.
	throwforce = 12	//Not a throwing weapon. Too heavy!
	icon_angle_wielded = 50
	wbalance = WBALANCE_HEAVY
	minstr_req = TRUE//No more speed partizan.
	smeltresult = /obj/item/ingot/steel

/obj/item/rogueweapon/spear/partizan/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -6,"sy" = 2,"nx" = 8,"ny" = 2,"wx" = -4,"wy" = 2,"ex" = 1,"ey" = 2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -38,"sturn" = 300,"wturn" = 32,"eturn" = -23,"nflip" = 0,"sflip" = 100,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 4,"sy" = -2,"nx" = -3,"ny" = -2,"wx" = -5,"wy" = -1,"ex" = 3,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 7,"sturn" = -7,"wturn" = 16,"eturn" = -22,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)

/obj/item/rogueweapon/spear/boar
	name = "猎猪矛"
	desc = "一柄带宽大矛头、且在矛头下方装有一对横翼的长矛。这对矛翼就是为了防止 \
	野猪顺着矛身继续猛冲越过矛尖。 它在格挡与拦停冲锋敌人时也同样好用。"
	icon = 'icons/roguetown/weapons/polearms64.dmi'
	icon_state = "boarspear"
	force_wielded = 33 // 10% base damage increase
	wdefense = 6 // A little bit extra
	max_blade_int = 200
	smeltresult = /obj/item/ingot/steel

/obj/item/rogueweapon/spear/boar/noc
	name = "月辉长矛"
	desc = "一柄矛头宽大的长矛。矛头下方装有一对横翼，能挡住被刺穿后仍向前猛冲的野猪。\
	这对矛翼也便于格挡和拦截冲锋的敌人。这一柄用的是经发蓝处理的钢材。"
	icon_state = "nocspear"

/obj/item/rogueweapon/spear/blacksteel
	name = "黑钢长矛"
	desc = "一柄华丽的黑钢翼矛；无需多言。"
	icon = 'icons/roguetown/weapons/64.dmi'
	icon_state = "blacksteelspear"
	force_wielded = 35
	wdefense = 6
	wdefense_wbonus = 3
	max_blade_int = 400
	smeltresult = /obj/item/ingot/blacksteel

/obj/item/rogueweapon/spear/otava
	name = "奥塔瓦战旗"
	desc = "一面承载奥塔瓦公国色彩的旗帜，被改造成了一柄可怖的钢 \
	制长枪。 只有奥塔瓦圣座麾下最忠诚的人才会手持此物。"
	icon = 'icons/roguetown/weapons/polearms64.dmi'
	icon_state = "standard"
	force = 15	//ideally, two-hands
	force_wielded = 33 // It's basically a boar spear
	wdefense = 6 // A little bit extra
	max_blade_int = 230
	max_integrity = 280	//-20 than the actual ducal standard
	smeltresult = /obj/item/ingot/steel
	resistance_flags = FIRE_PROOF

/obj/item/rogueweapon/spear/otava/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		pic.color = "#FFA500"
		add_overlay(pic)

/obj/item/rogueweapon/spear/otava/Initialize(mapload)
	. = ..()
	// toying a bit to see if i can make it be orange
	detail_tag = "_det"
	detail_color = "#FFA500"
	update_icon()
	GLOB.lordcolor += src

/obj/item/rogueweapon/spear/otava/lordcolor(primary,secondary)
	// Ignore incoming colors, always use orange
	detail_tag = "_det"
	detail_color = "#FFA500"
	update_icon()

/obj/item/rogueweapon/spear/otava/Destroy()
	GLOB.lordcolor -= src
	return ..()

/obj/item/rogueweapon/spear/boar/frei
	name = "查尔托基长枪"
	desc = "一种地区性的耳匙形骑枪，握柄雕工精细，并饰有自由斗剑团的旗色。它们由维什沃的传奇甲匠锻造，并在骑枪手完成训练时授予其中最杰出者。"
	icon_state = "cityspear"
	icon = 'icons/roguetown/weapons/special/freifechter.dmi'
	max_blade_int = 300	//You're gonna parry a lot. You need it.
	max_integrity = 235

/obj/item/rogueweapon/spear/boar/frei/pike
	name = "瑟伦迪尼日纳的旗帜"
	desc = "一柄钢制长枪，缀有白红双色的旗帜，好让它随时都能在风中骄傲飘扬。一座由自由者建立的城市。一个由纪律铸成的国度。雪峰环绕着她坚固的城墙，她的城门令一切来犯都形同自杀。战斗吧，瑟伦迪尼日纳。战斗下去，只为在一个拒绝你的世界里活下去。"
	icon_state = "citybanner"
	force = 18
	force_wielded = 33
	possible_item_intents = list(/datum/intent/dagger/sucker_punch, /datum/intent/sword/bash)
	gripped_intents = list(/datum/intent/spear/thrust/pike, /datum/intent/spear/thrust/pike/skewer)

/obj/item/rogueweapon/spear/boar/frei/pike/reformist
	name = "普赛顿改革派的旗帜"
	desc = "一柄钢制长枪，其上的普赛顿十字经过改动，代表「初次改革」修会，并有一道黑纹横贯其间，象征哀悼。我乃玛穆克，肩负城堡之重。我绝不屈膝，亦不乱步。"
	icon_state = "reformistbanner"

/obj/item/rogueweapon/spear/boar/aav
	name = "阿夫尼克长枪"//I'm creatively bankrupt.
	desc = "一种地区性的耳匙形骑枪，握柄雕工精细，并饰有一面草原民旗帜的色彩。"
	icon_state = "avspear"

/obj/item/rogueweapon/spear/naginata
	name = "薙刀"
	desc = "一种传统的风军长柄兵器，兼具长矛的攻击距离与弯刃的斩切威力。由于风军锻刃工艺较为脆弱，武匠们让它的刀刃能通过杆端木楔轻松拆换，以便在折断后迅速更替。"
	force = 16
	force_wielded = 30
	possible_item_intents = list(/datum/intent/spear/cut/naginata, SPEAR_BASH) // no stab for you little chuddy, it's a slashing weapon
	gripped_intents = list(/datum/intent/spear/cut/baotha/rend, /datum/intent/spear/cut/naginata, /datum/intent/spear/cut/naginata/sweep, SPEAR_THRUST)
	wbalance = WBALANCE_SWIFT
	icon_state = "naginata"
	icon = 'icons/roguetown/weapons/64.dmi'
	minstr = 7
	max_blade_int = 200
	wdefense = 5
	throwforce = 12	//Not a throwing weapon.
	icon_angle_wielded = 50
	smeltresult = /obj/item/ingot/steel

/obj/item/rogueweapon/spear/naginata/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -6,"sy" = 2,"nx" = 8,"ny" = 2,"wx" = -4,"wy" = 2,"ex" = 1,"ey" = 2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -38,"sturn" = 300,"wturn" = 32,"eturn" = -23,"nflip" = 0,"sflip" = 100,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 4,"sy" = -2,"nx" = -3,"ny" = -2,"wx" = -5,"wy" = -1,"ex" = 3,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 7,"sturn" = -7,"wturn" = 16,"eturn" = -22,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)

/obj/item/rogueweapon/halberd/capglaive
	possible_item_intents = list(/datum/intent/spear/thrust/bad, SPEAR_BASH)
	gripped_intents = list(/datum/intent/spear/cut/glaive, /datum/intent/spear/cut/glaive/sweep, /datum/intent/spear/thrust, SPEAR_BASH)
	name = "“裁决者”"
	desc = "偃月刀本就已经够难打造了，而这把偏偏还是用黑钢制成。它是为卫队长量身铸造的艺术品，也是用来伸张正义、庇护弱者的兵器。"
	force = 17
	force_wielded = 35
	icon = 'icons/roguetown/weapons/special/captainglaive.dmi'
	icon_state = "capglaive"
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/blacksteel
	blade_dulling = DULLING_SHAFT_METAL
	max_integrity = 290 //blacksteel, so its gotta be more durable
	max_blade_int = 200
	sellprice = 250
	wdefense = 12

/obj/item/rogueweapon/halberd/capglaive/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -7,"sy" = 2,"nx" = 7,"ny" = 3,"wx" = -2,"wy" = 1,"ex" = 1,"ey" = 1,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -38,"sturn" = 37,"wturn" = 30,"eturn" = -30,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 5,"sy" = -3,"nx" = -5,"ny" = -2,"wx" = -5,"wy" = -1,"ex" = 3,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 7,"sturn" = -7,"wturn" = 16,"eturn" = -22,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)

/obj/item/rogueweapon/spear/assegai/iron
	name = "铁制阿塞盖"
	desc = "一种源自纳莱迪南方地区的长矛。居住在比洛马里大河沿岸的平民自幼便会学习使用阿塞盖，以便抵御精怪的侵袭。"
	icon = 'icons/roguetown/weapons/64.dmi'
	max_integrity = 150
	max_blade_int = 150
	icon_state = "assegai_iron"
	gripsprite = FALSE

/obj/item/rogueweapon/spear/assegai
	name = "钢制阿塞盖"
	desc = "一种源自纳莱迪南方地区的长矛。居住在比洛马里大河沿岸的平民自幼便会学习使用阿塞盖，以便抵御精怪的侵袭。"
	icon = 'icons/roguetown/weapons/64.dmi'
	max_integrity = 250
	max_blade_int = 200
	icon_state = "assegai_steel"
	gripsprite = FALSE

/obj/item/rogueweapon/spear/nomad
	name = "游牧矛"
	desc = "这是一种颇为古怪的长矛。你单手便已足够掌控它，再怎么借力也无 \
	济于事。 对尚未习惯它的人来说，它的配重可谓相当别扭。 即便 \
	如此，它依旧是沙井游牧民战斗方式的延伸：臂上架盾，手中持矛。"
	icon_state = "nomadspear"//Temp sprite.
	force = 25
	minstr = 6//-2
	max_blade_int = 230
	max_integrity = 250
	possible_item_intents = list(SPEAR_THRUST, SPEAR_CUT, SPEAR_BASH)
	gripped_intents = null
	gripsprite = FALSE
	smeltresult = /obj/item/ingot/steel

/obj/item/rogueweapon/spear/naginata/elf
	name = "精灵枪刃"
	desc = "一种精灵兵器，将精灵式优雅流畅的长刃与修长握柄结合在一起。它才是森林国度真正的守望者。"
	icon_state = "elfglaive"
	gripped_intents = list(/datum/intent/rend/reach, /datum/intent/spear/cut/naginata, SPEAR_BASH)
	max_blade_int = 200 // Elven design makes it sharper than Kazengunese stuff
	sellprice = 60

/datum/intent/spear/bash/staff
	name = "杖击"
	damfactor = 1
	reach = 1

//
/obj/item/rogueweapon/spear/spellblade
	name = "多利短矛"
	icon = 'icons/roguetown/weapons/polearms64.dmi'
	icon_state = "short_spear"
	desc = "一支缩短至六英尺、重心均衡的长矛。费伦提亚魔剑士尤为青睐它，\
		因为传统长矛不适合他们华丽而独行的战斗风格。\
		单手握持可迅速突刺，双手握持则能灵活运转。<BR><BR> \
		『从今往后，我们不再自称矛兵，而称方阵武士；我们的矛也不叫短矛，而叫多利。\
		如此一来，我们必将备受尊重。』——费伦提亚魔剑士团某位无名大宗师，AP 900 年。"
	force = 20
	force_wielded = 25
	possible_item_intents = list(/datum/intent/spear/thrust/azurean/oneh)
	gripped_intents = list(/datum/intent/spear/thrust/azurean, /datum/intent/spear/thrust/azurean/pick, SPEAR_BASH)
	wlength = WLENGTH_LONG
	w_class = WEIGHT_CLASS_BULKY
	minstr = 7
	max_blade_int = 180
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/iron
	associated_skill = /datum/skill/combat/polearms
	wdefense = 4
	thrown_bclass = BCLASS_STAB
	throwforce = 22
	resistance_flags = FLAMMABLE
	armor_penetration = PEN_NONE

// ---- Ferentian Shortspear intents ----
/datum/intent/spear/thrust/azurean
	name = "突刺"
	desc = "迅捷灵活的双手突刺。保有攻击距离，但缺乏穿甲威力。"
	reach = 2
	clickcd = CLICK_CD_QUICK // Long range, quick poke, NO AP
	penfactor = PEN_NONE
	damfactor = 1
	effective_range = null
	effective_range_type = EFF_RANGE_NONE

/datum/intent/spear/thrust/azurean/oneh
	name = "单手突刺"
	desc = "迅速的单手戳刺。速度快、距离远，但无法穿透护甲。"
	reach = 2
	clickcd = CLICK_CD_QUICK // capture that nimble feel
	penfactor = PEN_NONE
	damfactor = 1
	effective_range = null
	effective_range_type = EFF_RANGE_NONE

/datum/intent/spear/thrust/azurean/pick
	name = "刺缝"
	icon_state = "inpick"
	desc = "双手握持并靠近矛刃时，短矛十分灵活。握住矛柄末端，将其刺入对手护甲的薄弱处——难以施展，但成功后威力惊人。"
	blade_class = BCLASS_PICK
	attack_verb = list("刺穿", "刺入")
	hitsound = list('sound/combat/hits/pick/genpick (1).ogg', 'sound/combat/hits/pick/genpick (2).ogg')
	reach = 1
	clickcd = 18
	swingdelay = 14
	penfactor = PEN_HEAVY
	damfactor = 0.8
	item_d_type = "stab"
	effective_range = null
	effective_range_type = EFF_RANGE_NONE

//
/obj/item/rogueweapon/spear/partizan/baotha
	name = "蜜惑剑矛"
	desc = "将余人拒于一臂之外，免得回忆的苦痛成为你的重负。"
	force = 30
	force_wielded = 35
	possible_item_intents = list(/datum/intent/sword/thrust/long, /datum/intent/sword/cut/long, /datum/intent/sword/strike, /datum/intent/sword/thrust/heavy)
	gripped_intents = list(SPEAR_THRUST, /datum/intent/spear/cut, /datum/intent/spear/cut/baotha/rend, /datum/intent/spear/cut/glaive/sweep)
	icon_state = "swordstaff"
	icon = 'icons/roguetown/weapons/polearms64.dmi'
	parrysound = list('sound/combat/parry/bladed/bladedmedium (1).ogg', 'sound/combat/parry/bladed/bladedmedium (2).ogg', 'sound/combat/parry/bladed/bladedmedium (3).ogg',)
	pickup_sound = 'sound/foley/equip/swordlarge1.ogg'
	minstr = 4
	thrown_bclass = BCLASS_PIERCE
	max_blade_int = 250
	max_integrity = 300
	throwforce = 45 //Pierce the heavens!
	wdefense = 5
	wdefense_wbonus = 5
	wbalance = WBALANCE_SWIFT
	unenchantable = TRUE
	smeltresult = null
	slot_flags = ITEM_SLOT_BACK //No need for a supplemental greatweapon strap.
	equip_delay_self = 2 SECONDS
	unequip_delay_self = 2 SECONDS
	inv_storage_delay = 1 SECONDS
	icon_angle_wielded = null

/obj/item/rogueweapon/spear/partizan/baotha/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_DEPRAVED, "剑矛")

/obj/item/rogueweapon/spear/partizan/baotha/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen") return list("shrink" = 0.7, "sx" = -14, "sy" = -8, "nx" = 9, "ny" = -6, "wx" = -6, "wy" = -6, "ex" = -1, "ey" = -4, "northabove" = 0, "southabove" = 1, "eastabove" = 1, "westabove" = 0, "nturn" = -10, "sturn" = 108, "wturn" = -72, "eturn" = -10, "nflip" = 1, "sflip" = 1, "wflip" = 8, "eflip" = 1)
			if("wielded") return list("shrink" = 0.75, "sx" = 5, "sy" = -3, "nx" = -5, "ny" = -3, "wx" = -5, "wy" = -3, "ex" = 3, "ey" = -4, "northabove" = 0, "southabove" = 1, "eastabove" = 1, "westabove" = 0, "nturn" = 6, "sturn" = -8, "wturn" = 10, "eturn"= -10, "nflip" = 8, "sflip" = 0, "wflip" = 8, "eflip" = 0)

/datum/intent/spear/cut/baotha/rend
	name = "撕裂斩"
	icon_state = "inrend"
	attack_verb = list("撕裂")
	desc = "凶狠地斩开血肉。"
	clickcd = CLICK_CD_HEAVY
	reach = 2
	damfactor = 1.8
	penfactor = PEN_NONE
	misscost = 10
	intent_intdamage_factor = 0.25
	sharpness_penalty = 2
	accuracy_modifier = -15
