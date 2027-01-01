#define EQUALIZED_GLOW "equalizer glow"

// T0: Determine the net mammon value of target

/obj/effect/proc_holder/spell/invoked/appraise
	name = "鉴价"
	desc = "告诉你某人身上携带了多少玛门，以及神经锁里存了多少。"
	overlay_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	action_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	overlay_state = "appraise"
	releasedrain = 10
	chargedrain = 0
	chargetime = 0
	range = 2
	warnie = "sydwarning"
	movement_interrupt = FALSE
	invocation_type = "none"
	associated_skill = /datum/skill/magic/holy
	antimagic_allowed = TRUE
	recharge_time = 5 SECONDS
	miracle = TRUE
	devotion_cost = 0

/obj/effect/proc_holder/spell/invoked/appraise/free // distinct from secular appraise (bandits still use matthios to read people. soul)
	miracle = FALSE

/obj/effect/proc_holder/spell/invoked/appraise/secular
	name = "世俗鉴价"
	overlay_icon = 'icons/mob/actions/genericmiracles.dmi'
	action_icon = 'icons/mob/actions/genericmiracles.dmi'
	overlay_state = "appraise"
	range = 2
	associated_skill = /datum/skill/misc/reading // idk reading is like Accounting right
	miracle = FALSE
	devotion_cost = 0 //Merchants are not clerics


/obj/effect/proc_holder/spell/invoked/appraise/cast(list/targets, mob/living/user)
	if(ishuman(targets[1]))
		var/mob/living/carbon/human/target = targets[1]
		if(HAS_TRAIT(target, TRAIT_GUARD_RAISED) && target != user)
			to_chat(user, "<font color='yellow'>我看不出来......</font>")
			if(prob(50 + ((target.STAPER - 10) * 10)))
				to_chat(target, span_warning("有一双窥探的眼睛落在了我身上......"))
			return
		var/mammonsonperson = get_mammons_in_atom(target)
		var/mammonsinbank = SStreasury.get_balance(target)
		var/totalvalue = mammonsinbank + mammonsonperson
		to_chat(user, ("<font color='yellow'>[target]身上带着[mammonsonperson]枚玛门，神经锁中存有[mammonsinbank]枚，总计[totalvalue]枚玛门。</font>"))
// T1 - Take value of item in hand, apply that as healing. Destroys item.

/obj/effect/proc_holder/spell/invoked/transact
	name = "交易"
	desc = "献祭你手中的一件物品，为自己施加一个持续治疗，其强度取决于物品价值。"
	overlay_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	action_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	overlay_state = "transact"
	releasedrain = 30
	chargedrain = 0
	chargetime = 0
	range = 4
	warnie = "sydwarning"
	movement_interrupt = FALSE
	invocation_type = "none"
	associated_skill = /datum/skill/magic/holy
	antimagic_allowed = TRUE
	recharge_time = 20 SECONDS
	miracle = TRUE
	devotion_cost = 20


/obj/effect/proc_holder/spell/invoked/transact/cast(list/targets, mob/living/user)
	. = ..()
	var/obj/item/held_item = user.get_active_held_item()
	if(!held_item)
		to_chat(user, span_info("我需要有价值的东西，才能完成这笔交易......"))
		return
	var/helditemvalue = held_item.get_real_price()
	if(!helditemvalue)
		to_chat(user, span_info("这东西毫无价值，在这样的交易中派不上用场。"))
		return
	if(helditemvalue<10)
		to_chat(user, span_info("这东西价值太低，在这样的交易中派不上用场。"))
		return
	if(isliving(targets[1]))
		var/mob/living/target = targets[1]
		if(HAS_TRAIT(target, TRAIT_PSYDONITE))
			user.playsound_local(user, 'sound/magic/PSY.ogg', 100, FALSE, -1)
			target.visible_message(span_info("[target]微微一颤，神迹随之消散。"), span_notice("一股迟钝的暖意在我心中升起，却又如来时一般迅速消退。"))
			playsound(target, 'sound/magic/PSY.ogg', 100, FALSE, -1)
			return FALSE
		user.visible_message(span_notice("交易已经完成，[target]沐浴在强化之中！"))
		to_chat(user, "<font color='yellow'>[held_item]突然在空气中燃尽，我的交易被接受了。</font>")
		if(iscarbon(target))
			var/mob/living/carbon/C = target
			var/datum/status_effect/buff/healing/heal_effect = C.apply_status_effect(/datum/status_effect/buff/healing)
			heal_effect.healing_on_tick = helditemvalue/2
			playsound(user, 'sound/combat/hits/burn (2).ogg', 100, TRUE)
			qdel(held_item)
		else
			target.adjustBruteLoss(helditemvalue/2)
			target.adjustFireLoss(helditemvalue/2)
			playsound(user, 'sound/combat/hits/burn (2).ogg', 100, TRUE)
			qdel(held_item)
		return TRUE
	revert_cast()
	return FALSE

// T2 We're going to debuff a targets stats = to the difference between us and them in total stats.

/obj/effect/proc_holder/spell/invoked/equalize
	name = "均衡"
	desc = "与你的目标建立一种稍向自己倾斜的平衡。从他们身上汲取力量、速度与体质。"
	overlay_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	action_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	overlay_state = "equalize"
	clothes_req = FALSE
	associated_skill = /datum/skill/magic/holy
	chargedloop = /datum/looping_sound/invokeascendant
	sound = 'sound/magic/swap.ogg'
	chargedrain = 0
	chargetime = 50
	releasedrain = 60
	no_early_release = TRUE
	antimagic_allowed = TRUE
	movement_interrupt = FALSE
	recharge_time = 2 MINUTES
	range = 4


/obj/effect/proc_holder/spell/invoked/equalize/cast(list/targets, mob/living/user)
	if(ishuman(targets[1]))
		var/mob/living/target = targets[1]
		target.apply_status_effect(/datum/status_effect/debuff/equalizedebuff)
		user.apply_status_effect(/datum/status_effect/buff/equalizebuff)
		return TRUE
	revert_cast()
	return FALSE


// buff
/datum/status_effect/buff/equalizebuff
	id = "equalize"
	alert_type = /atom/movable/screen/alert/status_effect/buff/equalized
	effectedstats = list(STATKEY_STR = 2, STATKEY_CON = 2, STATKEY_SPD = 2)
	duration = 1 MINUTES
	var/outline_colour = "#FFD700"


/atom/movable/screen/alert/status_effect/buff/equalized
	name = "均衡"
	desc = "天平被巧妙地轻轻按住，平衡已然建立。"

/datum/status_effect/buff/equalizebuff/on_apply()
	. = ..()
	owner.add_filter(EQUALIZED_GLOW, 2, list("type" = "outline", "color" = outline_colour, "alpha" = 200, "size" = 1))

/datum/status_effect/buff/equalizebuff/on_remove()
	. = ..()
	owner.remove_filter(EQUALIZED_GLOW)
	to_chat(owner, "<font color='yellow'>我的联结消退了，被夺走的火焰回到了他们身上。</font>")


// debuff
/datum/status_effect/debuff/equalizedebuff
	id = "equalize"
	alert_type = /atom/movable/screen/alert/status_effect/buff/equalized
	effectedstats = list(STATKEY_STR = -2, STATKEY_CON = -2, STATKEY_SPD = -2)
	duration = 1 MINUTES
	var/outline_colour = "#FFD700"

/atom/movable/screen/alert/status_effect/debuff/equalized
	name = "均衡"
	desc = "我的火焰被夺走了！"

/datum/status_effect/debuff/equalizedebuff/on_apply()
	. = ..()
	owner.add_filter(EQUALIZED_GLOW, 2, list("type" = "outline", "color" = outline_colour, "alpha" = 200, "size" = 1))

/datum/status_effect/debuff/equalizedebuff/on_remove()
	. = ..()
	owner.remove_filter(EQUALIZED_GLOW)
	to_chat(owner, "<font color='yellow'>我的火焰回来了！</font>")



//T3 COUNT WEALTH, HURT TARGET/APPLY EFFECTS BASED ON AMOUNT OF WEALTH. AT 500+, OLD STYLE CHURNS THE TARGET.

/obj/effect/proc_holder/spell/invoked/churnwealthy
	name = "财富碾磨"
	desc = "以目标贪欲的重量反噬其身，财富越多，造成的伤害与附加效果越强。"
	overlay_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	action_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	overlay_state = "churn_wealthy"
	clothes_req = FALSE
	associated_skill = /datum/skill/magic/holy
	chargedloop = /datum/looping_sound/invokeascendant
	chargedrain = 0
	chargetime = 50
	releasedrain = 90
	no_early_release = TRUE
	antimagic_allowed = TRUE
	movement_interrupt = FALSE
	recharge_time = 2 MINUTES
	range = 4


