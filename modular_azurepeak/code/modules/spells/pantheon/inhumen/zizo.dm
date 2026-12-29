// T1: (fires a bone splinter at a target for brute and bleeding if you're not holding bones in your other hand, fires a significantly stronger bone lance if you are)

/obj/effect/proc_holder/spell/invoked/projectile/profane
	name = "渎骨"
	desc = "射出一枚不洁骨刺，撕裂血肉并造成流血。若你的另一只手握着骨片（或脖子上戴着齐佐十字），你便能诱导出威力强得多的骨矛，足以切断肢体。对头脑简单的生物伤害提高 50%。"
	clothes_req = FALSE
	overlay_icon = 'icons/mob/actions/zizomiracles.dmi'
	action_icon = 'icons/mob/actions/zizomiracles.dmi'
	overlay_state = "profane"
	range = 8
	associated_skill = /datum/skill/magic/arcane
	projectile_type = /obj/projectile/magic/profane
	chargedloop = /datum/looping_sound/invokeholy
	invocations = list("Oblino!")
	invocation_type = "whisper"
	releasedrain = 30
	chargedrain = 0
	chargetime = 1
	no_early_release = TRUE
	movement_interrupt = FALSE
	recharge_time = 4 SECONDS
	hide_charge_effect = TRUE // Left handed magick babe

/obj/effect/proc_holder/spell/invoked/projectile/profane/miracle
	miracle = TRUE
	devotion_cost = 15
	associated_skill = /datum/skill/magic/holy

/obj/effect/proc_holder/spell/invoked/projectile/profane/fire_projectile(mob/living/user, atom/target)
	current_amount--

	var/obj/item/held_item = user.get_active_held_item()
	var/big_cast = FALSE
	if (ishuman(user)) // if we're wearing a zcross, always big-cast
		var/mob/living/carbon/human/human_user = user
		if (istype(human_user.wear_neck, /obj/item/clothing/neck/roguetown/psicross/inhumen)) 
			projectile_type = /obj/projectile/magic/profane/major
			big_cast = TRUE
	
	if (!big_cast && istype(held_item, /obj/item/natural/bundle/bone))
		var/obj/item/natural/bundle/bone/bonez = held_item
		if (bonez.use(1))
			projectile_type = /obj/projectile/magic/profane/major
			big_cast = TRUE
	else if (!big_cast && istype(held_item, /obj/item/natural/bone))
		qdel(held_item)
		projectile_type = /obj/projectile/magic/profane/major
		big_cast = TRUE
	else if (!big_cast && istype(held_item, /obj/item/natural/bundle/bone))
		var/obj/item/natural/bundle/bone/boney_bundle = held_item
		if (boney_bundle.use(1))
			projectile_type = /obj/projectile/magic/profane/major
			big_cast = TRUE

	var/obj/projectile/P = new projectile_type(user.loc)
	P.firer = user
	P.preparePixelProjectile(target, user)
	P.fire()

	if (big_cast)
		user.visible_message(span_danger("[user]凝出一支凶恶骨矛，朝[target]猛然掷去！"), span_notice("我朝[target]掷出了一支凶恶的渎化骨矛！"))
	else
		user.visible_message(span_danger("[user]朝[target]射出了一枚骨刺！"), span_notice("我朝[target]掷出了一枚渎化骨片！"))

	projectile_type = initial(projectile_type)

/obj/projectile/magic/profane
	name = "渎化骨刺"
	icon_state = "chronobolt"
	damage = 20
	damage_type = BRUTE
	nodamage = FALSE
	var/embed_prob = 10
	woundclass = BCLASS_PIERCE
	npc_simple_damage_mult = 1.5

/obj/projectile/magic/profane/major
	name = "渎化骨矛"
	damage = 55
	embed_prob = 30
	woundclass = BCLASS_CUT
	npc_simple_damage_mult = 2

/obj/projectile/magic/profane/on_hit(atom/target, blocked)
	. = ..()
	if (iscarbon(target) && prob(embed_prob))
		if (HAS_TRAIT(target, TRAIT_SIMPLE_WOUNDS))
			var/mob/living/simple_animal/simple_target = target
			simple_target.simple_bleeding += 10
			simple_target.visible_message(span_danger("[src]撕开了[target]的血肉！"), span_userdanger("[src]撕开了我的血肉，鲜血喷涌而出！"))
			return
		var/mob/living/carbon/carbon_target = target
		var/obj/item/bodypart/victim_limb = pick(carbon_target.bodyparts)
		var/obj/item/bone/splinter/our_splinter = new
		victim_limb.add_embedded_object(our_splinter, FALSE, TRUE)
		return

/obj/item/bone/splinter
	name = "骨刺"
	embedding = list(
		"embed_chance" = 100,
		"embedded_pain_chance" = 25,
		"embedded_fall_chance" = 5,
		"embedded_bloodloss" = 5,
	)

/obj/item/bone/splinter/dropped(mob/user, silent)
	. = ..()
	to_chat(user, span_danger("[src]碎成了尘埃......"))
	qdel(src)

