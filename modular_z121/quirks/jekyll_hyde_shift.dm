// 变身时不搬迁原身的怪癖、职业或存档。每层仅记住这次变身实际包住的身体。
/datum/z121_hyde_session
	var/list/previous_hosts = list()
	var/mob/living/shift_source

/datum/z121_hyde_session/proc/mind_moved(datum/mind/source, mob/living/old_host)
	SIGNAL_HANDLER
	if(shift_source && old_host == shift_source && source.current == host)
		return
	finish("心智已转移")

/datum/z121_hyde_session/proc/contains_caster(mob/living/shape)
	// 变形载体在移入施术者之前就转移心智，不能要求施术者已进入容器。
	var/obj/shapeshift_holder/holder = locate() in shape
	if(holder && !holder.restoring && holder.shape == shape && holder.stored == host)
		return TRUE
	if(!ishuman(shape))
		return FALSE
	var/mob/living/carbon/human/beast = shape
	return beast.is_shapeshift_shell() && beast.stored_mob == host && host.loc == beast

/datum/z121_hyde_session/proc/releasing_caster(mob/living/destination)
	// 两种还原流程都会先把上一层放回地面。外部法术不能直接把心智塞回壳内的原身。
	if(destination.hyde_session != src || !isturf(destination.loc))
		return FALSE
	var/obj/shapeshift_holder/holder = locate() in host
	if(holder)
		return holder.restoring && holder.shape == host && holder.stored == destination
	var/mob/living/carbon/human/beast = host
	return istype(beast) && beast.is_shapeshift_shell() && !beast.stored_mob

/datum/z121_hyde_session/proc/begin_shift(datum/mind/traveler, mob/living/destination)
	if(moving || traveler != soul || QDELETED(destination) || destination.key || destination.client || destination.mind \
		|| destination.legilimency_session || destination.stat == DEAD || destination.z121_hyde_conflicting_trauma())
		return FALSE
	// 荒野形态和狼人会在还原前清空 stored_mob。回程只认进入时保存的上一层。
	var/depth = length(previous_hosts)
	var/returning = depth && previous_hosts[depth] == destination
	if(!intact(returning))
		return FALSE
	if(returning)
		if(!releasing_caster(destination))
			return FALSE
	else if(destination.hyde_session || !contains_caster(destination))
		return FALSE

	begin_move()
	cancel_prompts()
	shift_source = host
	unbind_controls(shift_source)
	if(form)
		// 在原生 transfer_to 保存角色资料卡前撤下临时嗓音和属性。
		form.silent = TRUE
		QDEL_NULL(form)
	if(returning)
		previous_hosts.Cut(depth)
	else
		previous_hosts += host
		destination.hyde_session = src
		RegisterSignal(destination, COMSIG_QDELETING, PROC_REF(participant_lost))
	host = destination
	bind_controls(host)
	owner_seat.follow_host()
	guest_seat.follow_host()
	// 原生流程按 mind.key 移动原主。副人格操控时只让它迁移心智、技能和阵营，
	// 保持原主的 key 在等待席，待心智落定后再移动实际操作者。
	if(guest_active)
		soul.active = FALSE
	return TRUE

/datum/z121_hyde_session/proc/complete_shift()
	var/mob/living/old = shift_source
	var/returning = !(old in previous_hosts)
	if(!link_intact() || QDELETED(old) || old.hyde_session != src)
		finish("变身中断")
		return
	if(guest_active)
		if(host.key || host.client || old.ckey != guest_id || old.mind || owner_seat.ckey != owner_id || guest_seat.key)
			finish("变身时操作者已变更")
			return
		host.key = old.key
		if(QDELETED(src))
			return
		soul.active = TRUE
		if(!host.client && host.ckey == guest_id)
			host.mark_disconnected(old.last_logout_time || world.time)
			old.clear_disconnected()
	if(returning)
		// 临时形态阵亡时，死亡流程会在归体前把幽灵操作发给当前客户端。
		if(old.stat == DEAD && host.stat != DEAD && host.client)
			remove_verb(host.client, GLOB.ghost_verbs)
		// 还原后原法术立即删除旧形态，不让其销毁信号误解散共生。
		UnregisterSignal(old, COMSIG_QDELETING)
		old.hyde_session = null
	shift_source = null
	end_move()
	if(!intact())
		finish("变身后共生条件已失效")
		return
	if(host == body && guest_active)
		form = new(body, alias, profile, TRUE)
		form.silent = FALSE
	var/mob/camera/z121_hyde_seat/seat = waiting()
	// 心智迁移也可能发生在 Initialize 内，不能在这里等待客户端返回 SoundQuery。
	INVOKE_ASYNC(seat, TYPE_PROC_REF(/mob/camera/z121_hyde_seat, start_senses))
	// 保留原轮次的截止时间和预警，不能反复变身延长控制时间。
	record(returning ? "恢复先前形态" : "共生随变身转移")
	refresh_chat()
	announce(span_notice(host == body ? "我们已经回到原来的身体。" : "形态虽已改变，我仍能感觉到另一个自己。"))
