#define WAVE_2_DELAY 0.75 SECONDS
#define WAVE_3_DELAY 2 SECONDS
#define SPECIAL_AOE_AROUND_ORIGIN list(list(0,0), list(1,0), list(1,-1),list(1,-2),list(0,-2),list(-1,-2),list(-1,-1),list(-1,0))
#define CUSTOM_TIMER_INDEX 3
/*

-- AOE INTENTS --
They're meant to be kept on the weapon and used via Strong stance's rclick.
At the moment the pattern is manually designated using coordinates in tile_coordinates.
This allows the devs to draw whatever shape they want at the cost of it feeling a little quirky.
*/
/datum/special_intent
	var/name = "特殊招式"
	var/desc = "说明"

	var/mob/living/howner
	var/atom/movable/iparent

	/// The main place where we can draw out the pattern. Every tile entry is a list with two numbers.
	/// The origin (0,0) is one step forward from the dir the owner is facing.
	/// This is abstract, and can be modified, though it's best done before _assign_grid_indexes().
	/// For best effect, draw the coordinates as if the character is facing NORTH. That way it'll rotate as intended if dir is respected.
	/// Third entry can be used for custom timing. That turf will only start to be processed after the third index's delay.
	/// eg. list(0,0), list(0,1) -> two vertical turfs from origin, appearing and applying their effects instantly.
	/// list(0,0), list(0, 1, 0.1 SECONDS) -> one turf right in front of the origin, then the second 0.1 seconds later.
	var/list/tile_coordinates

	/// The list of turfs the grid will be drawn on and 
	var/list/affected_turfs = alist()

	/// Whether to have the howner pass through a doafter for the delay rather than it being on every turf.
	/// Default code here does not allow for dir switching during the do after.
	var/use_doafter = FALSE

	/// Whether the special uses the target atom that was clicked on. Generally best reserved to be a turf.
	/// This WILL change how the grid is drawn, as the 'origin' will become the clicked-on turf.
	var/use_clickloc = FALSE

	/// Whether the grid pattern will rotate with the howner's dir. Set to FALSE if you want to keep the grid
	/// In a static, consistent pattern regardless of how / where it's deployed.
	var/respect_dir = TRUE

	/// The target turf ref if we use_clickloc.
	var/turf/click_loc 

	var/cooldown = 30 SECONDS

	/// Max range at which this Special can be used. This only matters with use_clickloc.
	var/range = 0

	/// Stamina cost to apply. Values <1 will apply a %-age cost. Values >1 will apply the flat value.
	/// 0 Is no cost.
	var/stamcost = 0


	// Hacky bools vv 

	/// The datum has been cancelled. Either the doafter failed or adjacency was not respected after the delay. 
	/// This means some or none of the effect will happen.
	var/cancelled = FALSE
	/// Datum has succeeded an adjacency / doafter check. This is to prevent re-checking / re-doing the doafter for every unique tile.
	var/succeeded = FALSE
	/// We are currently performing the doafter, preventing the code from trying to call new ones (thus failing them instantly).
	var/is_doing = FALSE

	// Hacky bool end ^^

	/// The delay for either the doafter or the timers on the turfs before calling post_delay() and apply_hit()
	/// Or in other words. The pause before the hit of the special happens.
	var/delay = 1 SECONDS

	///The amount of time the post-delay effect is meant to linger.
	var/fade_delay = 0.5 SECONDS

	///Whether we'll check if our howner is adjacent to any of the tiles post-delay. 
	///This is to prevent drop-and-run effect as if it was a spell.
	///If the datum is using multi-timed turfs, only the FIRST one's adjacency is checked ONCE.
	var/respect_adjacency = TRUE

	var/sfx_pre_delay
	var/sfx_post_delay

	var/_icon = 'icons/effects/effects.dmi'
	var/pre_icon_state = "blip"
	var/post_icon_state = "strike"

	var/datum/skill/custom_skill
	var/pre_icon = 'icons/effects/effects.dmi'
	/// Whether our howner needs to be wielding the weapon. DO NOT USE THIS FOR ESOTERIC SPECIALS WITHOUT A MOB (TRAPS, ETC)
	var/requires_wielding = FALSE

	var/active_timer

///To be called by EXTERNAL SOURCES, preferably. We don't want to bog this datum down with built-in costs, but I won't stop you.
/datum/special_intent/proc/apply_cost(mob/living/L)
	if(L.has_status_effect(/datum/status_effect/buff/clash/limbguard))	//TODO: A more standardised way of checking for toggle Specials that should prevent others from being used.
		return FALSE
	if(L && stamcost)
		//If <1 it's %-age based, if >=1 it's just a flat amount.
		var/cost = (stamcost < 1) ? (L.max_stamina * stamcost) : stamcost
		return L.stamina_add(cost)
	else
		return TRUE

/datum/special_intent/proc/get_examine()
	var/str = "<details><summary><b>特殊招式：</b> [name]</summary>"
	str +="<i>[desc]</i>"
	if(range)
		str += "\n<i>最远距离：["\Roman [range]"]</i>"
	str +="\n<i><font size = 1>在强力架势下点击右键，或使用鼠标中键的特殊招式功能，即可发动此招式。</font></i></details>"
	return str

/datum/special_intent/proc/deploy(mob/living/user, atom/parent, atom/target)
	if(!isliving(user) && !ismovableatom(parent))
		CRASH("Special intent called with non-living parent AND non-movable atom source.")

	howner = user
	iparent = parent

	if(use_clickloc)
		if(isturf(target))
			click_loc = target
		else
			click_loc = get_turf(target)
		if(!click_loc)
			CRASH("Special intent with clickloc called on something that has no valid turf. Potentially used at the map's edge?")
	process_attack()

///Main pipeline. Note that _delay() calls post_delay() after a timer.
/datum/special_intent/proc/process_attack()
	SHOULD_CALL_PARENT(TRUE)
	_add_log()
	_reset()
	_clear_grid()
	_assign_grid_indexes()
	_create_grid()
	on_create()
	_manage_grid()
	apply_cooldown(cooldown)

/// Completely indulgent proc cus I just want to see default process_attack() have no custom code
/datum/special_intent/proc/_add_log()
	if(howner && howner.ckey)
		howner.log_message("使用了特殊招式 [name]。", LOG_ATTACK, color = "red")
	else
		log_admin("特殊招式 [name] 已发动。")

/// Checks if the range & z levels are valid. Best handled by external sources just like the cost.
/// Really only usable with use_clickloc, as otherwise the Special will be anchored to the source on the same plane anyway.
/datum/special_intent/proc/check_range(atom/source, atom/target)
	if(range)
		if((get_dist(get_turf(source), get_turf(target)) > range) || source.z != target.z)
			to_chat(source, span_warning("太远了！"))
			return FALSE
	return TRUE

///We reset everything to make sure it all works. Make sure the cooldown -never- becomes shorter than the active effect.
///Otherwise this proc will absolutely break everything, along with everything else breaking in general.
/datum/special_intent/proc/_reset()
	respect_adjacency = initial(respect_adjacency)
	cancelled = initial(cancelled)
	succeeded = initial(succeeded)
	is_doing = initial(is_doing)

/datum/special_intent/proc/_clear_grid()
	if(length(affected_turfs))
		LAZYCLEARLIST(affected_turfs)

///We go through our list of coordinates and check for custom timings. If we find any, we make a list to be managed later in _create_grid().
/datum/special_intent/proc/_assign_grid_indexes()
	affected_turfs[0] = list()	//We always create a 0th index list for default-timer turfs.
	for(var/list/l in tile_coordinates)
		if(LAZYACCESS(l, CUSTOM_TIMER_INDEX))	//Third index is a custom timer.
			if(!affected_turfs[l[CUSTOM_TIMER_INDEX]])
				affected_turfs[l[CUSTOM_TIMER_INDEX]] = list()
			else
				continue

///Gathers up the grid from tile_coordinates and puts the turfs into affected_turfs. Does not draw anything, yet.
/datum/special_intent/proc/_create_grid()
	var/turf/origin = use_clickloc ? click_loc : (get_step(get_turf(howner), howner.dir))	//Origin is either target or 1 step in the dir of howner.
	for(var/list/l in tile_coordinates)
		var/dx = l[1]
		var/dy = l[2]
		var/dtimer
		if(LAZYACCESS(l, CUSTOM_TIMER_INDEX)) //Third index is a custom timer.
			dtimer = l[CUSTOM_TIMER_INDEX]
		if(respect_dir)
			switch(howner.dir)
				//if(NORTH) Do nothing because the coords are meant to be written from north-facing perspective. All is well.
				if(SOUTH)
					dx = -dx
					dy = -dy
				if(WEST)
					var/holder = dx
					dx = -dy
					dy = holder
				if(EAST)
					var/holder = dx
					dx = dy
					dy = -holder
		var/turf/step = locate((origin.x + dx), (origin.y + dy), origin.z)
		if(step && isturf(step) && !step.density)	//We try to avoid doing Specials in walls.
			var/list/timerlist
			if(dtimer)
				timerlist = affected_turfs[dtimer]
				timerlist.Add(step)
			else	//No custom timer, we just add it to the 0th index. Hopefully no one tries to add a custom timer of 0 SECONDS.
				timerlist = affected_turfs[0]
				timerlist.Add(step)

///More like manages gridS. Calls process on every made grid with the appropriate timer.
/datum/special_intent/proc/_manage_grid()
	if(!length(affected_turfs))	//Nothing to draw, but technically possible without being an error.
		return
	for(var/newdelay in affected_turfs)
		if(newdelay == 0)	//Default index without a custom delay, we process it immediately
			_process_grid(affected_turfs[0])
		else
			addtimer(CALLBACK(src, PROC_REF(_process_grid), affected_turfs[newdelay], newdelay), newdelay)

