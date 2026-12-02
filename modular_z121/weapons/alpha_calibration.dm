/datum/action/cooldown/spell/z121/self/alpha_calibration
	name = "枪械调试"
	desc = "展开天穹魔导枪的校准图，更换宝石，或将自己的精力注入枪身应急充能。"
	button_icon = 'modular_z121/weapons/alpha_beam.dmi'
	button_icon_state = "calibrate"
	primary_resource_type = SPELL_COST_NONE
	spell_requirements = NONE
	charge_time = 0
	hold_drain = 0
	cooldown_time = 0
	sound = null

/datum/action/cooldown/spell/z121/self/alpha_calibration/z121_apply(atom/cast_on)
	var/obj/item/gun/z121_alpha/gun = target
	return istype(gun) && gun.open_calibration(owner)

/datum/action/cooldown/spell/z121/self/alpha_calibration/Remove(mob/living/remove_from)
	var/obj/item/gun/z121_alpha/gun = target
	if(istype(gun))
		gun.close_calibration()
	return ..()

/obj/item/gun/z121_alpha
	var/const/emergency_charge_limit = 5
	var/const/energy_per_percent = 20
	var/datum/browser/noclose/calibration_panel
	var/selected_socket = "chamber"
	var/panel_revision = 0
	var/diagram_key
	var/diagram_image

/obj/item/gun/z121_alpha/proc/can_calibrate(mob/living/user, feedback = FALSE)
	return authorized(user, feedback) && !QDELETED(src) && loc == user && user.is_holding(src) && calibration?.owner == user && !user.incapacitated()

/obj/item/gun/z121_alpha/proc/emergency_charge_amount(mob/living/user)
	return max(0, min(emergency_charge_limit, 100 - energy, FLOOR(user.energy / energy_per_percent, 1)))

/obj/item/gun/z121_alpha/proc/emergency_recharge(mob/living/user, displayed_amount)
	if(!can_calibrate(user, TRUE))
		return
	var/amount = emergency_charge_amount(user)
	if(!amount || amount != displayed_amount)
		to_chat(user, span_notice("精力或储能已变化，请查看更新后的充能数值。"))
		return
	var/cost = amount * energy_per_percent
	// 这是两份储能之间的定量转移，不能套用体力消耗的减免。
	user.energy -= cost
	energy += amount
	if(!user.energy && user.m_intent == MOVE_INTENT_RUN)
		user.toggle_rogmove_intent(MOVE_INTENT_WALK)
	user.update_energy_hud()
	to_chat(user, span_notice("我将 [cost] 点精力注入枪身，储能升至 [energy]%。"))

/obj/item/gun/z121_alpha/proc/other_hand(mob/living/user)
	return user.get_active_held_item() == src ? user.get_inactive_hand_index() : user.active_hand_index

/obj/item/gun/z121_alpha/proc/open_calibration(mob/living/user)
	if(!can_calibrate(user, TRUE))
		return FALSE
	if(!calibration_panel)
		calibration_panel = new(user, "alpha_[REF(src)]", "枪械调试", 640, 740, src)
		selected_socket = "chamber"
		RegisterSignal(user, list(COMSIG_ITEM_EQUIPPED, COMSIG_ITEM_DROPPED, COMSIG_SKILL_RANK_INCREASED), PROC_REF(queue_calibration_refresh))
	refresh_calibration()
	return TRUE

/obj/item/gun/z121_alpha/proc/queue_calibration_refresh(datum/source)
	SIGNAL_HANDLER
	// 装备信号可能在移动尚未完成时发出，下一刻读取最终的手部状态。
	addtimer(CALLBACK(src, PROC_REF(refresh_calibration)), 1, TIMER_UNIQUE)

/obj/item/gun/z121_alpha/proc/close_calibration()
	if(!calibration_panel)
		return
	if(calibration_panel.user)
		UnregisterSignal(calibration_panel.user, list(COMSIG_ITEM_EQUIPPED, COMSIG_ITEM_DROPPED, COMSIG_SKILL_RANK_INCREASED))
		calibration_panel.close()
	QDEL_NULL(calibration_panel)

/obj/item/gun/z121_alpha/proc/diagram()
	var/key = "[chamber_gem?.type]|[muzzle_gem?.type]"
	if(key != diagram_key)
		var/icon/rifle = icon(icon, "alpha", SOUTH, 1)
		rifle.Crop(9, 25, 80, 56)
		rifle.Scale(360, 160)
		diagram_image = icon2base64(rifle)
		diagram_key = key
	return diagram_image

