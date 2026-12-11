// 虔诚和吸血鬼血池原本向同一个 HUD 槽写入。只为面板授予神术的角色接管这个槽。
/mob/living/carbon/human/var/z121_devotion_hud = FALSE

/mob/living/carbon/human/proc/z121_ensure_devotion(floor_amount)
	if(!istype(patron))
		set_patron(GLOB.patronlist[patron] || GLOB.patronlist[/datum/patron/godless])
	if(!z121_devotion_hud)
		z121_devotion_hud = TRUE
		RegisterSignal(src, list(COMSIG_MOB_HUD_CREATED, COMSIG_MOB_LOGIN), PROC_REF(z121_sync_devotion_hud))
	if(!devotion)
		var/datum/devotion/pool = new(src, patron)
		pool.passive_devotion_gain = CLERIC_REGEN_WEAK
		START_PROCESSING(SSobj, pool)
	devotion.max_devotion = max(devotion.max_devotion, floor_amount)
	z121_sync_devotion_hud()
	devotion.update_devotion(max(0, floor_amount - devotion.devotion), 0, TRUE)

/mob/living/carbon/human/proc/z121_sync_devotion_hud()
	SIGNAL_HANDLER
	if(devotion && hud_used)
		hud_used.initialize_bloodpool()

/datum/hud/human/initialize_bloodpool()
	var/mob/living/carbon/human/body = get_human_owner()
	if(!body?.z121_devotion_hud || !body.devotion)
		return ..()
	if(!istype(bloodpool, /atom/movable/screen/bloodpool/z121_devotion))
		if(bloodpool)
			infodisplay -= bloodpool
			if(body.client)
				body.client.screen -= bloodpool
			QDEL_NULL(bloodpool)
		bloodpool = new /atom/movable/screen/bloodpool/z121_devotion()
		claim_screen(bloodpool)
		infodisplay += bloodpool
	if(hud_version != HUD_STYLE_NOHUD && body.client)
		body.client.screen |= bloodpool
	bloodpool.set_fill_color()
	bloodpool.set_value()

/datum/hud/human/shutdown_bloodpool()
	. = ..()
	var/mob/living/carbon/human/body = get_human_owner()
	if(body?.z121_devotion_hud)
		// 等待原生身份或虔诚 datum 完成移除，再恢复仍然存在的资源条。
		addtimer(CALLBACK(src, PROC_REF(z121_restore_meters)), 1, TIMER_UNIQUE)

/datum/hud/human/proc/z121_restore_meters()
	var/mob/living/carbon/human/body = get_human_owner()
	if(!body || body.hud_used != src)
		return
	if(body.devotion)
		initialize_bloodpool()
	else if(body.get_vampire_generation() && !bloodpool)
		var/style = hud_version
		initialize_bloodpool()
		bloodpool.set_fill_color("#510000")
		body.adjust_bloodpool(0)
		if(hud_version != style)
			show_hud(style)

/atom/movable/screen/bloodpool/z121_devotion
	var/atom/movable/screen/bloodpool/vitae

/atom/movable/screen/bloodpool/z121_devotion/set_fill_color(new_color)
	return ..("#3C41A4")

/atom/movable/screen/bloodpool/z121_devotion/set_value(ratio, duration)
	var/mob/living/carbon/human/body = hud?.get_human_owner()
	if(!body?.devotion)
		return
	var/datum/devotion/pool = body.devotion
	name = "虔诚：[pool.devotion]"
	desc = "虔诚：[pool.devotion]/[pool.max_devotion]"
	..(pool.devotion / max(1, pool.max_devotion), duration)
	if(!body.get_vampire_generation())
		screen_loc = rogueui_vitae
		if(vitae)
			hud.infodisplay -= vitae
			QDEL_NULL(vitae)
		return
	screen_loc = "WEST-5:8,CENTER+2"
	if(!vitae)
		vitae = new
		hud.claim_screen(vitae)
		hud.infodisplay += vitae
		vitae.set_fill_color("#510000")
	if(hud.hud_version != HUD_STYLE_NOHUD && body.client)
		body.client.screen |= vitae
	vitae.name = "血池：[body.get_bloodpool()]"
	vitae.desc = "血池：[body.get_bloodpool()]/[body.get_maxbloodpool()]"
	vitae.set_value(body.get_bloodpool() / max(1, body.get_maxbloodpool()), duration)

/atom/movable/screen/bloodpool/z121_devotion/Destroy()
	if(vitae)
		if(hud)
			hud.infodisplay -= vitae
		QDEL_NULL(vitae)
	return ..()