///Called to process the grid of turfs. The main proc that draws, delays and applies the post-delay effects.
/datum/special_intent/proc/_process_grid(list/turfs, newdelay)
	_draw(turfs, newdelay)
	pre_delay(turfs, newdelay)
	_delay(turfs, newdelay)

/datum/special_intent/proc/_draw(list/turfs, newdelay)
	for(var/turf/T in turfs)
		var/obj/effect/temp_visual/special_intent/fx = new (T, delay)
		fx.icon = _icon
		fx.icon_state = pre_icon_state
	
///Called after the affected_turfs list is populated, but before the grid is drawn.
/datum/special_intent/proc/on_create()

///Called after the grid has been drawn on every affected_turfs entry. The delay has not been initiated yet.
/datum/special_intent/proc/pre_delay(list/turfs, newdelay)
	SHOULD_CALL_PARENT(TRUE)
	if(sfx_pre_delay)
		playsound(howner, sfx_pre_delay, 100, TRUE)

///Delay proc. Preferably it won't be hooked into.
/datum/special_intent/proc/_delay(list/turfs, newdelay)
	if(!cancelled)
		if(use_doafter && !is_doing)
			if(!succeeded)
				if(_try_doafter())
					post_delay(turfs)
			else
				post_delay(turfs)
		else
			addtimer(CALLBACK(src, PROC_REF(post_delay), turfs), delay)

/datum/special_intent/proc/_try_doafter()
	is_doing = TRUE
	if(do_after(howner, delay, same_direction = FALSE))
		succeeded = TRUE	//We only want to succeed one do after, cus otherwise it'll try to repeat it per-tile / timer. Glitchy!
		return TRUE
	else
		to_chat(howner, span_warning("我的招式被打断了！"))
		cancelled = TRUE
		return FALSE

/// This is called immediately after the delay of the intent.
/// It performs any needed adjacency checks and will try to draw the "post" visuals on any valid turfs.
/// It calls apply_hit() after where most of the logic for any on-hit effects should go.
/datum/special_intent/proc/post_delay(list/turfs)
	SHOULD_CALL_PARENT(TRUE)
	if(cancelled)	//Just in case we're here after a doafter that has failed.
		return
	if(!length(turfs))	//Rare instance of there being 0 tiles without a custom timer.
		return

	if(respect_adjacency)
		var/is_adjacent = FALSE
		for(var/turf/T in turfs)
			if(howner.Adjacent(T))
				is_adjacent = TRUE
				respect_adjacency = FALSE //This ensures multi-timer patterns that call this proc won't get tripped up.
				break
		if(!is_adjacent)
			to_chat(howner, span_danger("我离招式的作用范围太远了！"))
			return
	if(post_icon_state)
		for(var/turf/T in turfs)
			var/obj/effect/temp_visual/special_intent/fx = new (T, fade_delay)
			fx.icon = _icon
			fx.icon_state = post_icon_state
			apply_hit(T)
	if(sfx_post_delay)
		playsound(howner, sfx_post_delay, 100, TRUE)

/// Main proc where stuff should happen. This is called immediately after the post_delay of the intent.
/datum/special_intent/proc/apply_hit(turf/T)
	SHOULD_CALL_PARENT(TRUE)

/// This is called by post_delay() and _try_doafter() if the doafter fails.
/// If you dynamically tweak the cooldown remember that it will /stay/ that way on this datum without
/// refreshing it with Initial() somewhere.
/datum/special_intent/proc/apply_cooldown(cd, override = FALSE)
	var/cd_to_apply = cooldown
	if(cd)
		cd_to_apply = cd
	if(override)
		howner.remove_status_effect(/datum/status_effect/debuff/specialcd)
		howner.apply_status_effect(/datum/status_effect/debuff/specialcd, cd_to_apply)
		return
	howner.apply_status_effect(/datum/status_effect/debuff/specialcd, cd_to_apply)

///A proc that attempts to deal damage to the target, simple mob or carbon. 
///Does /not/ crit. Respects armor, but CAN pen unless "no_pen" is set to TRUE. Each Special can have its own way of scaling damage.
///Targets with no armor will always take damage, even if no_pen is set.
///!This proc is inherently tied to iparent as a rogueweapon type! 
///!Do NOT use this for generic "magic" type of damage or if it's called from an obj like a trap!
/datum/special_intent/proc/apply_generic_weapon_damage(mob/living/target, dam, d_type, zone, bclass, no_pen = FALSE, full_pen = FALSE)
	if(!istype(iparent, /obj/item/rogueweapon) && !istype(iparent, /obj/item/gun/ballistic/revolver/rune/twilight_runelock/rifle/bayonet)) // 自定义修改：允许刺刀步枪横扫按武器伤害结算。
		return
	var/obj/item/W = iparent // 自定义修改：两类武器共用物品的伤害和命中属性。
	var/msg = "<font color = '#c2663c'>[name]击中了[target]！"
	if(ishuman(target))
		var/mob/living/carbon/human/HT = target
		var/obj/item/bodypart/affecting = HT.get_bodypart(zone)
		HT.got_attacked_effects(W, howner)
		var/armor_block = HT.run_armor_check(zone, d_type, 0, damage = dam, used_weapon = W, armor_penetration = (no_pen ? PEN_NONE : 0))
		if(full_pen)
			armor_block = 0		//You block NOTHING, sir!
		if(HT.apply_damage(dam, W.damtype, affecting, armor_block))
			affecting.bodypart_attacked_by(bclass, dam, howner, armor = armor_block, crit_message = TRUE, weapon = W)
			msg += "<b> 这一击伤及血肉！</b>"
			playsound(HT, pick(W.hitsound), 80, TRUE)
	else
		target.attacked_by(W, howner)
	msg += "</font>"
	howner?.visible_message(msg)


//A subtype that creates a grid for us so we don't have to painstakingly define it tile by tile.
//Consequently, however, it does NOT support custom timers and will only work with the default delay var.
//If you want a pattern with multiple rectangles you'll either have to deploy multiples of these, or use a custom, tile-by-tile one.
/datum/special_intent/rectangle
	name = "base type of a rectangle preset"
	desc = "do not use me, use my children"
	tile_coordinates = list()
	use_clickloc = TRUE
	respect_adjacency = FALSE
	var/rect_width	//In tiles, width will count as the X axis
	var/rect_height	//Y axis. The grid will try to be centered around the origin, which would be the caster by default. Best mileage with use_clickloc.

//Complete override.
/datum/special_intent/rectangle/_create_grid()
	affected_turfs[delay] = create_rectangle()

///We try to make a grid using the width / height and the built-in DM block() proc.
/datum/special_intent/rectangle/proc/create_rectangle()
	var/list/newtiles = list()
	var/turf/origin = use_clickloc ? click_loc : (get_step(get_turf(howner), howner.dir))	//Origin is either target or 1 step in the dir of howner.

	var/x_lower = (origin.x - floor(rect_width / 2))
	var/x_upper = (origin.x + floor(rect_width / 2)) + (rect_width % 2 == 0 ? -1 : 0)	//We subtract 1 row / column from the block if it's even to keep it accurate.
	var/y_lower = (origin.y - floor(rect_height / 2))
	var/y_upper = (origin.y + floor(rect_height / 2)) + (rect_height % 2 == 0 ? -1 : 0)

	var/turf/block_lower = locate(x_lower, y_lower, origin.z)
	var/turf/block_upper = locate(x_upper, y_upper, origin.z)
	if(isnull(block_lower) || isnull(block_upper))
		CRASH("Rectangle Special was called with invalid corner turfs. Potentially used near the map's edge?")
	newtiles = block(block_lower, block_upper)
	return newtiles

/*
/datum/special_intent/rectangle/example_rect
	name = "Rectangle Example"
	desc = "You can attach this to a weapon to see what it looks like. Do not use for real."
	tile_coordinates = list()	//Kept blank on purpose, we make our own!
	
	rect_width = 5
	rect_height = 4

	use_clickloc = TRUE
	respect_adjacency = FALSE
	respect_dir = FALSE
	pre_icon_state = "chronofield"
	post_icon_state = "at_shield2"
	sfx_post_delay = 'sound/magic/repulse.ogg'
	delay = 1 SECONDS
	cooldown = 2 SECONDS 
*/

/*

*******************
SPECIALS START HERE
*******************

*/

/datum/special_intent/side_sweep
	name = "扰敌横扫"
	desc = "向惯用手一侧挥击以扰乱敌人，使被击中的目标短暂露出破绽。"
	tile_coordinates = list(list(0,0), list(1,0), list(1,-1))	//L shape that hugs our -right- flank.
	post_icon_state = "sweep_fx"
	pre_icon_state = "trap"
	sfx_post_delay = 'sound/combat/sidesweep_hit.ogg'
	delay = 0.6 SECONDS
	cooldown = 17 SECONDS
	stamcost = 25
	var/eff_dur = 5 SECONDS
	var/dam = 20
	var/t_zone

/datum/special_intent/side_sweep/process_attack()
	tile_coordinates = list()
	t_zone = null
	if(howner.used_hand == 1)	//We invert it if it's the left arm.
		tile_coordinates += list(list(0,0), list(-1,0), list(-1,-1))
	else
		tile_coordinates += list(list(0,0), list(1,0), list(1,-1))	//Initial() doesn't work with lists so we copy paste the original
	var/statmod = max(howner.STASTR, howner.STASPD, howner.STAPER)	//It's a versatile weapon, so the scaling is versatile, too
	if(iparent)
		var/obj/item/rogueweapon/W = iparent
		dam = W.force * (statmod / 10)
	if(howner.zone_selected != BODY_ZONE_CHEST)
		if(check_zone(howner.zone_selected) != howner.zone_selected || howner.STAPER < 11)
			if(prob(33))
				t_zone = howner.zone_selected
		else
			t_zone = howner.zone_selected
	if(!t_zone)
		t_zone = BODY_ZONE_CHEST
	. = ..()

