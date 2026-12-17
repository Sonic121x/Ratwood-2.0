// 独立动词、飞行快捷键和部分施法后的额外读条不经过标准引导。只中断这些技能自己的读条，
// 不清除乘客正在执行的挣扎、解绳等普通操作。
/mob/living/carbon/human/var/tmp/z121_sling_timed_abilities = 0

/mob/living/carbon/human/proc/z121_interrupt_sling_verbs()
	if(z121_sling_timed_abilities)
		doing = FALSE
	if(z121_sacrifice_session)
		z121_sacrifice_session.cancelled = TRUE

// 仅包裹含 do_after、move_after 或 do_mob 的技能。嵌套调用分别计数。
#define Z121_SLING_TIMED_VERB(ACTOR, BLOCKED_RESULT) \
	var/mob/living/carbon/human/sling_user = ACTOR; \
	if(!istype(sling_user)) { return ..(); } \
	if(z121_sling_blocks_ability(sling_user)) { return BLOCKED_RESULT; } \
	if(sling_user.doing) { return ..(); } \
	sling_user.z121_sling_timed_abilities++; \
	. = ..(); \
	if(!QDELETED(sling_user)) { sling_user.z121_sling_timed_abilities--; }

/obj/effect/proc_holder/spell/targeted/tesla/StartChargeup(mob/user = usr)
	Z121_SLING_TIMED_VERB(user, FALSE)

/datum/action/cooldown/spell/projectile/pyroclasm/perform_chant(mob/living/carbon/human/caster, turf/epicenter, list/warnings)
	Z121_SLING_TIMED_VERB(caster, FALSE)

/datum/action/cooldown/spell/augment_buff/grasp/cast(atom/cast_on)
	Z121_SLING_TIMED_VERB(owner, FALSE)

/datum/action/cooldown/spell/mending/cast(atom/cast_on)
	Z121_SLING_TIMED_VERB(owner, FALSE)

/datum/action/cooldown/spell/fly_up/cast(atom/cast_on)
	Z121_SLING_TIMED_VERB(owner, FALSE)

/datum/action/cooldown/spell/fly_down/cast(atom/cast_on)
	Z121_SLING_TIMED_VERB(owner, FALSE)

/datum/keybinding/mob/fly_up/down(client/user)
	Z121_SLING_TIMED_VERB(user.mob, TRUE)

/datum/keybinding/mob/fly_down/down(client/user)
	Z121_SLING_TIMED_VERB(user.mob, TRUE)

/mob/living/carbon/human/species/wildshape/winged_form_fly(vertical_dir)
	Z121_SLING_TIMED_VERB(src, FALSE)

/mob/living/carbon/human/clericpray()
	Z121_SLING_TIMED_VERB(src, FALSE)

/mob/living/carbon/human/completesermon()
	Z121_SLING_TIMED_VERB(src, FALSE)

/mob/living/carbon/human/completesermon_evil()
	Z121_SLING_TIMED_VERB(src, FALSE)

/mob/living/carbon/human/faith_test()
	Z121_SLING_TIMED_VERB(src, FALSE)

/mob/living/carbon/human/torture_victim()
	Z121_SLING_TIMED_VERB(src, FALSE)

/mob/living/carbon/human/revelations()
	Z121_SLING_TIMED_VERB(src, FALSE)

/mob/living/carbon/human/draw_graggar_sigil()
	Z121_SLING_TIMED_VERB(src, FALSE)

// 画符的选项由原动词弹出，在选择返回后才开始读条。
/turf/open/floor/generateSigils(mob/M, sigiltype)
	Z121_SLING_TIMED_VERB(M, FALSE)

// 动词、*表情及第三人称别名都会进入对应的 run_emote，不拦截普通表情。
/datum/emote/living/standard_position/run_emote(mob/user, params, type_override, intentional)
	Z121_SLING_TIMED_VERB(user, FALSE)

/datum/emote/living/standard_rally/run_emote(mob/user, params, type_override, intentional)
	Z121_SLING_TIMED_VERB(user, FALSE)

