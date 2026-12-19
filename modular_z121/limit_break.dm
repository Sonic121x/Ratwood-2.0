#define TRAIT_Z121_LIMIT_BREAK "z121_limit_break"
#define Z121_LIMIT_BREAK_CAP 99

// 仅接受 VV「修改特性」和金手指的授权来源，其他途径复制特性标识不会开放上限。
/mob/living/proc/z121_has_limit_break()
	return HAS_TRAIT_FROM(src, TRAIT_Z121_LIMIT_BREAK, "adminbus") || HAS_TRAIT_FROM(src, TRAIT_Z121_LIMIT_BREAK, Z121_GOLDEN_FINGER_SOURCE)

/mob/living/proc/z121_stat_cap()
	return z121_has_limit_break() ? Z121_LIMIT_BREAK_CAP : 20

// 装备或诅咒可能在移除特性之后才结束。只为用过此特性的角色接管这些直接写值的结算。
/mob/living/var/tmp/z121_had_limit_break = FALSE

// 与超魔分开监听，避免在同一对象上覆盖已有的全局特性信号。
GLOBAL_DATUM_INIT(z121_stat_limits, /datum/z121_stat_limits, new)

/datum/z121_stat_limits/proc/register()
	RegisterSignal(SSdcs, COMSIG_ATOM_ADD_TRAIT, PROC_REF(on_trait_added))

/datum/z121_stat_limits/proc/on_trait_added(datum/source, mob/living/holder, trait)
	SIGNAL_HANDLER
	if(trait != TRAIT_Z121_LIMIT_BREAK || !isliving(holder) || !holder.z121_has_limit_break())
		return
	holder.z121_had_limit_break = TRUE
	RegisterSignal(holder, SIGNAL_REMOVETRAIT(TRAIT_Z121_LIMIT_BREAK), PROC_REF(on_trait_removed))
	holder.z121_rebalance_stats()

/datum/z121_stat_limits/proc/on_trait_removed(mob/living/holder)
	SIGNAL_HANDLER
	UnregisterSignal(holder, SIGNAL_REMOVETRAIT(TRAIT_Z121_LIMIT_BREAK))
	holder.z121_rebalance_stats()

/mob/living/proc/z121_rebalance_stats()
	if(!z121_had_limit_break || QDELETED(src))
		return
	for(var/stat in MOBSTATS)
		z121_apply_stat_change(stat, z121_stat_fields(stat))

// 原生状态在调用 change_stat 前按 20 裁剪。只记录实际施加量，让原撤销和替换逻辑原样回收。
/datum/status_effect/proc/z121_apply_limit_break_stats()
	for(var/stat in effectedstats)
		var/current = owner.get_stat(stat)
		effectedstats[stat] = clamp(effectedstats[stat], 1 - current, Z121_LIMIT_BREAK_CAP - current)
		owner.change_stat(stat, effectedstats[stat])

/datum/status_effect/on_apply()
	if(!length(effectedstats) || !owner?.z121_has_limit_break())
		return ..()
	z121_apply_limit_break_stats()
	return TRUE

// 黑腐病变更阶段时独立重算属性，零点修正也会触发原过程的 20 点截断。
/datum/status_effect/black_rot/reapply_effect(list/old_stats)
	if(!owner?.z121_has_limit_break())
		return ..()
	for(var/stat in old_stats)
		owner.change_stat(stat, -old_stats[stat])
	z121_apply_limit_break_stats()

// 这些装备直接改写属性字段，沿用原过程的穿戴、提示与激活规则后再结算溢出。
/datum/magic_item/mundane/xylix/on_equip(obj/item/i, mob/living/user, slot)
	var/was_active = active_item
	. = ..()
	if(!was_active && active_item && user.z121_had_limit_break)
		user.z121_apply_stat_change(STATKEY_LCK, z121_stat_fields(STATKEY_LCK))

/datum/magic_item/mundane/xylix/on_drop(obj/item/i, mob/living/user)
	var/was_active = active_item
	. = ..()
	if(was_active && !active_item && user.z121_had_limit_break)
		user.z121_apply_stat_change(STATKEY_LCK, z121_stat_fields(STATKEY_LCK))

/datum/component/martyrweapon/adjust_stats(state)
	. = ..()
	current_holder?.z121_rebalance_stats()

// 诅咒的施加和解除直接增减字段，两边都要计算溢出，避免解除时多加属性。
/mob/living/carbon/human/add_curse(datum/curse/C)
	. = ..()
	if(.)
		z121_rebalance_stats()

/mob/living/carbon/human/remove_curse(datum/curse/C)
	. = ..()
	if(.)
		z121_rebalance_stats()

// 其他绕过 change_stat 的奖励只重分配结果，不改原有判定、点数或持续时间。
/obj/item/mundane/puzzlebox/impossible/attack_self(mob/living/user)
	. = ..()
	user?.z121_rebalance_stats()

/datum/outfit/job/wretch/wretchedtoiler/pre_equip(mob/living/carbon/human/H)
	. = ..()
	H?.z121_rebalance_stats()

/datum/antagonist/ascendant/on_gain()
	. = ..()
	owner?.current?.z121_rebalance_stats()

/obj/structure/ascendant_altar/consume_artefact(obj/item/I, mob/living/user)
	. = ..()
	if(.)
		user.z121_rebalance_stats()

// 飞升先加点再异步演出，第三阶段在最终公告前还会第二次加点。
/obj/structure/ascendant_altar/var/datum/weakref/z121_ascending_user

/obj/structure/ascendant_altar/ascend(mob/living/user)
	set waitfor = FALSE
	if(ascend_stage == 2)
		z121_ascending_user = WEAKREF(user)
	. = ..()
	user?.z121_rebalance_stats()

/obj/structure/ascendant_altar/heavensaysdanger()
	var/mob/living/user = z121_ascending_user?.resolve()
	z121_ascending_user = null
	user?.z121_rebalance_stats()
	return ..()