/datum/special_intent/side_sweep/apply_hit(turf/T)
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
			if(L.mobility_flags & MOBILITY_STAND)
				var/obj/item/rogueweapon/W = iparent
				apply_generic_weapon_damage(L, dam, W.d_type, t_zone, bclass = BCLASS_CUT)
				L.apply_status_effect(/datum/status_effect/debuff/exposed, eff_dur)
	..()

/datum/special_intent/shin_swipe
	name = "胫部突刺"
	desc = "探身快速攻击敌人的腿部，命中后使对手减速。"
	tile_coordinates = list(list(0,0), list(1,0), list(-1,0))
	post_icon_state = "sweep_fx"
	pre_icon_state = "trap"
	sfx_post_delay = 'sound/combat/shin_swipe.ogg'
	delay = 0.5 SECONDS
	cooldown = 20 SECONDS
	stamcost = 15
	var/eff_dur = 5	//We do NOT want to use SECONDS macro here.
	var/dam

/datum/special_intent/shin_swipe/process_attack()
	var/obj/item/rogueweapon/W = iparent
	dam = W.force_dynamic * max((1 + (((howner.STASPD - 10) + (howner.STAPER - 10)) / 10)), 0.1)
	. = ..()

/datum/special_intent/shin_swipe/apply_hit(turf/T)	//This is applied PER tile, so we don't need to do a big check.
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
			L.Slowdown(eff_dur)
			L.apply_status_effect(/datum/status_effect/debuff/hobbled)	//-2 SPD for 8 seconds
			if(L.mobility_flags & MOBILITY_STAND)
				apply_generic_weapon_damage(L, dam, "stab", pick(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG), bclass = BCLASS_CUT)
			L.apply_status_effect(/datum/status_effect/debuff/vulnerable, 3 SECONDS)
	..()

/datum/special_intent/piercing_lunge
	name = "破甲突刺"
	desc = "探身瞄准胸口发动攻击，穿透敌人的护甲，使其喘不过气。"
	tile_coordinates = list(list(0,0), list(0,1))
	post_icon_state = "stab"
	pre_icon_state = "trap"
	sfx_post_delay = 'sound/combat/parry/bladed/bladedsmall (3).ogg'
	delay = 0.5 SECONDS
	cooldown = 25 SECONDS
	stamcost = 20
	var/dam

/datum/special_intent/piercing_lunge/process_attack()
	var/obj/item/rogueweapon/W = iparent
	dam = W.force_dynamic * max((1 + (((howner.STASPD - 10) + (howner.STAPER - 10)) / 10)), 0.1)
	. = ..()

/datum/special_intent/piercing_lunge/apply_hit(turf/T)
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
			L.stamina_add(30)	//Drains ~20 stamina from target; attrition warfare.
			if(L.mobility_flags & MOBILITY_STAND)
				apply_generic_weapon_damage(L, dam, "stab", BODY_ZONE_CHEST, bclass = BCLASS_STAB, full_pen = TRUE)	//Ignores armor, applies a stab wound with the weapon force.
			L.apply_status_effect(/datum/status_effect/debuff/vulnerable, 3 SECONDS)
	..()

//Hard to hit, freezes you in place. Offbalances & slows the targets hit. If they're already offbalanced they get knocked down.
/datum/special_intent/ground_smash
	name = "撼地重击"
	desc = "向下猛击，掀起向前延伸数格的震波。被击中的目标会减速并失去平衡；已经失衡的目标则会被击倒。"
	tile_coordinates = list(list(0,0), list(0,1, 0.1 SECONDS), list(0,2, 0.2 SECONDS))
	post_icon_state = "kick_fx"
	pre_icon_state = "trap"
	respect_adjacency = TRUE
	delay = 0.7 SECONDS
	cooldown = 25 SECONDS
	stamcost = 25
	var/slow_dur = 5	//We do NOT want to use SECONDS macro here. Slowdown() takes in an int and turns it into seconds already.
	var/KD_dur = 2 SECONDS
	var/Offb_dur = 5 SECONDS
	var/self_immob_dur = 1.1 SECONDS
	var/dam = 200

//We play the pre-sfx here because it otherwise it gets played per tile. Sounds funky.
/datum/special_intent/ground_smash/on_create()
	. = ..()
	howner.Immobilize(self_immob_dur)
	playsound(howner, 'sound/combat/ground_smash_start.ogg', 100, TRUE)

/datum/special_intent/ground_smash/apply_hit(turf/T)
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
			//We fling the target sideways from the attacker
			var/targetdir = get_dir(L, howner)
			var/throwdir = turn(targetdir, prob(50) ? 90 : 270)
			var/dist = rand(1, 3)
			var/turf/current_turf = get_turf(L)
			var/turf/target_turf = get_ranged_target_turf(current_turf, throwdir, dist)
			L.safe_throw_at(target_turf, dist, 1, howner, force = MOVE_FORCE_EXTREMELY_STRONG)
			//We slow them down
			L.Slowdown(slow_dur)
			//We offbalance them OR knock them down if they're already offbalanced
			if(L.IsOffBalanced())
				L.Knockdown(KD_dur)
				L.drop_all_held_items()
			else
				L.OffBalance(Offb_dur)
			apply_generic_weapon_damage(L, dam, "blunt", BODY_ZONE_CHEST, bclass = BCLASS_BLUNT, no_pen = TRUE)
			L.apply_status_effect(/datum/status_effect/debuff/exposed, 2.5 SECONDS)
	var/sfx = pick('sound/combat/ground_smash1.ogg','sound/combat/ground_smash2.ogg','sound/combat/ground_smash3.ogg')
	playsound(T, sfx, 100, TRUE)
	..()


/datum/special_intent/flail_sweep
	name = "链枷环扫"
	desc = "向周围挥出一整圈，将身旁的目标推开。命中的目标越多，效果越强。"
	tile_coordinates = SPECIAL_AOE_AROUND_ORIGIN
	post_icon_state = "sweep_fx"
	pre_icon_state = "trap"
	sfx_pre_delay = 'sound/combat/flail_sweep.ogg'
	use_doafter = TRUE
	respect_adjacency = FALSE
	delay = 0.7 SECONDS
	cooldown = 25 SECONDS
	var/victim_count = 0
	var/slow_init = 2
	var/exposed_init = 3 SECONDS
	var/offbalanced_init = 1.5 SECONDS
	var/knockdown = 2 SECONDS
	var/immobilize_init = 1 SECONDS
	var/dam = 20

/datum/special_intent/flail_sweep/on_create()
	. = ..()
	victim_count = initial(victim_count)

/datum/special_intent/flail_sweep/apply_hit(turf/T)
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
			if(L.mobility_flags & MOBILITY_STAND)
				victim_count++
				addtimer(CALLBACK(src, PROC_REF(apply_effect), L), 0.1 SECONDS)	//We need to count them all up first so this is an unfortunate (& janky) requirement.
	..()																		//An alternative could be a spatial grid count from howner called once.

///This will apply the actual effect, as we need some way to count all the mobs in the zone first.
/datum/special_intent/flail_sweep/proc/apply_effect(mob/living/victim)
	var/newslow = slow_init + victim_count	//Slows take an int and applies its own logic in the Slowdown proc itself. Do NOT use SECONDS for slows.
	var/newexposed = exposed_init + (victim_count SECONDS)
	var/newoffb = offbalanced_init + (victim_count SECONDS)
	var/newimmob = immobilize_init + (victim_count SECONDS)

	var/throwtarget = get_edge_target_turf(howner, get_dir(howner, get_step_away(victim, howner)))

	apply_generic_weapon_damage(victim, dam * victim_count, "blunt", BODY_ZONE_CHEST, bclass = BCLASS_BLUNT, no_pen = TRUE)
	switch(victim_count)
		if(1)
			victim.Slowdown(newslow)
		if(2)
			victim.Slowdown(newslow)
			victim.Immobilize(newimmob)
			victim.apply_status_effect(/datum/status_effect/debuff/exposed, newexposed)
		if(3 to 5)
			victim.Slowdown(newslow)
			victim.Immobilize(newimmob)
			victim.apply_status_effect(/datum/status_effect/debuff/exposed, newexposed)
			victim.Knockdown(knockdown)
			victim.drop_all_held_items()
		if(5 to 9)
			victim.Slowdown(newslow)
			victim.Immobilize(newimmob)
			victim.apply_status_effect(/datum/status_effect/debuff/exposed, newexposed)
			victim.Knockdown(knockdown)
			victim.drop_all_held_items()
			victim.OffBalance(newoffb)
			victim.Stun(5 SECONDS)
	if(victim_count < 3)
		playsound(howner, 'sound/combat/flail_sweep_hit_minor.ogg', 100, TRUE)
	else
		playsound(howner, 'sound/combat/flail_sweep_hit_major.ogg', 100, TRUE)
	victim.safe_throw_at(throwtarget, CLAMP(1, 5, victim_count), 1, howner, force = MOVE_FORCE_EXTREMELY_STRONG)

#define AXE_SWING_GRID_DEFAULT 	list(list(-1,0), list(0,0, 0.2 SECONDS), list(1,0, 0.4 SECONDS))
#define AXE_SWING_GRID_MIRROR	list(list(-1,0, 0.4 SECONDS), list(0,0, 0.2 SECONDS), list(1,0))

/datum/special_intent/axe_swing
	name = "沉重横扫"
	desc = "从左向右挥击，使被击中的目标无法移动并露出破绽。"
	tile_coordinates = AXE_SWING_GRID_DEFAULT
	post_icon_state = "sweep_fx"
	pre_icon_state = "trap"
	use_doafter = TRUE
	respect_adjacency = FALSE
	delay = 0.5 SECONDS
	cooldown = 25 SECONDS
	stamcost = 15
	var/immob_dur = 3.5 SECONDS
	var/exposed_dur = 6 SECONDS
	var/dam

/datum/special_intent/axe_swing/_reset()
	. = ..()