/obj/effect/proc_holder/spell/invoked/churnwealthy/cast(list/targets, mob/living/user)
	if(ishuman(targets[1]))
		var/mob/living/carbon/human/target = targets[1]

		if(user.z != target.z) //Stopping no-interaction snipes
			to_chat(user, "<font color='yellow'>自由之神要求我在同一层地面上直面[target]，方可完成交易。</font>")
			revert_cast()
			return
		var/mammonsonperson = get_mammons_in_atom(target)
		var/mammonsinbank = SStreasury.get_balance(target)
		var/totalvalue = mammonsinbank + mammonsonperson
		if(HAS_TRAIT(target, TRAIT_NOBLE))
			totalvalue += 101 // We're ALWAYS going to do a medium level smite minimum to nobles.
		if(totalvalue <=10)
			to_chat(user, "<font color='yellow'>[target]并无财富可供反噬。</font>")
			revert_cast()
			return
		if(totalvalue <=30)
			user.say("财富化作祸殃！")
			target.visible_message(span_danger("[target]被圣光灼烧！"), span_userdanger("我感到自己的财富重压正在灼烧我的灵魂！"))
			target.adjustFireLoss(30)
			playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
			return
		if(totalvalue <=60)
			user.say("财富化作祸殃！")
			target.visible_message(span_danger("[target]被圣光灼烧！"), span_userdanger("我感到自己的财富重压正在灼烧我的灵魂！"))
			target.adjustFireLoss(60)
			playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
			return
		if(totalvalue <=100)
			user.say("财富化作祸殃！")
			target.visible_message(span_danger("[target]被圣光灼烧！"), span_userdanger("我感到自己的财富重压正在灼烧我的灵魂！"))
			target.adjustFireLoss(80)
			target.Stun(20)
			playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
			return
		if(totalvalue <=200)
			user.say("自由之神降下斥责！")
			target.visible_message(span_danger("[target]被圣光灼烧！"), span_userdanger("我感到财富的重压正在撕扯我的灵魂！"))
			target.adjustFireLoss(100)
			target.adjust_fire_stacks(7, /datum/status_effect/fire_handler/fire_stacks/divine)
			target.Stun(20)
			target.ignite_mob()
			playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
			return
		if(totalvalue <=500)
			user.say("自由之神降下斥责！")
			target.visible_message(span_danger("[target]被圣光灼烧！"), span_userdanger("我感到财富的重压正在撕扯我的灵魂！"))
			target.adjustFireLoss(120)
			target.adjust_fire_stacks(9, /datum/status_effect/fire_handler/fire_stacks/divine)
			target.ignite_mob()
			target.Stun(40)
			playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
			return
		if(totalvalue <= 1000)
			target.visible_message(span_danger("[target]遭受圣光神罚！"), span_userdanger("我感到财富的重压正将我的灵魂生生撕裂！"))
			user.say("你的最后一笔交易！自由之神斥退你！！")
			target.Stun(60)
			target.emote("agony")
			target.adjustFireLoss(140)
			target.adjust_fire_stacks(9, /datum/status_effect/fire_handler/fire_stacks/divine)
			target.ignite_mob()
			playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
			explosion(get_turf(target), light_impact_range = 1, flame_range = 1, smoke = FALSE, cause = "财富碾磨", culprit = user, adminlog = FALSE)
			return
		if(totalvalue >=1001) //THE POWER OF MY STAND: 'EXPLODE AND DIE INSTANTLY'
			target.visible_message(span_danger("[target]的皮肤开始骇人地剥落并燃烧，亮得宛如熔化的金属！"), span_userdanger("我的四肢在痛苦中燃烧......"))
			user.say("无可计量的财富，迎来你的最终交易！！")
			target.Stun(80)
			target.emote("agony")
			target.adjustFireLoss(50)
			target.adjust_fire_stacks(9, /datum/status_effect/fire_handler/fire_stacks/divine)
			target.ignite_mob()
			playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
			explosion(get_turf(target), light_impact_range = 1, flame_range = 1, smoke = FALSE, cause = "财富碾磨", culprit = user, adminlog = FALSE)
			sleep(80)

			target.visible_message(span_danger("[target]的肢体撕裂成金币与宝石！"), span_userdanger("财富。力量。我最后所见，是一张龙口将我撕成两半。我的脏腑尽化金银。"))
			playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
			playsound(user, 'sound/magic/whiteflame.ogg', 100, TRUE)
			explosion(get_turf(target), light_impact_range = 1, flame_range = 1, smoke = FALSE, cause = "财富碾磨", culprit = user, adminlog = FALSE)
			new /obj/item/roguecoin/silver/pile(target.loc)
			new /obj/item/roguecoin/gold/pile(target.loc)
			new /obj/item/roguegem/random(target.loc)
			new /obj/item/roguegem/random(target.loc)

			var/list/possible_limbs = list()
			for(var/zone in list(BODY_ZONE_R_ARM, BODY_ZONE_L_ARM, BODY_ZONE_R_LEG, BODY_ZONE_L_LEG))
				var/obj/item/bodypart/limb = target.get_bodypart(zone)
				if(limb)
					possible_limbs += limb
				var/limbs_to_gib = min(rand(1, 4), possible_limbs.len)
				for(var/limb_index in 1 to limbs_to_gib)
					var/obj/item/bodypart/selected_limb = pick(possible_limbs)
					possible_limbs -= selected_limb
					if(selected_limb?.drop_limb())
						var/turf/limb_turf = get_turf(selected_limb) || get_turf(target) || target.drop_location()
						if(limb_turf)
							new /obj/effect/decal/cleanable/blood/gibs/limb(limb_turf)

			return

// T3: Rally Matthios' followers around the People's Banner

/obj/effect/proc_holder/spell/invoked/twilight_commieflag
	name = "民众之旗"
	desc = "召出马西奥斯的旗帜，号召同伴集结。持旗时，你与附近的盟友能抵抗减速，重燃斗志。"
	clothes_req = FALSE
	overlay_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	action_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	overlay_state = "peoplesbanner"
	invocations = list(
		"同伴们，到自由之父的旗帜下来！",
		"我们要从他们冰冷的手中夺回自由！",
	)
	invocation_type = "shout"
	chargedrain = 0
	chargetime = 2 SECONDS
	releasedrain = 30
	chargedloop = /datum/looping_sound/invokeascendant
	associated_skill = /datum/skill/magic/holy
	devotion_cost = 90
	miracle = TRUE
	recharge_time = 5 MINUTES
	sound = list('sound/magic/whiteflame.ogg')
	no_early_release = TRUE
	movement_interrupt = TRUE
	antimagic_allowed = TRUE
	charging_slowdown = 3
	glow_color = "#FFD700"
	glow_intensity = GLOW_INTENSITY_LOW
	conjured_item_glow = "#FFD700"

/obj/effect/proc_holder/spell/invoked/twilight_commieflag/cast(list/targets, mob/living/user = usr)
	if(user.get_num_arms(FALSE) < 1 || (user.get_inactive_held_item() && user.get_active_held_item()))
		to_chat(user, span_notice("我得腾出一只手来举旗！"))
		revert_cast(user)
		return FALSE

	dispel_conjured_item()
	var/obj/item/rogueweapon/spear/matthios_standard/banner = new(user.drop_location())
	user.put_in_hands(banner)
	ADD_TRAIT(banner, TRAIT_NODROP, ABSTRACT_ITEM_TRAIT)
	var/skill = user.get_skill_level(/datum/skill/magic/holy)
	banner.wdefense += skill
	banner.wdefense_dynamic += skill
	banner.force = min(5 * skill, 30)
	banner.update_force_dynamic()
	set_conjured_item(banner)
	return TRUE

/obj/item/rogueweapon/spear/matthios_standard
	name = "民众之旗"
	desc = "反抗暴政与压迫的人们聚在这面旗帜下。旗上绣着自由之父马西奥斯的印记。"
	force = 0
	force_wielded = 0
	wdefense = 1
	possible_item_intents = list(/datum/intent/spear/thrust)
	icon = 'icons/roguetown/weapons/polearms64.dmi'
	icon_state = "matthios_standard"
	resistance_flags = FIRE_PROOF
	var/next_aura_update = 0

/obj/item/rogueweapon/spear/matthios_standard/Initialize(mapload)
	. = ..()
	update_aura()
	START_PROCESSING(SSfastprocess, src)

/obj/item/rogueweapon/spear/matthios_standard/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	return ..()

/obj/item/rogueweapon/spear/matthios_standard/process()
	if(world.time < next_aura_update)
		return
	next_aura_update = world.time + 5 SECONDS
	update_aura()

/obj/item/rogueweapon/spear/matthios_standard/proc/update_aura()
	var/turf/banner_turf = get_turf(src)
	if(!banner_turf)
		return
	for(var/mob/living/carbon/human/H in range(7, banner_turf))
		if(istype(H.patron, /datum/patron/inhumen/matthios))
			H.apply_status_effect(/datum/status_effect/buff/twilight_peoplesbanner)
		else
			H.apply_status_effect(/datum/status_effect/debuff/twilight_peoplesbanner)

/obj/item/rogueweapon/spear/matthios_standard/attack_self(mob/living/user)
	to_chat(user, span_notice("你开始撤去[src.name]……"))
	if(do_after(user, 3 SECONDS, src))
		qdel(src)

/atom/movable/screen/alert/status_effect/buff/twilight_peoplesbanner
	name = "民众之旗"
	desc = "看见马西奥斯的印记，我又有了再战的勇气！"
	icon_state = "peoplesbanner_buff"
	icon = 'icons/mob/actions/matthiosmiracles.dmi'

/datum/status_effect/buff/twilight_peoplesbanner
	id = "twilight_peoplesbanner"
	alert_type = /atom/movable/screen/alert/status_effect/buff/twilight_peoplesbanner
	effectedstats = list(STATKEY_WIL = 3)
	tick_interval = 5 SECONDS

/datum/status_effect/proc/has_matthios_banner_in_range()
	var/turf/owner_turf = get_turf(owner)
	if(!owner_turf)
		return FALSE
	for(var/obj/item/rogueweapon/spear/matthios_standard/banner in range(7, owner_turf))
		if(get_dist(owner, banner) <= 7)
			return TRUE
	for(var/mob/living/carbon/human/H in range(7, owner_turf))
		if(get_dist(owner, H) > 7)
			continue
		if(istype(H.get_inactive_held_item(), /obj/item/rogueweapon/spear/matthios_standard) || istype(H.get_active_held_item(), /obj/item/rogueweapon/spear/matthios_standard))
			return TRUE
	return FALSE

/datum/status_effect/buff/twilight_peoplesbanner/process()
	. = ..()
	if(!has_matthios_banner_in_range())
		owner.remove_status_effect(/datum/status_effect/buff/twilight_peoplesbanner)

/datum/status_effect/buff/twilight_peoplesbanner/on_apply()
	. = ..()
	ADD_TRAIT(owner, TRAIT_IGNORESLOWDOWN, id)
	ADD_TRAIT(owner, TRAIT_LONGSTRIDER, id)
	owner.add_stress(/datum/stressevent/twilight_peoplesbanner_good)

/datum/status_effect/buff/twilight_peoplesbanner/on_remove()
	. = ..()
	REMOVE_TRAIT(owner, TRAIT_IGNORESLOWDOWN, id)
	REMOVE_TRAIT(owner, TRAIT_LONGSTRIDER, id)
	owner.remove_stress(/datum/stressevent/twilight_peoplesbanner_good)

/atom/movable/screen/alert/status_effect/debuff/twilight_peoplesbanner
	name = "民众之旗"
	desc = "那可憎的印记！他们竟敢如此？！"
	icon_state = "peoplesbanner_debuff"
	icon = 'icons/mob/actions/matthiosmiracles.dmi'

/datum/status_effect/debuff/twilight_peoplesbanner
	id = "twilight_peoplesbanner_debuff"
	alert_type = /atom/movable/screen/alert/status_effect/debuff/twilight_peoplesbanner
	tick_interval = 5 SECONDS

/datum/status_effect/debuff/twilight_peoplesbanner/process()
	. = ..()
	if(!has_matthios_banner_in_range())
		owner.remove_status_effect(/datum/status_effect/debuff/twilight_peoplesbanner)

