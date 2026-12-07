#define TRAIT_Z121_CRIMSON_CODE "红魔族施法守则"

/datum/quirk/z121_crimson_code
	name = "红魔族施法守则"
	desc = "唔哈哈哈哈哈，本尊出世！让那些普通法师大开眼界吧！"
	custom_text = "施法时，以红魔族的专属咒文念诵。低语仍是低语，爆裂魔法沿用原有吟唱。"
	point_cost = 0
	triumph_cost = 0
	added_traits = list(TRAIT_Z121_CRIMSON_CODE)

/datum/quirk/z121_crimson_code/apply_to_human(mob/living/carbon/human/recipient)
	. = ..()
	recipient.AddComponent(/datum/component/z121_crimson_code)

/datum/component/z121_crimson_code
	dupe_mode = COMPONENT_DUPE_UNIQUE
	/// 召唤武器的普通入口同步完成交付。计数用于识别落在脚边的召回，以及原生已发出的咒文。
	var/weapon_deliveries = 0
	var/weapon_recitations = 0

/datum/component/z121_crimson_code/Initialize()
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE

/datum/component/z121_crimson_code/RegisterWithParent()
	RegisterSignal(parent, COMSIG_MOB_PRE_INVOCATION, PROC_REF(on_invocation))
	RegisterSignal(parent, SIGNAL_REMOVETRAIT(TRAIT_Z121_CRIMSON_CODE), PROC_REF(on_trait_removed))

/datum/component/z121_crimson_code/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_MOB_PRE_INVOCATION, SIGNAL_REMOVETRAIT(TRAIT_Z121_CRIMSON_CODE)))

/datum/component/z121_crimson_code/proc/on_trait_removed()
	SIGNAL_HANDLER
	qdel(src)

/datum/component/z121_crimson_code/proc/on_invocation(datum/source, datum/action/cooldown/spell/spell, list/words)
	SIGNAL_HANDLER
	if(!(words[INVOCATION_TYPE] in list(INVOCATION_SHOUT, INVOCATION_WHISPER)) || istype(spell, /datum/action/cooldown/spell/z121/self/explosion))
		return
	var/original = words[INVOCATION_MESSAGE]
	// The speech hook below applies personal words after identifying the original line.
	var/mob/living/caster = source
	if(noc_personal_line(caster.mind, spell, original))
		return
	if(istext(original) && length(original) && copytext_char(original, 1, 2) != "*")
		words[INVOCATION_MESSAGE] = z121_crimson_invocation(spell, original)

// BYOND 516 的直接调用者可以区分施法者念咒、普通聊天和法术内的玩家自填文本。
// 低语在进入父级 say 之前就取词，因此不会丢失低语前缀，也无需缓存或改写法术实例。
#if DM_VERSION > 516 || (DM_VERSION == 516 && DM_BUILD >= 1661)
/mob/living/carbon/human/say(message, bubble_type, list/spans = list(), sanitize = TRUE, datum/language/language = null, ignore_spam = FALSE, forced = null, message_mode = null)
	var/verse = noc_personal_line(mind, caller?.src, message)
	if(verse)
		message = verse
	else if(HAS_TRAIT(src, TRAIT_Z121_CRIMSON_CODE) && istext(message) && length(message))
		message = z121_crimson_spoken_line(caller?.src, message)
	return ..()

/mob/living/carbon/human/whisper(message, bubble_type, list/spans = list(), sanitize = TRUE, datum/language/language = null, ignore_spam = FALSE, forced = null)
	var/verse = noc_personal_line(mind, caller?.src, message)
	if(verse)
		message = verse
		if(istype(caller?.src, /obj/effect/proc_holder/spell/targeted/summonweapon))
			var/datum/component/z121_crimson_code/code = GetComponent(/datum/component/z121_crimson_code)
			if(code)
				code.weapon_recitations++
	else if(HAS_TRAIT(src, TRAIT_Z121_CRIMSON_CODE) && istext(message) && length(message))
		message = z121_crimson_spoken_line(caller?.src, message)
	return ..()

/mob/living/carbon/human/put_in_hands(obj/item/I, del_on_fail = FALSE, merge_stacks = TRUE, forced = FALSE)
	if(I && HAS_TRAIT(src, TRAIT_Z121_CRIMSON_CODE) && istype(caller?.src, /obj/effect/proc_holder/spell/targeted/summonweapon))
		var/datum/component/z121_crimson_code/code = GetComponent(/datum/component/z121_crimson_code)
		if(code)
			code.weapon_deliveries++
	return ..()

// 该旧法术成功处理标记或交付物品后也返回空值，perform 因而跳过原本配置的低语。
// 只补持有者本次成功操作缺少的念诵，交还原动作返回值及原生冷却处理。
/datum/action/spell_action/spell/Trigger()
	var/obj/effect/proc_holder/spell/targeted/summonweapon/spell = target
	if(!istype(spell) || !ishuman(owner) || owner != usr || !HAS_TRAIT(owner, TRAIT_Z121_CRIMSON_CODE))
		return ..()
	var/mob/living/carbon/human/caster = owner
	var/datum/component/z121_crimson_code/code = caster.GetComponent(/datum/component/z121_crimson_code)
	if(!code || !(spell.invocation_type in list(INVOCATION_SHOUT, INVOCATION_WHISPER)))
		return ..()
	var/obj/previous_mark = spell.marked_item
	var/had_valid_mark = !QDELETED(previous_mark)
	var/deliveries_before = code.weapon_deliveries
	var/recitations_before = code.weapon_recitations
	. = ..()
	if(!. || QDELETED(code) || QDELETED(spell) || owner != caster || recitations_before != code.weapon_recitations)
		return
	var/mark_changed = previous_mark != spell.marked_item && (had_valid_mark || !QDELETED(spell.marked_item))
	if((mark_changed || deliveries_before != code.weapon_deliveries) && (spell.invocation_type in list(INVOCATION_SHOUT, INVOCATION_WHISPER)))
		spell.invocation(caster)
#endif

/mob/living/carbon/human/proc/z121_crimson_spoken_line(datum/origin, original)
	if(!origin || copytext_char(original, 1, 2) == "*" || istype(origin, /datum/action/cooldown/spell/z121/self/explosion))
		return original
	if(istype(origin, /datum/magic_aspect))
		return z121_crimson_aspect_line(origin, original)
	if(istype(origin, /obj/effect/proc_holder/spell))
		var/obj/effect/proc_holder/spell/legacy = origin
		if((legacy.invocation_type in list(INVOCATION_SHOUT, INVOCATION_WHISPER)) && (original in legacy.invocations))
			if(istype(legacy, /obj/effect/proc_holder/spell/targeted/summonweapon))
				var/datum/component/z121_crimson_code/code = GetComponent(/datum/component/z121_crimson_code)
				if(code)
					code.weapon_recitations++
			return z121_crimson_invocation(legacy, original)
	else if(!istype(origin, /datum/action/cooldown/spell) && !istype(origin, /obj/item/melee/touch_attack))
		return original
	return z121_crimson_stage_line(origin, original)
