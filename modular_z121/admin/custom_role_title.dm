// 鼠木修改：自定义职业名称
/mob/living/carbon/human
	/// Administrator-set display title for this character. Null restores the normal title rules.
	var/title
	/// Optional title used only when another character recognizes this character on examine.
	var/title_examine
	/// Display title applied for a migrant or a job outside the station registry.
	var/title_loadout

/mob/living/carbon/human/proc/get_role_title_override()
	return title || title_loadout

/mob/proc/get_display_role_title()
	return get_role_title()

/mob/living/carbon/human/get_display_role_title()
	return get_role_title_override() || get_role_title()

/// Plain text for recognized examine. Device rosters can skip the examine-only override.
/mob/living/carbon/human/proc/get_examine_role_title(include_custom_examine = TRUE)
	if(include_custom_examine && title_examine)
		return title_examine
	var/override_title = get_role_title_override()
	if(override_title)
		return override_title
	if(migrant_type)
		var/datum/migrant_role/role = MIGRANT_ROLE(migrant_type)
		return role?.name
	if(job)
		var/datum/job/role = SSjob.GetJob(job)
		if(!role || role.wanderer_examine || role.lowlife_examine)
			return null
	var/role_title = mind?.cosmetic_class_title || get_role_title()
	if(SSticker.regentmob == src)
		return "[role_title]摄政"
	return role_title

/// Updates either the shared display title or the examine-only title.
/mob/living/carbon/human/proc/set_custom_role_title(new_title, examine_only = FALSE)
	if(QDELETED(src) || (!isnull(new_title) && !istext(new_title)))
		return FALSE
	if(!isnull(new_title))
		new_title = trim(sanitize_simple(new_title, list("\n" = " ", ascii2text(13) = " ", "\t" = " ")))
		if(length_char(new_title) > MAX_NAME_LEN || findtext(new_title, "<") || findtext(new_title, ">"))
			return FALSE
		if(!length(new_title))
			new_title = null
	if(examine_only)
		if(new_title && !get_examine_role_title())
			return FALSE
		title_examine = new_title
	else if(title != new_title)
		title = new_title
		sync_credit_role_title()
	return TRUE

/mob/living/carbon/human/proc/set_applied_loadout_title(new_title)
	title = null
	title_examine = null
	title_loadout = new_title
	sync_credit_role_title()

/mob/living/carbon/human/proc/sync_credit_role_title()
	var/role_title = get_display_role_title()
	var/datum/mind/character_mind = mind || last_mind
	var/datum/credit_entry/entry = character_mind && SScrediticons.entries[character_mind]
	if(entry && !is_shapeshift_shell() && (character_mind.current == src || entry.name == real_name))
		entry.title = role_title

/mob/living/carbon/human/vv_edit_var(var_name, var_value)
	var/examine_only = var_name == NAMEOF(src, title_examine)
	if(!examine_only && var_name != NAMEOF(src, title))
		return ..()
	if(!set_custom_role_title(var_value, examine_only))
		return FALSE
	datum_flags |= DF_VAR_EDITED
	refresh_role_title_vv(usr?.client)
	return TRUE

/mob/living/carbon/human/proc/admin_edit_role_title(mob/admin)
	var/original_text = get_mouseover_role_title()
	var/new_title = input(admin, "请输入新的职业名称，留空恢复默认。最多 [MAX_NAME_LEN] 个字符。", "自定义职业名称", original_text) as null|text
	if(isnull(new_title) || QDELETED(src))
		return FALSE
	if(new_title == original_text)
		return TRUE
	var/old_title = title
	if(!set_custom_role_title(new_title))
		to_chat(admin, span_warning("职业名称最多可用 [MAX_NAME_LEN] 个字符，请使用不含尖括号的纯文本。"))
		return FALSE
	if(old_title != title)
		var/change = "将 [ADMIN_LOOKUPFLW(src)] 的自定义职业名称从「[html_encode(old_title || "默认")]」改为「[html_encode(title || "默认")]」。"
		message_admins("[key_name_admin(admin)] [change]")
		log_admin("[key_name(admin)] 将 [key_name(src)] 的自定义职业名称从「[old_title || "默认"]」改为「[title || "默认"]」。")
		admin_ticket_log(src, "[key_name_admin(admin)] [change]")
		refresh_role_title_vv(admin.client)
	return TRUE

/mob/living/carbon/human/proc/get_role_title_vv_link()
	var/role_label = html_encode(get_mouseover_role_title() || "设置职业名称")
	return "<br><font size='1'>[VV_HREF_TARGET(src, "edit_role_title", role_label)]</font>"

/mob/living/carbon/human/proc/refresh_role_title_vv(client/viewer)
	if(viewer)
		viewer.vv_update_display(src, "role_title", get_role_title_vv_link())

/mob/living/carbon/human/vv_get_header()
	var/list/header = ..()
	// The atom header starts with the name, followed by the direction controls.
	header.Insert(2, "<span id='role_title'>[get_role_title_vv_link()]</span>")
	return header