/datum/status_effect/debuff/twilight_peoplesbanner/on_apply()
	. = ..()
	owner.add_stress(/datum/stressevent/twilight_peoplesbanner_bad)

/datum/status_effect/debuff/twilight_peoplesbanner/on_remove()
	. = ..()
	owner.remove_stress(/datum/stressevent/twilight_peoplesbanner_bad)

/datum/stressevent/twilight_peoplesbanner_good
	timer = 999 MINUTES
	stressadd = -3
	desc = span_green("看见马西奥斯的印记，我又有了再战的勇气！")

/datum/stressevent/twilight_peoplesbanner_bad
	timer = 999 MINUTES
	stressadd = 3
	desc = span_red("那可憎的印记！他们竟敢如此？！")

//T4 Raze

/obj/effect/proc_holder/spell/invoked/raze
	name = "焚尽"
	desc = "向前方扇形区域吐出窃来的圣火，灼伤敌人、点燃地面。神圣技能越高，伤害越大。这火能将不配之人的遗体烧成灰。"
	overlay_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	action_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	overlay_state = "breath"
	sound = 'sound/misc/bamf.ogg'
	chargedloop = /datum/looping_sound/invokefire
	recharge_time = 2 MINUTES
	chargedrain = 0
	chargetime = 1 SECONDS
	releasedrain = 30
	no_early_release = TRUE
	movement_interrupt = TRUE
	charging_slowdown = 1
	invocation_type = "none"
	associated_skill = /datum/skill/magic/holy
	devotion_cost = 90
	miracle = TRUE
	range = 3
	var/delay = 12
	var/strike_delay = 2
	var/damage = 20
	var/cone_range = 3

/obj/effect/proc_holder/spell/invoked/raze/gilded_dragon
	devotion_cost = 0
	miracle = FALSE
	recharge_time = 90 SECONDS

/obj/effect/proc_holder/spell/invoked/raze/cast(list/targets, mob/living/user = usr)
	. = ..()
	var/turf/target_turf = get_turf(targets[1])
	var/turf/source_turf = get_turf(user)
	if(!target_turf || !source_turf || target_turf.z != source_turf.z || target_turf == source_turf)
		return FALSE

	var/direction = get_dir(source_turf, target_turf)
	if(!direction)
		return FALSE
	var/left_dir
	var/right_dir
	switch(direction)
		if(NORTH, SOUTH)
			left_dir = WEST
			right_dir = EAST
		if(EAST, WEST)
			left_dir = NORTH
			right_dir = SOUTH
		if(NORTHEAST, SOUTHWEST)
			left_dir = NORTHWEST
			right_dir = SOUTHEAST
		if(NORTHWEST, SOUTHEAST)
			left_dir = NORTHEAST
			right_dir = SOUTHWEST

	for(var/distance in 1 to cone_range)
		var/turf/center = source_turf
		for(var/i in 1 to distance)
			center = get_step(center, direction)
		if(!center)
			continue

		var/list/current_wave = list(center)
		for(var/offset in 1 to distance - 1)
			var/turf/left_turf = center
			var/turf/right_turf = center
			for(var/j in 1 to offset)
				left_turf = get_step(left_turf, left_dir)
				right_turf = get_step(right_turf, right_dir)
			if(left_turf)
				current_wave |= left_turf
			if(right_turf)
				current_wave |= right_turf

		var/tile_delay = delay + (strike_delay * (distance - 1))
		for(var/turf/affected_turf in current_wave)
			if(!(affected_turf in view(source_turf)))
				continue
			new /obj/effect/temp_visual/trap/firebreath(affected_turf, tile_delay)
			addtimer(CALLBACK(src, PROC_REF(ignite), affected_turf, user), tile_delay)

	user.visible_message(span_yellow("[user]猛地吐出一团烈焰！"))
	user.Immobilize(15)
	return TRUE

/obj/effect/proc_holder/spell/invoked/raze/proc/ignite(turf/damage_turf, mob/living/caster)
	if(!damage_turf)
		return
	new /obj/effect/temp_visual/firebreath_actual(damage_turf)
	playsound(damage_turf, 'sound/magic/fireball.ogg', 50, TRUE)

	var/total_damage = damage + caster.get_skill_level(associated_skill)
	for(var/mob/living/target in damage_turf)
		if(target == caster)
			continue
		target.adjustFireLoss(total_damage)
		to_chat(target, span_userdanger("烈焰灼伤了你！"))
		if(target.stat == DEAD && (!target.mind || (!target.key && !target.get_ghost(FALSE, TRUE))))
			addtimer(CALLBACK(target, TYPE_PROC_REF(/mob/living, dust)), 2 SECONDS)

	new /obj/effect/hotspot(damage_turf)

/obj/effect/temp_visual/trap/firebreath
	icon = 'icons/effects/effects.dmi'
	icon_state = "impact_bullet"
	duration = 10 SECONDS
	layer = MASSIVE_OBJ_LAYER

/obj/effect/temp_visual/firebreath_actual
	icon = 'icons/effects/fire.dmi'
	icon_state = "2"
	light_outer_range = 2
	light_color = "#FF6A00"
	duration = 1 SECONDS

// T4: The Free-God's draconic wrath

/obj/effect/proc_holder/spell/self/wingsoffreedom
	name = "自由之翼"
	desc = "化作马西奥斯最强大的形貌——巨龙。凡人之躯无法长久承受龙形，但只要祂的神力尚在，你就能将这暴政横行的世界付之一炬。"
	overlay_state = "wingsoffreedom"
	overlay_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	action_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	glow_color = "#FFD700"
	clothes_req = FALSE
	human_req = FALSE
	chargedrain = 0
	chargetime = 0
	recharge_time = 60 MINUTES
	cooldown_min = 60 MINUTES
	invocations = list("我要将这暴君的世界烧成灰烬！！")
	invocation_type = "shout"
	associated_skill = /datum/skill/magic/holy
	devotion_cost = 200
	miracle = TRUE


/obj/effect/proc_holder/spell/self/wingsoffreedom/cast(list/targets, mob/living/carbon/human/user = usr)
	. = ..()

	if(user.restrained() || user.incapacitated())
		to_chat(user, span_warning("遭受束缚或无法行动时，我不能变形！"))
		revert_cast(user)
		return FALSE

	if(user.has_status_effect(/datum/status_effect/debuff/submissive))
		to_chat(user, span_warning("你的意志已经溃散，无法变形。"))
		revert_cast(user)
		return FALSE

	if(istype(user, /mob/living/carbon/human/species/wildshape))
		revert_cast(user)
		return FALSE

	if(!do_after(user, 10 SECONDS, target = user))
		to_chat(user, span_userdanger("你无法集中精神完成变形！"))
		revert_cast(user)
		return FALSE

	if(istype(get_area(user), /area/rogue/indoors/ravoxarena))
		to_chat(user, span_userdanger("我想化龙，却被一股力量逼退！拉沃克斯在这一界太强了！"))
		revert_cast(user)
		return FALSE

	user.Stun(30)
	user.Knockdown(30)
	INVOKE_ASYNC(user, TYPE_PROC_REF(/mob/living/carbon/human, wildshape_transformation_twilight_dragon), /mob/living/carbon/human/species/wildshape/dragon_matthios)

	return TRUE

//ARMOR
/obj/item/clothing/suit/roguetown/armor/regenerating/skin/twilight_dragon_skin
	slot_flags = null
	name = "龙鳞"
	desc = "几乎无物可破。"
	icon_state = null
	body_parts_covered = FULL_BODY
	body_parts_inherent = FULL_BODY
	armor = ARMOR_DRAGONSKIN
	blocksound = SOFTHIT
	blade_dulling = DULLING_BASHCHOP
	sewrepair = FALSE
	max_integrity = 800
	item_flags = DROPDEL | SKIN_ARMOR
	repair_time = 60 SECONDS

// Mob itself
/mob/living/carbon/human/species/wildshape/dragon_matthios
	name = "鎏金巨龙"
	desc = "巨龙统治天空的年代早已远去，它们的力量却依旧令人敬畏。那副庞然凶相之下，眼中流露出古老的智慧。"
	race = /datum/species/dragon_matthios
	footstep_type = FOOTSTEP_MOB_HEAVY
	ambushable = FALSE
	skin_armor = new /obj/item/clothing/suit/roguetown/armor/regenerating/skin/twilight_dragon_skin
	wildshape_icon = 'modular/icons/mob/96x96/ratwood_dragon.dmi'
	wildshape_icon_state = "dragon_cool"
	pixel_x = -32
	pixel_y = -16
	var/swooping = NONE

/mob/living/carbon/human/species/wildshape/dragon_matthios/gain_inherent_skills()
	if(mind)
		adjust_skillrank(/datum/skill/combat/wrestling, SKILL_LEVEL_MASTER, TRUE)
		adjust_skillrank(/datum/skill/combat/unarmed, SKILL_LEVEL_MASTER, TRUE)
		adjust_skillrank(/datum/skill/misc/swimming, SKILL_LEVEL_EXPERT, TRUE)
		adjust_skillrank(/datum/skill/misc/athletics, SKILL_LEVEL_MASTER, TRUE)
		adjust_skillrank(/datum/skill/magic/arcane, SKILL_LEVEL_EXPERT, TRUE)
		adjust_skillrank(/datum/skill/magic/holy, SKILL_LEVEL_EXPERT, TRUE)

		STASTR = 15
		STACON = 14
		STAWIL = 14
		STAPER = 10
		STASPD = 6
		STAINT = 10

		AddSpell(new /obj/effect/proc_holder/spell/self/twilight_dragonclaws)
		AddSpell(new /obj/effect/proc_holder/spell/invoked/gilded_swoop)
		AddSpell(new /obj/effect/proc_holder/spell/invoked/raze/gilded_dragon)
		var/datum/action/cooldown/spell/projectile/fireball/fireball = new /datum/action/cooldown/spell/projectile/fireball
		var/datum/action/cooldown/spell/projectile/spitfire/spitfire = new /datum/action/cooldown/spell/projectile/spitfire

		fireball.Grant(src)
		spitfire.Grant(src)

		AddSpell(new /obj/effect/proc_holder/spell/self/dragon_respite)
		src.apply_status_effect(/datum/status_effect/buff/twilight_dragon_form)

		real_name = "鎏金巨龙"

