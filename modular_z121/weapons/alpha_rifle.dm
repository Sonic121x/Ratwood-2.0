#define TRAIT_Z121_ARCANE_GUN_EXPERT "魔导枪专家"

/proc/register_z121_arcane_gun_expert()
	GLOB.all_traits["TRAIT_Z121_ARCANE_GUN_EXPERT"] = TRAIT_Z121_ARCANE_GUN_EXPERT
	GLOB.roguetraits[TRAIT_Z121_ARCANE_GUN_EXPERT] = span_info("外行望着魔导枪那一套繁复的机括便要犯难，我却受过操持它的训练。只要勤练不辍，我的奥术武装也有望练到传奇境界。")
	var/datum/skill/arcyne = GetSkillRef(/datum/skill/combat/arcyne)
	arcyne.trait_uncap = arcyne.trait_uncap.Copy()
	arcyne.trait_uncap[TRAIT_Z121_ARCANE_GUN_EXPERT] = SKILL_LEVEL_LEGENDARY

// 管理员保存的旧授予和移除效果以特性名称为键。
/datum/modular_curse/trigger_effect()
	if((effect == "add trait" || effect == "remove trait") && effect_args?["trait"] == "阿尔法实验者")
		effect_args["trait"] = TRAIT_Z121_ARCANE_GUN_EXPERT
	return ..()

/proc/z121_alpha_aim_time(rank)
	return (2 SECONDS) - rank * (0.2 SECONDS)

/proc/z121_alpha_zone_bonus(rank)
	return 5 * rank

/datum/intent/shoot/z121_alpha
	name = "引导光束"
	clickcd = CLICK_CD_RANGE
	releasedrain = 0
	allow_offhand = FALSE

/datum/intent/shoot/z121_alpha/get_chargetime()
	return z121_alpha_aim_time(mastermob?.get_skill_level(/datum/skill/combat/arcyne))

/obj/item/gun/z121_alpha
	name = "天穹魔导枪"
	desc = "这是一把由天界天穹魔法学院研发的奥术魔导枪。它拥有燧发枪般的修长枪身与精美的黄铜装饰，枪身中央和顶端各镶有一颗用于凝聚能量的华丽晶石。尽管外形更像一件精致的火药武器，但其实是无需吟唱即可施法的法杖。只可惜造价高昂，威力也远不及传统奥术，因而被戏称为\"书呆子的烧火棍\"。"
	icon = 'modular_z121/weapons/alpha_rifle.dmi'
	icon_state = "alpha"
	item_state = "alpha"
	light_system = MOVABLE_LIGHT
	light_outer_range = 1
	light_on = FALSE
	w_class = WEIGHT_CLASS_BULKY
	wlength = WLENGTH_LONG
	slot_flags = ITEM_SLOT_BACK
	experimental_onback = TRUE
	bigboy = TRUE
	pixel_x = -24
	pixel_y = -24
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	dropshrink = 0.65
	possible_item_intents = list(INTENT_GENERIC)
	gripped_intents = list(/datum/intent/shoot/z121_alpha, INTENT_GENERIC)
	fire_sound = 'modular_z121/sound/magic/pulse2.ogg'
	var/obj/item/chamber_gem
	var/obj/item/muzzle_gem
	var/sprite_key
	var/muzzle_frames = 1
	var/energy = 100
	var/next_shot = 0
	var/firing = FALSE
	var/mob/living/hand_holder
	var/datum/action/cooldown/spell/z121/self/alpha_calibration/calibration

/obj/item/gun/z121_alpha/Initialize(mapload)
	. = ..()
	chamber_gem = new /obj/item/roguegem/amethyst(src)
	calibration = new(src)
	update_icon()

/obj/item/gun/z121_alpha/proc/authorized(mob/user, feedback = FALSE)
	if(isliving(user) && HAS_TRAIT(user, TRAIT_Z121_ARCANE_GUN_EXPERT))
		return TRUE
	if(feedback && user)
		to_chat(user, span_warning("枪身上的学院刻印没有回应。"))
	return FALSE

