/obj/item/quest_writ
	/// 每张卷轴按玩家记录入手提醒，主动查看不受影响。
	var/list/z121_pvp_warned_ckeys

/obj/item/quest_writ/ComponentInitialize()
	. = ..()
	RegisterSignal(src, COMSIG_PARENT_EXAMINE, PROC_REF(z121_show_bounty_warning))

/obj/item/quest_writ/proc/z121_bounty_warning()
	if(assigned_quest?.quest_type != QUEST_NOTORIOUS_BOUNTY || assigned_quest.quest_receiver_reference)
		return
	return span_danger("【PvP 警告】头目可能由其他玩家操控，请做好与其他玩家交战的准备后再接取！")

/obj/item/quest_writ/proc/z121_show_bounty_warning(datum/source, mob/user, list/lines)
	SIGNAL_HANDLER
	var/warning = z121_bounty_warning()
	if(warning)
		lines += warning

// 首次打开卷轴就会领取契约，必须在入手时提醒。
/obj/item/quest_writ/equipped(mob/user, slot, initial = FALSE)
	. = ..()
	if(slot != ITEM_SLOT_HANDS || !user.client)
		return
	var/warning = z121_bounty_warning()
	if(!warning || assigned_quest.quest_giver_name == user.real_name || LAZYACCESS(z121_pvp_warned_ckeys, user.ckey))
		return
	LAZYSET(z121_pvp_warned_ckeys, user.ckey, TRUE)
	to_chat(user, warning)
