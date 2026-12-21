/datum/action/cooldown/spell/abyssor_modal
	var/current_mode = 1
	var/list/modes = list()

/datum/action/cooldown/spell/abyssor_modal/Grant(mob/grant_to)
	. = ..()
	apply_mode(current_mode)

/datum/action/cooldown/spell/abyssor_modal/proc/apply_mode(index)
	if(!length(modes))
		return
	var/list/mode = modes[index]
	var/mode_invocation = mode["invocation"]
	if(islist(mode_invocation))
		var/list/invocation_list = mode_invocation
		invocations = invocation_list.Copy()
	else if(mode_invocation)
		invocations = list(mode_invocation)
	if(mode["invocation_type"])
		invocation_type = mode["invocation_type"]
	build_all_button_icons()
	update_mode_maptext(mode["tag"], mode["color"] || spell_color)

/datum/action/cooldown/spell/abyssor_modal/toggle_alt_mode(mob/user)
	current_mode = (current_mode % length(modes)) + 1
	apply_mode(current_mode)
	to_chat(user, span_notice("[name]已切换至[modes[current_mode]["name"]]模式。"))
	return TRUE

/datum/action/cooldown/spell/abyssor_modal/proc/update_mode_maptext(tag, text_color)
	for(var/datum/hud/hud as anything in viewers)
		var/atom/movable/screen/movable/action_button/mode_button = viewers[hud]
		var/atom/movable/screen/arc_maptext_holder/holder
		for(var/atom/movable/screen/arc_maptext_holder/existing in mode_button.vis_contents)
			holder = existing
			break
		if(!holder)
			holder = new(mode_button)
			mode_button.vis_contents.Add(holder)
		holder.maptext = MAPTEXT(tag)
		holder.maptext_x = 5
		holder.color = text_color

/datum/action/cooldown/spell/ink_presence
	parent_type = /datum/action/cooldown/spell/abyssor_modal
	name = "墨迹随行"
	desc = "在留痕模式下，走过的地方会留下墨迹。在泼洒模式下，掷出一团墨汁，覆盖 3×3 的区域。你和具有颜料亲和的人踏过墨迹时会加速并补充少许营养，其他人则会减速。"
	button_icon = 'icons/mob/actions/abyssormiracles.dmi'
	background_icon = 'icons/mob/actions/abyssormiracles.dmi'
	button_icon_state = "paint"
	sound = 'sound/magic/abyssor_splash.ogg'
	spell_color = "#00051f"

	primary_resource_type = SPELLCOST_CONJURE
	primary_resource_cost = SPELLCOST_STAT_BUFF

	invocations = list(
	)
	invocation_type = INVOCATION_SHOUT
	charge_required = TRUE
	charge_time = 0.1 SECONDS
	cooldown_time = 22 SECONDS
	devotion_cost = 25
	associated_skill = /datum/skill/magic/holy

	modes = list(
		list("tag" = "留痕", "name" = "留痕", "invocation" = list("Shogg sp'gai！彼岸的疾步！", "Y'gathil mor，赐我神速！"), "color" = COLOR_PATRON_ABYSSOR),
		list("tag" = "泼洒", "name" = "泼洒", "invocation" = list("N'gai, n'gha'ghaa, fhtagn!", "K'rnul，绘梦师以血作画！"), "color" = COLOR_PATRON_ABYSSOR),
	)

/datum/action/cooldown/spell/ink_presence/cast(atom/cast_on)
	. = ..()
	var/mob/living/user = owner
	if(!user)
		return FALSE

	if(current_mode == 1)
		user.apply_status_effect(/datum/status_effect/buff/ink_presence)
		return TRUE

	var/turf/origin = get_turf(user)
	var/turf/target_turf = get_turf(cast_on)
	if(!origin || !target_turf)
		to_chat(user, span_warning("我得先选个地方泼洒墨汁。"))
		return FALSE

	var/obj/projectile/paint_splat/myorb = new /obj/projectile/paint_splat(origin)
	myorb.firer = user
	myorb.arcshot = TRUE
	myorb.range = max(1, get_dist_euclidian(origin, target_turf))
	myorb.original = target_turf
	myorb.fire(Get_Angle(origin, target_turf))
	return TRUE

/obj/projectile/paint_splat
	icon_state = "pulse1"
	var/splashed = FALSE

/obj/projectile/paint_splat/proc/splash()
	if(splashed)
		return
	splashed = TRUE
	for(var/turf/open/ground in range(1, get_turf(src)))
		var/obj/effect/ink_trail/existing_trail = locate(/obj/effect/ink_trail) in ground

		if(existing_trail)
			existing_trail.refresh_lifetime()
		else
			new /obj/effect/ink_trail(ground, firer)

/obj/projectile/paint_splat/on_range()
	splash()
	. = ..()

/obj/projectile/paint_splat/on_hit(atom/target, blocked)
	. = ..()
	splash()