/datum/special_intent/axe_swing/process_attack()
	tile_coordinates = list()
	var/obj/item/rogueweapon/W = iparent
	dam = (W.force_dynamic * (howner.STASTR / 10)) + 50
	if(howner.used_hand == 1)	//We mirror it if it's the left arm.
		tile_coordinates += AXE_SWING_GRID_MIRROR
	else
		tile_coordinates += AXE_SWING_GRID_DEFAULT //Initial() doesn't work with lists so we copy paste the original
	. = ..()

//We play the pre-sfx here because it otherwise it gets played per tile. Sounds funky.
/datum/special_intent/axe_swing/on_create()
	..()
	playsound(howner, 'sound/combat/rend_start.ogg', 100, TRUE)

/datum/special_intent/axe_swing/apply_hit(turf/T)
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
			L.Immobilize(immob_dur)
			if(L.mobility_flags & MOBILITY_STAND)
				apply_generic_weapon_damage(L, dam, "slash", pick(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG), bclass = BCLASS_CHOP)
			L.apply_status_effect(/datum/status_effect/debuff/exposed, exposed_dur)
	var/sfx = pick('sound/combat/sp_axe_swing1.ogg','sound/combat/sp_axe_swing2.ogg','sound/combat/sp_axe_swing3.ogg')
	playsound(T, sfx, 100, TRUE)
	..()

#undef AXE_SWING_GRID_DEFAULT
#undef AXE_SWING_GRID_MIRROR

/datum/special_intent/whip_coil
	name = "鞭索缠足"
	desc = "远距离挥鞭缠住目标的脚踝，使其无法移动。"
	tile_coordinates = list(list(0,0))	//Just one tile exactly where our cursor is.
	post_icon_state = "strike"
	pre_icon_state = "trap"
	sfx_pre_delay = 'sound/combat/sp_whip_start.ogg'
	respect_adjacency = FALSE
	use_clickloc = TRUE
	delay = 0.4 SECONDS
	cooldown = 15 SECONDS
	range = 4
	stamcost = 20	//Stamina cost
	var/immob_dur = 3.5 SECONDS
	var/dam = 30

/datum/special_intent/whip_coil/apply_hit(turf/T)
	var/whiffed = TRUE
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
			L.Immobilize(immob_dur)
			apply_generic_weapon_damage(L, dam, "slash", pick(BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_PRECISE_R_FOOT), bclass = BCLASS_LASHING)
			L.apply_status_effect(/datum/status_effect/debuff/vulnerable, 2 SECONDS)
			whiffed = FALSE
	if(!whiffed)
		playsound(T, 'sound/combat/sp_whip_hit.ogg', 100, TRUE)
	else
		playsound(T, 'sound/combat/sp_whip_whiff.ogg', 100, TRUE)
	..()

#define GAREN_WAVE1 0.7 SECONDS
#define GAREN_WAVE2 1.4 SECONDS

/datum/special_intent/limbguard
	name = "部位防护"
	desc = "举起盾牌保护一个身体部位，挡开来袭的投射物，并使攻击该处的敌人受到严重惩罚。 \n\
		维持期间无法恢复体力。跳跃、踢击，或继续持着同一面盾牌再次按中键，均可取消。"
	respect_adjacency = FALSE
	cooldown = 30 SECONDS
	stamcost = 30


//apply_cost is called before anything else, so it works here for the toggle checks, but it's kind of a bad example -- don't do this.
/datum/special_intent/limbguard/apply_cost(mob/living/L)
	if(L.has_status_effect(/datum/status_effect/buff/clash) || L.toggle_timer > world.time)
		return FALSE
	var/datum/status_effect/buff/clash/limbguard/lg = L.has_status_effect(/datum/status_effect/buff/clash/limbguard)
	if(lg)
		lg.remove_self()
		return FALSE
	return ..()

//Complete override because the majority of the code is handled on the status effect.
/datum/special_intent/limbguard/process_attack()
	SHOULD_CALL_PARENT(FALSE)
	howner.apply_status_effect(/datum/status_effect/buff/clash/limbguard, check_zone(howner.zone_selected))
	howner.toggle_timer = world.time + howner.toggle_delay

//datum/status_effect/buff/clash/limbguard

/datum/special_intent/greatsword_swing
	name = "巨剑环扫"
	desc = "挥动巨剑横扫周身，划出审判之环。"
	tile_coordinates = list(
		list(0,0), list(1,0), list(1,-1),list(1,-2),list(0,-2),list(-1,-2),list(-1,-1),list(-1,0),\
		list(0,1, GAREN_WAVE1), list(1,1, GAREN_WAVE1), list(-1,1, GAREN_WAVE1),list(1,-3, GAREN_WAVE1),list(0,-3, GAREN_WAVE1),list(-1,-3, GAREN_WAVE1),list(-2,0, GAREN_WAVE1),list(-2,-1, GAREN_WAVE1),list(-2,-2, GAREN_WAVE1),list(2,0, GAREN_WAVE1),list(2,-1, GAREN_WAVE1),list(2,-2, GAREN_WAVE1),\
		list(0,0, GAREN_WAVE2), list(1,0, GAREN_WAVE2), list(1,-1, GAREN_WAVE2),list(1,-2, GAREN_WAVE2),list(0,-2, GAREN_WAVE2),list(-1,-2, GAREN_WAVE2),list(-1,-1, GAREN_WAVE2),list(-1,0, GAREN_WAVE2)
		)
	post_icon_state = "sweep_fx"
	pre_icon_state = "fx_trap_long"
	sfx_pre_delay = 'sound/combat/rend_hit.ogg'
	respect_adjacency = FALSE
	respect_dir = TRUE
	delay = 0.7 SECONDS
	cooldown = 30 SECONDS
	stamcost = 25	//Stamina cost
	var/dam = 60
	var/slow_dur = 2
	var/hitcount = 0
	var/self_debuffed = FALSE
	var/self_immob = 2.2 SECONDS
	var/self_clickcd = 2.1 SECONDS
	var/self_vuln = 2.3 SECONDS

/datum/special_intent/greatsword_swing/_reset()
	hitcount = initial(hitcount)
	self_debuffed = initial(self_debuffed)
	. = ..()

//It's a bad idea to hook into _process_grid, but this is a ghetto way to check which "wave" we are at.
//As process grid is called for every set of tiles.
/datum/special_intent/greatsword_swing/_process_grid(list/turfs, newdelay)
	if(!self_debuffed)
		howner.Immobilize(self_immob) //we're committing
		howner.apply_status_effect(/datum/status_effect/debuff/vulnerable, self_vuln)
		howner.apply_status_effect(/datum/status_effect/debuff/clickcd, self_clickcd)
		self_debuffed = TRUE
	hitcount++
	. = ..()

/datum/special_intent/greatsword_swing/post_delay(list/turfs)
	. = ..()
	playsound(howner, 'sound/combat/wooshes/bladed/wooshlarge (3).ogg', 100, TRUE)

/datum/special_intent/greatsword_swing/apply_hit(turf/T)
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
			L.Slowdown(slow_dur)
			if(L.mobility_flags & MOBILITY_STAND)
				var/hitdmg = dam
				switch(hitcount)
					if(2)
						hitdmg *= 1.5
					if(3)
						hitdmg *= 2
				apply_generic_weapon_damage(L, hitdmg, "slash", BODY_ZONE_CHEST, bclass = BCLASS_CUT)
				if(hitcount == 3)	//Last hit deals a bit of extra damage to integrity only. Facetanking it is highly discouraged!
					apply_generic_weapon_damage(L, (dam * 0.8), "slash", BODY_ZONE_CHEST, bclass = BCLASS_CUT, no_pen = TRUE)
			var/sfx = 'sound/combat/sp_gsword_hit.ogg'
			playsound(T, sfx, 100, TRUE)
	..()

#undef GAREN_WAVE1
#undef GAREN_WAVE2

#define FLAIL_WAVE1 0.7 SECONDS
#define FLAIL_WAVE2 1.4 SECONDS

/datum/special_intent/greatflail_swing
	name = "巨型链枷环扫"
	desc = "挥动巨型链枷横扫周身，划出审判之环。"
	tile_coordinates = list(
		list(0,0), list(1,0), list(1,-1),list(1,-2),list(0,-2),list(-1,-2),list(-1,-1),list(-1,0),\
		list(0,1, FLAIL_WAVE1), list(1,1, FLAIL_WAVE1), list(-1,1, FLAIL_WAVE1),list(1,-3, FLAIL_WAVE1),list(0,-3, FLAIL_WAVE1),list(-1,-3, FLAIL_WAVE1),list(-2,0, FLAIL_WAVE1),list(-2,-1, FLAIL_WAVE1),list(-2,-2, FLAIL_WAVE1),list(2,0, FLAIL_WAVE1),list(2,-1, FLAIL_WAVE1),list(2,-2, FLAIL_WAVE1),\
		list(0,0, FLAIL_WAVE2), list(1,0, FLAIL_WAVE2), list(1,-1, FLAIL_WAVE2),list(1,-2, FLAIL_WAVE2),list(0,-2, FLAIL_WAVE2),list(-1,-2, FLAIL_WAVE2),list(-1,-1, FLAIL_WAVE2),list(-1,0, FLAIL_WAVE2)
		)
	post_icon_state = "sweep_fx"
	pre_icon_state = "fx_trap_long"
	sfx_pre_delay = 'sound/combat/flail_sweep.ogg'
	respect_adjacency = FALSE
	respect_dir = TRUE
	delay = 0.7 SECONDS
	cooldown = 30 SECONDS
	stamcost = 25	//Stamina cost
	var/dam = 60
	var/slow_dur = 2
	var/hitcount = 0
	var/self_debuffed = FALSE
	var/self_immob = 2.2 SECONDS
	var/self_clickcd = 2.1 SECONDS
	var/self_vuln = 2.3 SECONDS
	var/list/mob/living/wave_victims = list()
	var/exposed_init = 3 SECONDS
	var/offbalanced_init = 1.5 SECONDS
	var/knockdown = 2 SECONDS
	var/immobilize_init = 1 SECONDS