/obj/item/gun/z121_alpha/proc/set_hand_holder(mob/living/new_holder)
	if(hand_holder == new_holder)
		return
	if(hand_holder)
		UnregisterSignal(hand_holder, list(SIGNAL_ADDTRAIT(TRAIT_Z121_ARCANE_GUN_EXPERT), SIGNAL_REMOVETRAIT(TRAIT_Z121_ARCANE_GUN_EXPERT), COMSIG_ATOM_EXITED))
		revoke_access(hand_holder)
	hand_holder = new_holder
	if(hand_holder)
		RegisterSignal(hand_holder, list(SIGNAL_ADDTRAIT(TRAIT_Z121_ARCANE_GUN_EXPERT), SIGNAL_REMOVETRAIT(TRAIT_Z121_ARCANE_GUN_EXPERT)), PROC_REF(sync_access))
		RegisterSignal(hand_holder, COMSIG_ATOM_EXITED, PROC_REF(holder_exited))
		sync_access(hand_holder)

/obj/item/gun/z121_alpha/proc/holder_exited(mob/living/source, atom/movable/gone)
	SIGNAL_HANDLER
	if(gone == src)
		set_hand_holder(null)

/obj/item/gun/z121_alpha/proc/sync_access(mob/living/source)
	SIGNAL_HANDLER
	if(authorized(source) && loc == source && source.is_holding(src))
		if(calibration && !calibration.owner)
			calibration.Grant(source)
		return
	revoke_access(source)

/obj/item/gun/z121_alpha/proc/revoke_access(mob/living/user)
	if(calibration?.owner == user)
		calibration.Remove(user)
	if(wielded && iscarbon(user))
		if(user.get_active_held_item() == src)
			user.stop_attack()
		ungrip(user, FALSE)

/obj/item/gun/z121_alpha/equipped(mob/user, slot, initial = FALSE)
	. = ..()
	set_hand_holder(slot == ITEM_SLOT_HANDS && isliving(user) && user.is_holding(src) ? user : null)

/obj/item/gun/z121_alpha/dropped(mob/user, silent = FALSE)
	set_hand_holder(null)
	return ..()

/obj/item/gun/z121_alpha/update_transform()
	. = ..()
	var/mob/holder = loc
	if(istype(holder) && holder.is_holding(src))
		// 手部 HUD 按 64 像素大物品定位，补偿枪图上下各 8 像素的透明边距。
		var/matrix/hud_offset = matrix()
		hud_offset.Translate(0, -8)
		transform = hud_offset

/obj/item/gun/z121_alpha/can_wield_two_handed(mob/living/carbon/user)
	return authorized(user, TRUE) && ..()

/obj/item/gun/z121_alpha/can_trigger_gun(mob/living/user)
	return authorized(user, TRUE) && ..()

/obj/item/gun/z121_alpha/wield(mob/living/carbon/user, show_message = TRUE)
	. = ..()
	refresh_calibration()

/obj/item/gun/z121_alpha/ungrip(mob/living/carbon/user, show_message = TRUE, show_balloon = FALSE)
	. = ..()
	if(calibration_panel)
		addtimer(CALLBACK(src, PROC_REF(refresh_calibration)), 1, TIMER_UNIQUE)

/obj/item/gun/z121_alpha/Destroy()
	set_hand_holder(null)
	close_calibration()
	QDEL_NULL(calibration)
	chamber_gem = null
	muzzle_gem = null
	return ..()

/obj/item/gun/z121_alpha/Exited(atom/movable/gone, atom/newloc)
	. = ..()
	if(gone != chamber_gem && gone != muzzle_gem)
		return
	if(gone == chamber_gem)
		chamber_gem = null
	else
		muzzle_gem = null
	if(!QDELETED(src))
		update_icon()

/obj/item/gun/z121_alpha/attackby(obj/item/I, mob/living/user, params)
	if(I.type != /obj/item/roguegem/amethyst)
		return ..()
	if(!authorized(user, TRUE))
		return TRUE
	if(!user.is_holding(I) || !user.canUseTopic(src, BE_CLOSE) || !(isturf(loc) || user.is_holding(src)))
		return TRUE
	if(energy >= 100)
		to_chat(user, span_notice("晶膛已经充满能量。"))
		return TRUE
	if(!user.transferItemToLoc(I, src))
		return TRUE
	qdel(I)
	energy = 100
	playsound(src, 'sound/magic/blink.ogg', 40, TRUE)
	to_chat(user, span_notice("阿米索兹化作一束细光流入枪身。储能已满。"))
	refresh_calibration()
	return TRUE