/datum/action/cooldown/spell/paint_attunement
	name = "圣彩共鸣"
	desc = "以漫长的奇迹仪式让盟友与你的墨迹产生共鸣。目标须在近战范围内，仪式期间不得移动。不指定目标施放可以管理或撤销已有的祝福。"
	button_icon = 'icons/mob/actions/abyssormiracles.dmi'
	background_icon = 'icons/mob/actions/abyssormiracles.dmi'
	button_icon_state = "paint_bless"
	sound = 'sound/magic/abyssor_splash.ogg'
	spell_color = "#5c0099"
	cast_range = 1

	primary_resource_type = SPELL_COST_STAMINA
	primary_resource_cost = SPELLCOST_STAT_BUFF

	invocations = list(
		"Tha'lass-vax, maro det'us!",
		"Vrek'hen-dyll, khoro!",
		"zul-morn，唤来光明！"
	)
	invocation_type = INVOCATION_SHOUT
	charge_required = TRUE
	charge_time = 1.5 SECONDS
	cooldown_time = 1 SECONDS
	devotion_cost = 30
	associated_skill = /datum/skill/magic/holy

	// Soft references (weakrefs) mapping [Target Ref String] -> [Weakref to Target]
	var/list/beneficiaries = list()

/datum/action/cooldown/spell/paint_attunement/cast(atom/cast_on)
	. = ..()
	var/mob/living/user = owner
	if(!user)
		return FALSE

	for(var/ref_str in beneficiaries)
		var/datum/weakref/ref = beneficiaries[ref_str]
		var/mob/living/beneficiary = ref?.resolve()
		if(!beneficiary || QDELETED(beneficiary) || beneficiary.stat == DEAD)
			beneficiaries -= ref_str

	var/mob/living/target = cast_on
	if(!istype(target) || target == user)
		if(!length(beneficiaries))
			to_chat(user, span_warning("你目前没有维持任何颜料亲和祝福。"))
			return FALSE

		var/list/revoke_options = list()
		for(var/ref_str in beneficiaries)
			var/datum/weakref/ref = beneficiaries[ref_str]
			var/mob/living/beneficiary = ref.resolve()
			if(beneficiary && !(beneficiary.patron?.type == /datum/patron/divine/abyssor)) // 自定义修改：无信仰的受祝者也能列入撤销菜单。
				revoke_options[abyssor_blessing_label(revoke_options, beneficiary.name)] = ref_str
			else if(beneficiary)
				revoke_options[abyssor_blessing_label(revoke_options, beneficiary.real_name)] = ref_str

		var/chosen_name = tgui_input_list(user, "选择要撤销的祝福。", "管理圣彩祝福", revoke_options)
		if(!chosen_name || !user || QDELETED(src))
			return FALSE

		var/target_ref_str = revoke_options[chosen_name]
		var/datum/weakref/target_ref = beneficiaries[target_ref_str]
		var/mob/living/revoked_mob = target_ref?.resolve()

		beneficiaries -= target_ref_str
		if(revoked_mob)
			REMOVE_TRAIT(revoked_mob, TRAIT_INK_AFFINITY, TRAIT_MIRACLE)
			to_chat(revoked_mob, span_userdanger("赐福者收回了你的颜料亲和！"))
		user.visible_message(span_warning("[user]割断了与[chosen_name]相连的画布！"))
		return TRUE

	if(target.stat == DEAD)
		to_chat(user, span_warning("死者无法承载阿比索尔的颜料。"))
		return FALSE
	if(HAS_TRAIT(target, TRAIT_INK_AFFINITY))
		to_chat(user, span_warning("[target]已经与圣颜料产生了共鸣。"))
		return FALSE
	if(!user.Adjacent(target))
		to_chat(user, span_warning("[target]离得太远，无法建立共鸣！"))
		return FALSE

	var/max_beneficiaries = 1
	var/holy_skill = user.get_skill_level(/datum/skill/magic/holy)

	switch(holy_skill)
		if(3)
			max_beneficiaries = 2
		if(4, 5)
			max_beneficiaries = 3
		if(6)
			max_beneficiaries = 4
		else
			max_beneficiaries = 1

	if(length(beneficiaries) >= max_beneficiaries)
		to_chat(user, span_warning("以你目前的神圣技艺，同时只能维持 [max_beneficiaries] 份祝福。先撤销一份旧祝福吧。"))
		return FALSE

	user.visible_message(span_notice("[user]开始在[target]脚下作画！"))

	if(!do_after(user, 1 SECONDS, target = target))
		to_chat(user, span_warning("移动打断了共鸣仪式！"))
		return FALSE

	if(QDELETED(target) || target.stat == DEAD || HAS_TRAIT(target, TRAIT_INK_AFFINITY) || !user.Adjacent(target))
		return FALSE

	var/display_name = target.name
	beneficiaries[REF(target)] = WEAKREF(target)
	ADD_TRAIT(target, TRAIT_INK_AFFINITY, TRAIT_MIRACLE)

	user.visible_message(span_nicegreen("[user]完成了仪式！[display_name]与圣颜料产生了共鸣。"))
	to_chat(target, span_purple("<b>圣颜料覆上了你的灵辉。现在你能安然踏过深渊颜料了！</b>"))
	return TRUE