#define GILDED_SWOOP_DAMAGEABLE 1
#define GILDED_SWOOP_INVULNERABLE 2
#define GILDED_SWOOP_HEIGHT 270
#define GILDED_SWOOP_DIRECTION_CHANGE_RANGE 5

/obj/effect/proc_holder/spell/invoked/gilded_swoop
	name = "金翼俯冲"
	recharge_time = 30 SECONDS
	overlay_state = "dendor"
	chargetime = 0
	range = 15
	antimagic_allowed = TRUE

/obj/effect/proc_holder/spell/invoked/gilded_swoop/cast(list/targets, mob/living/user = usr)
	if(!istype(user, /mob/living/carbon/human/species/wildshape/dragon_matthios))
		return FALSE
	var/mob/living/carbon/human/species/wildshape/dragon_matthios/dragon = user
	return dragon.gilded_swoop(targets[1])

/obj/effect/temp_visual/gilded_dragon_flight
	icon = 'modular/icons/mob/96x96/ratwood_dragon.dmi'
	icon_state = "dragon_cool"
	layer = ABOVE_ALL_MOB_LAYER
	pixel_x = -32
	duration = 10
	randomdir = FALSE

/obj/effect/temp_visual/gilded_dragon_flight/Initialize(mapload, negative)
	. = ..()
	INVOKE_ASYNC(src, PROC_REF(flight), negative)

/obj/effect/temp_visual/gilded_dragon_flight/proc/flight(negative)
	if(negative)
		animate(src, pixel_x = -GILDED_SWOOP_HEIGHT*0.1, pixel_z = GILDED_SWOOP_HEIGHT*0.15, time = 3, easing = BOUNCE_EASING)
	else
		animate(src, pixel_x = GILDED_SWOOP_HEIGHT*0.1, pixel_z = GILDED_SWOOP_HEIGHT*0.15, time = 3, easing = BOUNCE_EASING)
	sleep(3)
	icon_state = "dragon_swoop"
	if(negative)
		animate(src, pixel_x = -GILDED_SWOOP_HEIGHT, pixel_z = GILDED_SWOOP_HEIGHT, time = 7)
	else
		animate(src, pixel_x = GILDED_SWOOP_HEIGHT, pixel_z = GILDED_SWOOP_HEIGHT, time = 7)

/obj/effect/temp_visual/gilded_dragon_flight/end
	pixel_x = GILDED_SWOOP_HEIGHT
	pixel_z = GILDED_SWOOP_HEIGHT
	duration = 10

/obj/effect/temp_visual/gilded_dragon_flight/end/flight(negative)
	if(negative)
		pixel_x = -GILDED_SWOOP_HEIGHT
		animate(src, pixel_x = -32, pixel_z = 0, time = 5)
	else
		animate(src, pixel_x = -32, pixel_z = 0, time = 5)

/obj/effect/temp_visual/gilded_dragon_flight/end
	icon = 'modular/icons/mob/96x96/ratwood_dragon.dmi'
	icon_state = "dragon_cool"

/mob/living/carbon/human/species/wildshape/dragon_matthios/proc/gilded_swoop(atom/movable/manual_target)
	if(stat || swooping || !manual_target || QDELETED(manual_target))
		return FALSE
	var/turf/target_turf = get_turf(manual_target)
	if(!target_turf || target_turf.z != z)
		return FALSE

	playsound(loc, 'sound/vo/mobs/vdragon/drgnroar.ogg', 50, TRUE, -1)
	swooping |= GILDED_SWOOP_DAMAGEABLE
	movement_type = FLYING
	density = FALSE
	var/old_icon_state = icon_state
	icon_state = "shadow"
	visible_message("<span class='boldwarning'>[src]振翅冲上高空！</span>")

	var/negative
	var/initial_x = x
	if(target_turf.x < initial_x)
		negative = TRUE
	else if(target_turf.x > initial_x)
		negative = FALSE
	else
		negative = prob(50)
	var/obj/effect/temp_visual/gilded_dragon_flight/F = new(loc, negative)

	negative = !negative
	var/oldtransform = transform
	var/oldalpha = alpha
	alpha = 255
	animate(src, alpha = 204, transform = matrix()*0.9, time = 3, easing = BOUNCE_EASING)
	for(var/i in 1 to 3)
		sleep(1)
		if(QDELETED(src) || stat == DEAD)
			qdel(F)
			if(stat == DEAD)
				swooping &= ~GILDED_SWOOP_DAMAGEABLE
				animate(src, alpha = oldalpha, transform = oldtransform, time = 0, flags = ANIMATION_END_NOW)
			return FALSE
	animate(src, alpha = 100, transform = matrix()*0.7, time = 7)
	swooping |= GILDED_SWOOP_INVULNERABLE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	SLEEP_CHECK_DEATH(7)

	while(manual_target && !QDELETED(manual_target) && loc != get_turf(manual_target))
		forceMove(get_step(src, get_dir(src, manual_target)))
		SLEEP_CHECK_DEATH(0.5)

	var/descent_time = 10
	if(negative)
		if(ISINRANGE(x, initial_x + 1, initial_x + GILDED_SWOOP_DIRECTION_CHANGE_RANGE))
			negative = FALSE
	else if(ISINRANGE(x, initial_x - GILDED_SWOOP_DIRECTION_CHANGE_RANGE, initial_x - 1))
		negative = TRUE
	new /obj/effect/temp_visual/gilded_dragon_flight/end(loc, negative)
	new /obj/effect/temp_visual/dragon_swoop(loc)
	animate(src, alpha = 255, transform = oldtransform, descent_time)
	SLEEP_CHECK_DEATH(descent_time)
	icon_state = old_icon_state
	swooping &= ~GILDED_SWOOP_INVULNERABLE
	mouse_opacity = initial(mouse_opacity)
	playsound(loc, 'sound/misc/meteorimpact.ogg', 200, TRUE)
	for(var/mob/living/L in orange(3, src))
		if(L.stat == DEAD)
			continue
		L.adjustBruteLoss(75)
		if(L && !QDELETED(L))
			var/throw_dir = get_dir(src, L)
			if(L.loc == loc)
				throw_dir = pick(GLOB.alldirs)
			var/throwtarget = get_edge_target_turf(src, throw_dir)
			L.throw_at(throwtarget, 3)
			visible_message(span_warning("[L]被[src]远远震开！"))
	for(var/mob/M in range(7, src))
		shake_camera(M, 15, 1)
	movement_type = GROUND
	density = TRUE
	SLEEP_CHECK_DEATH(1)
	swooping &= ~GILDED_SWOOP_DAMAGEABLE
	return TRUE

/mob/living/carbon/human/species/wildshape/dragon_matthios/apply_damage(damage = 0, damagetype = BRUTE, def_zone = null, blocked = FALSE, forced = FALSE, spread_damage = FALSE)
	if(swooping & GILDED_SWOOP_INVULNERABLE)
		return FALSE
	return ..()

#undef GILDED_SWOOP_DAMAGEABLE
#undef GILDED_SWOOP_INVULNERABLE
#undef GILDED_SWOOP_HEIGHT
#undef GILDED_SWOOP_DIRECTION_CHANGE_RANGE

/obj/effect/proc_holder/spell/self/dragon_respite
	name = "巨龙休憩"
	desc = "伏下庞大的身躯，让窃来的圣火弥合鳞甲与血肉。"
	overlay_icon = 'icons/mob/actions/genericmiracles.dmi'
	action_icon = 'icons/mob/actions/genericmiracles.dmi'
	overlay_state = "lesserheal"
	glow_color = "#FFD700"
	glow_intensity = GLOW_INTENSITY_LOW
	releasedrain = 0
	chargedrain = 0
	chargetime = 0
	antimagic_allowed = TRUE
	recharge_time = 20 SECONDS
	invocation_type = "none"
	associated_skill = /datum/skill/magic/holy
	miracle = FALSE
	devotion_cost = 0

/obj/effect/proc_holder/spell/self/dragon_respite/cast(list/targets, mob/living/carbon/human/user = usr)
	. = ..()
	if(!istype(user, /mob/living/carbon/human/species/wildshape/dragon_matthios))
		revert_cast(user)
		return FALSE

	to_chat(user, span_info("我伏下身躯，让窃来的圣火修补鳞甲……"))
	var/ticks_done = 0

	while(do_after(user, 5 SECONDS, target = user))
		var/brute = user.getBruteLoss()
		var/burn = user.getFireLoss()
		var/brute_heal = -7
		var/burn_heal = -7

		if(brute > 100)
			brute_heal = -9
		if(brute > 150)
			brute_heal = -11
		if(brute > 200)
			brute_heal = -13
		if(brute > 300)
			brute_heal = -15
		if(brute > 350)
			brute_heal = -17
		if(brute > 400)
			brute_heal = -21

		if(burn > 100)
			burn_heal = -9
		if(burn > 150)
			burn_heal = -11
		if(burn > 200)
			burn_heal = -13
		if(burn > 300)
			burn_heal = -15
		if(burn > 350)
			burn_heal = -17
		if(burn > 400)
			burn_heal = -21

		playsound(user, 'sound/magic/psydonrespite.ogg', 100, TRUE)
		new /obj/effect/temp_visual/heal_rogue(get_turf(user), "#FFD700")
		new /obj/effect/temp_visual/heal_rogue(get_turf(user), "#FFD700")
		user.adjustBruteLoss(brute_heal)
		user.adjustFireLoss(burn_heal)
		ticks_done++

		if(user.getBruteLoss() <= 0 && user.getFireLoss() <= 0)
			break

	if(!ticks_done)
		to_chat(user, span_warning("我的思绪乱了，再也静不下来。"))
		revert_cast(user)
		return FALSE

	return TRUE

