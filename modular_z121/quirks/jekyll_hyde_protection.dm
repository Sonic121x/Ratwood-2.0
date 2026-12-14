// 原版塑形窗口会在多次 input、确认和读条之后直接修改目标。编辑期间不允许建立共生，
// 防止原主已经交出身体，先前打开的窗口却把新操作者的角色预设写入原身。
/mob/living/carbon/human
	var/tmp/list/z121_hyde_appearance_edits

/mob/living/carbon/human/proc/z121_hyde_editing()
	for(var/datum/weakref/edit_ref as anything in z121_hyde_appearance_edits)
		if(edit_ref.resolve())
			return TRUE
		LAZYREMOVE(z121_hyde_appearance_edits, edit_ref)
	return FALSE

// 每次编辑独立占位，允许原有窗口重叠。只有挂起的调用持有强引用，异常中断也不会永久占位。
/mob/living/carbon/human/proc/z121_hyde_begin_edit()
	var/datum/edit = new
	LAZYADD(z121_hyde_appearance_edits, WEAKREF(edit))
	return edit

/mob/living/carbon/human/proc/z121_hyde_end_edit(datum/edit)
	LAZYREMOVE(z121_hyde_appearance_edits, WEAKREF(edit))
	qdel(edit)

/mob/living/carbon/human/proc/z121_hyde_refuse_edit(mob/editor)
	if(!hyde_session)
		return FALSE
	if(editor == src)
		to_chat(editor, span_warning("这具身体承载着两道意识。结束共生后才能重塑它的容貌。"))
	else if(editor)
		to_chat(editor, span_warning("一股无形的力量阻止了这次塑形。"))
	return TRUE

// 血肉塑形使用旧版法术入口。检查受术者，不妨碍共生者为其他人施法。
/obj/effect/proc_holder/spell/invoked/fleshcraft/perform(list/targets, recharge = TRUE, mob/user = usr)
	if(length(targets) && ishuman(targets[1]))
		var/mob/living/carbon/human/target = targets[1]
		if(target.z121_hyde_refuse_edit(user))
			revert_cast(user)
			return FALSE
	return ..()

// cast 已检查距离和目标类型，此处包住直到最后一次输入结束的整个原版流程。
/obj/effect/proc_holder/spell/invoked/fleshcraft/proc/perform_fleshcraft_transform(mob/living/carbon/human/target, mob/living/carbon/human/caster)
	if(target.z121_hyde_refuse_edit(caster))
		return FALSE
	var/datum/edit = target.z121_hyde_begin_edit()
	. = global.perform_fleshcraft_transform(target, caster)
	target?.z121_hyde_end_edit(edit)

// 施术者的信号无法阻止他人对共生者施加镜变术。
/datum/action/cooldown/spell/mirror_transform/before_cast(atom/cast_on)
	. = ..()
	if((. & SPELL_CANCEL_CAST) || !ishuman(cast_on))
		return
	var/mob/living/carbon/human/target = cast_on
	if(target.z121_hyde_refuse_edit(owner))
		return . | SPELL_CANCEL_CAST

// 配对前已经获得的镜变术仍可能生效，三个入口都在真正打开窗口时检查。
/obj/structure/mirror/proc/perform_mirror_transform(mob/living/carbon/human/user)
	return user.z121_hyde_mirror_edit()

/obj/item/handmirror/proc/perform_mirror_transform(mob/living/carbon/human/user)
	return user.z121_hyde_mirror_edit()

/turf/open/water/proc/perform_mirror_transform(mob/living/carbon/human/user)
	return user.z121_hyde_mirror_edit()

/mob/living/carbon/human/proc/z121_hyde_mirror_edit()
	if(z121_hyde_refuse_edit(src))
		return
	var/datum/edit = z121_hyde_begin_edit()
	. = global.perform_mirror_transform(src)
	z121_hyde_end_edit(edit)

// 魔镜还有独立的改名、改种族等窗口，不受镜变术特性限制。
/mob/living/carbon/human/UnarmedAttack(atom/A, proximity, params)
	if(!istype(A, /obj/structure/mirror/magic))
		return ..()
	var/datum/edit = z121_hyde_begin_edit()
	. = ..()
	z121_hyde_end_edit(edit)

/obj/structure/mirror/magic/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_ATOM_ATTACK_HAND, PROC_REF(z121_hyde_check_mirror))

/obj/structure/mirror/magic/proc/z121_hyde_check_mirror(atom/source, mob/user)
	SIGNAL_HANDLER
	if(ishuman(user))
		var/mob/living/carbon/human/target = user
		if(target.z121_hyde_refuse_edit(user))
			return COMPONENT_NO_ATTACK_HAND

// 偏好刷新还会单独同步声音、豺狼人外貌和姓名记录，须在读取操作者的角色槽前拒绝。
/mob/living/carbon/human/admin_pref_refresh(mob/admin)
	if(z121_hyde_refuse_edit(admin))
		return FALSE
	return ..()

/mob/living/carbon/human/reapply_preferences(mob/admin)
	if(z121_hyde_refuse_edit(admin || src))
		return FALSE
	var/datum/edit = z121_hyde_begin_edit()
	. = ..()
	z121_hyde_end_edit(edit)