/datum/action/cooldown/spell/paint_attunement/Destroy()
	var/mob/living/user = owner
	for(var/ref_str in beneficiaries)
		var/datum/weakref/ref = beneficiaries[ref_str]
		var/mob/living/beneficiary = ref?.resolve()
		if(beneficiary && user)
			REMOVE_TRAIT(beneficiary, TRAIT_INK_AFFINITY, TRAIT_MIRACLE)
	beneficiaries.Cut()
	return ..()

#define ARROW_MODE_SHARD 1
#define ARROW_MODE_COAT 2
#define ARROW_MODE_GRASP 3

/datum/action/cooldown/spell/dreamwakers_bow
	parent_type = /datum/action/cooldown/spell/abyssor_modal
	name = "唤梦者之弓"
	desc = "幻化出一张短暂存在的弓，弦上已搭好一支箭。碎片模式射出梦境碎片，造成伤害并让中箭者流出颜料，沿途留下墨迹。护身模式射出一团护身颜料，替目标挡下下一击，对已有皮肤护甲或护盾者无效。攫取模式射出深渊触须，将目标拽到身边，只对具有颜料亲和的人生效，例如受过你圣彩共鸣祝福的盟友。"
	button_icon = 'icons/mob/actions/abyssormiracles.dmi'
	background_icon = 'icons/mob/actions/abyssormiracles.dmi'
	button_icon_state = "paint_blade"
	sound = 'sound/magic/abyssor_splash.ogg'
	spell_color = "#03000a"

	primary_resource_type = SPELL_COST_STAMINA
	primary_resource_cost = SPELLCOST_CONJURE

	invocations = list(
		"Tha'lass-vax，染黑此铁！",
		"Cri'morah，令锋刃泣血！",
		"kra'khen，覆此精钢！"
	)
	invocation_type = INVOCATION_SHOUT
	charge_required = TRUE
	charge_time = 0.5 SECONDS
	cooldown_time = 35 SECONDS
	devotion_cost = 25
	associated_skill = /datum/skill/magic/holy

	modes = list(
		list("tag" = "碎片", "name" = "碎片", "color" = COLOR_PATRON_ABYSSOR, "bow" = /obj/item/gun/ballistic/revolver/grenadelauncher/bow/short/paint),
		list("tag" = "护身", "name" = "护身", "color" = COLOR_PATRON_ABYSSOR, "bow" = /obj/item/gun/ballistic/revolver/grenadelauncher/bow/short/paint/coat),
		list("tag" = "攫取", "name" = "攫取", "color" = COLOR_PATRON_ABYSSOR, "bow" = /obj/item/gun/ballistic/revolver/grenadelauncher/bow/short/paint/grasp),
	)

/datum/action/cooldown/spell/dreamwakers_bow/cast(atom/cast_on)
	. = ..()
	var/mob/living/user = owner
	if(!user)
		return FALSE

	var/bow_type = modes[current_mode]["bow"]
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/short/paint/bow = new bow_type(user.loc)
	if(user.put_in_hands(bow))
		user.visible_message(span_purple("闪烁的深渊颜料在[user]空着的手中凝成了一张形态不稳的弓！"))
		return TRUE
	return FALSE

/datum/action/cooldown/spell/dreamwakers_bow/single_use
	name = "召唤绘梦弓"
	desc = "用获赐的幽影之力凝成一张形态不稳的弓，弦上已搭好一支绘梦箭。可切换三种模式。碎片会伤害目标并使其流出颜料。护身会给目标覆上护身颜料，与皮肤护甲和护盾冲突。攫取可将与圣颜料共鸣的目标拽到身边。此弓只能使用一次。"
	cooldown_time = 1 HOURS

/datum/action/cooldown/spell/dreamwakers_bow/single_use/cast(atom/cast_on)
	. = ..()
	if(.)
		var/mob/living/user = owner
		addtimer(CALLBACK(src, PROC_REF(self_consume), user), 1)

/datum/action/cooldown/spell/dreamwakers_bow/single_use/proc/self_consume(mob/living/caster)
	if(caster?.mind)
		caster.mind.RemoveSpell(src)

#undef ARROW_MODE_GRASP
#undef ARROW_MODE_COAT
#undef ARROW_MODE_SHARD