/obj/item/gun/z121_alpha/pre_attack(atom/target, mob/living/user, params)
	if(..())
		return TRUE
	// 相邻点击通常先走近战或放置物品；引导光束时仍对地图上的目标使用射击入口。
	if(istype(user.used_intent, /datum/intent/shoot/z121_alpha) && target != user && (isturf(target) || isturf(target.loc)))
		afterattack(target, user, FALSE, params)
		return TRUE
	return FALSE

/obj/item/gun/z121_alpha/proc/unavailable_reason(datum/z121_alpha_shot/shot)
	if(!shot.core)
		return "枪膛中没有能凝聚光束的宝石。"
	if(energy < shot.cost)
		return "储能不足。用一颗阿米索兹接触枪身可充满，也可在「枪械调试」中消耗精力应急充能。"
	if(firing || world.time < next_shot)
		return "晶膛还在平复。"

/obj/item/gun/z121_alpha/can_shoot()
	var/datum/z121_alpha_shot/shot = new(chamber_gem, muzzle_gem)
	return !unavailable_reason(shot)

/obj/item/gun/z121_alpha/shoot_with_empty_chamber(mob/living/user)
	var/datum/z121_alpha_shot/shot = new(chamber_gem, muzzle_gem)
	to_chat(user, span_warning(unavailable_reason(shot)))

/obj/item/gun/z121_alpha/process_fire(atom/target, mob/living/user, message = TRUE, params = null, zone_override = "", bonus_spread = 0)
	if(!iscarbon(user) || user.incapacitated() || user.get_active_held_item() != src || loc != user || !can_trigger_gun(user))
		return FALSE
	if(!wielded || user.get_inactive_held_item() || user.get_num_arms() < 2 || obj_broken)
		to_chat(user, span_warning("我得用双手握稳完好的魔导枪。"))
		return FALSE
	var/turf/origin = get_turf(user)
	var/turf/destination = get_turf(target)
	if(!origin || !destination || origin.z != destination.z)
		return FALSE
	var/datum/z121_alpha_shot/shot = new(chamber_gem, muzzle_gem)
	var/reason = unavailable_reason(shot)
	if(reason)
		to_chat(user, span_warning(reason))
		return FALSE
	if(HAS_TRAIT(user, TRAIT_PACIFISM))
		to_chat(user, span_warning("这束光会伤人，我无法扣下扳机。"))
		return FALSE
	firing = TRUE
	var/obj/projectile/z121_alpha/bolt = new(origin)
	bolt.configure(shot)
	bolt.firer = user
	shot.shooter = WEAKREF(user)
	bolt.fired_from = src
	bolt.original = target
	bolt.def_zone = zone_override || user.zone_selected
	bolt.preparePixelProjectile(target, user, params, bonus_spread)
	var/aim_fraction = clamp(user.client?.chargedprog / 100, 0, 1)
	bolt.bonus_accuracy += z121_alpha_zone_bonus(user.get_skill_level(/datum/skill/combat/arcyne)) - 15 * (1 - aim_fraction)
	if(shot.turn_limit && isliving(target))
		var/mob/living/mark = target
		if(mark != user && mark.stat != DEAD && !is_blind(user) && user.see_invisible >= mark.invisibility && (mark in view(user.client ? user.client.view : world.view, user)))
			bolt.set_homing_target(mark)
	add_fingerprint(user)
	SEND_SIGNAL(src, COMSIG_ITEM_GUN_PROCESS_FIRE, user, target)
	if(!bolt.fire(null, origin == destination ? target : null))
		firing = FALSE
		return FALSE
	energy -= shot.cost
	next_shot = world.time + shot.interval
	firing = FALSE
	shoot_live_shot(user, origin == destination, target, message)
	user.changeNext_move(CLICK_CD_RANGE)
	SSblackbox.record_feedback("tally", "gun_fired", 1, type)
	refresh_calibration()
	return TRUE