/datum/species/dragon_matthios
	name = "鎏金巨龙"
	id = "dragon_matthios"
	changesource_flags = WABBAJACK
	species_traits = list(NO_UNDERWEAR, NO_ORGAN_FEATURES, NO_BODYPART_FEATURES)
	inherent_traits = list(
		TRAIT_TOXIMMUNE,
		TRAIT_NOPAINSTUN,
		TRAIT_NOFIRE,
		TRAIT_NIGHT_VISION,
		TRAIT_BASHDOORS,
		TRAIT_STRONGBITE,
		TRAIT_STEELHEARTED,
		TRAIT_BLOOD_RESISTANCE,
		TRAIT_DEATHBYSNUSNU,
		TRAIT_ORGAN_EATER,
		TRAIT_WILD_EATER,
		TRAIT_HARDDISMEMBER,
		TRAIT_PIERCEIMMUNE,
		TRAIT_NOFALLDAMAGE1,
		TRAIT_MASSIVE_PINTLE,
		TRAIT_DUALWIELDER,
		TRAIT_CRITICAL_RESISTANCE,
		TRAIT_SHOCKIMMUNE,
		TRAIT_BREADY,
		TRAIT_LONGSTRIDER,
		TRAIT_KNEESTINGER_IMMUNITY
	)
	inherent_biotypes = MOB_HUMANOID
	no_equip = list(SLOT_SHIRT, SLOT_HEAD, SLOT_WEAR_MASK, SLOT_ARMOR, SLOT_GLOVES, SLOT_SHOES, SLOT_PANTS, SLOT_CLOAK, SLOT_BELT, SLOT_BACK_R, SLOT_BACK_L, SLOT_S_STORE, SLOT_RING, SLOT_NECK)
	nojumpsuit = 1
	sexes = 1
	offset_features = list(OFFSET_HANDS = list(0,2), OFFSET_HANDS_F = list(0,2))
	organs = list(
		ORGAN_SLOT_BRAIN = /obj/item/organ/brain,
		ORGAN_SLOT_HEART = /obj/item/organ/heart,
		ORGAN_SLOT_LUNGS = /obj/item/organ/lungs,
		ORGAN_SLOT_EYES = /obj/item/organ/eyes/night_vision,
		ORGAN_SLOT_EARS = /obj/item/organ/ears,
		ORGAN_SLOT_TONGUE = /obj/item/organ/tongue/wild_tongue,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach,
		ORGAN_SLOT_APPENDIX = /obj/item/organ/appendix,
		)

	languages = list(
		/datum/language/draconic,
		/datum/language/common,
	)

/datum/species/dragon_matthios/send_voice(mob/living/carbon/human/human)
	playsound(get_turf(human), pick('sound/vo/mobs/vw/aggro (1).ogg','sound/vo/mobs/vw/aggro (2).ogg'), 80, TRUE, -1)

/datum/species/dragon_matthios/regenerate_icons(mob/living/carbon/human/human)
	human.icon = 'modular/icons/mob/96x96/ratwood_dragon.dmi'
	human.base_intents = list(INTENT_HELP, INTENT_DISARM, INTENT_GRAB)
	human.icon_state = "dragon_cool"
	human.update_damage_overlays()
	return TRUE

/datum/species/dragon_matthios/on_species_gain(mob/living/carbon/carbon, datum/species/old_species)
	. = ..()
	RegisterSignal(carbon, COMSIG_MOB_SAY, PROC_REF(handle_speech))

/datum/species/dragon_matthios/update_damage_overlays(mob/living/carbon/human/human)
	human.remove_overlay(DAMAGE_LAYER)
	return TRUE

/datum/intent/simple/twilight_dragon_cut
	name = "爪击"
	clickcd = 12
	icon_state = "incut"
	blade_class = BCLASS_CUT
	attack_verb = list("抓挠", "撕咬", "撕裂")
	animname = "cut"
	hitsound = list('sound/combat/hits/bladed/smallslash (1).ogg', 'sound/combat/hits/bladed/smallslash (2).ogg', 'sound/combat/hits/bladed/smallslash (3).ogg')
	penfactor = PEN_MEDIUM
	reach = 1
	dodgeable_intent = TRUE
	parriable_intent = TRUE
	miss_text = "利爪划过空气！"
	miss_sound = "bluntswoosh"
	item_d_type = "slash"

/datum/intent/simple/twilight_dragon_chop
	name = "爪劈"
	icon_state = "inchop"
	blade_class = BCLASS_CHOP
	attack_verb = list("抓挠", "撕咬", "撕裂")
	animname = "chop"
	hitsound = list('sound/combat/hits/bladed/genslash (1).ogg', 'sound/combat/hits/bladed/genslash (2).ogg', 'sound/combat/hits/bladed/genslash (3).ogg')
	penfactor = PEN_HEAVY
	dodgeable_intent = FALSE
	parriable_intent = FALSE
	swingdelay = 0.8 SECONDS
	swingdelay_type = SWINGDELAY_PENALTY
	miss_text = "利爪划过空气！"
	miss_sound = "bluntwooshlarge"
	item_d_type = "slash"
	damfactor = 1.5

/datum/intent/mace/smash/twilight_dragon_smash
	name = "猛扫"
	desc = "以龙躯的力量猛击对手，造成普通伤害并将其击退、减速。力量低于 10 时无附加效果；此后效果随力量增长，至 15 封顶，击退距离为 1 至 5 格。每 5 秒只能对同一目标触发一次。倒地目标的击退距离减半。"
	icon_state = "insmash"
	reach = 2
	chargetime = 1
	penfactor = PEN_LIGHT

/datum/intent/mace/strike/twilight_dragon_strike
	name = "裂甲击"
	miss_text = "一击落空！"
	miss_sound = "bluntwooshlarge"
	attack_verb = list("猛击", "重击", "撕扯")
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR

/obj/item/rogueweapon/twilight_dragon_claw
	name = "龙爪"
	desc = "相传真龙曾将合金融入爪中，好在搏杀时更具威力。无论传说真假，这双受马西奥斯祝福的利爪都绝不逊色。"
	item_state = null
	lefthand_file = null
	righthand_file = null
	icon = 'icons/roguetown/weapons/unarmed32.dmi'
	max_blade_int = 600
	max_integrity = 600
	force = 30
	block_chance = 25
	wdefense = 8
	special = /datum/special_intent/greatflail_swing
	blade_dulling = DULLING_SHAFT_WOOD
	associated_skill = /datum/skill/combat/unarmed
	wlength = WLENGTH_NORMAL
	wbalance = WBALANCE_NORMAL
	w_class = WEIGHT_CLASS_NORMAL
	can_parry = TRUE
	sharpness = IS_SHARP
	parrysound = "bladedmedium"
	swingsound = list('sound/combat/hits/blunt/genblunt (1).ogg','sound/combat/hits/blunt/genblunt (2).ogg','sound/combat/hits/blunt/genblunt (3).ogg','sound/combat/hits/blunt/flailhit.ogg')
	possible_item_intents = list(/datum/intent/simple/twilight_dragon_cut, /datum/intent/simple/twilight_dragon_chop, /datum/intent/mace/smash/twilight_dragon_smash, /datum/intent/mace/strike/twilight_dragon_strike)
	parrysound = list('sound/combat/parry/parrygen.ogg')
	embedding = list("embedded_pain_multiplier" = 0, "embed_chance" = 0, "embedded_fall_chance" = 0)
	item_flags = DROPDEL
	experimental_inhand = FALSE

/obj/item/rogueweapon/twilight_dragon_claw/right
	icon_state = "claw_r"

/obj/item/rogueweapon/twilight_dragon_claw/left
	icon_state = "claw_l"

/obj/item/rogueweapon/twilight_dragon_claw/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_NODROP, TRAIT_GENERIC)
	ADD_TRAIT(src, TRAIT_NOEMBED, TRAIT_GENERIC)

/obj/effect/proc_holder/spell/self/twilight_dragonclaws
	name = "显露龙爪"
	desc = "伸出或收回刀刃般锋利的龙爪。"
	overlay_state = "claws"
	glow_color = "#FFD700"
	glow_intensity = GLOW_INTENSITY_LOW
	antimagic_allowed = TRUE
	recharge_time = 2 SECONDS
	ignore_cockblock = TRUE
	var/extended = FALSE

/obj/effect/proc_holder/spell/self/twilight_dragonclaws/cast(mob/user = usr)
	..()
	var/obj/item/rogueweapon/twilight_dragon_claw/left/left = user.get_active_held_item()
	var/obj/item/rogueweapon/twilight_dragon_claw/right/right = user.get_inactive_held_item()

	if(extended)
		if(istype(left, /obj/item/rogueweapon/twilight_dragon_claw))
			user.dropItemToGround(left, TRUE)
			qdel(left)

		if(istype(right, /obj/item/rogueweapon/twilight_dragon_claw))
			user.dropItemToGround(right, TRUE)
			qdel(right)

		extended = FALSE
		return

	left = new(user, 1)
	right = new(user, 2)
	user.put_in_hands(left, TRUE, FALSE, TRUE)
	user.put_in_hands(right, TRUE, FALSE, TRUE)
	extended = TRUE


/datum/status_effect/buff/twilight_dragon_form
	id = "twilight_dragon_form"
	alert_type = /atom/movable/screen/alert/status_effect/buff/twilight_dragon_form
	duration = 10 MINUTES

/datum/status_effect/buff/twilight_dragon_form/short
	id = "twilight_dragon_form_short"
	alert_type = /atom/movable/screen/alert/status_effect/buff/twilight_dragon_form
	duration = 30 SECONDS

/atom/movable/screen/alert/status_effect/buff/twilight_dragon_form
	name = "巨龙形态"
	desc = "烧吧！把他们全烧光！"
	icon_state = "wingsoffreedom_buff"
	icon = 'icons/mob/actions/matthiosmiracles.dmi'

/datum/status_effect/buff/twilight_dragon_form/on_remove()
	. = ..()
	if(ishuman(owner))
		var/mob/living/carbon/human/H = owner
		if(H.stat != DEAD)
			H.wildshape_untransform_twilight_dragon(FALSE)

#define TRAIT_SOURCE_WILDSHAPE "wildshape_transform"

/mob/living/carbon/human/species/wildshape/dragon_matthios/death(gibbed, nocutscene = FALSE)
	wildshape_untransform_twilight_dragon(TRUE, gibbed)