/datum/action/cooldown/spell/ink_blessing
	parent_type = /datum/action/cooldown/spell/abyssor_modal
	name = "墨之祝福"
	desc = "碎片模式可管理醒来时记得的梦境片段。每次入睡时，你都可以从三个碎片中选一个记住，替换旧碎片。对他人施放，将梦中的指引赐给对方。对自己施放，回忆当前的碎片。\n转化模式可将身边的深渊墨迹净化为疗愈墨汁，治疗与之共鸣的人。尖刺模式使墨迹刺穿踩上去的人，振奋模式则让墨迹恢复精力。转化的墨迹越多，冷却越长，最多计入 10 处。若你拖着与墨迹共鸣的人，对方会代你接受治疗。使用画笔杖时，拖着的人即使没有共鸣也能接受治疗。"
	button_icon = 'icons/mob/actions/abyssormiracles.dmi'
	background_icon = 'icons/mob/actions/abyssormiracles.dmi'
	button_icon_state = "paint_heal"
	sound = 'sound/magic/abyssor_splash.ogg'
	spell_color = "#125a00"
	cast_range = 1 // no blessing from far away

	primary_resource_type = SPELL_COST_STAMINA
	primary_resource_cost = SPELLCOST_STAT_BUFF

	modes = list(
		list("tag" = "转化", "name" = "转化", "trail" = /obj/effect/ink_trail/healing, "kind" = "疗愈", "invocation" = list("Prash'ik, nar'n。治愈信众！","Ya'shna vin'thu rasa。大海的馈赠！","Hu'maw, A'ferta'nu。重焕生机！"), "invocation_type" = INVOCATION_SHOUT),
		list("tag" = "碎片", "name" = "碎片", "invocation" = "Had'aal，愿深海指引我们。", "invocation_type" = INVOCATION_WHISPER),
		list("tag" = "尖刺", "name" = "尖刺", "trail" = /obj/effect/ink_trail/evil, "kind" = "尖刺", "invocation" = list("Cri'morah，令锋刃泣血！", "Kra'khen，绘梦师以血作画！"), "invocation_type" = INVOCATION_SHOUT),
		list("tag" = "振奋", "name" = "振奋", "trail" = /obj/effect/ink_trail/invigorating, "kind" = "振奋", "invocation" = list("Y'gathil mor，潮汐之力！", "Ha'maw，起身，重振精神！"), "invocation_type" = INVOCATION_SHOUT)
	)
	// Hefty cooldown given we can heal a lot of people.
	// Up to double the cooldown with no int modifiers if a lot of puddles are made into healing stuff.
	cooldown_time = 28 SECONDS
	charge_time = 0.5 SECONDS
	associated_skill = /datum/skill/magic/holy
	var/transmute_range = 4
	var/temp_cooldown_multiplier = 1.0
	var/dream_prompt_open = FALSE
	var/next_dream_prompt = 0

/datum/action/cooldown/spell/ink_blessing/Grant(mob/grant_to)
	. = ..()
	ADD_TRAIT(grant_to, TRAIT_DREAM_FRAGMENTS, TRAIT_MIRACLE) // there's a more bespoke way to add this to "only abyssorites of t3 or above who chose painted path" but like, we can also just do this and it's simpler
	RegisterSignal(grant_to, COMSIG_CARBON_HANDLE_SLEEP, PROC_REF(on_mob_sleep))

/datum/action/cooldown/spell/ink_blessing/Remove(mob/living/remove_from)
	. = ..()
	REMOVE_TRAIT(remove_from, TRAIT_DREAM_FRAGMENTS, TRAIT_MIRACLE)
	UnregisterSignal(remove_from, COMSIG_CARBON_HANDLE_SLEEP)

/datum/action/cooldown/spell/ink_blessing/proc/on_mob_sleep() // we handle dream fragment gain/overwrite here
	set waitfor = FALSE
	if(!owner || dream_prompt_open || world.time < next_dream_prompt)
		return
	if(!owner.IsSleeping())
		return
	var/list/frags = GLOB.dream_fragments.Copy()
	if(!length(frags))
		return
	dream_prompt_open = TRUE
	next_dream_prompt = world.time + 10 MINUTES
	var/datum/component/dream_fragment/current_fragment = owner.GetComponent(/datum/component/dream_fragment)
	var/list/options = list()
	for(var/i in 1 to min(3, length(frags)))
		var/datum/component/dream_fragment/path = pick(frags)
		frags -= path
		options["...[path::dream_blurb]..."] = path
	if(current_fragment)
		options["Keep current fragment."] = /datum/component/dream_fragment // dummy value
	var/choice = abyssor_fragment_choice(owner, options)
	dream_prompt_open = FALSE
	if(!owner)
		return
	if(choice && choice != "Keep current fragment.")
		qdel(owner.GetComponent(/datum/component/dream_fragment))
		owner.AddComponent(options[choice])
	return

/datum/action/cooldown/spell/ink_blessing/cast(atom/cast_on)
	. = ..()
	return (current_mode == 2 ? bless(cast_on) : trans())

/datum/action/cooldown/spell/ink_blessing/proc/trans() // classic functionality: turn paint puddles around you into healing paint
	var/mob/living/user = owner
	if(!user)
		return FALSE

	var/turf/center = get_turf(user)
	if(!center)
		return FALSE

	var/obj/effect/ink_trail/trail_type = modes[current_mode]["trail"]
	var/trail_kind = modes[current_mode]["kind"]

	var/affected_count = 0
	for(var/obj/effect/ink_trail/trail in range(transmute_range, center))
		trail.apply_custom_effect(
			new_buff = trail_type::buff_payload,
			new_debuff = trail_type::debuff_payload,
			new_icon_state = trail_type::icon_state,
			new_color = trail_type::color,
			consume = trail_type::consume_buff,
			deny = trail_type::deny_buff,
			new_duration = 15 SECONDS,
			to_pulled = trail_type::apply_to_pulled
		)
		affected_count++

	if(affected_count > 0)
		to_chat(user, span_nicegreen("我把 [affected_count] 处墨迹转化成了[trail_kind]墨汁！"))
		temp_cooldown_multiplier = clamp(1.0 + (affected_count * 0.08), 1.0, 2.0)
		return TRUE
	else
		to_chat(user, span_warning("附近没有可供转化的深渊墨迹。"))
		return FALSE

