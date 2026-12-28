////click cooldowns, in tenths of a second, used for various combat actions
//#define CLICK_CD_EXHAUSTED 35
//#define CLICK_CD_MELEE 12
//#define CLICK_CD_RANGE 4
//#define CLICK_CD_RAPID 2

/datum/intent
	var/name = "意图"
	var/desc = ""
	var/icon = 'icons/mob/rogueintents.dmi'
	var/icon_state = "instrike"
	var/list/attack_verb = list("击打", "打击")
	var/obj/item/masteritem
	var/mob/living/mastermob
	var/unarmed = FALSE
	var/intent_type
	var/animname = "strike"
	var/blade_class = BCLASS_BLUNT
	var/accuracy_modifier = 0
	var/list/hitsound = list('sound/combat/hits/blunt/bluntsmall (1).ogg', 'sound/combat/hits/blunt/bluntsmall (2).ogg')
	/// Used in `checkdefense()` to see if the mob is able to parry this intent
	var/parriable_intent = TRUE
	/// Used in `checkdefense()` to see if the mob is able to dodge this intent
	var/dodgeable_intent = TRUE
	/// If above 0, this attack must be charged to reach full damage.
	var/chargetime = 0
	/// Amount of fatigue removed per tick of full charge.
	var/chargedrain = 0
	/// If running out of stamina while holding a full charge would exhaust us, cancel the charge instead.
	var/ease_off_on_exhaust = FALSE
	/// Fatigue removed on release.
	var/releasedrain = 1
	/// Extra fatigue removed on missing the target, or if the enemy dodges.
	var/misscost = 1
	var/tranged = 0
	/// Turns of auto-aim as well as the attack anim.
	var/noaa = FALSE
	/// Restores turf-click auto-aim on a noaa intent silently (so without the attack anim).
	var/force_autoaim = FALSE
	var/warnie = ""
	var/pointer = 'icons/effects/mousemice/human_attack.dmi'
	/// Simple unique charge icon
	var/charge_pointer = null
	/// Simple unique charged icon
	var/charged_pointer = null
	/// Invoked clickCD.
	var/clickcd = CLICK_CD_MELEE
	/// Amount of time required to stay stationary after attack. Moving during this period incurs off-balance.
	var/recovery = 0
	/// String list of chants during invoke.
	var/list/charge_invocation
	/// Allowing shooting during charge.
	var/no_early_release = FALSE
	/// Changing mob direction to cancel charge.
	var/movement_interrupt = FALSE
	/// Executes a ranged RMB proc of the same name, with no off-hand intent selected.
	var/rmb_ranged = FALSE
	var/tshield = FALSE
	var/datum/looping_sound/chargedloop = null
	var/keep_looping = TRUE
	/// Multiplied damage modifier.
	var/damfactor = 1
	/// Multiplied armour penetration modifier.
	var/penfactor = 0
	/// Whether the intent itself has integrity damage modifier. Used for rend.
	var/intent_intdamage_factor = 1
	/// Intent's demolition mod. Applied to structures / objects and shields.
	/// Minimum damage from the intent.
	var/min_intent_damage = 0
	/// Maximum damage from the intent.
	var/max_intent_damage = 99999 ///We're just gonna set it to this.
	var/demolition_mod = 1
	/// Changes the item's attack type ("blunt" - area-pressure attack, "slash" - line-pressure attack, "stab" - point-pressure attack)
	var/item_d_type = "blunt"
	var/charging_slowdown = 0
	var/warnoffset = 0
	var/swingdelay = 0
	var/swingdelay_type = SWINGDELAY_NORMAL
	/// Causes a return in /attack() but still allows to be used in attackby()
	var/no_attack = FALSE
	/// Range in tiles for melee attacks.
	var/reach = 1
	/// Unarmed miss string.
	var/miss_text
	/// Unarmed sound string.
	var/miss_sound
	/// Bool to toggle hether off-hand is required to be free or not.
	var/allow_offhand = TRUE
	/// How much glow this intent has. Used for spells
	var/glow_intensity = null
	/// The color of the glow. Used for spells
	var/glow_color = null
	/// Used to store and track mob lights.
	var/mob_light = null
	/// The effect to be added (on top) of the mob while it is charging.
	var/obj/effect/mob_charge_effect = null
	/// Custom icon for its swingdelay.
	var/custom_swingdelay = null

	/// Effective range for penfactor to apply fully.
	var/effective_range = null
	/**
	 * Effective range type. Can be Exact, Below or Above. Be sure to set this if you use effective_range!
	 * Only use this with reach is >1 because otherwise like... why.
	 */
	var/effective_range_type = EFF_RANGE_NONE
	/// Extra sharpness drain per successful & parried hit.
	var/sharpness_penalty = 0
	//--The below is for chipping on intents. Damage applied through armour, as a mechanic.
	/// If the weapon is able to blunt chip at all
	var/blunt_chipping = FALSE
	/// Effectiveness of the blunt chipping
	var/blunt_chip_strength = null

	/// Cleave pattern for hitting secondary targets on normal attacks. Null = no cleave.
	var/datum/cleave_pattern/cleave

	var/static/list/bonk_animation_types = list(
		BCLASS_BLUNT,
		BCLASS_SMASH,
	)
	var/static/list/swipe_animation_types = list(
		BCLASS_CUT,
		BCLASS_CHOP,
	)
	var/static/list/thrust_animation_types = list(
		BCLASS_STAB,
		BCLASS_PICK,
	)