// T2: just use lesser animate undead for now

/obj/effect/proc_holder/spell/invoked/raise_undead_formation/miracle
	miracle = TRUE
	devotion_cost = 75
	cabal_affine = TRUE
	to_spawn = 2

// T3: tames bio_type = undead mobs

/obj/effect/proc_holder/spell/invoked/tame_undead/miracle
	miracle = TRUE
	devotion_cost = 75

// T3 Lacrima (plunge your hand into someone's ribs to rip out their impure lux for your diabolical uses)

/obj/effect/proc_holder/spell/targeted/touch/lacrima
	name = "泪痕"
	desc = "让你的手缠绕上异端能量。\n \
	以“使用”对仍活着、倒地且灵辉完好的心智生灵施放，将手刺入其胸膛，粉碎其肋骨与意志，强行把灵辉从胸中扯出。\n \
	以“缴械”对纯净灵辉施放，可将其转化为污秽灵辉，以夺走他人所需之物，或为你邪恶的死灵遗物充能。"
	overlay_icon = 'icons/mob/actions/zizomiracles.dmi'
	action_icon = 'icons/mob/actions/zizomiracles.dmi'
	overlay_state = "lacrima"
	clothes_req = FALSE
	drawmessage = "我向齐佐祈求一缕她的力量，让异端能量缠上我的手掌！"
	dropmessage = "我让手上的能量缓缓散去。"
	chargedrain = 0
	chargetime = 0
	releasedrain = 5
	miracle = TRUE
	devotion_cost = 0
	chargedloop = /datum/looping_sound/invokegen
	associated_skill = /datum/skill/magic/holy
	hand_path = /obj/item/melee/touch_attack/lacrima

/obj/effect/proc_holder/spell/targeted/touch/lacrima/free
	miracle = FALSE

/obj/item/melee/touch_attack/lacrima
	name = "\proper 灵辉裂割器"
	desc = "齐佐的意志，就是扭曲生者的灵辉。凭借她赐下的一缕微力，你便能做到这一点。"
	catchphrase = null
	possible_item_intents = list(/datum/intent/use, INTENT_DISARM)
	icon = 'icons/mob/roguehudgrabs.dmi'
	icon_state = "pulling"
	icon_state = "grabbing_greyscale"
	color = "#ff0000"
	associated_skill = /datum/skill/magic/holy

/obj/item/melee/touch_attack/lacrima/attack_self()
	qdel(src)

/obj/item/melee/touch_attack/lacrima/afterattack(mob/living/carbon/human/target, mob/living/carbon/human/user, proximity)
	switch(user.used_intent.type)
		if(/datum/intent/use)
			lux_rip(target, user)
		if(INTENT_DISARM)
			if(istype(target, /obj/item/reagent_containers/lux))
				perverse_lux(target, user)
			else
				to_chat(user, span_info("那不是纯净灵辉。"))

/obj/item/melee/touch_attack/lacrima/proc/lux_rip(mob/living/carbon/human/target, mob/living/carbon/human/user)
	var/break_time = 100
	var/tear_time = 50

	if(!iscarbon(target))
		return
	if(target == user)
		to_chat(user, span_alert("我不该把自己的灵辉扯出来！那玩意我还得用。"))
		return
	if(!target.mind)
		to_chat(user, span_info("此人的灵辉太过微弱，不足以提取。我需要一个意识更完整的受害者！"))
		return
	if(target.stat == DEAD || !isliving(target))
		to_chat(user, span_info("只有活着的生物才能被扯出灵辉。"))
		return
	if(!target.Adjacent(user))
		to_chat(user, span_info("我得站到[target]身旁，才能扯出其灵辉。"))
		return
	if((target.mobility_flags & MOBILITY_STAND))
		to_chat(user, span_info("目标必须倒在地上，我才能扯出他们的灵辉。"))
		return
	if(zizo_target_error(user, target))
		return
	if(target.has_status_effect(/datum/status_effect/debuff/devitalised) || (target.has_status_effect(/datum/status_effect/debuff/devitalised/lux_ripped) || target.mob_biotypes & MOB_UNDEAD)) //can't farm your skeletons
		to_chat(user, span_notice("此人的灵辉已经被扰乱了！"))
		return
	if(HAS_TRAIT(target, TRAIT_LUX_FREAK))
		to_chat(user, span_notice("他们游移不定的灵辉从我指间滑脱了！"))
		return
	else
		to_chat(user, span_alert("我开始把手伸向[target]，准备将其灵辉从体内扯出......"))
		user.visible_message(span_alert("[user]将手探向[target]的胸膛，[user.p_their()]的手被异端火焰缠绕着......"))
	var/obj/item/bodypart/chest = target.get_bodypart(BODY_ZONE_CHEST)
	if(!chest.has_wound(/datum/wound/fracture/chest))
		if(!do_after(user, break_time, target = target))
			return
		if(chest)
			if(!HAS_TRAIT(target, TRAIT_NOPAIN))
				target.emote("painscream")
			target.apply_damage(50, BRUTE, BODY_ZONE_CHEST)
			user.visible_message(span_alert("[user]将拳头猛地刺入[target]的胸腔，惊人地穿过了肋骨！"))
	if(!do_after(user, tear_time, target = target))
		return
	if(!HAS_TRAIT(target, TRAIT_NOPAIN))
		target.emote("painscream")
		target.add_stress(/datum/stressevent/myfuckingluxman)
	playsound(src, 'sound/items/blackmirror_needle.ogg', 60, FALSE, 3)
	user.visible_message(span_alert("[user]从[target]胸中硬生生扯出了一团灵辉！"))
	new /obj/item/necro_relics/necro_crystal(target.loc)
	zizo_award(user, 5)
	ADD_TRAIT(target, TRAIT_LUX_RIPPED, TRAIT_GENERIC)
	SEND_SIGNAL(user, COMSIG_LUX_EXTRACTED, target)
	record_featured_stat(FEATURED_STATS_CRIMINALS, user)
	record_round_statistic(STATS_LUX_HARVESTED)
	target.apply_status_effect(/datum/status_effect/debuff/devitalised/lux_ripped) // -5 omnistat. prevents harvesting lux again for much longer than regular devitalised
	qdel(src)