/datum/action/cooldown/spell/ink_blessing/proc/bless(atom/cast_on) // newer addition: manage dream fragments
	var/datum/component/dream_fragment/current_fragment = owner.GetComponent(/datum/component/dream_fragment)
	if(!current_fragment)
		to_chat(owner, span_warning("我没记住任何能赐给别人的梦境碎片！也许能在梦境深处找到一个……"))
		return FALSE
	if(!ishuman(cast_on) || cast_on == owner) // cast on yourself, or an invalid target: remember your current dream fragment, but don't gain any buffs or consume it
		to_chat(owner, span_info("我短暂地坠入醒梦，回想起珍藏的梦境碎片……"))
		to_chat(owner, span_purple(current_fragment.dream_text))
		return FALSE // no cooldown/cost for just recalling your fragment
	else // cast on a humanmob: give them the buff
		var/mob/living/carbon/human/human_target = cast_on
		if(human_target.cmode)
			to_chat(owner, span_warning("对方太紧张了！"))
			return FALSE
		cast_on.TakeComponent(current_fragment)
		return TRUE

/datum/action/cooldown/spell/ink_blessing/get_adjusted_cooldown()
	. = ..()
	. *= temp_cooldown_multiplier
	temp_cooldown_multiplier = 1.0

// better version of call dreamfiend, also /action/cooldown ified; their only actually-dangerous combat miracle. can be given basic commands via pointing, and dismissed, unlike the non-painter dreamfiends
/datum/action/cooldown/spell/wake_dreamfiend
	name = "唤醒梦魇魔"
	desc = "召来梦魇魔追猎目标。它的力量取决于你与深海的联系。异端和绘梦师召来的梦魇魔比侍僧或传教士的更强。在战斗模式下指向新目标即可命它转攻，再次施放可将它放逐。梦魇魔死亡或被放逐后才开始冷却。"
	button_icon = 'icons/mob/actions/abyssormiracles.dmi'
	background_icon = 'icons/mob/actions/abyssormiracles.dmi'
	button_icon_state = "dreamfiend"
	cast_range = 7
	charge_time = CHARGETIME_MAJOR
	sound = 'sound/foley/bubb (1).ogg'
	invocations = list("唤醒梦境，吞噬现世！") // differentiate from normal call dreamfiend
	invocation_type = INVOCATION_SHOUT
	cooldown_time = 10 MINUTES // twice normal call dreamfiend, plus it only starts once the fiend is gone
	spell_color = "#125a00"

	primary_resource_type = SPELL_COST_DEVOTION
	primary_resource_cost = SPELLCOST_MIRACLE_LEGENDARY
	secondary_resource_type = SPELL_COST_ENERGY // yes, energy, not stamina. this is a decently big deal and your only real combat miracle
	secondary_resource_cost = SPELLCOST_MAJOR_SUMMON

	// Teleport parameters
	var/inner_tele_radius = 1
	var/outer_tele_radius = 2
	var/include_dense = FALSE
	var/include_teleport_restricted = FALSE

	var/mob/living/simple_animal/hostile/rogue/dreamfiend/fiend
	var/static/list/ancient_roles = list("Painter")
	var/static/list/ancient_advjobs = list("Heretic", "Heretic Spy", /datum/advclass/wretch/heretic::name, /datum/advclass/wretch/heretic/spy::name) // 自定义修改：兼容本地异端与异端密探记录在角色上的职业名。

/datum/action/cooldown/spell/wake_dreamfiend/cast(atom/cast_on)
	. = ..()
	if(fiend)
		fiend.visible_message(span_notice("[fiend]被强行放逐，<i>啪</i>的一声从现世消失了！"))
		QDEL_NULL(fiend)
		UnregisterSignal(owner, COMSIG_MOB_POINTED)
		StartCooldown()
		return FALSE

	var/mob/living/carbon/human/human_owner = owner
	if(!ishuman(owner))
		return FALSE
	var/mob/living/target = cast_on

	if(!istype(target) || target.stat == DEAD)
		to_chat(owner, span_warning("这道法术只能对活物施放！"))
		return FALSE

	fiend = summon_dreamfiend(
		target = target,
		user = owner,
		F = ((human_owner.job in ancient_roles) || (human_owner.advjob in ancient_advjobs)) ? /mob/living/simple_animal/hostile/rogue/dreamfiend/ancient/summoned : /mob/living/simple_animal/hostile/rogue/dreamfiend/major,
		outer_tele_radius = outer_tele_radius,
		inner_tele_radius = inner_tele_radius,
		include_dense = FALSE,
		include_teleport_restricted = FALSE
	)
	if(!fiend)
		to_chat(owner, span_warning("没有合适的地方让梦魇魔现身！"))
		return FALSE
	RegisterSignal(owner, COMSIG_MOB_POINTED, PROC_REF(handle_point))
	ADD_TRAIT(fiend, TRAIT_INK_AFFINITY, TRAIT_MIRACLE) // it's a friend!
	RegisterSignal(fiend, COMSIG_MOB_DEATH, PROC_REF(handle_death))
	RegisterSignal(fiend, COMSIG_QDELETING, PROC_REF(handle_death)) // despite the name this is a generic proc for 'the fiend is gone'; if it vanishes on its own it gets qdel'd without calling death()
	spell_feedback(owner)
	return FALSE // we only start the cooldown once the fiend dies or is dismissed; however we want the invocation to happen here