/datum/special_intent/greatflail_swing/_reset()
	hitcount = initial(hitcount)
	self_debuffed = initial(self_debuffed)
	wave_victims.Cut()
	. = ..()

//It's a bad idea to hook into _process_grid, but this is a ghetto way to check which "wave" we are at.
//As process grid is called for every set of tiles.
/datum/special_intent/greatflail_swing/_process_grid(list/turfs, newdelay)
	if(!self_debuffed)
		howner.Immobilize(self_immob) //we're committing
		howner.apply_status_effect(/datum/status_effect/debuff/vulnerable, self_vuln)
		howner.apply_status_effect(/datum/status_effect/debuff/clickcd, self_clickcd)
		self_debuffed = TRUE
	hitcount++
	. = ..()


/datum/special_intent/greatflail_swing/post_delay(list/turfs)
	wave_victims.Cut()
	. = ..()
	var/list/mob/living/victims = wave_victims.Copy()
	wave_victims.Cut()
	var/victim_count = length(victims)
	var/effect_count = min(victim_count, 9)

	for(var/mob/living/victim as anything in victims)
		apply_sweep_effects(victim, effect_count)

	playsound(howner, 'sound/combat/wooshes/bladed/wooshlarge (3).ogg', 100, TRUE)

/datum/special_intent/greatflail_swing/apply_hit(turf/T)
	for(var/mob/living/victim in get_hearers_in_view(0, T))
		if(victim == howner)
			continue
		victim.Slowdown(slow_dur)
		if(!(victim.mobility_flags & MOBILITY_STAND))
			continue
		wave_victims |= victim
		var/hitdmg = dam
		switch(hitcount)
			if(2)
				hitdmg *= 1.5
			if(3)
				hitdmg *= 2
		apply_generic_weapon_damage(
			victim,
			hitdmg,
			"blunt",
			BODY_ZONE_CHEST,
			bclass = BCLASS_BLUNT,
		)

		if(hitcount == 3)
			apply_generic_weapon_damage(
				victim,
				dam * 0.8,
				"blunt",
				BODY_ZONE_CHEST,
				bclass = BCLASS_BLUNT,
				no_pen = TRUE,
			)
		playsound(T, 'sound/combat/flail_sweep_hit_major.ogg', 100, TRUE)
	..()

/datum/special_intent/greatflail_swing/proc/apply_sweep_effects(
	mob/living/victim,
	effect_count,
	)
	if(QDELETED(victim) || QDELETED(howner) || effect_count <= 0)
		return
	var/newslow = slow_dur + effect_count
	var/newexposed = exposed_init + (effect_count SECONDS)
	var/newoffb = offbalanced_init + (effect_count SECONDS)
	var/newimmob = immobilize_init + (effect_count SECONDS)
	victim.Slowdown(newslow)
	if(effect_count >= 2)
		victim.Immobilize(newimmob)
		victim.apply_status_effect(
			/datum/status_effect/debuff/exposed,
			newexposed,
		)
	if(effect_count >= 3)
		victim.Knockdown(knockdown)
	if(effect_count >= 5)
		victim.OffBalance(newoffb)
		victim.Stun(5 SECONDS)
	var/turf/throwtarget = get_edge_target_turf(
		howner,
		get_dir(howner, get_step_away(victim, howner)),
	)
	if(throwtarget)
		victim.safe_throw_at(
			throwtarget,
			CLAMP(effect_count, 1, 5),
			1,
			howner,
			force = MOVE_FORCE_EXTREMELY_STRONG,
		)

#undef FLAIL_WAVE1
#undef FLAIL_WAVE2


/datum/special_intent/upper_cut // 1x1 combo finisher, exposed targets get knocked down and take alot of damage, others take low damage.
	name = "上挑重击"
	desc = "蓄力向前发动猛烈的上挑攻击。露出破绽的目标会受到重创，被击倒并向后击飞；否则只会被略微击退。"
	tile_coordinates = list(list(0,0))
	post_icon_state = "kick_fx"
	pre_icon_state = "trap"
	respect_adjacency = TRUE
	delay = 1.2 SECONDS
	cooldown = 30 SECONDS
	stamcost = 25
	var/KD_dur = 1 SECONDS
	var/self_immob_dur = 1.5 SECONDS
	var/dam = 50
	var/pixel_z
	var/prev_pixel_z
	var/prev_transform
	var/transform


/datum/special_intent/upper_cut/on_create()
	. = ..()
	
	howner.OffBalance(self_immob_dur)
	howner.Immobilize(self_immob_dur)
	animate(howner, pixel_z = pixel_z - 4, time = 3) // windup
	dam = initial(dam)
	playsound(howner, 'sound/combat/ground_smash_start.ogg', 100, TRUE)

/datum/special_intent/upper_cut/apply_hit(turf/T)

	animate(howner, pixel_z = pixel_z + 12, time = 2) //shoryuken
	animate(pixel_z = prev_pixel_z, transform = turn(transform, pick(-12, 0, 12)), time=2)
	animate(transform = prev_transform, time = 0)

	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
		
			var/throwtarget = get_edge_target_turf(howner, get_dir(howner, get_step_away(L, howner)))
			var/throwdist = 1
			var/target_zone = BODY_ZONE_CHEST

			if(L.has_status_effect(/datum/status_effect/debuff/exposed) || L.has_status_effect(/datum/status_effect/debuff/vulnerable)) // big damage and a knockdown if they exposed / vuln.
				L.Knockdown(KD_dur)
				throwdist = rand(2,4)
				dam = 200 // big damage
				target_zone = BODY_ZONE_HEAD
				playsound(howner, 'sound/combat/tf2crit.ogg', 100, TRUE)

			apply_generic_weapon_damage(L, dam, "blunt", target_zone, bclass = BCLASS_BLUNT, no_pen = TRUE)
			L.safe_throw_at(throwtarget, throwdist, 1, howner, force = MOVE_FORCE_EXTREMELY_STRONG) // small pushback and 50 damage on non exposed
			
			playsound(howner, 'sound/combat/hits/punch/punch_hard (2).ogg', 100, TRUE)
			L.remove_status_effect(/datum/status_effect/debuff/exposed)
			L.remove_status_effect(/datum/status_effect/debuff/vulnerable)
	..()


/datum/special_intent/polearm_backstep
	name = "后撤步"
	desc = "用于迅速拉开距离的防守招式，将追击者推开，使其减速并露出破绽。"
	tile_coordinates = list(
		list(0,-1), list(1,-1), list(-1,-1)
		)
	post_icon_state = "sweep_fx"
	pre_icon_state = "fx_trap_long"
	sfx_post_delay = 'sound/combat/rend_hit.ogg'
	sfx_pre_delay = 'sound/combat/polearm_woosh.ogg'
	respect_adjacency = FALSE
	respect_dir = TRUE
	delay = 0.5 SECONDS
	cooldown = 15 SECONDS
	stamcost = 15	//Stamina cost
	var/dam = 30
	var/slow_dur = 5
	var/min_dist = 3
	var/backstep_dist = 1
	var/push_dist = 1
	var/pushdir

/datum/special_intent/polearm_backstep/process_attack()
	. = ..()
	var/throwtarget = get_edge_target_turf(howner, get_dir(howner, get_step_away(howner, get_step(get_turf(howner), howner.dir))))
	pushdir = howner.dir
	howner.safe_throw_at(throwtarget, backstep_dist, 1, howner, force = MOVE_FORCE_EXTREMELY_STRONG)

/datum/special_intent/polearm_backstep/apply_hit(turf/T)
	. = ..()
	if(get_dist(howner, T) <= min_dist)
		for(var/mob/living/L in get_hearers_in_view(0, T))
			if(L != howner)
				L.Slowdown(slow_dur)
				var/throwtarget = get_edge_target_turf(howner, pushdir)
				apply_generic_weapon_damage(L, dam, "blunt", BODY_ZONE_CHEST, bclass = BCLASS_BLUNT, no_pen = TRUE)
				L.apply_status_effect(/datum/status_effect/debuff/exposed, 3 SECONDS)
				L.safe_throw_at(throwtarget, push_dist, 1, howner, force = MOVE_FORCE_EXTREMELY_STRONG)

// Martyr special intents from AP - IronDragoon
#define MARTYR_WAVE2_DELAY 3 SECONDS

/datum/special_intent/martyr_volcano_slam
	name = "熔火撼地"
	desc = "殉道者猛击前方地面，留下一片焦土，点燃波及的所有目标。冲击掀起地面的碎石，砸向仍然站立的敌人。"
	tile_coordinates = list(
		list(-1,0), list(0,0), list(1,0),
		list(-1,1), list(0,1), list(1,1),
		list(-1,2), list(0,2), list(1,2),
		list(-1,0, MARTYR_WAVE2_DELAY), list(0,0, MARTYR_WAVE2_DELAY), list(1,0, MARTYR_WAVE2_DELAY),
		list(-1,1, MARTYR_WAVE2_DELAY), list(0,1, MARTYR_WAVE2_DELAY), list(1,1, MARTYR_WAVE2_DELAY),
		list(-1,2, MARTYR_WAVE2_DELAY), list(0,2, MARTYR_WAVE2_DELAY), list(1,2, MARTYR_WAVE2_DELAY)
	)
	use_clickloc = FALSE
	respect_adjacency = TRUE
	respect_dir = TRUE
	delay = 1.2 SECONDS
	fade_delay = 1 SECONDS
	pre_icon_state = "trap"
	post_icon_state = "strike"
	sfx_pre_delay = 'sound/combat/ground_smash_start.ogg'
	sfx_post_delay = 'sound/combat/ground_smash1.ogg'
	cooldown = 60 SECONDS
	stamcost = 25
	var/slow_dur = 4
	var/fire_stacks = 5
	var/self_immob_dur = 1 SECONDS 
	var/dam = 0