/datum/stressevent/myfuckingluxman
	desc = span_boldred("我生命的本质被玷污了！！")
	stressadd = 30
	timer = 15 MINUTES

/obj/item/melee/touch_attack/lacrima/proc/perverse_lux(atom/target, mob/living/carbon/human/user)
	var/perverse_time = 20

	if(!target.Adjacent(user))
		to_chat(user, span_info("我得再靠近些。"))
		return
	to_chat(user, span_alert("我开始在手中揉塑[target]，用异端能量将其扭曲......"))
	if(!do_after(user, perverse_time, target = target))
		return
	else
		qdel(target)
		qdel(src)
		user.put_in_hands(new /obj/item/reagent_containers/lux_impure, forced = TRUE)

/obj/effect/proc_holder/spell/self/zizo_snuff
	name = "熄灯"
	desc = "熄灭范围内的所有光源；你的神迹技能越高，范围越大。"
	overlay_icon = 'icons/mob/actions/zizomiracles.dmi'
	action_icon = 'icons/mob/actions/zizomiracles.dmi'
	overlay_state = "snuff_lights"
	releasedrain = 10
	chargedrain = 0
	chargetime = 0
	chargedloop = /datum/looping_sound/invokeholy
	invocations = list("拥抱黑暗吧！")
	invocation_type = "shout"
	sound = 'sound/magic/zizo_snuff.ogg'
	associated_skill = /datum/skill/magic/holy
	antimagic_allowed = FALSE
	recharge_time = 20 SECONDS
	miracle = TRUE
	devotion_cost = 30
	range = 2

/obj/effect/proc_holder/spell/self/zizo_snuff/cast(list/targets, mob/user = usr)
	. = ..()
	if(!ishuman(user))
		revert_cast()
		return FALSE
	var/checkrange = (range + user.get_skill_level(/datum/skill/magic/holy)) //+1 range per holy skill up to a potential of 8.
	for(var/obj/O in range(checkrange, user))
		O.extinguish()
	for(var/mob/M in range(checkrange, user))
		for(var/obj/O in M.contents)
			O.extinguish()
	return TRUE

// Ancient Champion-exclusive: A non-miracle variant of Snuff Lights with a fixed range of 7 and much longer CD.
/obj/effect/proc_holder/spell/self/zizo_snuff/champion
	invocations = list("Mat shal ukhadowuk!")
	associated_skill = /datum/skill/magic/arcane
	recharge_time = 60 SECONDS
	miracle = FALSE
	devotion cost = 0
	range = 7

// Ancient Champion-exclusive: An evil variant of Repulse. Longer charge time and CD, but greater maxthrow, push range and the affected people lose 50 stamina. The undead are immune.
/obj/effect/proc_holder/spell/invoked/churnliving //Repulse variant.
	name = "翻搅生者"
	desc = "唤出一股死灵能量波，将你周围的非不死者击退，并重创其体力。"
	overlay_icon = 'icons/mob/actions/zizomiracles.dmi'
	action_icon = 'icons/mob/actions/zizomiracles.dmi'
	overlay_state = "churn_living"
	xp_gain = FALSE
	zizo_spell = TRUE
	releasedrain = 50
	chargedrain = 1
	chargetime = 20 //Four times longer charge.
	recharge_time = 40 SECONDS //15 seconds longer CD.
	human_req = TRUE
	ignore_los = TRUE
	warnie = "spellwarning"
	no_early_release = TRUE
	movement_interrupt = FALSE
	charging_slowdown = 2
	chargedloop = /datum/looping_sound/invokeascendant
	associated_skill = /datum/skill/magic/arcane
	spell_tier = 2
	invocations = list("Irzkrat, nullak!")
	invocation_type = "shout"
	glow_color = GLOW_COLOR_VAMPIRIC
	glow_intensity = GLOW_INTENSITY_HIGH
	gesture_required = TRUE
	var/maxthrow = 4 //1 tile more.
	var/sparkle_path = /obj/effect/temp_visual/gravpush
	var/repulse_force = MOVE_FORCE_EXTREMELY_STRONG
	var/push_range = 2 //1 tile more.