/mob/living/carbon/human/proc/handle_role_title_vv_topic(list/href_list)
	if(href_list["edit_role_title"] && check_rights(R_VAREDIT) && admin_edit_role_title(usr))
		usr.client?.debug_variables(src)

/client/proc/get_loadout_role_title_rows(mob/living/carbon/human/H)
	var/body = ""
	var/examine_title = H.get_examine_role_title()
	var/role_text = H.get_mouseover_role_title()
	var/mouseover_title = H.get_face_name("") ? role_text : null
	body += "职业名称：<A href='?_src_=holder;[HrefToken()];loadout_action=edit_role_title;target=[REF(H)]'>[html_encode(role_text || "设置职业名称")]</A><br>"
	if(mouseover_title != role_text)
		body += "悬浮职业显示：<b>[html_encode(mouseover_title || "不显示")]</b><br>"
	if(examine_title && examine_title != role_text)
		body += "检视显示：<b>[html_encode(examine_title)]</b><br>"
	return body

/client/proc/get_loadout_current_job_row(mob/living/carbon/human/H)
	var/datum/job/current_job = H.job ? SSjob.GetJob(H.job) : null
	var/datum/migrant_role/current_migrant_role = H.migrant_type ? MIGRANT_ROLE(H.migrant_type) : null
	var/current_job_name = current_migrant_role?.name || current_job?.display_title || H.job
	var/current_class_name = H.advjob ? get_advclass_name_display(H.advjob) : null
	return "当前职业：<b>[html_encode(current_job_name || "无")][current_class_name && current_class_name != current_job_name ? " / [html_encode(current_class_name)]" : ""]</b><br>"

/client/proc/apply_loadout_examine_title(mob/living/carbon/human/H, job_type_path)
	var/datum/advclass/selected_class = GLOB.loadout_selected_advclasses[REF(H)]
	var/class_name
	var/class_title
	if(ispath(selected_class, /datum/advclass))
		class_name = initial(selected_class.name)
		class_title = initial(selected_class.examine_name) || get_advclass_name_display(class_name)

	var/applied_title
	if(ispath(job_type_path, /datum/migrant_role))
		var/datum/migrant_role/selected_role = job_type_path
		applied_title = class_title || initial(selected_role.name)
	else if(ispath(job_type_path, /datum/job))
		var/datum/job/selected_job = job_type_path
		// The station registry is keyed by title; f_title is for display only.
		H.job = initial(selected_job.title)
		H.advjob = class_name
		// Some jobs are available to admins but absent from the station registry.
		if(!SSjob.GetJob(H.job) && !initial(selected_job.wanderer_examine) && !initial(selected_job.lowlife_examine))
			applied_title = class_title || initial(selected_job.display_title) || H.job
	else
		return

	H.set_applied_loadout_title(applied_title)
	var/examine_title = H.get_examine_role_title() || "无检视称号"
	var/display_title = html_encode(examine_title)
	to_chat(H, span_notice("查看称号已设为：[display_title]"))
	message_admins("[key_name_admin(usr)] 将 [ADMIN_LOOKUPFLW(H)] 的查看称号设为 [display_title]。")
	log_admin("[key_name(usr)] 将 [key_name(H)] 的查看称号设为 [examine_title]。")
	H.refresh_role_title_vv(src)

/datum/fund
	/// Explicit role title last registered at a nervelock. Null uses the original bank labels.
	var/registered_role_title

/mob/proc/get_interaction_role_title()
	return get_role_title()

/mob/living/carbon/human/get_interaction_role_title()
	return get_examine_role_title(FALSE) || get_mouseover_role_title()

/mob/living/carbon/human/proc/open_nervelock_account()
	if(!SStreasury.create_bank_account(src))
		to_chat(src, span_warning("神经锁未能为你建立账户。"))
		return FALSE
	register_bank_role_title()
	return TRUE

/mob/living/carbon/human/proc/register_bank_role_title()
	var/datum/fund/account = SStreasury.get_account(src)
	if(account)
		account.registered_role_title = get_role_title_override()

/datum/controller/subsystem/treasury/proc/z121_register_noble_income(mob/living/recipient, amount)
	var/already_has_income = (recipient in noble_incomes)
	noble_incomes[recipient] = amount
	return !already_has_income

/obj/structure/roguemachine/steward/proc/get_bank_role_title(mob/living/carbon/human/owner, compact)
	var/datum/fund/account = SStreasury.get_account(owner)
	return html_encode(account?.registered_role_title || job_filter(owner.advjob, owner.job, compact))

/obj/structure/roguemachine/vaultbank/proc/refresh_patron_role_title(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/patron = user
	var/list/roster = get_patron_roster()
	var/patron_trait = get_patron_trait()
	if(roster && (patron in roster) && patron_trait && HAS_TRAIT(patron, patron_trait))
		roster[patron] = patron.get_interaction_role_title() || "未知"

// 鼠木修改：自定义职业名称结束
