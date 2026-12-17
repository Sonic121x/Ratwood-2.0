/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich
	name = "巫妖法杖"
	base_implement_name = null
	desc = "漆黑的杖身缠绕着早已失去光泽的黄金，苍白的指骨紧扣着一团永不熄灭的紫色魂火。破碎的王冠悬浮在火焰周围，偶尔传出令人不安的低语。据说，那位不死教皇的灵魂并未完全消散。"
	icon = 'modular_z121/icon/lichstaff.dmi'
	icon_state = "lichstaff"
	item_state = "lichstaff"
	implement_refund = 0.5
	max_integrity = 350
	force_wielded = 28
	var/mob/living/carbon/human/hand_holder
	var/soul_ready_at = 0

/datum/mind
	var/z121_lich_soul_ready_at = 0

/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	if(tag == "onback" && !used_index)
		used_index = "lichstaff3"
	return ..(tag, prop, behind, mirrored, used_index)

/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/examine(mob/user)
	. = ..()
	. += span_notice("<b>永生余烬</b>　两手持有多件法器时，只有返还能量比例最高的一件生效。")
	. += span_notice("<b>索魂魔咒</b>　奥术达到 3 级后，手持此杖即可施放。施法者与法杖各自记下这次施法的冷却，二者都准备好后才能再次施放。")
	if(soul_ready_at > world.time)
		. += span_notice("杖中的魂火还需 [DisplayTimeText(soul_ready_at - world.time, chinese = TRUE)] 才能复燃。")

/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/equipped(mob/user, slot, initial = FALSE)
	. = ..()
	set_hand_holder(slot == ITEM_SLOT_HANDS && ishuman(user) && user.is_holding(src) ? user : null)

/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/dropped(mob/user, silent = FALSE)
	set_hand_holder(null)
	return ..()

/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/Destroy()
	set_hand_holder(null)
	return ..()

/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/proc/set_hand_holder(mob/living/carbon/human/new_holder)
	if(hand_holder == new_holder)
		return
	var/mob/living/carbon/human/previous = hand_holder
	hand_holder = new_holder
	if(previous)
		UnregisterSignal(previous, list(COMSIG_ATOM_EXITED, COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF))
		sync_spell(previous)
	if(hand_holder)
		RegisterSignal(hand_holder, COMSIG_ATOM_EXITED, PROC_REF(holder_exited))
		RegisterSignal(hand_holder, COMSIG_MOB_LOGIN, PROC_REF(holder_login))
		RegisterSignal(hand_holder, list(COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF), PROC_REF(sync_spell))
		sync_spell(hand_holder)

/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/proc/holder_exited(mob/source, atom/movable/gone)
	SIGNAL_HANDLER
	if(gone == src)
		set_hand_holder(null)

/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/proc/holder_login(mob/source)
	SIGNAL_HANDLER
	// 登录信号早于 living/Login 中的心智初始化。
	addtimer(CALLBACK(src, PROC_REF(sync_spell), source), 1, TIMER_UNIQUE)

/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/proc/held_by(mob/user)
	return !QDELETED(src) && user && hand_holder == user && loc == user && user.is_holding(src)

// 动作只挂在当前身体上，两手共用，不加入随心智转移的法术列表。
/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/proc/sync_spell(mob/living/carbon/human/user)
	SIGNAL_HANDLER
	if(QDELETED(user))
		return
	var/datum/action/cooldown/spell/z121/invoked/lich_soul/spell = locate() in user.actions
	if(spell)
		var/changed_mind = spell.holder_mind_ref?.resolve() != user.mind || QDELETED(user.mind)
		if(spell.channel_staff_ref)
			var/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/channel_staff = spell.channel_staff_ref.resolve()
			if(changed_mind || !channel_staff?.held_by(user))
				spell.cancel_casting()
		if(changed_mind || !spell.get_staff())
			spell.Remove(user)
			QDEL_NULL(spell)
	if(!spell)
		if(!held_by(user) || QDELETED(user.mind))
			return
		spell = new(user)
		spell.holder_mind_ref = WEAKREF(user.mind)
		spell.Grant(user)
	spell.sync_cooldown()

/datum/action/cooldown/spell/z121/invoked/lich_soul
	var/datum/weakref/holder_mind_ref

/datum/action/cooldown/spell/z121/invoked/lich_soul/proc/get_staff()
	if(!ishuman(owner))
		return null
	var/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/best
	for(var/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/staff in owner.get_held_items())
		if(!staff.held_by(owner))
			continue
		if(staff.soul_ready_at <= world.time)
			return staff
		if(!best || staff.soul_ready_at < best.soul_ready_at)
			best = staff
	return best

/datum/action/cooldown/spell/z121/invoked/lich_soul/proc/remaining_cooldown()
	var/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/staff = get_staff()
	if(!staff || !owner.mind)
		return 0
	return max(0, max(staff.soul_ready_at, owner.mind.z121_lich_soul_ready_at) - world.time)

/datum/action/cooldown/spell/z121/invoked/lich_soul/proc/commit_cooldown(obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/staff, duration)
	var/ready_at = world.time + max(0, duration)
	if(!QDELETED(staff))
		staff.soul_ready_at = ready_at
	if(owner?.mind)
		owner.mind.z121_lich_soul_ready_at = ready_at

// 换杖只同步原生按钮与倒计时，不再次启动冷却或改变两份截止时间。
/datum/action/cooldown/spell/z121/invoked/lich_soul/proc/sync_cooldown()
	next_use_time = world.time + remaining_cooldown()
	if(next_use_time > world.time)
		START_PROCESSING(SSfastprocess, src)
	build_all_button_icons(UPDATE_BUTTON_STATUS)