/datum/intent/Destroy()
	if(istype(chargedloop))
		QDEL_NULL(chargedloop)
	if(mob_light)
		QDEL_NULL(mob_light)
	if(mob_charge_effect)
		mastermob.vis_contents -= mob_charge_effect
	if(mastermob?.curplaying == src)
		mastermob.curplaying = null
	mastermob = null
	masteritem = null
	QDEL_NULL(cleave)
	return ..()

/datum/intent/proc/examine(mob/user)
	var/list/inspec = list("----------------------")
	inspec += "<br><span class='notice'><b>[name]</b>意图</span>"
	if(desc)
		inspec += "\n[desc]"
	if(reach != 1)
		inspec += "\n<b>攻击距离:</b> [reach] 步"
	if(effective_range)
		var/suffix
		switch(effective_range_type)
			if(EFF_RANGE_EXACT)
				suffix = "恰好为"
			if(EFF_RANGE_ABOVE)
				suffix = "不小于"
			if(EFF_RANGE_BELOW)
				suffix = "不大于"
			else
				CRASH("effective_range found without a valid effective_range_type on [src] intent by [user]")
		inspec += "\n<b>有效距离:</b> [suffix] [effective_range] 步"
	if(damfactor != 1)
		inspec += "\n<b>伤害:</b> [damfactor]"
	inspec += "\n<b>穿甲能力：</b> [penfactor > PEN_NONE ? colorgrade_rating(uppertext(item_d_type), penfactor) : "<font color='#808080'>无</font>"]"
	if(masteritem)
		inspec += " <span class='info'><a href='?src=[REF(masteritem)];explainpenfactor=1'>{?}</a></span>"
	if(get_chargetime())
		inspec += "\n<b>蓄力时间</b>"
	if(movement_interrupt)
		inspec += "\n<b>移动会打断</b>"
	if(no_early_release)
		inspec += "\n<b>不可提前释放</b>"
	if(chargedrain)
		inspec += "\n<b>蓄满时消耗:</b> [chargedrain]"
	if(releasedrain)
		inspec += "\n<b>释放时消耗:</b> [releasedrain]"
	if(misscost)
		inspec += "\n<b>落空时消耗:</b> [misscost]"
	inspec += "\n<b>攻击速度:</b> "
	if(clickcd <= CLICK_CD_FAST)
		inspec += "<font color='#4af'>极快</font>"
	else if(clickcd <= CLICK_CD_QUICK)
		inspec += "<font color='#8f8'>快</font>"
	else if(clickcd <= CLICK_CD_MELEE)
		inspec += "普通"
	else if(clickcd <= CLICK_CD_CHARGED)
		inspec += "<font color='#fa4'>迟缓</font>"
	else if(clickcd <= CLICK_CD_HEAVY)
		inspec += "<font color='#f44'>极迟缓</font>"
	else if(clickcd <= CLICK_CD_MASSIVE)
		inspec += "<font color='#f22'>极其迟缓</font>"
	else
		inspec += "<font color='#d11'>龟速</font>"
	if(!allow_offhand)
		inspec += "\n该意图需要空出的副手。"
	if(blade_class == BCLASS_EFFECT)
		var/datum/intent/effect/int = src
		inspec += "\n该意图会在成功命中时附加状态效果，不要求造成伤害。"
		if(length(int.target_parts))
			inspec += "\n可作用于以下部位: "
			var/str
			for(var/part in int.target_parts)
				str +="|[bodyzone2readablezone(part)]|"
			inspec += str
	if(intent_intdamage_factor != 1)
		inspec += "\n<b>护甲破坏系数：</b> [intent_intdamage_factor * 100]%"
		if(masteritem)
			inspec += " <span class='info'><a href='?src=[REF(masteritem)];explaindemolitionmod=1'>{?}</a></span>"
	if(demolition_mod != 1)
		inspec += "\n<b>对物破坏系数：</b> [demolition_mod * 100]%"
		if(masteritem)
			inspec += " <span class='info'><a href='?src=[REF(masteritem)];explaindemolitionmod=1'>{?}</a></span>"
	if(sharpness_penalty)
		inspec += "\n该意图每次攻击都会额外消耗一些锋利度。"
	if(swingdelay > 0)
		inspec += "\n<b>攻击前摇：</b> "
		if(swingdelay <= 4)
			inspec += "<font color='#fa4'>适中</font>"
		else if(swingdelay <= 8)
			inspec += "<font color='#f44'>明显</font>"
		else
			inspec += "<font color='#f22'>漫长</font>"
	if(swingdelay_type)
		inspec += " | 类型： "
		switch(swingdelay_type)
			if(SWINGDELAY_NORMAL)
				inspec += SPAN_TOOLTIP("挥击时不会产生额外效果。", "<font color='#e6e6e6'><u>普通</u></font>")
			if(SWINGDELAY_PENALTY)
				inspec += SPAN_TOOLTIP("挥击期间，我的防御能力会大幅降低。", "<font color='#dab141'><u>吃力</u></font>")
			if(SWINGDELAY_CANCEL, SWINGDELAY_CANCELSLOW)
				inspec += SPAN_TOOLTIP("挥击期间我无法防御，受到攻击还会打断挥击。", "<font color='#a70d0d'><u>僵直</u></font>")

	if(cleave)
		inspec += "\n<b>劈砍:</b> [cleave.desc]"
		inspec += "\n	额外目标上限：[cleave.max_targets ? cleave.max_targets : "无限"]"
		inspec += "\n	优先选择活着的目标。"
		if(cleave.diagonal_desc)
			inspec += "\n	[cleave.diagonal_desc]"
		inspec += "\n<tt>[cleave.get_pattern_display()]</tt>"
	inspec += "<br>----------------------"

	to_chat(user, "[inspec.Join()]")

