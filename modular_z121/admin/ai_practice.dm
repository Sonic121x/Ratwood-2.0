/client/Del()
	QDEL_NULL(z121_dummy_settings)
	return ..()

/proc/z121_practice_target(mob/living/carbon/human/body)
	return ishuman(body) && !QDELETED(body) && body.client && isturf(body.loc) && !istype(body, /mob/living/carbon/human/dummy) && !istype(body, /mob/living/carbon/human/species/z121_practice) && body.stat == CONSCIOUS && z121_fight_enemy_awake(body)

// 战斗人偶仍使用 AIPractice 的大号确认框。正文可独立滚动，底部按钮始终可见。
/proc/z121_confirm_practice(mob/user, title, message, accept = "确认挑战")
	if(!user?.client)
		return FALSE
	var/list/buttons = list(accept, "取消")
	if(!user.client.prefs.tgui_pref)
		return tgui_alert(user, message, title, buttons) == accept
	var/datum/tgui_alert/prompt = new(user, message, title, buttons, 0, TRUE, GLOB.tgui_always_state)
	var/datum/tgui/ui = new(user, prompt, "AIPractice", prompt.title)
	ui.close_on_mob_transfer = TRUE
	ui.set_autoupdate(FALSE)
	if(ui.open("无法打开对练确认框，请先关闭其他窗口。"))
		prompt.wait()
	else if(!QDELETED(ui))
		ui.close()
	. = prompt?.choice == accept
	qdel(prompt)