/obj/item/gun/z121_alpha/proc/skill_readout(mob/living/user)
	var/rank = user.get_skill_level(/datum/skill/combat/arcyne)
	return "奥术武装 [rank] 级 · 满瞄 [z121_alpha_aim_time(rank) / (1 SECONDS)] 秒 · 部位精度 +[z121_alpha_zone_bonus(rank)]"

/obj/item/gun/z121_alpha/examine(mob/user)
	. = ..()
	. += span_notice("储能 [energy]%。枪膛：[chamber_gem || "空"]。枪口：[muzzle_gem || "空"]。")
	var/datum/z121_alpha_shot/shot = new(chamber_gem, muzzle_gem)
	var/list/readings = shot.readouts()
	var/list/details = list()
	for(var/label in readings)
		details += "[label] [readings[label]]"
	. += span_info(details.Join(" · "))
	. += span_info("只有魔导枪专家能启用这把枪。双手握稳后可瞄准或提前开火，手持时可施放「枪械调试」更换宝石。用一颗普通阿米索兹接触枪身可充满能量。")
	if(user == hand_holder && authorized(user))
		. += span_info(skill_readout(hand_holder))
		. += span_info("在「枪械调试」中点选「应急充能」，每 [emergency_charge_limit * energy_per_percent] 点精力可补充 [emergency_charge_limit]% 储能。")

/obj/item/gun/z121_alpha/update_icon_state()
	. = ..()
	var/list/chamber = z121_alpha_crystal(chamber_gem)
	var/list/muzzle = z121_alpha_crystal(muzzle_gem)
	var/chamber_sprite = chamber?["sprite"]
	var/muzzle_sprite = muzzle?["sprite"]
	var/key = "[chamber_sprite]/[muzzle_sprite]"
	if(key == sprite_key)
		return
	sprite_key = key
	if(muzzle)
		set_light_color(muzzle["muzzle_light"])
	set_light_on(!isnull(muzzle))
	muzzle_frames = muzzle?["muzzle_frames"] || 1
	cached_appearances = null
	// 出厂状态与换装图都由同一套空枪身和宝石图层组成。
	if(chamber_sprite == "amethyst" && !muzzle_sprite)
		icon = initial(icon)
		return

	// 按装石组合共用图标。每种姿态都使用画师为该角度绘制的枪身和镶嵌件。
	var/static/list/configured_icons = list()
	if(!configured_icons[key])
		var/icon/configured = new()
		for(var/pose in list("alpha", "slung"))
			var/icon/body = icon(initial(icon), "[pose]_empty")
			if(chamber_sprite)
				body.Blend(icon(initial(icon), "[pose]_chamber_[chamber_sprite]"), ICON_OVERLAY)
			for(var/frame in 1 to muzzle_frames)
				var/icon/assembled = icon(body)
				if(muzzle_sprite)
					assembled.Blend(icon(initial(icon), "[pose]_muzzle_[muzzle_sprite]", SOUTH, frame), ICON_OVERLAY)
				configured.Insert(assembled, pose, frame = frame, delay = 1)
		configured_icons[key] = fcopy_rsc(configured)
	icon = configured_icons[key]

/obj/item/gun/z121_alpha/get_extra_onmob_index()
	return sprite_key