/datum/action/cooldown/spell/wake_dreamfiend/proc/handle_point(mob/living/carbon/human/source, atom/target)
	SIGNAL_HANDLER
	if(fiend && isliving(target) && source.cmode)
		fiend.visible_message(span_warning("[fiend]突然调转方向，扑向[target]！"))
		fiend.stop_all_doing()
		fiend.ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, target)
		fiend.ai_controller.set_blackboard_key(BB_MAIN_TARGET, target)
		fiend.ai_controller.insert_blackboard_key_lazylist(BB_BASIC_MOB_RETALIATE_LIST, target)

/datum/action/cooldown/spell/wake_dreamfiend/proc/handle_death()
	SIGNAL_HANDLER
	if(fiend)
		UnregisterSignal(fiend, list(COMSIG_MOB_DEATH, COMSIG_QDELETING))
	UnregisterSignal(owner, COMSIG_MOB_POINTED)
	fiend = null
	StartCooldown()

/datum/action/cooldown/spell/undine_projection
	name = "水精投影"
	desc = "浸入水中，穿过梦境，在某位熟人附近的水域投下自己的水精化身。投影十分脆弱，无法离开水面，也不能直接传递梦中异象。使用抵抗（默认为 X 键）即可回归本体。"
	button_icon = 'icons/mob/actions/abyssormiracles.dmi'
	background_icon = 'icons/mob/actions/abyssormiracles.dmi'
	button_icon_state = "paint_infusion"
	sound = 'sound/magic/abyssor_splash.ogg'
	spell_color = "#330066"

	primary_resource_type = SPELL_COST_STAMINA
	primary_resource_cost = SPELLCOST_CANTRIP // it's a t4, but you're also... knocking yourself out to use it and leaving your body defenseless. idt the stamcost matters here

	invocations = list(
		"O'khor，波涛之志！",
		"Thal'ass，塑海成形！",
		"Kyma'tist，深渊洞见万物！"
	)
	invocation_type = INVOCATION_SHOUT
	charge_required = TRUE
	charge_time = 1.5 SECONDS
	cooldown_time = 45 SECONDS
	devotion_cost = 100
	associated_skill = /datum/skill/magic/holy

/datum/action/cooldown/spell/undine_projection/cast(atom/cast_on)
	. = ..()
	var/mob/living/user = owner
	if(!user || !user.mind)
		return FALSE

	if(!istype(get_turf(user), /turf/open/water))
		to_chat(user, span_warning("我得站在水中才能触及深海！"))
		return FALSE

	if(!user.mind.known_people.len)
		to_chat(user, span_warning("我还不认识任何人。"))
		return FALSE

	var/list/eligible_players = list()
	for(var/people in user.mind.known_people)
		eligible_players += people
	eligible_players = sortList(eligible_players)

	var/input = tgui_input_list(user, "你想寻找谁？", "水精投影", eligible_players)
	if(isnull(input))
		to_chat(user, span_warning("未选择目标。"))
		return FALSE

	var/turf/open/water/target_turf
	main_loop:
		for(var/mob/living/carbon/human/HL in GLOB.human_list)
			if(HL.real_name != input)
				continue
			if(LAZYLEN(HL.contents) < 4)
				to_chat(user, span_warning("我隐约觉得现在不宜去找对方。"))
				return FALSE
			for(var/turf/open/water/candidate in view(7, get_turf(HL)))
				if(!istype(candidate, /turf/open/water/bath)) // sob.
					target_turf = candidate
					break main_loop
	if(!target_turf)
		to_chat(user, span_warning("[input]附近没有水，我过不去……"))
		return FALSE

	unset_click_ability(user) // otherwise our click intercept sticks around and causes issues
	return !!create_undine(user, target_turf)