/datum/special_intent/martyr_volcano_slam/process_attack()
	var/obj/item/rogueweapon/W = iparent
	dam = W.force_dynamic * max((howner.STASTR / 10 + howner.STAPER / 10), 1)  / 1.5
	. = ..()

/datum/special_intent/martyr_volcano_slam/on_create()
	. = ..()
	howner.Immobilize(self_immob_dur)
	to_chat(howner, span_warning("我以火山喷发般的怒火猛击地面！"))

/datum/special_intent/martyr_volcano_slam/apply_hit(turf/T)

	new /obj/effect/temp_visual/lavastaff(T)

	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
			L.Slowdown(slow_dur)
			L.adjust_fire_stacks(fire_stacks)
			L.ignite_mob()
			if(L.mobility_flags & MOBILITY_STAND)
				apply_generic_weapon_damage(L, dam, "fire", BODY_ZONE_CHEST, bclass = BCLASS_BLUNT)

	var/sfx = pick('sound/combat/ground_smash1.ogg','sound/combat/ground_smash2.ogg','sound/combat/ground_smash3.ogg')
	playsound(T, sfx, 100, TRUE)
	..()

#undef MARTYR_WAVE2_DELAY

#define MARTYR_SWIPE_WAVE2_DELAY 1 SECONDS

/datum/special_intent/martyr_blazing_sweep
	name = "烈焰战斧横扫"
	desc = "朝前方猛烈挥斧两次，攻击以半圆形向前扩散，点燃异端。"
	tile_coordinates = list(
		list(-1,-1), list(1,-1), list(-1,0), list(0,0), list(1,0),
		list(-2,-1, MARTYR_SWIPE_WAVE2_DELAY), list(-2,0, MARTYR_SWIPE_WAVE2_DELAY), list(-1,1, MARTYR_SWIPE_WAVE2_DELAY),
		list(0,1, MARTYR_SWIPE_WAVE2_DELAY), list(1,1, MARTYR_SWIPE_WAVE2_DELAY), list(2,0, MARTYR_SWIPE_WAVE2_DELAY), list(2,-1, MARTYR_SWIPE_WAVE2_DELAY)
	)
	use_clickloc = FALSE
	respect_adjacency = TRUE
	respect_dir = TRUE
	delay = 0.7 SECONDS
	fade_delay = 0.5 SECONDS
	pre_icon_state = "trap"
	post_icon_state = "sweep_fx"
	sfx_pre_delay = 'sound/combat/wooshes/bladed/wooshlarge (1).ogg'
	sfx_post_delay = 'sound/combat/sp_axe_swing1.ogg'
	cooldown = 50 SECONDS
	stamcost = 25
	var/fire_stacks = 4 
	var/self_immob_dur = 1 SECONDS
	var/dam = 0

/datum/special_intent/martyr_blazing_sweep/process_attack()
	var/obj/item/rogueweapon/W = iparent
	dam = W.force_dynamic * max((howner.STASTR / 10 + howner.STAPER / 10), 1)
	. = ..()

/datum/special_intent/martyr_blazing_sweep/on_create()
	. = ..()
	howner.Immobilize(self_immob_dur)
	to_chat(howner, span_warning("我挥动殉道者之斧，接连扫出两道猛烈的烈焰！"))

/datum/special_intent/martyr_blazing_sweep/apply_hit(turf/T)
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
			L.adjust_fire_stacks(fire_stacks)
			L.ignite_mob()
			if(L.mobility_flags & MOBILITY_STAND)
				apply_generic_weapon_damage(L, dam, "fire", BODY_ZONE_CHEST, bclass = BCLASS_CHOP)

	playsound(T, sfx_post_delay, 100, TRUE)
	..()

#undef MARTYR_SWIPE_WAVE2_DELAY

#define SWORD_SWEEP_WAVE2_DELAY 1.5 SECONDS

/datum/special_intent/martyr_blazing_sweep_sword
	name = "烈焰长剑环扫"
	desc = "接连发动两次猛烈的环形挥击，造成火焰伤害，粉碎胆敢包围殉道者的愚徒。"
	tile_coordinates = list(

		list(-1,0), list(0,0), list(1,0),
		list(-1,-1),				list(1,-1),
		list(-1,-2), list(0,-2), list(1,-2),

		list(-1,0, SWORD_SWEEP_WAVE2_DELAY), list(0,0, SWORD_SWEEP_WAVE2_DELAY), list(1,0, SWORD_SWEEP_WAVE2_DELAY),
		list(-1,-1, SWORD_SWEEP_WAVE2_DELAY),				list(1,-1, SWORD_SWEEP_WAVE2_DELAY),
		list(-1,-2, SWORD_SWEEP_WAVE2_DELAY), list(0,-2, SWORD_SWEEP_WAVE2_DELAY), list(1,-2, SWORD_SWEEP_WAVE2_DELAY)

	)
	use_clickloc = FALSE
	respect_adjacency = TRUE
	respect_dir = TRUE
	delay = 0.7 SECONDS
	fade_delay = 0.5 SECONDS
	pre_icon_state = "trap"
	post_icon_state = "sweep_fx"
	sfx_pre_delay = 'sound/combat/wooshes/bladed/wooshlarge (1).ogg'
	sfx_post_delay = 'sound/combat/sidesweep_hit.ogg'
	cooldown = 50 SECONDS
	stamcost = 25
	custom_skill = null
	var/fire_stacks = 4
	var/self_immob_dur = 2 SECONDS
	var/dam = 0

/datum/special_intent/martyr_blazing_sweep_sword/process_attack()
	var/obj/item/rogueweapon/W = iparent
	dam = W.force_dynamic * max((howner.STASTR / 10 + howner.STAPER / 10), 1)
	. = ..()

/datum/special_intent/martyr_blazing_sweep_sword/on_create()
	. = ..()
	howner.Immobilize(self_immob_dur)
	to_chat(howner, span_warning("我挥剑横扫周身，接连掀起两道猛烈的烈焰！"))

/datum/special_intent/martyr_blazing_sweep_sword/apply_hit(turf/T, delay = 0)
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
			L.adjust_fire_stacks(fire_stacks)
			L.ignite_mob()
			if(L.mobility_flags & MOBILITY_STAND)
				apply_generic_weapon_damage(L, dam, "fire", BODY_ZONE_CHEST, bclass = BCLASS_CUT)

	playsound(T, sfx_post_delay, 100, TRUE)
	..()

#undef SWORD_SWEEP_WAVE2_DELAY

/datum/special_intent/martyr_blazing_trident
	name = "烈焰三叉戟突刺"
	desc = "挥动三叉戟向前猛刺，从戟尖释放弧形烈焰，汇成十神圣十字，焚烧前方的异端。"
	tile_coordinates = list(

						list(0,0),
			list(-1,1), list(0,1), list(1,1),
	list(-2,2),			list(0,2),			list(2,2),
			list(-1,3),	list(0,3),	list(1,3),
						list(0,4)
	)
	use_clickloc = FALSE
	respect_adjacency = TRUE
	respect_dir = TRUE
	delay = 0.7 SECONDS
	fade_delay = 0.5 SECONDS
	pre_icon_state = "trap"
	post_icon_state = "sweep_fx"
	sfx_pre_delay = 'sound/combat/wooshes/bladed/wooshlarge (1).ogg'
	sfx_post_delay = 'sound/combat/sidesweep_hit.ogg'
	cooldown = 30 SECONDS
	stamcost = 25
	custom_skill = null
	var/fire_stacks = 4
	var/self_immob_dur = 0.5 SECONDS
	var/dam = 0

/datum/special_intent/martyr_blazing_trident/process_attack()
	var/obj/item/rogueweapon/W = iparent
	dam = W.force_dynamic * max((howner.STASTR / 10 + howner.STAPER / 10), 1)
	. = ..()

/datum/special_intent/martyr_blazing_trident/on_create()
	. = ..()
	howner.Immobilize(self_immob_dur)
	to_chat(howner, span_warning("我向前刺出三叉戟，释放其中积蓄的力量！"))

/datum/special_intent/martyr_blazing_trident/apply_hit(turf/T, delay = 0)
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
			L.adjust_fire_stacks(fire_stacks)
			L.ignite_mob()
			if(L.mobility_flags & MOBILITY_STAND)
				apply_generic_weapon_damage(L, dam, "fire", BODY_ZONE_CHEST, bclass = BCLASS_STAB)

	playsound(T, sfx_post_delay, 100, TRUE)
	..()

/obj/effect/temp_visual/dendor_vines_begin
	icon = 'icons/effects/effects.dmi'
	icon_state = "vines_begin"
	layer = BELOW_MOB_LAYER
	duration = 1.5 SECONDS
	alpha = 255
	pixel_y = 0

/obj/effect/temp_visual/dendor_vines_mid
	icon = 'icons/effects/effects.dmi'
	icon_state = "vines_mid"
	layer = ABOVE_MOB_LAYER
	duration = 7 SECONDS
	alpha = 255
	pixel_y = 0

/obj/effect/temp_visual/dendor_vines_end
	icon = 'icons/effects/effects.dmi'
	icon_state = "vines_end"
	layer = ABOVE_MOB_LAYER
	duration = 0.3 SECONDS
	alpha = 255
	pixel_y = 0