/obj/effect/proc_holder/spell/invoked/churnliving/cast(list/targets, mob/user, stun_amt = 5)
	var/list/thrownatoms = list()
	var/atom/throwtarget
	var/distfromcaster
	playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
	for(var/turf/T in view(push_range, user))
		new /obj/effect/temp_visual/kinetic_blast(T)
		for(var/atom/movable/AM in T)
			thrownatoms += AM

	for(var/am in thrownatoms)
		var/atom/movable/AM = am
		if(AM == user || AM.anchored)
			continue

		if(ismob(AM))
			var/mob/M = AM
			if(M.anti_magic_check())
				continue

		if(isliving(AM))
			var/mob/living/M = AM
			if(M.mob_biotypes & MOB_UNDEAD)
				continue

		throwtarget = get_edge_target_turf(user, get_dir(user, get_step_away(AM, user)))
		distfromcaster = get_dist(user, AM)
		if(distfromcaster == 0)
			if(isliving(AM))
				var/mob/living/M = AM
				M.set_resting(TRUE, TRUE)
				M.adjustBruteLoss(20)
				M.stamina_add(50) //50 stamina drain, x2 of Frostbolt's. The spell is very telegraphed.
				to_chat(M, "<span class='danger'>你被[user]狠狠砸在地上！你感到一阵虚弱！</span>")
		else
			new sparkle_path(get_turf(AM), get_dir(user, AM)) //created sparkles will disappear on their own
			if(isliving(AM))
				var/mob/living/M = AM
				M.set_resting(TRUE, TRUE)
				to_chat(M, "<span class='danger'>你被[user]猛地击飞了出去！</span>")
			AM.safe_throw_at(throwtarget, ((CLAMP((maxthrow - (CLAMP(distfromcaster - 2, 0, distfromcaster))), 3, maxthrow))), 1,user, force = repulse_force)//So stuff gets tossed around at the same time.
	return TRUE


// Heresiarch-exclusive: Perfect Reanimation. Anastasis but evil. Requires a heart and a zizocross structure to revive somebody.

/obj/effect/proc_holder/spell/invoked/evil_resurrect
	name = "完全复生术" //Wretch Heresiarch-exclusive variant of Anastasis
	desc = "以一颗类人生物的心脏为代价，将目标的灵魂从内克拉手中夺回并使其复生。目标的属性会暂时下降。"
	overlay_icon = 'icons/mob/actions/zizomiracles.dmi'
	action_icon = 'icons/mob/actions/zizomiracles.dmi'
	overlay_state = "revivalevil"
	releasedrain = 90
	chargedrain = 0
	chargetime = 50
	range = 1
	warnie = "sydwarning"
	no_early_release = TRUE
	movement_interrupt = TRUE
	chargedloop = /datum/looping_sound/invokeascendant
	sound = 'sound/magic/zizo_snuff.ogg'
	associated_skill = /datum/skill/magic/holy
	antimagic_allowed = TRUE
	recharge_time = 10 MINUTES
	miracle = TRUE
	devotion_cost = 250
	var/revive_pq = PQ_GAIN_REVIVE
	var/required_structure = /obj/structure/fluff/psycross/zizocross
	var/required_items = list(/obj/item/organ/heart = 1)
	var/alt_required_items = list(/obj/item/organ/heart = 1)
	var/item_radius = 1
	var/debuff_type = /datum/status_effect/debuff/revived
	var/structure_range = 1

/obj/effect/proc_holder/spell/invoked/evil_resurrect/start_recharge()
	recharge_time = initial(recharge_time) * SSchimeric_tech.get_resurrection_multiplier()
	. = ..()

/obj/effect/proc_holder/spell/invoked/evil_resurrect/proc/get_current_required_items()
	if(SSchimeric_tech.has_revival_cost_reduction() && length(alt_required_items))
		return alt_required_items
	return required_items