/proc/create_undine(mob/living/carbon/human/user, turf/target_turf)
	if(!user.mind?.active || HAS_TRAIT(user, TRAIT_POSSESSED))
		return FALSE
	var/mob/living/simple_animal/undine/projection = new /mob/living/simple_animal/undine(target_turf)
	var/tmpdir = user.dir
	user.setDir(SOUTH)
	var/mutable_appearance/ico = new(user.appearance)
	user.setDir(tmpdir)
	user.set_resting(TRUE, TRUE)
	ico.color = "#6a9295"
	ico.alpha = 200 // watery effect without being TOO hard to see
	projection.appearance = ico
	var/datum/language_holder/lang = user.mind.get_language_holder()
	var/datum/skill_holder/skills = user.ensure_skills()
	var/list/user_skills = skills.known_skills.Copy()
	projection.name = user.name
	projection.key = user.key
	projection.original_body = user
	var/datum/mind/undine_mind = projection.mind
	if(undine_mind)
		var/datum/language_holder/proj_lang = undine_mind.get_language_holder()
		proj_lang.copy_known_languages_from(lang)
		undine_mind.AddSpell(new /datum/action/cooldown/spell/undine_teleport, projection)
		undine_mind.AddSpell(new /datum/action/cooldown/spell/projectile/waterbolt/undine, projection)
		var/datum/skill_holder/undine_skills = projection.ensure_skills()
		undine_skills.known_skills = user_skills // this is almost never going to be relevant HOWEVER it is really funny that undine can fish and this enables it (they have pacifist so wskills won't matter)
	projection.RegisterSignal(user, COMSIG_QDELETING, TYPE_PROC_REF(/mob/living/simple_animal/undine, entrap_spirit))
	projection.RegisterSignal(projection, COMSIG_MOB_DEATH, TYPE_PROC_REF(/mob/living/simple_animal/undine, come_back))
	projection.RegisterSignal(projection, COMSIG_LIVING_RESIST, TYPE_PROC_REF(/mob/living/simple_animal/undine, come_back))
	projection.RegisterSignal(user, COMSIG_MOB_DEATH, TYPE_PROC_REF(/mob/living/simple_animal/undine, alert_death))
	projection.desc = "阿比索尔信徒以意志塑成的水精，看起来十分脆弱。" // idk why this is being overridden to null if it's done any earlier
	return projection

/mob/living/simple_animal/undine
	real_name = "水精"
	maxHealth = 1
	health = 1
	minbodytemp = 0
	maxbodytemp = INFINITY // So they do not die from cold/hot water tiles...
	pass_flags = PASS_ALL // can't leave the water, but bars/grates won't stop you
	base_intents = list(INTENT_HELP, INTENT_DISARM, INTENT_GRAB, INTENT_HARM)
	held_items = list(null, null)
	dextrous = TRUE
	cmode = FALSE
	var/last_tochat
	var/mob/living/carbon/human/original_body

/mob/living/simple_animal/undine/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_TRAM_MOVER, TRAIT_MIRACLE) // this prevents movement slowdown from water. that's all it does.
	ADD_TRAIT(src, TRAIT_PACIFISM, TRAIT_MIRACLE) // i don't. think this will be needed. but just in case because I KNOW HOW YOU PEOPLE ARE
	RegisterSignal(src, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(handle_move))

/mob/living/simple_animal/undine/ConveyorMove() // they can only be in water, so this is a river; and as a water spirit they should not be washed away by rivers!
	return

/mob/living/simple_animal/undine/proc/handle_move(mob/source, newloc)
	SIGNAL_HANDLER
	if(!istype(newloc, /turf/open/water))
		if(world.time > (last_tochat + 10 SECONDS))
			to_chat(src, span_warning("我无法离开水面！"))
			last_tochat = world.time
		return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

// if your main body gets actually deleted - like, through being gibbed - your undine can no longer die. this is to prevent someone whacking you and sending you to the no body zone
// this is at the cost of being a water spirit forever. resisting will still ghost you, if you change your mind about the whole "eternally bound river spirit" thing
/mob/living/simple_animal/undine/proc/entrap_spirit()
	status_traits |= GODMODE

/mob/living/simple_animal/undine/proc/alert_death()
	to_chat(src, span_danger("本体的生机正在消逝，我与它的联系也渐渐断了。现在若是散去这副形体，我就真的死了。"))

/mob/living/simple_animal/undine/proc/come_back()
	if(original_body && key)
		original_body.key = key
	visible_message(span_warning("[src]轰然溃散，只留下一片水花……"))
	playsound(get_turf(src), 'sound/magic/abyssor_splash.ogg', 70, TRUE)
	drop_all_held_items()
	qdel(src)

/mob/living/simple_animal/undine/update_sneak_invis(reset = FALSE)
	return // don't fucking remove our translucency???

/datum/action/cooldown/spell/projectile/waterbolt/undine
	invocation_type = INVOCATION_NONE
	spell_requirements = NONE

/datum/action/cooldown/spell/undine_teleport
	name = "深渊潜行"
	desc = "潜入波涛，借道梦境，转瞬间从附近另一片水域浮出。"

	button_icon = 'icons/mob/actions/abyssormiracles.dmi'
	background_icon = 'icons/mob/actions/abyssormiracles.dmi'
	button_icon_state = "paint_infusion"
	sound = 'sound/magic/abyssor_splash.ogg'
	spell_color = "#330066"

	cooldown_time = 1 SECONDS

	charge_required = TRUE
	charge_time = 1.5 SECONDS

	primary_resource_type = SPELL_COST_NONE
	spell_requirements = NONE
	spell_impact_intensity = SPELL_IMPACT_NONE

