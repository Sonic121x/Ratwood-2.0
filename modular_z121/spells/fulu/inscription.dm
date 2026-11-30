/datum/magic_aspect/z121_fulu
	name = "符箓"
	latin_name = "主法相·符箓"
	desc = "风郡的信义符师以血画符，临阵敕令成法。八道普通符法可择五道，精通加授五雷符。每种符箓最多留存三张，唯画符者可用。"
	aspect_type = ASPECT_MAJOR
	attuned_name = "符箓"
	school_color = "#DFAD4D"
	binding_chants = list("一炷心香，奉请师真。", "朱书入箓，血契成文。", "奉信义符法，敕！")
	unbinding_chants = list("奉还师箓。", "朱文归素，诸符解印。", "谨谢师真。")
	pointbuy_budget = 5
	pointbuy_spells = list(
		/datum/action/cooldown/spell/z121_fulu/horse,
		/datum/action/cooldown/spell/z121_fulu/ward,
		/datum/action/cooldown/spell/z121_fulu/ingot,
		/datum/action/cooldown/spell/z121_fulu/storm,
		/datum/action/cooldown/spell/z121_fulu/metal,
		/datum/action/cooldown/spell/z121_fulu/fire,
		/datum/action/cooldown/spell/z121_fulu/bone,
		/datum/action/cooldown/spell/z121_fulu/earth,
	)
	variants = list("mastery" = list(VARIANT_ADDITIVE = /datum/action/cooldown/spell/z121_fulu/five_thunders))

/datum/mind/proc/z121_can_learn_fulu()
	var/mob/living/carbon/human/learner = current
	if(!istype(learner) || !mage_aspect_config?["major"])
		return FALSE
	var/datum/origin/kazengun/origin = GLOB.origins[/datum/origin/kazengun]
	if(!origin || (learner.origin != origin.origin_title && learner.origin != origin.name))
		return FALSE
	var/list/allowed = mage_aspect_config["allowed_majors"]
	return !length(allowed) || (/datum/magic_aspect/z121_fulu in allowed)

/datum/aspect_picker/filter_allowed(list/all_paths, list/whitelist, list/attuned)
	. = ..()
	if((/datum/magic_aspect/z121_fulu in .) && !owner?.mind?.z121_can_learn_fulu())
		return . - /datum/magic_aspect/z121_fulu

/datum/mind/attune_aspect(datum/magic_aspect/aspect, variant, choice_spell)
	if(istype(aspect, /datum/magic_aspect/z121_fulu) && !z121_can_learn_fulu())
		return FALSE
	return ..()

/datum/mind/proc/z121_can_receive_fulu(datum/action/cooldown/spell/z121_fulu/formula)
	if(!z121_can_learn_fulu() || !has_aspect(/datum/magic_aspect/z121_fulu) || formula.source_aspect != /datum/magic_aspect/z121_fulu)
		return FALSE
	if(istype(formula, /datum/action/cooldown/spell/z121_fulu/five_thunders))
		return mage_aspect_config["mastery"]
	var/datum/magic_aspect/aspect = GLOB.magic_aspect_singletons[/datum/magic_aspect/z121_fulu]
	if(!(formula.type in aspect.pointbuy_spells))
		return FALSE
	var/known = 0
	for(var/datum/action/cooldown/spell/z121_fulu/other in spell_list)
		if(other.type in aspect.pointbuy_spells)
			known++
	return known < aspect.pointbuy_budget

/datum/action/cooldown/spell/z121_fulu
	abstract_type = /datum/action/cooldown/spell/z121_fulu
	button_icon = 'modular_z121/spells/fulu/fulu.dmi'
	attunement_school = "符箓"
	spell_color = "#DFAD4D"
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_SAME_Z
	associated_skill = /datum/skill/magic/arcane
	primary_resource_type = SPELL_COST_NONE
	charge_required = FALSE
	aim_assist = FALSE
	cast_range = 1
	cooldown_time = 0
	point_cost = 1
	spell_tier = 3
	invocation_type = INVOCATION_NONE
	var/blood_cost = 15
	var/edict
	var/list/inscribed = list()

/datum/action/cooldown/spell/z121_fulu/Destroy()
	for(var/obj/item/z121_fulu/seal as anything in inscribed.Copy())
		qdel(seal)
	inscribed = null
	return ..()

/datum/action/cooldown/spell/z121_fulu/proc/usable_parchment(obj/item/paper/paper, mob/living/user)
	var/static/list/sheets = list(/obj/item/paper, /obj/item/paper/natural, /obj/item/paper/construction)
	if(QDELETED(paper) || !(paper.type in sheets))
		return FALSE
	if(paper.info || paper.writer_draft || paper.stamps || length(paper.stamped) || paper.folded || paper.seal_label || paper.mailer || paper.rigged || paper.trapped)
		return FALSE
	return user.is_holding(paper) || (isturf(paper.loc) && user.Adjacent(paper))

/datum/action/cooldown/spell/z121_fulu/PreActivate(atom/target)
	// 中键指自己也可选手中纸张，方便使用会拦截点击的手部 HUD。
	if(target == owner && isliving(owner))
		var/mob/living/scribe = owner
		for(var/obj/item/paper/sheet in scribe.get_held_items())
			if(usable_parchment(sheet, scribe))
				target = sheet
				break
	return ..(target)