/obj/effect/proc_holder/spell/invoked/evil_resurrect/cast(list/targets, mob/living/user)
	. = ..()
	if(isliving(targets[1]))
		var/mob/living/target = targets[1]

		var/validation_result = validate_items(target)
		if(validation_result != "")
			to_chat(user, span_warning("我需要把[validation_result]放在[target]旁边的地上，或直接放在[target]身上。"))
			revert_cast()
			return FALSE

		var/found_structure = FALSE
		var/list/search_area = oview(structure_range, target)

		for(var/atom/A in search_area)
			// Check if the atom itself is the required structure type
			if(istype(A, required_structure))
				found_structure = TRUE
				break

			if(istype(A, /turf))
				var/turf/T = A
				for(var/obj/O in T.contents)
					if(istype(O, required_structure))
						found_structure = TRUE
						break // Found it in the turf, no need to check further
			if(found_structure)
				break

		if(!found_structure)
			var/atom/temp_structure = required_structure
			to_chat(user, span_warning("我需要在[target]附近准备一座不净的[initial(temp_structure.name)]。"))
			revert_cast()
			return FALSE
		var/mob/living/carbon/spirit/underworld_spirit = target.get_spirit()
		if(underworld_spirit)
			var/mob/dead/observer/ghost = underworld_spirit.ghostize()
			qdel(underworld_spirit)
			ghost.mind.transfer_to(target, TRUE)
		target.grab_ghost(force = TRUE)
		if(!target.check_revive(user))
			revert_cast()
			return FALSE
		if(target.mob_biotypes & MOB_UNDEAD) //no effect on undead
			to_chat(user, span_warning("[target]是不死者。什么也没有发生。"))
			revert_cast()
			return FALSE
		target.adjustOxyLoss(-target.getOxyLoss()) //Ye Olde CPR
		if(!target.revive(full_heal = FALSE))
			to_chat(user, span_warning("什么也没有发生。"))
			revert_cast()
			return FALSE
		target.emote("agony")
		target.Jitter(100)
		target.visible_message(span_notice("[target]被渎圣魔法重新唤醒了！"), span_warning("我的灵魂被从内克拉手中硬生生拽了回来。诅咒仍在继续。"))
		if(revive_pq && !HAS_TRAIT(target, TRAIT_IWASREVIVED) && user?.ckey)
			adjust_playerquality(revive_pq, user.ckey)
			ADD_TRAIT(target, TRAIT_IWASREVIVED, "[type]")
		target.mind.remove_antag_datum(/datum/antagonist/zombie)
		target.remove_status_effect(/datum/status_effect/debuff/rotted_zombie)	//Removes the rotted-zombie debuff if they have it - Failsafe for it.
		target.apply_status_effect(debuff_type)	//Temp debuff on revive, your stats get hit temporarily. Doubly so if having rotted.
		//Due to an increased cost and cooldown, these revival types heal quite a bit.
		target.apply_status_effect(/datum/status_effect/buff/healing, 14)
		consume_items(target)
		return TRUE
	revert_cast()
	return FALSE

/obj/effect/proc_holder/spell/invoked/evil_resurrect/cast_check(skipcharge = 0,mob/user = usr)
	if(!..())
		to_chat(user, span_warning("神迹熄灭了。"))
		return FALSE
	return TRUE

/obj/effect/proc_holder/spell/invoked/evil_resurrect/proc/validate_items(atom/center)
	var/list/current_required_items = get_current_required_items()
	var/list/available_items = list()
	var/list/missing_items = list()

	// Scan for items in radius
	for(var/obj/item/I in range(item_radius, center))
		if(I.type in current_required_items)
			available_items[I.type] += 1

	// Check quantities and compile missing list
	for(var/item_type in current_required_items)
		var/needed = current_required_items[item_type]
		var/have = available_items[item_type] || 0

		if(have < needed) {
			var/obj/item/I = item_type
			var/amount_needed = needed - have
			missing_items += "[amount_needed] [initial(I.name)][amount_needed > 1 ? "s" : ""] "
		}

	if(length(missing_items))
		var/string = ""
		for(var/item in missing_items)
			string += item
		return "缺少材料：[string]。"
	return ""

/obj/effect/proc_holder/spell/invoked/evil_resurrect/proc/consume_items(atom/center)
	var/list/current_required_items = get_current_required_items()
	for(var/item_type in current_required_items)
		var/needed = current_required_items[item_type]

		for(var/obj/item/I in range(item_radius, center))
			if(needed <= 0)
				break
			if(I.type == item_type)
				needed--
				qdel(I)

/obj/effect/proc_holder/spell/invoked/raise_spirits_vengeance
	name = "复仇怨灵"
	desc = "以齐佐之名召唤三颗满怀怨恨的颅骨，袭扰选定的敌人。"
	range = 7
	sound = list('sound/magic/magnet.ogg')
	req_items = list(/obj/item/clothing/neck/roguetown/psicross)
	releasedrain = 40
	chargetime = 3
	warnie = "spellwarning"
	no_early_release = TRUE
	charging_slowdown = 1
	chargedloop = /datum/looping_sound/invokeholy
	gesture_required = TRUE
	associated_skill = /datum/skill/magic/holy
	recharge_time = 45 SECONDS
	hide_charge_effect = TRUE
	miracle = TRUE
	devotion_cost = 50
	overlay_icon = 'icons/mob/actions/zizomiracles.dmi'
	overlay_state = "spirits"
	action_icon_state = "spirits"
	action_icon = 'icons/mob/actions/zizomiracles.dmi'
	invocations = list("诋毁她名讳的躁动之徒，灾祸将临！")
	invocation_type = "shout"

