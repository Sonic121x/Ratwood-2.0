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

/mob/living/carbon/human/reapply_preferences(mob/admin, preserve_vices = FALSE)
	if(z121_hyde_refuse_edit(admin || src))
		return FALSE
	var/datum/edit = z121_hyde_begin_edit()
	. = ..()
	z121_hyde_end_edit(edit)

// 直接复制身份还会替换姓名、职业、阵营与肢体，不经过偏好复制入口。
/mob/living/carbon/human/copy_physical_features(mob/living/carbon/human/target)
	if(z121_hyde_refuse_edit(src))
		return
	return ..()

// 部分离魂与永久变形流程直接转移 key，不走 mind.transfer_to。
// 仅允许对稳定的当前形态执行，并在转移前把操作者还原为原主。
/mob/living/proc/z121_release_for_exit(reason)
	var/datum/z121_hyde_session/pair = hyde_session
	if(!pair)
		return TRUE
	if(pair.moving || pair.host != src || !pair.intact())
		return FALSE
	var/owner_id = pair.owner_id
	var/datum/mind/original = mind
	pair.finish(reason)
	return !QDELETED(src) && !hyde_session && ckey == owner_id && mind == original

/obj/item/rogueweapon/huntingknife/idagger/steel/profane/init_profane_soul(mob/living/carbon/human/target, mob/user)
	// 角色尚处于濒死状态时死亡信号还没发出，离体的必须是原主。
	if(ishuman(target) && target.hyde_session && !target.z121_release_for_exit("灵魂离体"))
		return
	return ..()

/mob/living/carbon/human/corgize()
	if(!notransform && hyde_session && !z121_release_for_exit("永久变形"))
		return
	return ..()

// Animalize 在选择形态后才调用此校验，取消选择不会解散共生。
/mob/living/safe_animal(MP)
	. = ..()
	if(. && hyde_session && (!ishuman(src) || !notransform))
		return z121_release_for_exit("永久变形")

// 窥视失败时原生流程不会移除已经添加的墓碑描边，故在打开选单前拒绝离魂。
/obj/effect/proc_holder/spell/invoked/necras_sight/try_scry(mob/living/carbon/human/user)
	if(!ishuman(user))
		return ..()
	if(user.hyde_session)
		to_chat(user, span_warning("结束共生后才能离体窥视。"))
		return FALSE
	var/datum/edit = user.z121_hyde_begin_edit()
	. = ..()
	user?.z121_hyde_end_edit(edit)

// 原生 on_gain 会在此检查失败时立即招募幽灵顶替整个角色。副人格的资格单独复查，
// 不能用临时操作者的封禁结果决定是否替换原主。
/datum/antagonist/is_banned(mob/M)
	if(!istype(owner) || !owner.z121_hyde_pair || owner.current != M || !isliving(M))
		return ..()
	var/datum/z121_hyde_session/pair = owner.z121_hyde_pair
	var/owner_id = pair.owner_id
	var/banned = is_banned_from(owner_id, list(ROLE_SYNDICATE, job_rank))
	// 离线查询可能等待数据库。若角色已被转交，旧结果不能再触发顶替投票。
	if(QDELETED(src) || QDELETED(owner) || ckey(owner.key) != owner_id || QDELETED(owner.current))
		return FALSE
	if(!QDELETED(pair) && owner.z121_hyde_pair == pair)
		if(banned && replace_banned)
			pair.finish("原主不符合新增反派身份要求")
		else
			// 死亡流程也可能添加反派身份，让死亡信号先处理离魂和复活重邀。
			pair.next_check = 0
			addtimer(CALLBACK(pair, TYPE_PROC_REF(/datum/z121_hyde_session, process)), 1, TIMER_UNIQUE)
	return banned && owner.current?.ckey == owner_id

// 送回大厅会同时释放职业名额、姓名和熟人关系。先归还原主，再区分送走操作者和移除角色。
/mob/living/carbon/human/admin_send_back_to_lobby(mob/admin, delete_character = FALSE, only_if_present = FALSE)
	var/datum/z121_hyde_session/pair = hyde_session
	if(!pair)
		return ..()
	if(pair.moving || pair.host != src || !pair.intact())
		if(admin)
			to_chat(admin, span_warning("共生角色正在交接或变身，请稍后选择当前身体。"))
		return FALSE
	var/guest_only = pair.guest_active && !delete_character
	var/client/operator = client
	if(!z121_release_for_exit("管理员将玩家送回大厅"))
		return FALSE
	if(guest_only)
		// 只送副人格回大厅时，保留原主正在扮演的角色。副人格已经从无心智席位离体。
		var/mob/dead/observer/ghost = operator?.mob
		if(!istype(ghost) || ghost.mind || ghost.can_reenter_corpse)
			return FALSE
		var/mob/dead/new_player/lobby = new()
		if(!operator || operator.mob != ghost || QDELETED(ghost))
			qdel(lobby)
			return FALSE
		remove_verb(operator, GLOB.ghost_verbs)
		lobby.key = operator.key
		return TRUE
	return ..()