/datum/action/cooldown/spell/z121_fulu/is_valid_target(atom/cast_on)
	if(!istype(cast_on, /obj/item/paper) || !usable_parchment(cast_on, owner))
		to_chat(owner, span_warning("须选手中或身旁的一张空白羊皮纸。"))
		return FALSE
	return ..()

/datum/action/cooldown/spell/z121_fulu/cast(atom/cast_on)
	. = ..()
	var/mob/living/carbon/human/scribe = owner
	var/obj/item/paper/paper = cast_on
	if(!istype(scribe) || !istype(paper) || !usable_parchment(paper, scribe))
		return FALSE
	if(length(inscribed) >= 3)
		to_chat(scribe, span_warning("我留在世上的[name]已有三张。"))
		return FALSE
	if(scribe.get_blood_volume() < blood_cost)
		to_chat(scribe, span_warning("我的血不够画成这道符。"))
		return FALSE
	var/atom/paper_location = paper.loc
	scribe.visible_message(span_notice("[scribe]以指为笔，在羊皮纸上描起了符头。"))
	var/coefficient = scribe.do_after_coefficent()
	var/delay = (6 SECONDS) / max(0.01, coefficient)
	var/datum/component/z121_casting_circle/circle
	if(scribe.client && !scribe.doing)
		circle = scribe.GetComponent(/datum/component/z121_casting_circle)
		circle?.start_inscription(src, delay * coefficient)
	var/finished = do_after(scribe, delay, target = paper)
	if(finished)
		finished = !QDELETED(src) && owner == scribe && (src in scribe.mind?.spell_list) && can_cast_spell() && usable_parchment(paper, scribe) && paper.loc == paper_location
	if(finished)
		finished = length(inscribed) < 3 && scribe.get_blood_volume() >= blood_cost
	if(!QDELETED(circle))
		circle.on_charge_ended(scribe, src, finished)
	if(!finished)
		return FALSE
	var/turf/place = get_turf(paper)
	qdel(paper)
	scribe.adjust_blood_volume(-blood_cost)
	var/obj/item/z121_fulu/seal = new(place, src)
	scribe.put_in_hands(seal)
	to_chat(scribe, span_notice("我收笔结印，画成了[name]（已存 [length(inscribed)]/3）。"))
	return TRUE

/datum/action/cooldown/spell/z121_fulu/get_spell_statistics(mob/living/user)
	var/list/stats = ..()
	stats += span_info("中键点空白羊皮纸画符，点自己可用手中纸张。画符需 6 秒及 [blood_cost] 单位血液。已存 [length(inscribed)]/3 张。")
	return stats

/datum/action/cooldown/spell/z121_fulu/proc/release(mob/living/carbon/human/user, atom/target)
	return FALSE

/obj/item/z121_fulu
	name = "符箓"
	desc = "一道以血敕成的信义符箓。"
	icon = 'modular_z121/spells/fulu/fulu.dmi'
	icon_state = "ward"
	w_class = WEIGHT_CLASS_TINY
	resistance_flags = FLAMMABLE
	max_integrity = 30
	var/datum/action/cooldown/spell/z121_fulu/formula
	var/datum/weakref/scribe_mind
	var/activating = FALSE

/obj/item/z121_fulu/Initialize(mapload, datum/action/cooldown/spell/z121_fulu/source)
	var/static/icon/item_icons
	if(!item_icons)
		item_icons = icon(initial(icon))
		item_icons.Scale(22, 22)
		// 四周各补五个透明像素，让缩小的符面保持在 32×32 格中央。
		item_icons.Crop(-4, -4, 27, 27)
	icon = item_icons
	if(istype(source))
		icon_state = source.button_icon_state
	. = ..()
	if(!istype(source) || !source.owner?.mind)
		return INITIALIZE_HINT_QDEL
	formula = source
	scribe_mind = WEAKREF(source.owner.mind)
	source.inscribed += src
	name = source.name
	desc = "[source.desc] 唯画符者可激发。"

/obj/item/z121_fulu/Destroy()
	if(formula)
		formula.inscribed -= src
	formula = null
	scribe_mind = null
	return ..()

/obj/item/z121_fulu/attack_self(mob/user)
	activate(user, user)

/obj/item/z121_fulu/pre_attack(atom/target, mob/living/user, params)
	if(..())
		return TRUE
	if(target.GetComponent(/datum/component/storage))
		return FALSE
	activate(user, target)
	return TRUE

/obj/item/z121_fulu/afterattack(atom/target, mob/living/user, proximity, params)
	if(!proximity)
		activate(user, target)

/obj/item/z121_fulu/proc/activate(mob/living/carbon/human/user, atom/target)
	if(activating || QDELETED(src) || QDELETED(formula) || !istype(user) || !user.is_holding(src) || user.incapacitated())
		return
	if(!user.mind || scribe_mind?.resolve() != user.mind || formula.owner != user || !(formula in user.mind.spell_list))
		to_chat(user, span_warning("这张符上的血契不应我的敕令。"))
		return
	if(!formula.can_cast_spell())
		return
	if(!user.can_speak_vocal())
		to_chat(user, span_warning("我此刻无法念咒行符。"))
		return
	activating = TRUE
	if(!formula.release(user, target))
		activating = FALSE
		return
	user.say(formula.edict, forced = "spell")
	user.log_message("激发了[name]，目标为 [key_name(target)]。", LOG_ATTACK)
	qdel(src)