/obj/effect/proc_holder/spell/invoked/raise_spirits_vengeance/cast(list/targets, mob/living/user)
	. = ..()
	if(isliving(targets[1]))
		var/mob/living/target = targets[1]
		if(user.dir == SOUTH || user.dir == NORTH)
			new /mob/living/simple_animal/hostile/rogue/spirit_vengeance(get_turf(user),user)
			new /mob/living/simple_animal/hostile/rogue/spirit_vengeance(get_step(user, EAST),user)
			new /mob/living/simple_animal/hostile/rogue/spirit_vengeance(get_step(user, WEST),user)
		else
			new /mob/living/simple_animal/hostile/rogue/spirit_vengeance(get_turf(user),user)
			new /mob/living/simple_animal/hostile/rogue/spirit_vengeance(get_step(user, NORTH),user)
			new /mob/living/simple_animal/hostile/rogue/spirit_vengeance(get_step(user, SOUTH),user)
		for(var/mob/living/simple_animal/hostile/rogue/spirit_vengeance/swarm in view(2, user))
			swarm.ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, target)
		return TRUE
	revert_cast()
	return FALSE


/obj/effect/proc_holder/spell/invoked/raise_spirit_respite
	name = "召唤化身"
	desc = "召来齐佐高耸的骸骨化身，赐予敌人她所允许的唯一安息。"
	range = 7
	sound = list('sound/magic/necra_sight.ogg')
	req_items = list(/obj/item/clothing/neck/roguetown/psicross)
	releasedrain = 40
	chargetime = 3
	warnie = "spellwarning"
	no_early_release = TRUE
	charging_slowdown = 1
	chargedloop = /datum/looping_sound/invokeholy
	gesture_required = TRUE
	associated_skill = /datum/skill/magic/holy
	recharge_time = 1 MINUTES
	hide_charge_effect = TRUE
	miracle = TRUE
	devotion_cost = 100
	overlay_icon = 'icons/mob/actions/zizomiracles.dmi'
	overlay_state = "raise_avatar"
	action_icon_state = "raise_avatar"
	action_icon = 'icons/mob/actions/zizomiracles.dmi'
	invocations = list("Pallida dominae, vocat!")
	invocation_type = "shout"

/obj/effect/proc_holder/spell/invoked/raise_spirit_respite/cast(list/targets, mob/living/user)
	. = ..()
	if(isliving(targets[1]))
		var/mob/living/target = targets[1]
		if(user.dir == SOUTH || user.dir == NORTH)
			new /mob/living/simple_animal/hostile/rogue/spirit_respite(get_turf(user),user)
		else
			new /mob/living/simple_animal/hostile/rogue/spirit_respite(get_turf(user),user)
		for(var/mob/living/simple_animal/hostile/rogue/spirit_respite/avatar in view(2, user))
			avatar.ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, target)
		return TRUE
	revert_cast()
	return FALSE


/obj/effect/proc_holder/spell/invoked/silence/miracle/zizo
	name = "亵渎缄默"
	desc = "以亵渎的寂静封住他们的喉咙——无论法师还是凡人，都无法再以咒语或辱骂打断你。"
	overlay_state = "silencezizo"
	overlay_icon = 'icons/mob/actions/zizomiracles.dmi'
	action_icon = 'icons/mob/actions/zizomiracles.dmi'
	overlay_state = "silencezizo"

/obj/effect/proc_holder/spell/invoked/cascade
	name = "剥皮浩劫"
	desc = "在野心面前绝望者，灾祸将临。向不信者倾泻亵渎的信仰洪流——他们消耗的虔诚越多，效果就越强。"
	range = 7
	sound = list('sound/magic/churn.ogg')
	req_items = list(/obj/item/clothing/neck/roguetown/psicross)
	overlay_icon = 'icons/mob/actions/zizomiracles.dmi'
	action_icon = 'icons/mob/actions/zizomiracles.dmi'
	overlay_state = "cataclysm"
	releasedrain = 40
	chargedrain = 0
	chargetime = 30
	warnie = "spellwarning"
	no_early_release = TRUE
	charging_slowdown = 1
	chargedloop = /datum/looping_sound/invokeholy
	gesture_required = TRUE
	associated_skill = /datum/skill/magic/holy
	recharge_time = 90 SECONDS
	hide_charge_effect = TRUE
	movement_interrupt = FALSE
	miracle = TRUE
	devotion_cost = 100