/mob/living/carbon/human/proc/wildshape_transformation_twilight_dragon(shapepath)
	if(!mind)
		log_runtime("NO MIND ON [src.name] WHEN TRANSFORMING")
	Paralyze(1, ignore_canstun = TRUE)
	//before we shed our items, save our neck and ring, if we have any, so we can quickly rewear them
	regenerate_icons()
	icon = null
	var/oldinv = invisibility
	invisibility = INVISIBILITY_MAXIMUM
	cmode = FALSE
	if(client)
		SSdroning.play_area_sound(get_area(src), client)

	var/mob/living/carbon/human/species/wildshape/dragon_matthios/W = new shapepath(loc) //We crate a new mob for the wildshaping player to inhabit

	W.set_patron(src.patron)
	W.gender = gender
	W.regenerate_icons()
	W.stored_mob = src
	playsound(W.loc, 'sound/body/shapeshift-start.ogg', 100, FALSE, 3)
	src.forceMove(W)
	W.after_creation()
	W.stored_language = new
	W.stored_language.copy_known_languages_from(src)
	W.stored_skills = ensure_skills().known_skills.Copy()
	W.stored_experience = ensure_skills().skill_experience.Copy()
	W.voice_color = voice_color
	W.cmode_music_override = cmode_music_override
	W.cmode_music_override_name = cmode_music_override_name

	W.bleedsuppress = bleedsuppress
	bleed_rate = 0
	bleedsuppress = TRUE
	W.set_nutrition(nutrition)
	W.set_hydration(hydration)

	mind.transfer_to(W)
	for(var/obj/effect/proc_holder/S in W.mind.spell_list)
		if(!istype(S, /obj/effect/proc_holder/spell/self/wingsoffreedom))
			W.stored_spells += list(S.type)
			W.mind.RemoveSpell(S)
	skills?.known_skills = list()
	skills?.skill_experience = list()
	W.grant_language(/datum/language/draconic)
	W.base_intents = list(INTENT_HELP, INTENT_DISARM, INTENT_GRAB)
	W.update_a_intents()

	if(getorganslot(ORGAN_SLOT_PENIS))
		var/obj/item/organ/penis/knotted/big/dragon_penis = new()
		dragon_penis.Insert(W, TRUE, FALSE)
		dragon_penis.set_massive(TRUE)
	var/static/list/dragon_genitals = list(
		ORGAN_SLOT_TESTICLES = /obj/item/organ/testicles,
		ORGAN_SLOT_BREASTS = /obj/item/organ/breasts,
		ORGAN_SLOT_VAGINA = /obj/item/organ/vagina,
	)
	for(var/slot in dragon_genitals)
		if(getorganslot(slot) && !W.getorganslot(slot))
			var/organ_type = dragon_genitals[slot]
			var/obj/item/organ/genital = new organ_type()
			genital.Insert(W, TRUE, FALSE)

	// temporal traits so our body won't die or snore
	ADD_TRAIT(src, TRAIT_NOSLEEP, TRAIT_SOURCE_WILDSHAPE)
	ADD_TRAIT(src, TRAIT_NOBREATH, TRAIT_SOURCE_WILDSHAPE)
	ADD_TRAIT(src, TRAIT_NOPAIN, TRAIT_SOURCE_WILDSHAPE)
	ADD_TRAIT(src, TRAIT_TOXIMMUNE, TRAIT_SOURCE_WILDSHAPE)
	ADD_TRAIT(src, TRAIT_NOHUNGER, TRAIT_SOURCE_WILDSHAPE)
	ADD_TRAIT(src, TRAIT_NOMOOD, TRAIT_SOURCE_WILDSHAPE)
	ADD_TRAIT(src, TRAIT_PACIFISM, TRAIT_SOURCE_WILDSHAPE) // just an extra layer of protection in case something will go wrong
	src.status_flags |= GODMODE // so they won't die by any means
	invisibility = oldinv

	playsound(W.loc, 'sound/vo/mobs/vdragon/drgnroar.ogg', 100, FALSE, 3)
	W.gain_inherent_skills()
	addtimer(CALLBACK(W, PROC_REF(energy_add), 1000), 3 SECONDS)

/mob/living/carbon/human/proc/wildshape_untransform_twilight_dragon(dead, gibbed)
	if(!stored_mob)
		return
	if(!mind && !dead)
		if(has_status_effect(/datum/status_effect/buff/twilight_dragon_form))
			remove_status_effect(/datum/status_effect/buff/twilight_dragon_form)
		apply_status_effect(/datum/status_effect/buff/twilight_dragon_form/short)
		return
	if(!dead && istype(get_area(src), /area/rogue/indoors/ravoxarena))
		to_chat(src, span_userdanger("我想变回原形，却被一股力量逼退！拉沃克斯在这一界太强了！"))
		if(has_status_effect(/datum/status_effect/buff/twilight_dragon_form))
			remove_status_effect(/datum/status_effect/buff/twilight_dragon_form)
		apply_status_effect(/datum/status_effect/buff/twilight_dragon_form/short)
		return
	var/mob/living/carbon/human/species/wildshape/WA = src
	Paralyze(1, ignore_canstun = TRUE)
	for(var/obj/item/W in src)
		dropItemToGround(W)
	icon = null
	invisibility = INVISIBILITY_MAXIMUM

	var/mob/living/carbon/human/W = stored_mob
	stored_mob = null

	REMOVE_TRAIT(W, TRAIT_NOSLEEP, TRAIT_SOURCE_WILDSHAPE)
	REMOVE_TRAIT(W, TRAIT_NOBREATH, TRAIT_SOURCE_WILDSHAPE)
	REMOVE_TRAIT(W, TRAIT_NOPAIN, TRAIT_SOURCE_WILDSHAPE)
	REMOVE_TRAIT(W, TRAIT_TOXIMMUNE, TRAIT_SOURCE_WILDSHAPE)
	REMOVE_TRAIT(W, TRAIT_NOHUNGER, TRAIT_SOURCE_WILDSHAPE)
	REMOVE_TRAIT(W, TRAIT_NOMOOD, TRAIT_SOURCE_WILDSHAPE)
	REMOVE_TRAIT(W, TRAIT_PACIFISM, TRAIT_SOURCE_WILDSHAPE)
	W.status_flags &= ~GODMODE
	// re-equip our stored neck and ring items, if we have them

	W.bleedsuppress = bleedsuppress
	W.set_nutrition(nutrition)
	W.set_hydration(hydration)

	W.forceMove(get_turf(src))
	mind.transfer_to(W)
	for(var/S in WA.stored_spells)
		if(S)
			W.mind.AddSpell(new S, W)
	if(dead)
		W.visible_message(span_boldwarning("[W]的血肉与骨骼骇人地扭曲着，重新拼成人形，已毫无生息！"), span_userdanger("龙躯生机将尽，我拼命挣脱，可这代价实在太重——"))
	W.copy_known_languages_from(WA.stored_language)
	skills?.known_skills = WA.stored_skills.Copy()
	skills?.skill_experience = WA.stored_experience.Copy()

	playsound(W.loc, 'sound/body/shapeshift-end.ogg', 100, FALSE, 3)
	//Compares the list of spells we had before transformation with those we do now. If there are any that don't match, we remove them
	for(var/obj/effect/proc_holder/spell/originspell in WA.stored_spells)
		for(var/obj/effect/proc_holder/spell/wildspell in W.mind.spell_list)
			if((wildspell != originspell) && !istype(wildspell, /obj/effect/proc_holder/spell/self/wingsoffreedom))
				W.RemoveSpell(wildspell)

	W.regenerate_icons()
	if(!dead)
		to_chat(W, span_userdanger("我恢复了原本的形貌。"))
	else
		W.death(gibbed)

	qdel(src)

#undef TRAIT_SOURCE_WILDSHAPE

/obj/effect/proc_holder/spell/invoked/projectile/fireball/matthios_dragon
	glow_color = GLOW_COLOR_MATTHIOS
	glow_intensity = GLOW_INTENSITY_LOW
	invocation_type = NONE
	recharge_time = 40 SECONDS

/obj/effect/proc_holder/spell/invoked/projectile/spitfire/matthios_dragon
	glow_color = GLOW_COLOR_MATTHIOS
	glow_intensity = GLOW_INTENSITY_LOW
	invocation_type = NONE
	recharge_time = 15 SECONDS

// Golden-Serpent-exclusive T4: Skulduggery
//Skulduggery, lets you slip behind people who attack you
// number of times scales from your miracle tier, then once those "free" dodges are spent, it takes enem skill vs miracle chance
// can grapple attackers by having throw intent on, if attacked again by your target or someone else, either slam them down, or slam them on the attacker
/obj/effect/proc_holder/spell/self/skulduggery
	name = "诡斗术"
	desc = "借马西奥斯的狡黠看破攻势，在对手命中前狠下反手。<br><br>打开投掷模式会主动拦截并擒抱攻击者；关闭时会尽量闪避。"
	action_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	overlay_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	overlay_state = "liberate"
	recharge_time = 8 MINUTES
	sound = 'sound/magic/haste.ogg'
	releasedrain = 10
	miracle = TRUE
	devotion_cost = 70
	antimagic_allowed = FALSE
	range = 0

/obj/effect/proc_holder/spell/self/skulduggery/cast(list/targets, mob/user)
	. = ..()
	if(!ishuman(user))
		revert_cast()
		return FALSE

	var/mob/living/carbon/human/H = user

	if(!H.cmode)
		to_chat(H, span_warning("老兄，得先让我热热血才使得出这招！"))
		revert_cast()
		return FALSE

	if(H.resting)
		H.set_resting(FALSE, FALSE)
		H.visible_message(
			span_warning("[H]一个鲤鱼打挺翻身而起！"),
			span_warning("坏家伙哪有歇着的工夫！")
		)

	H.visible_message(
		span_notice("[H]放松架势，门户大开，双眼泛起金光……"),
		span_notice("真理融入我的目光，我的心神自在游走……")
	)
	H.apply_status_effect(/datum/status_effect/buff/skulduggery)
	H.OffBalance(30)
	return TRUE


/atom/movable/screen/alert/status_effect/buff/skulduggery
	name = "诡斗术"
	desc = span_notice("我准备贴身切入敌人的攻势，狠狠还击。这才是自由民的打法。")
	icon_state = "clash"

/datum/status_effect/buff/skulduggery
	id = "skulduggery"
	duration = 15 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/buff/skulduggery
	status_type = STATUS_EFFECT_REFRESH
	tick_interval = 1 SECONDS
	var/mob/living/carbon/human/grappled
	var/waiting_followup = FALSE
	var/list/grapple_counts = list()
	var/parries_left = 0
	var/refreshes_used = 0

/datum/status_effect/buff/skulduggery/on_creation(mob/living/new_owner, ...)
	RegisterSignal(new_owner, COMSIG_MOB_ITEM_ATTACK, PROC_REF(process_Wattack))
	RegisterSignal(new_owner, COMSIG_MOB_ITEM_BEING_ATTACKED, PROC_REF(process_Wattack))
	RegisterSignal(new_owner, COMSIG_MOB_ITEM_ATTACK_POST_SWINGDELAY, PROC_REF(process_Wattack))
	RegisterSignal(new_owner, COMSIG_MOB_ATTACKED_BY_HAND, PROC_REF(process_Wfist))
	RegisterSignal(new_owner, COMSIG_LIVING_STATUS_STUN, PROC_REF(on_incapacitate))
	RegisterSignal(new_owner, COMSIG_LIVING_STATUS_KNOCKDOWN, PROC_REF(on_incapacitate))
	parries_left = new_owner.get_skill_level(/datum/skill/magic/holy)
	return ..()