/datum/action/cooldown/spell/undine_teleport/cast(atom/cast_on)
	. = ..()
	var/turf/open/water/target_turf = get_turf(cast_on)
	if(!istype(target_turf))
		to_chat(owner, span_warning("我只能潜行到有水的地方！"))
		return FALSE
	var/mob/living/simple_animal/undine/projection = owner
	projection.visible_message(span_warning("[projection]潜入水中！"), span_info("我潜入水中……"))
	projection.forceMove(target_turf)
	projection.visible_message(span_warning("[projection]浮出水面！"), span_info("……又从另一处浮了上来！"))
	return TRUE

// DREAM RITUAL ONLY SPELLS
/datum/action/cooldown/spell/oneiric_sanctuary
	name = "梦境庇护所"
	desc = "行使与伟大的利维坦议定的庇护权。抓住一名自愿同行的人，一同进入神之梦境中相对安全的一隅，私下会面。"

	invocations = list("利维坦啊，我在此行使庇护之权！") // this technically breaks the 'no invocations in other languages' rule but it is very obvious what's happened. nothing else in the game looks like someone getting abyssordreamed; also it's not a combat miracle
	invocation_type = INVOCATION_SHOUT

	button_icon = 'icons/mob/actions/abyssormiracles.dmi'
	background_icon = 'icons/mob/actions/abyssormiracles.dmi'
	button_icon_state = "deepheal"
	sound = 'sound/magic/abyssor_splash.ogg'
	spell_color = "#330066"

	click_to_activate = FALSE
	self_cast_possible = TRUE
	charge_required = FALSE
	cooldown_time = 1 SECONDS

	primary_resource_type = SPELL_COST_NONE
	spell_requirements = SPELL_REQUIRES_HUMAN
	spell_impact_intensity = SPELL_IMPACT_NONE

/datum/action/cooldown/spell/oneiric_sanctuary/cast(atom/cast_on)
	. = ..()
	var/mob/living/carbon/human/human_owner = owner
	var/obj/item/grabbing/grab = locate() in human_owner.held_items
	if(!grab || !grab.grabbed || !ishuman(grab.grabbed))
		to_chat(human_owner, span_warning("我得先抓住一个人才能带对方入梦！"))
		return FALSE
	var/mob/living/carbon/human/target = grab.grabbed
	if(human_owner.cmode || target.cmode)
		to_chat(human_owner, span_warning("[human_owner.cmode ? "我" : "对方"]太紧张了！"))
		return FALSE
	if(abyssor_confirm(target, "你感觉到[human_owner]在牵引你……你愿意进入神之梦境吗？", "深渊洞开") != "Yes")
		to_chat(human_owner, span_warning("[target]拒绝了！"))
		return FALSE
	teleport_to_dream(human_owner, force = TRUE, silent = TRUE, weapons = FALSE)
	teleport_to_dream(target, force = TRUE, silent = TRUE, weapons = FALSE)

	addtimer(CALLBACK(src, PROC_REF(self_consume), human_owner), 1)
	return TRUE

/datum/action/cooldown/spell/oneiric_sanctuary/proc/self_consume(mob/living/target_mob)
	if(target_mob?.mind)
		target_mob.mind.RemoveSpell(src)

/obj/item/abyssal_talisman
	name = "深渊护符"
	desc = "阿比索尔信徒制作的奇异饰物。它总是湿漉漉的，渴望回归大海。"
	w_class = WEIGHT_CLASS_TINY
	icon = 'icons/mob/actions/abyssormiracles.dmi'
	icon_state = "bends"
	var/mob/living/carbon/human/creator
	var/turf/valid_turf_type = /turf/open/water/ocean

/obj/item/abyssal_talisman/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("把它投入[valid_turf_type::name]，即可召来[creator || "制作者"]的灵体。")

/obj/item/abyssal_talisman/greater
	name = "高阶深渊护符"
	desc = "阿比索尔信徒制作的奇异饰物。它总是湿漉漉的，仿佛有股不可抗拒的力量牵着它靠近水源。"
	valid_turf_type = /turf/open/water

/obj/item/abyssal_talisman/throw_impact(atom/hit_atom, datum/thrownthing/throwingdatum)
	. = ..()
	if(!creator || !istype(get_turf(src), valid_turf_type))
		return
	var/turf/origin = get_turf(creator)
	if(abyssor_confirm(creator, "你感到灵魂被牵向波涛。要回应护符的召唤吗？", "波涛涌起") != "No" && create_undine(creator, get_turf(src)))
		origin.visible_message(span_warning("[creator]消失了，空气中只留下一缕海水的气息！"))
		qdel(src)
	else
		visible_message(span_info("护符寂然无声，无人回应它的召唤。"))