/datum/special_intent/martyr_dendor_vine_reap
	name = "登多尔藤蔓收割"
	desc = "你在身前挥动镰刀，登多尔的藤蔓随即破土而出。它们缠住受害者的双腿，将其牢牢束缚在原地片刻。"
	tile_coordinates = list(
		list(-1,0), list(0,0), list(1,0),
		list(-2,1), list(-1,1), list(0,1), list(1,1), list(2,1)
	)

	use_clickloc = FALSE
	respect_adjacency = TRUE
	respect_dir = TRUE

	delay = 0.5 SECONDS
	fade_delay = 0.4 SECONDS

	pre_icon_state = "trap"
	post_icon_state = "sweep_fx"

	sfx_pre_delay = 'sound/combat/parry/bladed/bladedsmall (3).ogg'
	sfx_post_delay = 'sound/misc/vines.ogg'

	cooldown = 45 SECONDS
	stamcost = 25

	var/base_dam = 0
	var/constrict_dam = 0
	var/list/entangled_targets = list()

	var/self_commit = 0.7 SECONDS

	var/vine_begin_delay = 1.5 SECONDS
	var/vine_mid_duration = 3 SECONDS
	var/vine_end_duration = 0.3 SECONDS
	var/entangle_dur = 3.3 SECONDS

	var/exposed_dur = 3 SECONDS
	var/vulnerable_dur = 3 SECONDS

	var/list/dendor_cries = list(
		"登多尔啊，以根与藤缠住他们！",
		"让登多尔的密林自你面前拔地而起！",
		"登多尔，以森林的意志束缚他们！",
		"愿登多尔的藤蔓将你缠紧！"
	)

/datum/special_intent/martyr_dendor_vine_reap/_reset()
	entangled_targets = list()
	. = ..()

/datum/special_intent/martyr_dendor_vine_reap/process_attack()
	var/obj/item/rogueweapon/W = iparent
	var/scalemod = max(((howner.STASTR + howner.STAPER + howner.STAWIL) / 30), 1)

	base_dam = W.force_dynamic * scalemod * 0.8
	constrict_dam = W.force_dynamic * scalemod * 1.05

	. = ..()

/datum/special_intent/martyr_dendor_vine_reap/on_create()
	. = ..()
	howner.Immobilize(self_commit)
	howner.say(pick(dendor_cries))

/datum/special_intent/martyr_dendor_vine_reap/apply_hit(turf/T)
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L == howner)
			continue
		if(L in entangled_targets)
			continue

		entangled_targets += L

		if(L.mobility_flags & MOBILITY_STAND)
			apply_generic_weapon_damage(L, base_dam, "slash", BODY_ZONE_CHEST, bclass = BCLASS_CUT)

		L.apply_status_effect(/datum/status_effect/debuff/exposed, exposed_dur)

		var/turf/mark_turf = get_turf(L)
		if(mark_turf)
			new /obj/effect/temp_visual/dendor_vines_begin(mark_turf)

		L.visible_message(
			span_warning("登多尔的藤蔓在[L]脚下迅速破土而出！"),
			span_userdanger("藤蔓正在我脚下破土而出！")
		)

		addtimer(CALLBACK(src, PROC_REF(begin_entangle), L), vine_begin_delay)

	..()

/datum/special_intent/martyr_dendor_vine_reap/proc/begin_entangle(mob/living/L)
	if(!howner || QDELETED(howner))
		return
	if(!L || QDELETED(L))
		return
	if(L.stat == DEAD)
		return

	var/turf/T = get_turf(L)
	if(T)
		new /obj/effect/temp_visual/dendor_vines_mid(T)

	L.Immobilize(entangle_dur)
	L.apply_status_effect(/datum/status_effect/debuff/vulnerable, vulnerable_dur)
	L.apply_status_effect(/datum/status_effect/debuff/exposed, exposed_dur)

	if(L.mobility_flags & MOBILITY_STAND)
		apply_generic_weapon_damage(L, constrict_dam, "slash", BODY_ZONE_CHEST, bclass = BCLASS_CHOP)

	L.visible_message(
		span_danger("登多尔的藤蔓骤然缠紧[L]！"),
		span_userdanger("藤蔓猛地收紧，将我牢牢缚住！")
	)

	if(T)
		playsound(T, sfx_post_delay, 70, TRUE)

	addtimer(CALLBACK(src, PROC_REF(begin_release), L), vine_mid_duration)

/datum/special_intent/martyr_dendor_vine_reap/proc/begin_release(mob/living/L)
	if(!L || QDELETED(L))
		return
	if(L.stat == DEAD)
		return

	var/turf/T = get_turf(L)
	if(T)
		new /obj/effect/temp_visual/dendor_vines_end(T)


/* 				EXAMPLES
/datum/special_intent/another_example_cast
	name = "Expanding Rectangle Pattern"
	desc = "I'm just an example of a bigger pattern."
	tile_coordinates = list(list(0,0),list(1,0, 0.3 SECONDS),list(-1,0, 0.3 SECONDS),list(1,1, 0.3 SECONDS),list(-1,1, 0.3 SECONDS),list(1,-1, 0.3 SECONDS),list(-1,-1, 0.3 SECONDS),list(0,1, 0.3 SECONDS),list(0,-1, 0.3 SECONDS),
						list(2,0, 0.6 SECONDS),list(2,1, 0.6 SECONDS),list(2,2, 0.6 SECONDS),list(2,-1, 0.6 SECONDS),list(2,-2, 0.6 SECONDS),list(1,-2, 0.6 SECONDS),list(1,2, 0.6 SECONDS),list(0,-2, 0.6 SECONDS),list(0,2, 0.6 SECONDS),
						list(-1,-2, 0.6 SECONDS),list(-1,2, 0.6 SECONDS),list(-2,0, 0.6 SECONDS),list(-2,1, 0.6 SECONDS),list(-2,2, 0.6 SECONDS),list(-2,-1, 0.6 SECONDS),list(-2,-2, 0.6 SECONDS))
	use_clickloc = TRUE
	respect_adjacency = FALSE
	respect_dir = FALSE
	pre_icon_state = "chronofield"
	post_icon_state = "at_shield2"
	sfx_post_delay = 'sound/magic/repulse.ogg'
	delay = 1 SECONDS
	cooldown = 2 SECONDS 

Example of a fun pattern that overlaps in three waves. Use with default delay at 1 SECONDS
tile_coordinates = list(list(1,1), list(-1,1), list(-1,-1), list(1,-1),list(0,0),
					list(-1,0,WAVE_2_DELAY), list(-2,0,WAVE_2_DELAY), list(0,0,WAVE_2_DELAY), list(1,0,WAVE_2_DELAY), list(2,0,WAVE_2_DELAY),
					list(0,0,WAVE_3_DELAY),list(0,-1,WAVE_3_DELAY),list(0,-2,WAVE_3_DELAY),list(0,1,WAVE_3_DELAY),list(0,2,WAVE_3_DELAY))
*/

//Example of a sweeping line from left to right from the clicked turf. The second tile and the line will only appear after 1.1 seconds (the first delay).
//tile_coordinates = list(list(0,0), list(1,0, 1.1 SECONDS), list(2,0, 1.2 SECONDS), list(3,0,1.3 SECONDS), list(4,0,1.4 SECONDS), list(5,0,1.5 SECONDS))

#define GRAGGAR_BREAK_RANKS_WAVE2_DELAY 1 SECONDS

/datum/special_intent/graggar_break_the_ranks
	name = "破阵"
	desc = "向前方半圆形范围内挥出两记势大力沉的斧击。第二道冲击波造成双倍伤害。"
	tile_coordinates = list(
		list(-1,-1), list(1,-1), list(-1,0), list(0,0), list(1,0),
		list(-2,-1, GRAGGAR_BREAK_RANKS_WAVE2_DELAY), list(-2,0, GRAGGAR_BREAK_RANKS_WAVE2_DELAY), list(-1,1, GRAGGAR_BREAK_RANKS_WAVE2_DELAY),
		list(0,1, GRAGGAR_BREAK_RANKS_WAVE2_DELAY), list(1,1, GRAGGAR_BREAK_RANKS_WAVE2_DELAY), list(2,0, GRAGGAR_BREAK_RANKS_WAVE2_DELAY), list(2,-1, GRAGGAR_BREAK_RANKS_WAVE2_DELAY)
	)
	use_clickloc = FALSE
	respect_adjacency = TRUE
	respect_dir = TRUE
	delay = 0.7 SECONDS
	fade_delay = 0.5 SECONDS
	pre_icon_state = "trap"
	post_icon_state = "sweep_fx"
	sfx_pre_delay = 'sound/combat/wooshes/bladed/wooshlarge (1).ogg'
	sfx_post_delay = 'sound/combat/sp_axe_swing1.ogg'
	cooldown = 50 SECONDS
	stamcost = 25
	var/self_immob_dur = 1 SECONDS

/datum/special_intent/graggar_break_the_ranks/on_create()
	. = ..()
	howner.Immobilize(self_immob_dur)
	howner.say("BREAK THEIR RANKS!", forced = "Break the Ranks")

/datum/special_intent/graggar_break_the_ranks/apply_hit(turf/T)
	var/hit_damage = 75
	if(T in affected_turfs[GRAGGAR_BREAK_RANKS_WAVE2_DELAY])
		hit_damage = 150
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L != howner)
			if(L.mobility_flags & MOBILITY_STAND)
				apply_generic_weapon_damage(L, hit_damage, "slash", BODY_ZONE_CHEST, bclass = BCLASS_CHOP)
			var/turf/throwtarget = get_ranged_target_turf(get_turf(L), get_dir(howner, L), 2)
			if(throwtarget)
				L.safe_throw_at(throwtarget, 2, 1, howner, force = MOVE_FORCE_EXTREMELY_STRONG)
	playsound(T, sfx_post_delay, 100, TRUE)
	..()

#undef GRAGGAR_BREAK_RANKS_WAVE2_DELAY

/datum/special_intent/arcyne_descent // Tome finisher, reverse of upper cut visually. It is functionally an uppercut
	name = "奥术坠击"
	desc = "借奥术之力腾空，再向目标猛烈坠落。若目标已暴露破绽或处于易伤状态，便会被击倒、抛飞并遭受巨额伤害；否则只会被稍微推开。"
	tile_coordinates = list(list(0,0))
	post_icon_state = "kick_fx"
	pre_icon = 'icons/effects/telegraph.dmi'
	pre_icon_state = "warning"
	respect_adjacency = TRUE
	delay = 1.2 SECONDS
	cooldown = 30 SECONDS
	stamcost = 25
	var/KD_dur = 1 SECONDS
	var/self_immob_dur = 1.5 SECONDS
	var/dam = 50
	var/prev_pixel_z
	var/prev_transform