/datum/intent/proc/get_chargetime()
	if(chargetime)
		return chargetime
	else
		return 0

/datum/intent/proc/get_chargedrain(held_for = 0)
	if(chargedrain)
		return chargedrain
	else
		return 0

/datum/intent/proc/get_releasedrain()
	if(releasedrain)
		return releasedrain
	else
		return 0

/datum/intent/proc/parrytime()
	return 0

/datum/intent/proc/prewarning()
	return

/datum/intent/proc/rmb_ranged(atom/target, mob/user)
	return

/datum/intent/proc/can_charge(atom/clicked_object)
	return TRUE

/datum/intent/proc/afterchange()
	if(masteritem)
		masteritem.d_type = item_d_type
		var/list/benis = hitsound
		if(benis)
			masteritem.hitsound = benis
	return

/datum/intent/proc/height2limb(height as num)
	var/list/returned
	switch(height)
		if(2)
			returned += list(BODY_ZONE_HEAD)
		if(1)
			returned += list(BODY_ZONE_R_ARM, BODY_ZONE_L_ARM, BODY_ZONE_CHEST)
		if(0)
			returned += list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
	return returned


/// returns the attack animation type this intent uses
/datum/intent/proc/get_attack_animation_type()
	if(blade_class in bonk_animation_types)
		return ATTACK_ANIMATION_BONK
	if(blade_class in swipe_animation_types)
		return ATTACK_ANIMATION_SWIPE
	if(blade_class in thrust_animation_types)
		return ATTACK_ANIMATION_THRUST
	return null

/datum/intent/New(Mastermob, Masteritem)
	..()
	if(Mastermob)
		if(isliving(Mastermob))
			mastermob = Mastermob
			if(chargedloop)
				update_chargeloop()
	if(Masteritem)
		masteritem = Masteritem
	if(ispath(cleave))
		cleave = new cleave()