/datum/emote/living/standard_recuperate/run_emote(mob/user, params, type_override, intentional)
	Z121_SLING_TIMED_VERB(user, FALSE)

/datum/emote/living/standard_steady/run_emote(mob/user, params, type_override, intentional)
	Z121_SLING_TIMED_VERB(user, FALSE)

/datum/emote/living/meditate/run_emote(mob/user, params, type_override, intentional)
	Z121_SLING_TIMED_VERB(user, FALSE)

#undef Z121_SLING_TIMED_VERB

/datum/emote/living/warcry/run_emote(mob/living/user, params, type_override, intentional)
	if(intentional && HAS_TRAIT(user, TRAIT_BATTLE_CRY) && z121_sling_blocks_ability(user))
		return FALSE
	return ..()

// 让原生点击处理先区分战技和普通右键操作，只有实际执行战技才提示。
/datum/rmb_intent/aimed/special_attack(mob/living/user, atom/target)
	if(!z121_sling_blocks_ability(user))
		return ..()

/datum/rmb_intent/strong/special_attack(mob/living/user, atom/target)
	if(!z121_sling_blocks_ability(user))
		return ..()

/datum/rmb_intent/feint/special_attack(mob/living/user, atom/target)
	if(!z121_sling_blocks_ability(user))
		return ..()

/datum/rmb_intent/weak/special_attack(mob/living/user, atom/target)
	if(!z121_sling_blocks_ability(user))
		return ..()

// 反击意图和防守快捷键都进入这里。
/mob/living/carbon/human/try_guard()
	if(z121_sling_blocks_ability(src))
		return FALSE
	return ..()

/datum/intent/special/on_mmb(atom/target, mob/living/user, params)
	if(!z121_sling_blocks_ability(user))
		return ..()

// 军旗动词会在表情返回后无条件扣除体力，必须在进入动词时也检查。
/mob/living/carbon/human/standard_position()
	if(!z121_sling_blocks_ability(src))
		return ..()

/mob/living/carbon/human/standard_rally()
	if(!z121_sling_blocks_ability(src))
		return ..()

/mob/living/carbon/human/standard_recuperate()
	if(!z121_sling_blocks_ability(src))
		return ..()

/mob/living/carbon/human/standard_steady()
	if(!z121_sling_blocks_ability(src))
		return ..()

// 叛教和神罚共用施加前的检查。解除已有诅咒不经过此处。
/mob/living/carbon/human/churchecancurse(mob/living/carbon/human/H, apostasy = FALSE)
	if(z121_sling_blocks_ability(src))
		return FALSE
	return ..()

/mob/living/carbon/human/toggle_keen_ears()
	if(keen_ears_disabled && z121_sling_blocks_ability(src))
		return FALSE
	return ..()

/mob/living/carbon/human/ventriloquate()
	if(!z121_sling_blocks_ability(src))
		return ..()

/mob/living/carbon/human/ear_trick()
	if(!z121_sling_blocks_ability(src))
		return ..()

/mob/living/carbon/human/disguise_verb()
	var/datum/component/vampire_disguise/disguise = GetComponent(/datum/component/vampire_disguise)
	if(disguise?.disguised || !z121_sling_blocks_ability(src))
		return ..()

/mob/living/carbon/human/demand_submission()
	if(!z121_sling_blocks_ability(src))
		return ..()

/mob/living/carbon/human/punish_spawn()
	if(!z121_sling_blocks_ability(src))
		return ..()

/mob/living/carbon/human/zombie_seek()
	if(!z121_sling_blocks_ability(src))
		return ..()

/mob/living/carbon/human/praise()
	if(!z121_sling_blocks_ability(src))
		return ..()

/mob/living/carbon/human/communicate()
	if(!z121_sling_blocks_ability(src))
		return ..()

/mob/living/carbon/human/release_minion()
	if(!z121_sling_blocks_ability(src))
		return ..()

/mob/living/carbon/human/draw_sigil()
	if(!z121_sling_blocks_ability(src))
		return ..()