/obj/effect/proc_holder/spell/invoked/cascade/cast(list/targets, mob/living/user)
	. = ..()

	if(!targets || !length(targets) || !ishuman(targets[1]))
		revert_cast()
		return FALSE

	var/mob/living/carbon/human/target = targets[1]

	if(user.z != target.z)
		to_chat(user, span_warning("齐佐要求你与目标身处同一楼层，见证进步。"))
		revert_cast()
		return FALSE

	// target.devotion is the devotion DATUM, not a number - the numeric values are on the datum itself.
	var/datum/devotion/target_devotion = target.devotion
	var/current_devotion = target_devotion?.devotion
	var/maximum_devotion = target_devotion?.max_devotion

	if(!isnum(current_devotion) || maximum_devotion <= 0)
		to_chat(user, span_warning("[target]没有可供齐佐衡量的虔诚。"))
		revert_cast()
		return FALSE

	var/missing_devotion = maximum_devotion - current_devotion

	if(missing_devotion <= 10)
		to_chat(user, span_warning("[target]的信仰尚未衰弱到足以屈服。"))
		revert_cast()
		return FALSE

	if(missing_devotion <= 250)
		user.say("向苍白少女屈服！")
		target.visible_message(span_danger("[target]遭到齐佐的洪流灼烧！"), span_userdanger("我衰弱的信仰在黑暗野心的重压下燃烧！"))
		target.adjustFireLoss(30)
		playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
		return TRUE

	if(missing_devotion <= 500)
		user.say("在真正的信仰面前动摇吧！")
		target.visible_message(span_danger("[target]被齐佐的洪流烧灼！"), span_userdanger("我的虔诚在灼热的野望下动摇！"))
		target.adjustFireLoss(60)
		target.adjust_fire_stacks(5, /datum/status_effect/fire_handler/fire_stacks/divine)
		playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
		return TRUE

	if(missing_devotion <= 600)
		user.say("在我的女士开辟的进步之路前黯然失色吧！！")
		target.visible_message(span_danger("[target]遭到齐佐的洪流冲击，踉跄不稳！"), span_userdanger("我的信仰摇摇欲坠，灼烧的剧痛将我吞没！"))
		target.adjustFireLoss(80)
		target.adjust_fire_stacks(7, /datum/status_effect/fire_handler/fire_stacks/divine)
		target.Stun(20)
		playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
		return TRUE

	if(missing_devotion <= 750)
		user.say("跪下！跪下，为我的女士哭泣！！")
		target.visible_message(span_danger("[target]被倾泻而下的亵渎之力吞没！"), span_userdanger("我的虔诚正在衰退，逼近的灼热黑暗填满了空缺！"))
		target.adjustFireLoss(100)
		target.adjust_fire_stacks(9, /datum/status_effect/fire_handler/fire_stacks/divine)
		target.Stun(20)
		target.ignite_mob()
		explosion(get_turf(target), light_impact_range = 1, flame_range = 1, smoke = FALSE, cause = "齐佐的剥皮浩劫", culprit = user, adminlog = FALSE)
		playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
		return TRUE

	if(missing_devotion <= 800) //something bad happens
		user.say("你对神的信仰到此为止了！！")
		target.visible_message(span_danger("[target]被齐佐倾泻的烈焰包裹！"), span_userdanger("我的灵魂几乎被烧得四分五裂——我的守护神去了哪里？好痛。"))
		target.adjustFireLoss(120)
		target.adjust_fire_stacks(9, /datum/status_effect/fire_handler/fire_stacks/divine)
		target.ignite_mob()
		target.Stun(40)
		explosion(get_turf(target), light_impact_range = 1, flame_range = 1, smoke = FALSE, cause = "齐佐的剥皮浩劫", culprit = user, adminlog = FALSE)
		playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
		return TRUE

	if(missing_devotion <= 900) //NOTE - THIS IS NOT A CHURN WEALTHY INSTAKILL MOVE. YOU CAN REASONABLY SURVIVE THIS WITH PEOPLE AROUND. 
		user.say("齐佐！！齐佐！！齐佐！！")
		target.visible_message(span_danger("[target]开始焦燃并惨叫——空气中弥漫着不信者如雨后泥土般的浓重气息。"), span_userdanger("我再也无法忍受——我曾有片刻未能守住信仰的根基——那是何等大错。我最后看见的，是一个苍白的身影，步入逼近的黑暗。她微笑着。我被烧得只剩鲜血与白骨。"))
		target.Stun(60)
		target.emote("agony")
		target.adjustFireLoss(140)
		target.adjust_fire_stacks(9, /datum/status_effect/fire_handler/fire_stacks/divine)
		target.ignite_mob()
		playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
		explosion(get_turf(target), heavy_impact_range = 2, light_impact_range = 3, flame_range = 4, smoke = FALSE, cause = "齐佐的剥皮浩劫", culprit = user, adminlog = FALSE)
		sleep(80)
		return TRUE

	else //NOTE - THIS IS IMPOSSIBLE TO ACTUALLY ACHIEVE UNLESS YOU VAREDIT THEIR MAX DEVOTION ABOVE 1000. 
		user.say("齐佐冲击！！") //hilarious
		target.visible_message(span_danger("[target]开始焦燃并惨叫——空气中弥漫着不信者如雨后泥土般的浓重气息。"), span_userdanger("我再也无法忍受——我曾有片刻未能守住信仰的根基——那是何等大错。我最后看见的，是一个苍白的身影，步入逼近的黑暗。她微笑着。我被烧得只剩鲜血与白骨。"))
		target.Stun(80)
		target.emote("agony")
		target.adjustFireLoss(160)
		target.adjust_fire_stacks(9, /datum/status_effect/fire_handler/fire_stacks/divine)
		target.ignite_mob()
		playsound(user, 'sound/magic/churn.ogg', 100, TRUE)
		explosion(get_turf(target), heavy_impact_range = 2, light_impact_range = 3, flame_range = 4, smoke = FALSE, cause = "齐佐的剥皮浩劫", culprit = user, adminlog = FALSE)
		return TRUE


