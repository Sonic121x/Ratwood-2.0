/// Brand slots a character can pre-pick in prefs, in menu order. Mouth is left out: the iron only burns it, nothing is stored.
GLOBAL_LIST_INIT(pref_brand_slots, list(
	"Head",
	"Neck",
	"Chest",
	"Stomach",
	"Hind",
	"Left Arm",
	"Right Arm",
	"Left Leg",
	"Right Leg",
	"Tauric Half",
	"Breasts",
	"Dick",
	"Vagina",
	"Testes",
))

#define PREF_BRAND_MAX_LENGTH 64

/// Drops unknown slots and non-text values, and re-caps the length. Values are already html-encoded by stripped_input, so they are not encoded again.
/proc/sanitize_pref_brands(list/brands)
	var/list/sanitized = list()
	if(!islist(brands))
		return sanitized
	for(var/slot in GLOB.pref_brand_slots)
		var/brand_text = brands[slot]
		if(!istext(brand_text))
			continue
		brand_text = trim(brand_text, PREF_BRAND_MAX_LENGTH)
		if(length(brand_text))
			sanitized[slot] = brand_text
	return sanitized

/// The slots this character's current setup can hold. Missing ones keep their saved text, they just aren't shown.
/datum/preferences/proc/get_available_pref_brand_slots()
	var/list/slots = GLOB.pref_brand_slots.Copy()
	if(taur_type)
		slots -= list("Left Leg", "Right Leg")
	else
		slots -= "Tauric Half"
	var/has_breasts = FALSE
	var/has_penis = FALSE
	var/has_vagina = FALSE
	var/has_testicles = FALSE
	for(var/datum/customizer_entry/entry as anything in get_enabled_customizer_entries())
		if(istype(entry, /datum/customizer_entry/organ/breasts))
			has_breasts = TRUE
		else if(istype(entry, /datum/customizer_entry/organ/penis))
			has_penis = TRUE
		else if(istype(entry, /datum/customizer_entry/organ/vagina))
			has_vagina = TRUE
		else if(istype(entry, /datum/customizer_entry/organ/testicles))
			has_testicles = TRUE
	if(!has_breasts)
		slots -= "Breasts"
	if(!has_penis)
		slots -= "Dick"
	if(!has_vagina)
		slots -= "Vagina"
	if(!has_testicles)
		slots -= "Testes"
	return slots

/datum/preferences/proc/handle_branding_topic(mob/user, href_list)
	var/slot = href_list["slot"]
	if(href_list["character_slot"] != "[default_slot]" || !(slot in get_available_pref_brand_slots())) // 自定义修改：切换角色后忽略旧烙印窗口的操作。
		return
	switch(href_list["preference"])
		if("set_brand")
			var/list/editing_brands = pref_brands // 自定义修改：记录打开输入框时的角色烙印列表。
			var/new_text = stripped_input(user, "你的[GLOB.branding_zone_display_names[slot] || slot]上烙着什么？\n例如：一幅小小的大鼠头像", "烙印", editing_brands[slot] ? html_decode(editing_brands[slot]) : null, PREF_BRAND_MAX_LENGTH)
			if(length(new_text) && pref_brands == editing_brands && (slot in get_available_pref_brand_slots())) // 自定义修改：输入期间切换角色或移除部位时丢弃过期输入。
				pref_brands[slot] = new_text
		if("clear_brand")
			pref_brands -= slot

/datum/preferences/proc/show_branding_ui(mob/user)
	var/list/dat = list()
	dat += "<meta http-equiv=\"Content-Type\" content=\"text/html; charset=utf-8\">"
	dat += "<div>在这里设置的烙印开局时就已愈合。你可以在本局中像去除其他烙印一样将它们烧去，下次开局时它们会重新出现。</div><hr>"
	dat += "<table>"
	for(var/slot in get_available_pref_brand_slots())
		var/brand_text = pref_brands[slot]
		dat += "<tr><td><b>[GLOB.branding_zone_display_names[slot] || slot]：</b></td>"
		dat += "<td>[length(brand_text) ? brand_text : "<i>无</i>"]</td>"
		dat += "<td><a href='byond://?_src_=prefs;preference=set_brand;slot=[url_encode(slot)];character_slot=[default_slot];task=change_branding'>设置</a>" // 自定义修改：设置链接携带角色栏位，防止跨角色写入。
		if(length(brand_text))
			dat += " <a href='byond://?_src_=prefs;preference=clear_brand;slot=[url_encode(slot)];character_slot=[default_slot];task=change_branding'>清除</a>" // 自定义修改：清除链接携带角色栏位，防止跨角色删除。
		dat += "</td></tr>"
	dat += "</table>"
	var/datum/browser/popup = new(user, "branding_customization", "<div align='center'>烙印</div>", 520, 520)
	popup.set_content(dat.Join())
	popup.open(FALSE)

/datum/preferences/proc/apply_pref_brands(mob/living/carbon/human/character)
	if(!length(pref_brands))
		return
	character.apply_pref_brands(pref_brands)

#undef PREF_BRAND_MAX_LENGTH