/obj/item/gun/z121_alpha/proc/refresh_calibration()
	if(!calibration_panel)
		return
	var/mob/living/user = calibration_panel.user
	if(!can_calibrate(user))
		close_calibration()
		return
	var/index = other_hand(user)
	var/obj/item/held = user.get_item_for_held_index(index)
	var/list/candidate = z121_alpha_crystal(held)
	var/is_chamber = selected_socket == "chamber"
	var/obj/item/installed = is_chamber ? chamber_gem : muzzle_gem
	var/list/installed_profile = z121_alpha_crystal(installed)
	var/slot_role = is_chamber ? "beam" : "lens"
	var/can_edit = !wielded && index && user.has_hand_for_held_index(index)
	var/preview_swap = can_edit && candidate
	var/preview_remove = can_edit && !held && installed
	var/datum/z121_alpha_shot/current = new(chamber_gem, muzzle_gem)
	var/list/before = current.readouts()
	var/list/after
	if(preview_swap || preview_remove)
		var/datum/z121_alpha_shot/preview = new(is_chamber ? held : chamber_gem, is_chamber ? muzzle_gem : held)
		after = preview.readouts()

	panel_revision++
	var/base_href = "?src=[REF(src)];rev=[panel_revision]"
	var/list/body = list("<div class='energy'>[html_encode(name)] <b>储能 [energy]%</b></div>")
	var/charge_amount = emergency_charge_amount(user)
	if(charge_amount)
		body += "<p>我的精力 [FLOOR(user.energy, 1)] 点　<a class='commit' href='[base_href];recharge=[charge_amount]'>应急充能（消耗 [charge_amount * energy_per_percent] 点精力，补充 [charge_amount]%）</a></p>"
	else if(energy >= 100)
		body += "<p>应急充能：枪械储能已满。</p>"
	else
		body += "<p>应急充能至少需要 [energy_per_percent] 点精力。</p>"
	body += "<p>[skill_readout(user)]</p>"
	body += "<div class='diagram'><img width='360' height='160' src='data:image/png;base64,[diagram()]' alt='魔导枪侧视图'>"
	for(var/slot in list("chamber", "muzzle"))
		var/slot_title = slot == "chamber" ? "枪膛" : "枪口"
		body += "<a class='socket [slot] [slot == selected_socket ? "selected" : ""]' href='[base_href];slot=[slot]'>[slot_title]</a>"
	body += "</div><p>已装入　<b>[installed ? html_encode(installed.name) : "空槽"]</b>　[installed_profile?[slot_role]]</p>"
	body += "<p>另一只手　<b>[held ? html_encode(held.name) : "空手"]</b>　[candidate?[slot_role]]</p>"
	body += "<table><tr><th>属性</th><th>当前</th><th>[preview_swap ? "装入后" : (preview_remove ? "取下后" : "预览")]</th></tr>"
	var/list/labels = before.Copy()
	if(after)
		labels |= after
	for(var/label in labels)
		body += "<tr><td>[label]</td><td>[before[label] || "—"]</td><td>[after?[label] || "—"]</td></tr>"
	body += "</table><p>"
	if(preview_swap || preview_remove)
		var/verb_label = preview_remove ? "取下" : (installed ? "替换" : "安装")
		body += "<a class='commit' href='[base_href];edit=[preview_remove ? "remove" : "fit"];held=[REF(held)];installed=[REF(installed)]'>[verb_label]</a>"
	else if(wielded)
		body += "请先松开副手，再更换宝石。"
	else if(!can_edit)
		body += "需要另一只可用的手。"
	else if(held)
		body += "此物无法嵌入槽位。"
	else
		body += "将宝石拿在另一只手中，可预览属性。"
	body += "</p><a href='[base_href];slot=[selected_socket]'>刷新</a>"
	calibration_panel.add_head_content({"
		<style>
			body {background:#18232b;color:#e6e6dc;font:14px 'Microsoft YaHei',sans-serif}
			.uiWrapper {padding:10px 18px}.uiTitle,b {color:#f2dba1}
			.energy {border-bottom:1px solid #566971;padding:8px 0}.energy b {float:right;margin-right:32px}
			.diagram {position:relative;width:360px;height:145px;margin:auto}.diagram img {position:absolute;top:-10px;left:0}
			.socket {position:absolute;top:107px}.chamber {left:132px}.muzzle {left:309px}
			.socket,.commit {padding:4px 10px;border:1px solid #687a83}.selected,.commit {background:#374d5d;color:#ffe5a0}
			table {width:100%;border-collapse:collapse}th,td {text-align:left;padding:4px 8px;border-bottom:1px solid #39484e}
			th {color:#dfc98f}a {color:#a6d9f0}
		</style>
	"})
	calibration_panel.set_content(body.Join())
	calibration_panel.open()

/obj/item/gun/z121_alpha/Topic(href, list/href_list)
	if(href_list["rev"] && !authorized(usr, TRUE))
		return
	if(!calibration_panel || usr != calibration_panel.user || !(href_list["rev"] || href_list["close"]))
		return ..()
	if(href_list["close"])
		close_calibration()
		return
	var/mob/living/user = usr
	if(!can_calibrate(user))
		close_calibration()
		return
	if(text2num(href_list["rev"]) == panel_revision)
		if(href_list["slot"] in list("chamber", "muzzle"))
			selected_socket = href_list["slot"]
		else if(href_list["edit"] in list("fit", "remove"))
			change_crystal(user, href_list)
		else if(href_list["recharge"])
			emergency_recharge(user, text2num(href_list["recharge"]))
	refresh_calibration()

/obj/item/gun/z121_alpha/proc/change_crystal(mob/living/user, list/request)
	if(!can_calibrate(user, TRUE))
		return
	var/index = other_hand(user)
	if(wielded || !index || !user.has_hand_for_held_index(index))
		return
	var/obj/item/held = user.get_item_for_held_index(index)
	var/is_chamber = selected_socket == "chamber"
	var/obj/item/installed = is_chamber ? chamber_gem : muzzle_gem
	// 窗口打开期间手中或槽内实物可能已更换，只提交预览过的那一笔。
	if(request["held"] != REF(held) || request["installed"] != REF(installed))
		return
	if(request["edit"] == "remove")
		if(held || !installed)
			return
	else if(!z121_alpha_crystal(held) || !user.transferItemToLoc(held, src))
		return
	if(installed && !user.put_in_hand(installed, index))
		// 交还旧石失败时，旧石仍在枪中，新石退回原手或脚下。
		if(held && !user.put_in_hand(held, index))
			held.forceMove(get_turf(user))
		return
	if(is_chamber)
		chamber_gem = held
	else
		muzzle_gem = held
	update_icon()
	playsound(src, 'sound/items/gem.ogg', 35, TRUE)