/obj/item/gun/z121_alpha/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	var/pose = (tag == "gen" || tag == "onback") ? "slung" : "alpha"
	var/icon/source_pose = icon(initial(icon), pose)
	var/size = round(source_pose.Width() * prop["shrink"])
	var/icon/result = new()
	// 先在完整枪身画布上变换，再放入角色的 64 像素图层，避免方向遮罩截去枪口。
	for(var/frame in 1 to muzzle_frames)
		var/icon/body = icon(icon, pose, SOUTH, frame)
		if(color)
			body.Blend(color, ICON_MULTIPLY)
		for(var/image/overlay as anything in overlays)
			var/icon/layer_icon = icon(overlay.icon, overlay.icon_state)
			if(overlay.color)
				layer_icon.Blend(overlay.color, ICON_MULTIPLY)
			body.Blend(layer_icon, ICON_OVERLAY)
		for(var/direction in GLOB.cardinals)
			var/side = direction
			if(mirrored && (direction == EAST || direction == WEST))
				side = turn(direction, 180)
			var/facing = dir2text(side)
			var/prefix = copytext(facing, 1, 2)
			var/icon/tile = icon('icons/roguetown/helpers/inhand_64.dmi', "blank", SOUTH)
			if(behind != prop["[facing]above"])
				var/icon/held = icon(body)
				if(prop["[prefix]flip"])
					held.Flip(prop["[prefix]flip"])
				if(prop["[prefix]turn"])
					held.Turn(prop["[prefix]turn"])
				held.Scale(size, size)
				if(mirrored)
					held.Flip(EAST)
				var/offset_x = prop["[prefix]x"] * (mirrored ? -1 : 1)
				var/center = 1 + round((tile.Width() - size) / 2)
				tile.Blend(held, ICON_OVERLAY, center + offset_x, center + prop["[prefix]y"])
			result.Insert(tile, "", direction, frame, delay = 1)
	return result

/obj/item/gun/z121_alpha/getonmobprop(tag)
	switch(tag)
		if("gen")
			return list("shrink" = 0.6, "sx" = -1, "sy" = 0, "nx" = 0, "ny" = 1, "wx" = -4, "wy" = -2, "ex" = 4, "ey" = -2, "wflip" = WEST, "nflip" = WEST, "northabove" = 0, "southabove" = 1, "eastabove" = 1, "westabove" = 0)
		if("wielded")
			return list("shrink" = 0.7, "sx" = 2, "sy" = -2, "nx" = 2, "ny" = -1, "wx" = -7, "wy" = 0, "ex" = 7, "ey" = 0, "nturn" = -15, "sturn" = -15, "wflip" = 8, "northabove" = 0, "southabove" = 1, "eastabove" = 1, "westabove" = 1)
		if("onback")
			return list("shrink" = 0.6, "sx" = -2, "sy" = 1, "nx" = 2, "ny" = 1, "wx" = 2, "wy" = 0, "ex" = -2, "ey" = 0, "wturn" = -15, "eturn" = 15, "sflip" = 8, "eflip" = 8, "northabove" = 1, "southabove" = 0, "eastabove" = 0, "westabove" = 0)
	return ..()

/obj/projectile/z121_alpha
	name = "魔导光束"
	icon = 'modular_z121/weapons/alpha_beam.dmi'
	icon_state = "beam"
	hitsound = 'sound/combat/hits/hi_bolt (2).ogg'
	pass_flags = NONE
	ricochets_max = 0
	speed = MAGE_PROJ_FAST
	var/datum/z121_alpha_shot/shot

/obj/projectile/z121_alpha/play_living_hitsound(atom/source)
	playsound(source, pick(hitsound), vol_by_damage(), TRUE, -1, falloff_exponent = 1.82, falloff_distance = 2, min_volume = 25)

/obj/projectile/z121_alpha/vol_by_damage()
	// 原型光束 35 伤害对应 75，重压光束 68 伤害达到 100。
	return round(75 + 25 * clamp((damage - 35) / (68 - 35), 0, 1))

/obj/projectile/z121_alpha/proc/configure(datum/z121_alpha_shot/settings)
	shot = settings
	name = shot.core["beam"]
	color = shot.core["color"]
	damage = shot.damage
	damage_type = shot.damage_type
	flag = shot.armor_flag
	woundclass = shot.wound_class
	armor_penetration = shot.penetration
	range = shot.reach
	decayedRange = range
	speed = initial(speed) * shot.flight_factor
	homing_turn_speed = shot.turn_limit

/obj/projectile/z121_alpha/process_homing()
	var/mob/living/mark = homing_target
	if(QDELETED(mark) || mark.stat == DEAD || mark.z != z)
		homing = FALSE
		homing_target = null
		return FALSE
	return ..()