/datum/status_effect/buff/skulduggery/on_remove()
	UnregisterSignal(owner, COMSIG_LIVING_STATUS_STUN)
	UnregisterSignal(owner, COMSIG_LIVING_STATUS_KNOCKDOWN)
	UnregisterSignal(owner, COMSIG_MOB_ITEM_ATTACK)
	UnregisterSignal(owner, COMSIG_MOB_ITEM_BEING_ATTACKED)
	UnregisterSignal(owner, COMSIG_MOB_ITEM_ATTACK_POST_SWINGDELAY)
	UnregisterSignal(owner, COMSIG_MOB_ATTACKED_BY_HAND)
	owner.stop_pulling()
	waiting_followup = FALSE
	return ..()

/datum/status_effect/buff/skulduggery/proc/trigger_afterimage(duration = 2)
	if(!owner || owner.GetComponent(/datum/component/after_image))
		return
	var/datum/component/after_image/after_image = owner.AddComponent(/datum/component/after_image)
	spawn(duration)
		if(after_image)
			qdel(after_image)

/datum/status_effect/buff/skulduggery/proc/on_incapacitate()
	SIGNAL_HANDLER
	if(!owner || (!owner.IsKnockdown() && !owner.IsStun()))
		return
	to_chat(owner, span_warning("脚下没站稳！该死——！"))
	qdel(src)

/datum/status_effect/buff/skulduggery/tick()
	. = ..()
	if(!owner)
		return
	if(prob(40))
		trigger_afterimage(2)
		owner.Jitter(1)
	if(waiting_followup && grappled && owner.pulling != grappled)
		waiting_followup = FALSE
		grappled = null

/datum/status_effect/buff/skulduggery/proc/process_Wfist(mob/living/carbon/human/parent, mob/living/carbon/human/attacker, mob/living/carbon/human/defender)
	if(!ishuman(defender))
		return
	if(defender.process_skd(attacker, null))
		return COMPONENT_HAND_NO_ATTACK

/datum/status_effect/buff/skulduggery/proc/process_Wattack(mob/living/parent, mob/living/target, mob/user, obj/item/item)
	if(ishuman(target))
		var/mob/living/carbon/human/human = target
		if(human.process_skd(user, item))
			return COMPONENT_NO_ATTACK

/mob/living/carbon/human/proc/process_skd(mob/living/carbon/human/attacker, obj/item/item)
	var/datum/status_effect/buff/skulduggery/skulduggery = has_status_effect(/datum/status_effect/buff/skulduggery)
	if(!skulduggery)
		return FALSE
	var/success = skulduggery.process_skd(attacker, item)
	if(success && skulduggery.refreshes_used < 3)
		skulduggery.duration += initial(skulduggery.duration)
		skulduggery.refreshes_used++
	return success

/datum/status_effect/buff/skulduggery/proc/process_skd(mob/living/carbon/human/attacker, obj/item/item)
	if(!owner || !ishuman(owner) || !ishuman(attacker) || owner.IsKnockdown() || owner.lying || owner.IsParalyzed() || owner.IsStun() || owner.stat != CONSCIOUS || !(owner.mobility_flags & MOBILITY_STAND))
		return FALSE
	var/mob/living/carbon/human/human = owner
	var/mob/living/carbon/human/assailant = attacker
	if(waiting_followup)
		if(assailant == grappled)
			slam_target(assailant)
		else
			slam_into(assailant)
		return TRUE
	if(assailant.IsKnockdown() || assailant.lying)
		return stomp_prone(assailant)
	if(human.in_throw_mode)
		return attempt_grapple(human, assailant)
	if(!assailant.mind)
		return auto_flank_move(human, assailant)
	return attempt_parry(human, assailant, item)

/datum/status_effect/buff/skulduggery/proc/attempt_grapple(mob/living/carbon/human/human, mob/living/carbon/human/assailant)
	if(assailant.mind)
		if(!grapple_counts[assailant])
			grapple_counts[assailant] = 0
		if(grapple_counts[assailant] >= 2)
			human.visible_message(
				span_warning("[human]伸手去捉[assailant]，却被对方提前看穿了！"),
				span_notice("这招让对方看穿了……没法再抓一次！")
			)
			return FALSE
		grapple_counts[assailant]++
	human.start_pulling(assailant)
	human.setDir(get_dir(human, assailant))
	playsound(human, 'sound/combat/riposte.ogg', 100, TRUE)
	human.visible_message(
		span_boldwarning("[human]截住[assailant]，一把将其擒住！"),
		span_notice("抓住了！")
	)
	human.balloon_alert_to_viewers("诡斗！", "诡斗！", 10)
	grappled = assailant
	waiting_followup = TRUE
	return TRUE

/datum/status_effect/buff/skulduggery/proc/attempt_parry(mob/living/carbon/human/human, mob/living/carbon/human/assailant, obj/item/item)
	if(!item?.associated_skill)
		return FALSE
	var/my_skill = human.get_skill_level(/datum/skill/magic/holy)
	var/enemy_skill = assailant.get_skill_level(item.associated_skill)
	var/skill_diff = my_skill - enemy_skill
	var/base_chance = skill_diff * 10
	var/parry_bonus = parries_left * 20
	var/success_chance = clamp(base_chance + parry_bonus, 0, 90)
	if(!prob(success_chance))
		human.visible_message(
			span_warning("[human]试图看破[assailant]的攻势，却慢了一步！"),
			span_notice("啧，跟不上！")
		)
		parries_left--
		to_chat(owner, span_warning("失手，还剩 [parries_left] 次。（成功率 [success_chance]%）"))
		return FALSE
	if(parries_left > 0)
		parries_left--
	to_chat(owner, span_warning("得手，还剩 [parries_left] 次。（成功率 [success_chance]%）"))
	auto_flank_move(human, assailant)
	return TRUE

/datum/status_effect/buff/skulduggery/proc/is_valid_step(mob/living/carbon/human/human, turf/destination)
	if(!destination || arcyne_validate_blink_dest(destination, human) || istransparentturf(destination))
		return FALSE
	return TRUE

/datum/status_effect/buff/skulduggery/proc/auto_flank_move(mob/living/carbon/human/human, mob/living/carbon/human/assailant)
	if(!human || !assailant)
		return FALSE
	var/original_dir = assailant.dir
	var/turf/left = get_step(assailant, turn(original_dir, 90))
	var/turf/right = get_step(assailant, turn(original_dir, -90))
	var/turf/behind = get_step(assailant, turn(original_dir, 180))
	var/dx = human.x - assailant.x
	var/dy = human.y - assailant.y
	var/turf/side = (dx * dy >= 0) ? left : right
	var/turf/alternate_side = (side == left) ? right : left
	if(!is_valid_step(human, side) || !is_valid_step(human, behind))
		side = alternate_side
		if(!is_valid_step(human, side) || !is_valid_step(human, behind))
			if(!is_valid_step(human, behind))
				return FALSE
			trigger_afterimage(3)
			human.forceMove(behind)
		else
			trigger_afterimage(3)
			human.forceMove(side)
			sleep(1)
			trigger_afterimage(3)
			human.forceMove(behind)
	else
		trigger_afterimage(3)
		human.forceMove(side)
		sleep(1)
		human.forceMove(behind)
		trigger_afterimage(3)
	human.setDir(get_dir(human, assailant))
	if(!assailant.mind)
		assailant.Immobilize(8 SECONDS)
		assailant.OffBalance(8 SECONDS)
		assailant.apply_status_effect(/datum/status_effect/debuff/clickcd, 8 SECONDS)
		if(assailant.mob_biotypes != MOB_UNDEAD && prob(25))
			assailant.emote("huh")
	else
		assailant.apply_status_effect(/datum/status_effect/debuff/clickcd, 2 SECONDS)
	human.visible_message(
		span_boldwarning("[human]身影一晃，已绕到[assailant]背后！"),
		span_notice("太慢了。")
	)
	return TRUE

/datum/status_effect/buff/skulduggery/proc/stomp_prone(mob/living/carbon/human/target)
	if(!target)
		return FALSE
	var/mob/living/carbon/human/human = owner
	human.visible_message(
		span_boldwarning("[target]挥击之际，[human]一脚踹了过去！"),
		span_notice("想打我？吃这一脚吧，蠢货！")
	)
	human.do_attack_animation(target)
	target.adjustBruteLoss(8)
	target.stamina_add(8)
	human.setDir(get_dir(human, target))
	if(!target.mind)
		target.stamina_add(12)
		target.apply_status_effect(/datum/status_effect/debuff/clickcd, 2 SECONDS)
	addtimer(CALLBACK(target, /mob/proc/slamdunked), 1)
	return TRUE

/datum/status_effect/buff/skulduggery/proc/slam_target(mob/living/carbon/human/target)
	if(!target)
		return FALSE
	var/mob/living/carbon/human/human = owner
	var/power = human.get_skill_level(/datum/skill/combat/unarmed) + (human.get_skill_level(/datum/skill/magic/holy) / 2)
	var/resist = target.get_stat(STAT_CONSTITUTION) + (target.get_stat(STAT_SPEED) / 4)
	var/chance = clamp(50 + (power - resist), 10, 90)
	if(prob(chance))
		human.stop_pulling()
		waiting_followup = FALSE
		grappled = null
		human.visible_message(
			span_boldwarning("[human]将[target]倒转过来，头朝下狠狠摔在地上！"),
			span_notice("<i>我使了个巧劲，把对手狠狠摔在地上！</i>")
		)
		human.setDir(get_dir(human, target))
		human.balloon_alert_to_viewers("诡斗重摔！", "诡斗重摔！", 10)
		playsound(get_turf(target), 'sound/combat/wooshes/blunt/wooshhuge (2).ogg', 100, FALSE)
		target.Knockdown(4 SECONDS)
		sleep(3)
		target.apply_status_effect(/datum/status_effect/debuff/clickcd, 4 SECONDS)
		target.adjustBruteLoss(40)
		target.stamina_add(60)
		shake_camera(human, 2, 1)
		shake_camera(target, 2, 1)
		var/da_slam = pick('sound/combat/hits/blunt/genblunt (1).ogg', 'sound/combat/hits/blunt/genblunt (2).ogg', 'sound/combat/hits/blunt/genblunt (3).ogg', 'sound/combat/hits/blunt/flailhit.ogg')
		playsound(target, da_slam, 100, TRUE)
		playsound(target, 'sound/combat/tf2crit.ogg', 100, TRUE)
		if(!target.mind && target.mob_biotypes != MOB_UNDEAD && prob(50))
			target.Unconscious(800)
	else
		human.visible_message(
			span_warning("[target]顶住了摔投，[human]只得一脚将其踹开！"),
			span_notice("摔不动！只能一脚把对手踹开！")
		)
		human.balloon_alert_to_viewers("诡斗飞踢！", "诡斗飞踢！", 10)
		human.setDir(get_dir(human, target))
		playsound(target, 'sound/combat/hits/punch/punch_hard (2).ogg', 100, TRUE)
		target.Knockdown(1 SECONDS)
		var/dir = turn(get_dir(target, human), 180)
		if(dir & (NORTH|SOUTH))
			dir = (dir & NORTH) ? NORTH : SOUTH
		else
			dir = (dir & EAST) ? EAST : WEST
		var/turf/current = get_turf(target)
		for(var/i in 1 to 3)
			var/turf/next = get_step(current, dir)
			if(!next || next.density)
				break
			current = next
		target.throw_at(current, 2, 4)
		waiting_followup = FALSE
	addtimer(CALLBACK(target, /mob/proc/slamdunked), 1)
	grappled = null
	waiting_followup = FALSE