/// - ZIZO REVIVAL - ///

/obj/effect/proc_holder/spell/invoked/resurrect/zizo
	name = "无魂复生"
	invocations = list("无魂之躯，起来！女士在召唤！")
	invocation_type = "shout"
	desc = "死亡无法终结野心。在她的教十字旁，将一根骨头放到死去的凡人身上，唤他们回来侍奉她。\
	她会收走一条肢体上的血肉作为代价，只留下白骨。复生次数太多，便只剩一副骷髅。"
	debuff_type = null // The limb is the price.
	required_items = list(/obj/item/natural/bone = 1)
	alt_required_items = list(/obj/item/natural/bone = 1)
	recharge_time = 5 MINUTES
	sound = 'sound/magic/zizo_snuff.ogg'
	chargedloop = /datum/looping_sound/invokeascendant
	harms_undead = FALSE
	overlay_icon = 'icons/mob/actions/zizomiracles.dmi'
	overlay_state = "revivalevil"
	action_icon = 'icons/mob/actions/zizomiracles.dmi'
	action_icon_state = "revivalevil"
	required_structure = /obj/structure/fluff/psycross/zizocross

/obj/effect/proc_holder/spell/invoked/resurrect/zizo/cast(list/targets, mob/living/user)
	var/mob/living/carbon/human/target = targets[1]
	// risen deadites are hers already, she can call them back without them dying first
	if(ishuman(target) && target.stat != DEAD && target.mind?.has_antag_datum(/datum/antagonist/zombie))
		return reclaim_deadite(target, user)
	. = ..()
	if(!.)
		return
	if(!ishuman(target) || target.stat == DEAD)
		return
	target.fully_heal() // no admin_revive, so missing limbs and organs stay missing
	claim_limb(target)

/obj/effect/proc_holder/spell/invoked/resurrect/zizo/proc/reclaim_deadite(mob/living/carbon/human/target, mob/living/user)
	SEND_SIGNAL(user, COMSIG_MOB_CAST_SPELL)
	record_featured_object_stat(FEATURED_STATS_SPELLS, name)

	var/validation_result = validate_items(target)
	if(validation_result != "")
		to_chat(user, span_warning("[validation_result]，物品必须放在[target]身旁或其所在的地面上。"))
		revert_cast()
		return FALSE

	var/found_structure = FALSE
	for(var/obj/structure/S in range(structure_range, target))
		if(istype(S, required_structure))
			found_structure = TRUE
			break
	if(!found_structure)
		var/atom/temp_structure = required_structure
		to_chat(user, span_warning("我需要在[target]附近找到一座神圣的[initial(temp_structure.name)]。"))
		revert_cast()
		return FALSE

	if(!target.mind.active)
		to_chat(user, span_warning("对方暂时没有回应我的呼唤。"))
		revert_cast()
		return FALSE

	target.mind.remove_antag_datum(/datum/antagonist/zombie)
	target.remove_status_effect(/datum/status_effect/debuff/rotted_zombie)
	target.remove_status_effect(/datum/status_effect/zombie_infection)
	target.fully_heal()
	target.emote("breathgasp")
	target.Jitter(100)
	target.visible_message(span_notice("[target]浑身一颤，那股饥渴终于消退了！"), span_green("饥渴消退了。是她召我回来的。"))
	if(revive_pq && !HAS_TRAIT(target, TRAIT_IWASREVIVED) && user?.ckey)
		adjust_playerquality(revive_pq, user.ckey)
		ADD_TRAIT(target, TRAIT_IWASREVIVED, "[type]")
	consume_items(target)
	claim_limb(target)
	return TRUE

/// Strips one random arm or leg to bone. Sets MOB_UNDEAD so the bone limb stays usable (see bodypart is_disabled()).
/obj/effect/proc_holder/spell/invoked/resurrect/zizo/proc/claim_limb(mob/living/carbon/human/target)
	target.mob_biotypes |= MOB_UNDEAD
	var/list/candidates = list()
	for(var/obj/item/bodypart/part as anything in target.bodyparts)
		if(part.skeletonized)
			continue
		if(part.body_zone == BODY_ZONE_HEAD || part.body_zone == BODY_ZONE_CHEST)
			continue
		candidates += part
	if(!length(candidates))
		to_chat(target, span_warning("我的四肢已经没有血肉可供她收取了。"))
		return
	var/obj/item/bodypart/claimed = pick(candidates)
	claimed.skeletonize(FALSE)
	playsound(target.loc, 'sound/misc/smelter_sound.ogg', 50, FALSE)
	target.visible_message(
		span_danger("[target]的[claimed.name]血肉剥落，只剩白骨！"),
		span_userdanger("我的[claimed.name]只剩白骨。她已收下了应得的报酬。")
	)