/datum/special_intent/arcyne_descent/npc_use_chance(mob/living/user, atom/target)
	return npc_finisher_chance(target)

/datum/special_intent/arcyne_descent/on_create()
	. = ..()

	howner.OffBalance(self_immob_dur)
	howner.Immobilize(self_immob_dur)
	dam = initial(dam)
	prev_pixel_z = howner.pixel_z
	prev_transform = howner.transform
	addtimer(CALLBACK(src, PROC_REF(settle_visuals), prev_pixel_z, prev_transform), delay + fade_delay)
	howner.visible_message(span_warning("[howner]乘着涌动的奥术之力腾空而起！"), span_warning("我乘着涌动的奥术之力腾空而起！"))
	playsound(howner, 'sound/magic/charging.ogg', 100, TRUE)
	if(!HAS_TRAIT(howner, TRAIT_BIGGUY))
		animate(howner, pixel_z = prev_pixel_z + 16, time = 4)

/datum/special_intent/arcyne_descent/apply_hit(turf/T)
	playsound(T, 'sound/magic/whiteflame.ogg', 100, TRUE)
	if(!HAS_TRAIT(howner, TRAIT_BIGGUY))
		animate(howner, pixel_z = prev_pixel_z - 2, time = 2)
		animate(pixel_z = prev_pixel_z, transform = prev_transform, time = 2)

	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L == howner)
			continue

		var/throwtarget = get_edge_target_turf(howner, get_dir(howner, get_step_away(L, howner)))
		var/throwdist = 1
		var/target_zone = get_aimed_zone(L)
		var/hit_damage = dam

		if(L.has_status_effect(/datum/status_effect/debuff/exposed) || L.has_status_effect(/datum/status_effect/debuff/vulnerable))
			L.Knockdown(KD_dur)
			throwdist = rand(2,4)
			hit_damage = 200
			target_zone = BODY_ZONE_HEAD
			playsound(howner, 'sound/misc/meteorimpact.ogg', 100, TRUE)
			if(istype(iparent, /obj/item/rogueweapon/spellbook))
				new /obj/effect/temp_visual/thunderstrike_actual(T)
			L.remove_status_effect(/datum/status_effect/debuff/exposed)
			L.remove_status_effect(/datum/status_effect/debuff/vulnerable)

		apply_generic_weapon_damage(L, hit_damage, "blunt", target_zone, bclass = BCLASS_BLUNT, no_pen = TRUE)
		L.safe_throw_at(throwtarget, throwdist, 1, howner, force = MOVE_FORCE_EXTREMELY_STRONG)
		playsound(howner, 'sound/combat/hits/punch/punch_hard (2).ogg', 100, TRUE)

	..()

/datum/special_intent/quarterstaff_sweep
	name = "长棍横扫"
	desc = "扫击前方五格弧形区域，击退敌人并使其陷入易伤状态。瞄准所选部位。"
	tile_coordinates = list(list(-1,-1), list(1,-1), list(-1,0), list(0,0), list(1,0))
	post_icon_state = "sweep_fx"
	pre_icon = 'icons/effects/telegraph.dmi'
	pre_icon_state = "warning"
	sfx_pre_delay = 'sound/combat/wooshes/blunt/wooshmed (1).ogg'
	sfx_post_delay = 'sound/combat/hits/blunt/woodblunt (1).ogg'
	delay = 0.6 SECONDS
	cooldown = 25 SECONDS
	requires_wielding = TRUE
	stamcost = 20
	var/vulnerable_dur = 3 SECONDS
	var/dam

/datum/special_intent/quarterstaff_sweep/npc_use_chance(mob/living/user, atom/target)
	return npc_front_chance(user)

/datum/special_intent/quarterstaff_sweep/process_attack()
	var/obj/item/W = iparent // 自定义修改：横扫也读取刺刀步枪当前握姿的力度。
	if(istype(W))
		dam = W.force_dynamic * max((max(howner.STASTR, howner.STAPER) / 10), 0.5)
	. = ..()

/datum/special_intent/quarterstaff_sweep/apply_hit(turf/T)
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L == howner)
			continue
		var/throwdir = get_dir(howner, L)
		var/turf/throwtarget = get_ranged_target_turf(get_turf(L), throwdir, 1)
		L.safe_throw_at(throwtarget, 1, 1, howner, force = MOVE_FORCE_EXTREMELY_STRONG)
		var/hit_zone = get_aimed_zone(L)
		apply_generic_weapon_damage(L, dam, "blunt", hit_zone, bclass = BCLASS_BLUNT, no_pen = TRUE)
		L.apply_status_effect(/datum/status_effect/debuff/vulnerable, vulnerable_dur)
	..()

/// Resolves the attacker's aimed zone against a specific target using the shared accuracy formula.
/// Uses weapon skill as the accuracy bonus. Specials can override this for custom behavior.
/datum/special_intent/proc/get_aimed_zone(mob/living/target)
	var/bonus = 0
	if(custom_skill)
		bonus += howner.get_skill_level(custom_skill) * 8
	else
		var/obj/item/W = iparent
		if(istype(W))
			bonus += howner.get_skill_level(W.associated_skill) * 8
	return resolve_aimed_zone(howner.zone_selected, howner, target, bonus)

/datum/special_intent/proc/npc_finisher_chance(atom/target)
	if(!isliving(target))
		return 0
	var/mob/living/L = target
	if(L.has_status_effect(/datum/status_effect/debuff/exposed) || L.has_status_effect(/datum/status_effect/debuff/vulnerable))
		return 100
	return 10

/datum/special_intent/proc/npc_front_chance(mob/living/user)
	var/turf/front = get_step(get_turf(user), user.dir)
	if(!front)
		return 0
	var/list/count = npc_count_nearby(user, 1, front)
	var/enemies = count[1]
	if(!enemies)
		return 0
	if(count[2])
		return 5
	if(enemies >= 3)
		return 100
	return (enemies >= 2) ? 60 : 15

/datum/special_intent/proc/npc_count_nearby(mob/living/user, radius, atom/center)
	var/enemies = 0
	var/allies = 0
	for(var/mob/living/L in view(radius, get_turf(center || user)))
		if(L == user || L.stat == DEAD || !(L.mobility_flags & MOBILITY_STAND))
			continue
		if(user.faction_check_mob(L))
			allies++
		else
			enemies++
	return list(enemies, allies)

/datum/special_intent/proc/settle_visuals(pz = 0, matrix/tf)
	if(QDELETED(howner))
		return
	howner.transform = tf
	animate(howner, pixel_z = pz, time = 1)

/datum/special_intent/proc/npc_use_chance(mob/living/user, atom/target)
	return null

#define AXE_SWING_GRID_DEFAULT	list(list(-1,0), list(0,0, 0.2 SECONDS), list(1,0, 0.4 SECONDS))
#define AXE_SWING_GRID_MIRROR	list(list(-1,0, 0.4 SECONDS), list(0,0, 0.2 SECONDS), list(1,0))

/datum/special_intent/dagger_dash
	name = "匕首疾冲"
	desc = "短时间内加快脚步，并可穿过其他生物。加速效果随所穿护甲而变化。"
	cooldown = 90 SECONDS
	stamcost = 25

/datum/special_intent/dagger_dash/process_attack()
	SHOULD_CALL_PARENT(FALSE)
	howner.apply_status_effect(/datum/status_effect/buff/dagger_dash)
	playsound(howner, 'sound/combat/dagger_boost.ogg', 100, TRUE)
	apply_cooldown()

/datum/special_intent/drakkyrmaw_bite
	name = "金龙之口：噬财"
	desc = "金色巨口沿四格直线咬下。齿痕依次出现，随后同时合拢，将受害者拖近，使其暴露并遭受灼烧。总是命中瞄准的部位。"
	tile_coordinates = list(list(0,0), list(0,1, 0.15 SECONDS), list(0,2, 0.3 SECONDS), list(0,3, 0.45 SECONDS))
	post_icon_state = "bite"
	pre_icon_state = "bite"
	respect_adjacency = FALSE
	delay = 0.85 SECONDS
	cooldown = 30 SECONDS
	stamcost = 20
	var/dam = 0
	var/fire_stacks = 2

/datum/special_intent/drakkyrmaw_bite/on_create()
	. = ..()
	howner.Immobilize(0.9 SECONDS)
	howner.apply_status_effect(/datum/status_effect/debuff/clickcd, 0.9 SECONDS)
	playsound(howner, 'sound/combat/rend_start.ogg', 100, TRUE)
	to_chat(howner, span_warning("你知道该怎么做。"))

/datum/special_intent/drakkyrmaw_bite/apply_hit(turf/T)
	for(var/mob/living/L in get_hearers_in_view(0, T))
		if(L == howner)
			continue
		L.Slowdown(3)
		L.adjust_fire_stacks(fire_stacks)
		L.ignite_mob()
		var/turf/pull_turf = get_step_towards(L, howner)
		if(pull_turf)
			L.safe_throw_at(pull_turf, 1, 1, howner, force = MOVE_FORCE_EXTREMELY_STRONG)
		if(L.mobility_flags & MOBILITY_STAND)
			apply_generic_weapon_damage(L, dam, "stab", check_zone(howner.zone_selected), bclass = BCLASS_BITE, full_pen = TRUE)
		L.apply_status_effect(/datum/status_effect/debuff/exposed, 3 SECONDS)
	var/sfx = pick('sound/combat/sp_axe_swing1.ogg','sound/combat/sp_axe_swing2.ogg','sound/combat/sp_axe_swing3.ogg')
	playsound(T, sfx, 100, TRUE)
	..()