/obj/projectile/z121_alpha/prehit(atom/target)
	// 护甲和盾牌都读取此时的 damage。骑乘转移会在进入护甲结算前把整次命中交给坐骑。
	var/mob/living/victim = isliving(target) ? target : null
	while(ishuman(victim) && ishuman(victim.buckled) && HAS_TRAIT(victim.buckled, TRAIT_PONYGIRL_RIDEABLE))
		victim = victim.buckled
	var/mob/living/simple_animal/hostile/boss/lich/lich = victim
	var/warded = istype(lich) && lich.z121_lich?.automatic()
	damage = victim && !victim.mind && !warded ? shot.mindless_damage() : shot.damage
	return ..()

/obj/projectile/z121_alpha/on_hit(atom/target, blocked = FALSE)
	. = ..()
	var/mob/living/victim = target
	if(. == BULLET_ACT_HIT && istype(victim) && !QDELETED(victim) && victim.stat != DEAD && blocked < damage)
		shot.impact = new(victim, damage_type)

// bullet_act 在 on_hit 返回后才扣血。保留本发的快照，覆盖普通碰撞和同格直击。
/obj/projectile/z121_alpha/process_hit(turf/T, atom/target, qdel_self, hit_something = FALSE)
	var/datum/z121_alpha_shot/settings = shot
	. = ..()
	settings?.finish_impact()

/obj/projectile/z121_alpha/fire(angle, atom/direct_target)
	if(!shot || QDELETED(src) || !get_turf(src))
		return FALSE
	var/datum/z121_alpha_shot/settings = shot
	..()
	settings?.finish_impact()
	// 同格直击在父级标记 fired 之前已经命中并释放。
	return fired || !isnull(direct_target)

/datum/z121_alpha_shot/proc/finish_impact()
	if(!impact)
		return
	var/datum/z121_alpha_impact/hit = impact
	impact = null
	var/mob/living/victim = hit.victim
	if(hit.damage_zone && (hit.lethal_damage || (!QDELETED(victim) && hit.took_damage())))
		var/mob/living/user = shooter?.resolve()
		if(!experience_awarded && user && user != victim)
			experience_awarded = TRUE
			adjust_experience(user, /datum/skill/combat/arcyne, user.STAINT * 4)
		if(!QDELETED(victim))
			if(core["scorch_stacks"])
				apply_scorch_stack(victim, core["scorch_stacks"], hit.damage_zone)
			else if(core["frost_duration"])
				victim.apply_status_effect(/datum/status_effect/z121_arrow_frost, core["frost_duration"])
			else if(core["fatigue"])
				victim.stamina_add(core["fatigue"])
	qdel(hit)

/datum/z121_alpha_impact
	var/mob/living/victim
	var/damage_type
	var/damage_zone
	var/health_before
	var/injury_before
	var/lethal_damage = FALSE

/datum/z121_alpha_impact/New(mob/living/target, beam_damage_type)
	victim = target
	damage_type = beam_damage_type
	health_before = target.health
	injury_before = target.getBruteLoss() + target.getFireLoss()
	RegisterSignal(target, COMSIG_MOB_APPLY_DAMGE, PROC_REF(capture_damage))
	RegisterSignal(target, COMSIG_LIVING_DEATH, PROC_REF(capture_death))

/datum/z121_alpha_impact/proc/capture_damage(mob/living/source, amount, kind, zone)
	SIGNAL_HANDLER
	if(!damage_zone && amount > 0 && kind == damage_type)
		var/obj/item/bodypart/part = zone
		damage_zone = istype(part) ? part.body_zone : (zone || BODY_ZONE_CHEST)

/datum/z121_alpha_impact/proc/took_damage()
	return victim.health < health_before || victim.getBruteLoss() + victim.getFireLoss() > injury_before

/datum/z121_alpha_impact/proc/capture_death(mob/living/source)
	SIGNAL_HANDLER
	// 部分怪物死亡即删除，须在其受伤数据清除前记下结果。
	lethal_damage = damage_zone && took_damage()

/datum/z121_alpha_impact/Destroy()
	if(victim)
		UnregisterSignal(victim, list(COMSIG_MOB_APPLY_DAMGE, COMSIG_LIVING_DEATH))
	victim = null
	return ..()