/datum/intent/proc/update_chargeloop() //what the fuck is going on here lol
	if(mastermob)
		if(chargedloop)
			if(!istype(chargedloop))
				chargedloop = new chargedloop(mastermob)

/datum/intent/proc/on_charge_start() //what the fuck is going on here lol
	if(mastermob.curplaying)
		mastermob.curplaying.chargedloop.stop()
		mastermob.curplaying = null
	if(chargedloop)
		if(!istype(chargedloop, /datum/looping_sound))
			chargedloop = new chargedloop(mastermob)
		else
			chargedloop.stop()
		chargedloop.start(chargedloop.parent)
		mastermob.curplaying = src
	if(glow_color && glow_intensity)
		mob_light = mastermob.mob_light(glow_color, glow_intensity, FLASH_LIGHT_SPELLGLOW)
	if(mob_charge_effect)
		mastermob.vis_contents += mob_charge_effect

/datum/intent/proc/on_mouse_up()
	if(chargedloop)
		chargedloop.stop()
	if(mastermob?.curplaying == src)
		mastermob?.curplaying = null
	if(mob_light)
		qdel(mob_light)
	if(mob_charge_effect)
		mastermob?.vis_contents -= mob_charge_effect

/datum/intent/proc/on_mmb(atom/target, mob/living/user, params)
	return

// Do something special when this intent is applied to a living target, H being the receiver and user being the attacker
/datum/intent/proc/spec_on_apply_effect(mob/living/H, mob/living/user, params)
	return

/datum/intent/use
	name = "使用"
	icon_state = "inuse"
	chargetime = 0
	noaa = TRUE
	dodgeable_intent = FALSE
	parriable_intent = FALSE
	misscost = 0
	no_attack = TRUE
	releasedrain = 0
	blade_class = BCLASS_PUNCH

/datum/intent/give
	name = "给予"
	dodgeable_intent = FALSE
	parriable_intent = FALSE
	chargedrain = 0
	chargetime = 0
	noaa = TRUE
	pointer = 'icons/effects/mousemice/human_give.dmi'

/**
 * Positional spell-charge loops, active from on_charge_start() until on_mouse_up().
 *
 * Tokens track movement during a charge. Native repeat keeps playback active when the charge
 * outlasts its clip.
 */

/datum/looping_sound/invokegen
	mid_sounds = list('sound/magic/charging.ogg')
	mid_length = 130
	volume = 100
	extra_range = 3
	use_sound_tokens = TRUE

/datum/looping_sound/invokefire
	mid_sounds = list('sound/magic/charging_fire.ogg')
	mid_length = 130
	volume = 100
	extra_range = 3
	use_sound_tokens = TRUE

/datum/looping_sound/invokelightning
	mid_sounds = list('sound/magic/charging_lightning.ogg')
	mid_length = 130
	volume = 100
	extra_range = 3
	use_sound_tokens = TRUE

/datum/looping_sound/invokeholy
	mid_sounds = list('sound/magic/holycharging.ogg')
	mid_length = 320
	volume = 100
	extra_range = 3
	use_sound_tokens = TRUE

/datum/looping_sound/invokeascendant
	mid_sounds = list('sound/magic/chargingold.ogg')
	mid_length = 320
	volume = 100
	extra_range = 5
	use_sound_tokens = TRUE

/datum/looping_sound/flailswing
	mid_sounds = list('sound/combat/wooshes/flail_swing.ogg')
	mid_length = 7
	volume = 100


/datum/intent/hit
	name = "打击"
	icon_state = "instrike"
	attack_verb = list("击打", "打击")
	item_d_type = "blunt"
	chargetime = 0
	swingdelay = 0

/datum/intent/stab
	name = "刺击"
	icon_state = "instab"
	attack_verb = list("刺击")
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	animname = "stab"
	item_d_type = "stab"
	blade_class = BCLASS_STAB
	chargetime = 0
	swingdelay = 0

/datum/intent/stab/militia
	name = "民兵刺击"
	damfactor = 1.1
	penfactor = PEN_HEAVY

/datum/intent/pick //now like icepick intent, we really went in a circle huh
	name = "啄刺"
	icon_state = "inpick"
	attack_verb = list("啄刺","贯穿")
	hitsound = list('sound/combat/hits/pick/genpick (1).ogg', 'sound/combat/hits/pick/genpick (2).ogg')
	penfactor = PEN_BSTEEL
	animname = "strike"
	item_d_type = "stab"
	blade_class = BCLASS_PICK
	chargetime = 0
	clickcd = 14 // Just like knife pick!
	swingdelay = 12