/datum/status_effect/buff/skulduggery/proc/slam_into(mob/living/carbon/human/other)
	if(!other || !grappled)
		return FALSE
	var/mob/living/carbon/human/human = owner
	var/mob/living/carbon/human/grappled_mob = grappled
	human.visible_message(
		span_boldwarning("[human]借力一甩，让[grappled_mob]狠狠撞向[other]！"),
		span_notice("<i>诡斗连招！痛快，再来！</i>")
	)
	human.balloon_alert_to_viewers("诡斗连招！", "诡斗连招！", 10)
	human.setDir(get_dir(human, other))
	var/attack_sound = pick('sound/combat/hits/blunt/genblunt (1).ogg', 'sound/combat/hits/blunt/genblunt (2).ogg', 'sound/combat/hits/blunt/genblunt (3).ogg', 'sound/combat/hits/blunt/flailhit.ogg')
	playsound(other, attack_sound, 100, TRUE)
	grappled_mob.forceMove(get_turf(other))
	grappled_mob.adjustBruteLoss(30)
	other.adjustBruteLoss(30)
	other.stamina_add(25)
	grappled_mob.Knockdown(1 SECONDS)
	other.Knockdown(1 SECONDS)
	shake_camera(human, 2, 1)
	shake_camera(grappled_mob, 2, 1)
	shake_camera(other, 2, 1)
	var/dir = turn(get_dir(other, human), 180)
	if(dir & (NORTH|SOUTH))
		dir = (dir & NORTH) ? NORTH : SOUTH
	else
		dir = (dir & EAST) ? EAST : WEST
	var/turf/current = get_turf(other)
	for(var/i in 1 to 3)
		var/turf/next = get_step(current, dir)
		if(!next || next.density)
			break
		current = next
	other.throw_at(current, 1, 4)
	waiting_followup = FALSE
	addtimer(CALLBACK(src, PROC_REF(_slam_followup), other, grappled_mob), 0.5)
	grappled = null
	waiting_followup = FALSE

/datum/status_effect/buff/skulduggery/proc/_slam_followup(mob/living/carbon/human/other, mob/living/carbon/human/grappled_mob)
	if(!other || !grappled_mob)
		return
	grappled_mob.forceMove(get_turf(other))
	var/list/directions = list(NORTH, SOUTH, EAST, WEST)
	var/turf/step = get_step(grappled_mob, pick(directions))
	if(step && !step.density)
		grappled_mob.forceMove(step)
	addtimer(CALLBACK(grappled_mob, /mob/proc/slamdunked), 1)
	addtimer(CALLBACK(other, /mob/proc/slamdunked), 1)
	if(!grappled_mob.mind && grappled_mob.mob_biotypes != MOB_UNDEAD && prob(50))
		grappled_mob.Unconscious(800)

/mob/proc/slamdunked()
	var/amp = 6
	animate(src, pixel_x = 0, time = 0)
	for(var/i in 1 to 5)
		animate(src, pixel_x = -amp, time = 1)
		animate(src, pixel_x = amp, time = 1)
		amp = round(amp * 0.6)
	animate(src, pixel_x = 0, time = 2)

/// - MATTHIOS REVIVAL - ///


/obj/effect/proc_holder/spell/invoked/resurrect/matthios
	name = "复生之契"
	desc = "与马西奥斯立下契约，使目标复生。作为重获生命的代价，他们将\
	长期背负对祂的债务。手中的任何钱币都会被用于偿还债务。以血换金。"
	debuff_type = /datum/status_effect/debuff/debt_indicator
	alt_required_items = list()
	required_items = list()
	sound = 'sound/magic/slimesquish.ogg'
	chargedloop = /datum/looping_sound/invokeascendant
	harms_undead = FALSE
	recharge_time = 2 MINUTES //Anastasis Equivalent
	overlay_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	overlay_state = "revival"
	action_icon_state = "revival"
	action_icon = 'icons/mob/actions/matthiosmiracles.dmi'
	required_structure = /obj/structure/fluff/psycross/matthios


#define NOBLE_MULTIPLIER 2.5

/datum/component/debt_collector
	var/debt_remaining = 0
	/// There's a couple instances where on_equip() is called twice incorrectly. I'm applying a small cooldown to prevent abuse of this...
	COOLDOWN_DECLARE(next_payment_time)
/datum/component/debt_collector/Initialize(start_debt = 200)
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE

	var/mob/living/carbon/human/human = parent
	if(HAS_TRAIT(human, TRAIT_NOBLE))
		debt_remaining = start_debt * NOBLE_MULTIPLIER
	else
		debt_remaining = start_debt
	RegisterSignal(parent, COMSIG_ITEM_EQUIPPED, PROC_REF(on_equip))

/datum/component/debt_collector/proc/on_equip(mob/living/carbon/human/human, obj/item/equipped_item, slot)
	SIGNAL_HANDLER

	if(slot != ITEM_SLOT_HANDS)
		return

	if(world.time < next_payment_time)
		return

	// Set the cooldown immediately to "lock" this tick
	next_payment_time = world.time + 1

	// Only interact with standard currency, so no marques or psila
	if(istype(equipped_item, /obj/item/roguecoin/gold) || istype(equipped_item, /obj/item/roguecoin/silver) || istype(equipped_item, /obj/item/roguecoin/copper) || istype(equipped_item, /obj/item/roguecoin/gilbranze))
		addtimer(CALLBACK(src, PROC_REF(process_payment), human, equipped_item), 1)

/datum/component/debt_collector/proc/process_payment(mob/living/carbon/human/human, obj/item/roguecoin/coin)
	var/total_real_value = coin.get_real_price()
	if(debt_remaining <= 0)
		clear_debt(human)
		return

	if(total_real_value > debt_remaining)
		var/refund_budget = total_real_value - debt_remaining
		refund_budget = max(0, floor(refund_budget))
		to_chat(human, span_warning("一只金色的手收走了[coin]，并返还了余款。"))

		qdel(coin)
		// We need a delay to stop the old coin pile from merging with the refund prematurely. Delay one tick :D
		// I love coin code!!
		spawn(1)
			var/obj/structure/roguemachine/temp_ref = new /obj/structure/roguemachine()
			temp_ref.budget2change(refund_budget, human)
			qdel(temp_ref)

		debt_remaining = 0
		clear_debt(human)

	else
		debt_remaining -= total_real_value
		to_chat(human, span_warning("当你握住[coin]时，价值[total_real_value]的债务随之消失。剩余债务：[debt_remaining]。"))
		playsound(human, 'sound/foley/coins1.ogg', 50, TRUE)
		qdel(coin)
		if(debt_remaining <= 0)
			clear_debt(human)

/datum/component/debt_collector/proc/clear_debt(mob/living/carbon/human/human)
	to_chat(human, span_nicegreen("你终于卸下了债务的重担！"))
	human.remove_status_effect(/datum/status_effect/debuff/debt_indicator)
	qdel(src)

#undef NOBLE_MULTIPLIER

/atom/movable/screen/alert/status_effect/debuff/debt_indicator
	name = "负债之魂"
	desc = "灵魂的债务沉重地压在你身上，消磨着你的活力。你触碰的通用钱币会被收走，用以平息马西奥斯的索求。"
	icon_state = "pom_regret"

/atom/movable/screen/alert/status_effect/debuff/debt_indicator/examine_ui(mob/user)
	var/list/inspec = list("----------------------")
	inspec += "<br><span class='notice'><b>[name]</b></span>"
	if(desc)
		inspec += "<br>[desc]"

	// Find the component to show the live debt count
	var/datum/component/debt_collector/DC = user.GetComponent(/datum/component/debt_collector)
	if(DC)
		inspec += "<br><span class='boldwarning'>当前债务：[DC.debt_remaining]玛门。</span>"

	// Stat penalties logic from the base proc
	for(var/S in attached_effect?.effectedstats)
		if(attached_effect.effectedstats[S] > 0)
			inspec += "<br><span class='purple'>[get_stat_display_name(S)]</span> \Roman [attached_effect.effectedstats[S]]"
		else if(attached_effect.effectedstats[S] < 0)
			var/newnum = attached_effect.effectedstats[S] * -1
			inspec += "<br><span class='danger'>[get_stat_display_name(S)]</span> \Roman [newnum]"

	inspec += "<br>----------------------"
	to_chat(user, "[inspec.Join()]")

/datum/status_effect/debuff/debt_indicator
	id = "debt_indicator"
	// You should pay off the debt!
	duration = 45 MINUTES
	alert_type = /atom/movable/screen/alert/status_effect/debuff/debt_indicator
	effectedstats = list(
		STATKEY_STR = -2,
		STATKEY_PER = -4,
		STATKEY_CON = -2
	)

/datum/status_effect/debuff/debt_indicator/on_apply()
	. = ..()
	owner.AddComponent(/datum/component/debt_collector, 200)
	to_chat(owner, span_userdanger("冰冷而沉重的压力笼罩你的四肢……你已背上债务。"))

/datum/status_effect/debuff/debt_indicator/on_remove()
	. = ..()
	to_chat(owner, span_nicegreen("压在你灵魂上的重担消散了。你自由了！"))