/datum/intent/pick/bad	//One-handed intents
	name = "迟缓啄刺"
	icon_state = "inpick"
	attack_verb = list("啄刺","贯穿")
	hitsound = list('sound/combat/hits/pick/genpick (1).ogg', 'sound/combat/hits/pick/genpick (2).ogg')
	penfactor = PEN_BSTEEL
	animname = "strike"
	item_d_type = "stab"
	blade_class = BCLASS_PICK
	chargetime = 0
	clickcd = 16 // Just like knife pick!
	swingdelay = 16

/datum/intent/pick/ranged
	name = "远距啄刺"
	icon_state = "inpick"
	attack_verb = list("刺击", "贯穿")
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	penfactor = PEN_BSTEEL
	damfactor = 1.1
	clickcd = CLICK_CD_CHARGED
	releasedrain = 4
	reach = 2
	no_early_release = TRUE
	blade_class = BCLASS_PICK
	effective_range = 2
	effective_range_type = EFF_RANGE_EXACT

/datum/intent/shoot //shooting crossbows or other guns, no parrydrain
	name = "射击"
	icon_state = "inshoot"
	tranged = 1
	warnie = "aimwarn"
	item_d_type = "stab"
	chargetime = 0.1
	no_early_release = FALSE
	noaa = TRUE
	charging_slowdown = 3
	warnoffset = 20
	var/strength_check = FALSE //used when we fire HEAVY bows

/datum/intent/shoot/prewarning()
	if(masteritem && mastermob)
		mastermob.visible_message(span_warning("[mastermob]举起[masteritem]瞄准！"))

/datum/intent/arc
	name = "弧射"
	icon_state = "inarc"
	tranged = 1
	warnie = "aimwarn"
	item_d_type = "blunt"
	chargetime = 0
	no_early_release = FALSE
	noaa = TRUE
	charging_slowdown = 3
	warnoffset = 20
	var/strength_check = FALSE //used when we fire HEAVY bows

/datum/intent/proc/arc_check()
	return FALSE

/datum/intent/arc/arc_check()
	return TRUE

/datum/intent/arc/prewarning()
	if(masteritem && mastermob)
		mastermob.visible_message(span_warning("[mastermob]举起[masteritem]瞄准！"))

/datum/intent/swing //swinging a sling, no parrydrain
	name = "甩投"
	icon_state = "inshoot"
	tranged = 1
	warnie = "aimwarn"
	item_d_type = "stab"
	chargetime = 0.1
	no_early_release = FALSE
	noaa = TRUE
	charging_slowdown = 3
	warnoffset = 20

/datum/intent/swing/prewarning()
	if(masteritem && mastermob)
		mastermob.visible_message(span_warning("[mastermob]挥动了[masteritem]！"))

/datum/intent/unarmed
	unarmed = TRUE

/datum/intent/unarmed/punch
	name = "拳击"
	icon_state = "inpunch"
	attack_verb = list("拳击", "刺拳击打", "重击", "打击")
	chargetime = 0
	noaa = FALSE
	animname = "bite"
	hitsound = list('sound/combat/hits/punch/punch (1).ogg', 'sound/combat/hits/punch/punch (2).ogg', 'sound/combat/hits/punch/punch (3).ogg')
	misscost = 1
	releasedrain = 1
	swingdelay = 0
	clickcd = CLICK_CD_QUICK
	rmb_ranged = TRUE
	blade_class = BCLASS_PUNCH
	miss_text = "一拳挥空"
	miss_sound = "punchwoosh"
	item_d_type = "blunt"
	intent_intdamage_factor = 1

/datum/intent/unarmed/punch/rmb_ranged(atom/target, mob/user)
	if(user.stat >= UNCONSCIOUS)
		return
	if(ismob(target))
		var/mob/M = target
		var/list/targetl = list(target)
		var/mob/living/L = user
		var/taunticon = "taunt"
		var/custom_offset = 21
		var/taunt_message = "[user]挑衅着[M]!"
		var/is_pacifist = istype(L.patron, /datum/patron/divine/eora) || HAS_TRAIT(L, TRAIT_PACIFISM)
		if(M.mind)
			if(is_pacifist)
				taunticon = "thumbsdown"
				custom_offset = 24
				taunt_message = "[user]不赞同地斥责了[M]！"
			else
				if(istype(L.patron, /datum/patron/inhumen/graggar))
					taunticon = "midfinger"
					custom_offset = 23
					taunt_message = "[user]粗鲁地朝[M]竖起了中指！"

				else if(L.get_stress_amount() > 10 || L.get_flaw(/datum/charflaw/paranoid))
					taunticon = "midfinger"
					custom_offset = 23
					taunt_message = "[user]朝[M]竖起了中指！"
			L.play_overhead_private_rclickemote(targetl, taunticon, custom_offset)
			to_chat(M, span_taunt(taunt_message))
			user.visible_message(span_taunt(taunt_message), span_taunt(taunt_message), ignored_mobs = targetl)
			user.emote("taunt")
			user.changeNext_move(CLICK_CD_FAST) // Mostly to prevent spamming the animation too heavily.
		else
			if(is_pacifist)
				taunticon = "thumbsdown"
				custom_offset = 24
				taunt_message = "[user]不赞同地斥责了[M]！"

			user.visible_message(span_taunt(taunt_message), span_taunt(taunt_message), ignored_mobs = targetl)
			user.emote("taunt")

			M.taunted(user)
			if(M.ai_controller)
				M.ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, user)
				M.ai_controller.set_blackboard_key(BB_HIGHEST_THREAT_MOB, user)
			var/datum/component/ai_aggro_system/aggro = M.GetComponent(/datum/component/ai_aggro_system)
			if(aggro)
				aggro.add_threat_to_mob(user, 300)
	return

/datum/intent/unarmed/claw
	name = "抓挠"
	//icon_state
	attack_verb = list("撕扯", "抓挠", "爪击")
	chargetime = 0
	animname = "blank22"
	hitsound = list('sound/combat/hits/punch/punch (1).ogg', 'sound/combat/hits/punch/punch (2).ogg', 'sound/combat/hits/punch/punch (3).ogg')
	misscost = 1
	releasedrain = 1	//More than punch cus pen factor.
	swingdelay = 0
	penfactor = PEN_NONE
	blade_class = BCLASS_CUT
	miss_text = "挥爪扑空"
	miss_sound = "punchwoosh"
	item_d_type = "slash"


/datum/intent/unarmed/shove
	name = "推搡"
	icon_state = "inshove"
	attack_verb = list("推搡", "推开")
	chargetime = 0
	noaa = TRUE
	force_autoaim = TRUE
	rmb_ranged = TRUE
	misscost = 5
	item_d_type = "blunt"

/datum/intent/unarmed/shove/rmb_ranged(atom/target, mob/user)
	if(user.stat >= UNCONSCIOUS)
		return
	if(ismob(target))
		var/mob/M = target
		var/list/targetl = list(target)
		user.visible_message(span_blue("[user] 挥手驱赶 [M] 。"), span_blue("我挥手驱赶[M]。"), ignored_mobs = targetl)
		if(M.mind)
			var/mob/living/L = user
			L.play_overhead_private_rclickemote(targetl, "dismiss")
			user.changeNext_move(CLICK_CD_FAST)	// Mostly to prevent spamming the animation too heavily.
			to_chat(M, span_blue("[user]挥手要我走开。"))
		else
			M.shood(user)
	return

/datum/intent/unarmed/grab
	name = "抓取"
	icon_state = "ingrab"
	attack_verb = list("抓住")
	chargetime = 0
	noaa = TRUE
	force_autoaim = TRUE
	rmb_ranged = TRUE
	releasedrain = 2
	misscost = 8
	item_d_type = "blunt"

/datum/intent/unarmed/grab/rmb_ranged(atom/target, mob/user)
	if(user.stat >= UNCONSCIOUS)
		return
	if(ismob(target))
		var/mob/M = target
		var/list/targetl = list(target)
		user.visible_message(span_yellow("[user]示意[M]靠近。"), span_yellow("我示意[M]靠近。"), ignored_mobs = targetl)
		if(M.mind)
			var/mob/living/L = user
			L.play_overhead_private_rclickemote(targetl, "beckon")
			user.changeNext_move(CLICK_CD_FAST)	// Mostly to prevent spamming the animation too heavily.
			to_chat(M, span_yellow("[user]示意我靠近。"))
		else
			M.beckoned(user)
	return

/datum/intent/unarmed/help
	name = "触碰"
	icon_state = "intouch"
	chargetime = 0
	noaa = TRUE
	dodgeable_intent = FALSE
	misscost = 0
	releasedrain = 0
	rmb_ranged = TRUE

/datum/intent/unarmed/help/rmb_ranged(atom/target, mob/user)
	if(user.stat >= UNCONSCIOUS)
		return
	if(ismob(target))
		var/mob/M = target
		var/list/targetl = list(target)
		user.visible_message(span_green("[user]友善地朝[M]挥了挥手。"), span_green("我友善地朝[M]挥了挥手。"), ignored_mobs = targetl)
		if(M.mind)	// Waving at an NPC doesn't need to show this.
			var/mob/living/L = user
			L.play_overhead_private_rclickemote(targetl, "wavefriendly")
			user.changeNext_move(CLICK_CD_FAST)	// Mostly to prevent spamming the animation too heavily.
			to_chat(M, span_green("[user]友善地向我挥手。"))
	return

/datum/intent/simple/headbutt
	name = "头槌"
	icon_state = "instrike"
	attack_verb = list("头槌撞击", "冲撞")
	animname = "blank22"
	blade_class = BCLASS_BLUNT
	hitsound = "punch_hard"
	chargetime = 0
	penfactor = PEN_NONE
	swingdelay = 0
	item_d_type = "blunt"

/datum/intent/simple/claw
	name = "抓挠"
	icon_state = "instrike"
	attack_verb = list("爪击", "啄击")
	animname = "blank22"
	blade_class = BCLASS_CUT
	hitsound = "smallslash"
	chargetime = 0
	penfactor = PEN_NONE
	swingdelay = 3
	miss_text = "挥击落空"
	item_d_type = "slash"

/datum/intent/simple/bite
	name = "啃咬"
	icon_state = "instrike"
	attack_verb = list("啃咬")
	animname = "blank22"
	blade_class = BCLASS_CUT
	hitsound = "smallslash"
	chargetime = 0
	penfactor = PEN_NONE
	swingdelay = 3
	item_d_type = "stab"


/datum/intent/simple/axe
	name = "劈砍"
	icon_state = "instrike"
	attack_verb = list("劈砍", "砍击", "猛砸")
	animname = "blank22"
	blade_class = BCLASS_CUT
	hitsound = list("genchop", "genslash")
	chargetime = 0
	penfactor = PEN_NONE
	swingdelay = 3
	item_d_type = "slash"

/datum/intent/simple/spear
	name = "枪刺"
	icon_state = "instrike"
	attack_verb = list("刺击", "刺穿")
	animname = "blank22"
	blade_class = BCLASS_CUT
	hitsound = list("genthrust", "genstab")
	chargetime = 0
	penfactor = PEN_NONE
	swingdelay = 3
	item_d_type = "stab"

/datum/intent/bless
	name = "祝福"
	icon_state = "inbless"
	no_attack = TRUE

/datum/intent/weep
	name = "悲泣"
	icon_state = "inweep"
	no_attack = TRUE
	dodgeable_intent = FALSE
	parriable_intent = FALSE

/datum/intent/effect
	blade_class = BCLASS_EFFECT
	var/datum/status_effect/intent_effect	//Status effect this intent will apply on a successful hit (damage not needed)
	var/list/target_parts					//Targeted bodyparts which will apply the effect. Leave blank for anywhere on the body.

/datum/intent/effect/daze
	name = "眩晕打击"
	icon_state = "indaze"
	attack_verb = list("击晕")
	animname = "strike"
	hitsound = list('sound/combat/hits/blunt/daze_hit.ogg')
	chargetime = 0
	penfactor = PEN_NONE
	swingdelay = 6
	damfactor = 1
	item_d_type = "blunt"
	intent_effect = /datum/status_effect/debuff/dazed
	target_parts = list(BODY_ZONE_HEAD)
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR

/*/datum/intent/effect/daze/shield
	intent_effect = /datum/status_effect/debuff/dazed/shield
	swingdelay = 3 */

/datum/intent/hand
	name = "手部"
	icon_state = "inuse"
	no_attack = TRUE
	noaa = TRUE

/datum/intent/hand/clean
	name = "净化"
	icon_state = "intouch"

/datum/intent/hand/draw
	name = "抽取"
	icon_state = "indraw"

/datum/intent/hand/light
	name = "轻度"
	icon_state = "inlight"

/datum/intent/hand/sense
	name = "感知"
	icon_state = "insense"

/datum/intent/hand/spark
	name = "点火"
	icon_state = "inspark"
