/// Helpers shared by Recipe Book pages: the Encyclopedia's, and the crafting and anvil recipe windows.

/// Returns the display name of a recipe type, building an instance only when the name is not set at compile time.
/proc/recipe_path_name(atom/path)
	var/static_name = initial(path.name)
	if(static_name)
		return static_name
	if(!ispath(path, /datum))
		return null
	var/datum/temp = new path()
	var/derived = temp:name
	qdel(temp)
	return derived

/// Returns an amount of a liquid as page text, e.g. "10 drams of".
/proc/drams_text(amount)
	amount = FLOOR(amount, 1)
	return "[amount] [UNIT_FORM_STRING(amount)]"

/// Returns the display name of an item or reagent type.
/proc/path_display_name(path)
	if(ispath(path, /atom))
		var/atom/thing = path
		return initial(thing.name) ? z121_game_catalog_display(thing, initial(thing.name), TRUE) : initial(thing.name)
	if(ispath(path, /datum/reagent))
		var/datum/reagent/reagent = path
		return get_stat_display_name(initial(reagent.name))
	return "[path]"

/// Returns the combat or armour properties of a crafted or forged item type, as HTML.
/// Vars are read off the type path itself; only the alternate grip names need a real item.
/proc/book_item_stats_html(obj/item_path)
	var/html = ""
	var/obj/item/clothing/suit/roguetown/armor/bookarmor = item_path
	var/obj/item/rogueweapon/bookweapon = item_path

	if(!(bookarmor?.armor == "") && !isnull(bookarmor?.armor))
		var/obj/item/clothing/clothing = item_path
		if(clothing.body_parts_covered)
			html += "\n<b>覆盖部位：</b>"
			html += " | "
			for(var/zone in body_parts_covered2organ_names(clothing.body_parts_covered))
				html += "<b>[capitalize(zone)]</b> | "
			html += "<br>"
		html += "耐久：[bookarmor.max_integrity]<br>"
		if(bookarmor.armor_class == ARMOR_CLASS_HEAVY)
			html += "<b>护甲等级：</b>重甲<br>"
		if(bookarmor.armor_class == ARMOR_CLASS_MEDIUM)
			html += "<b>护甲等级：</b>中甲<br>"
		if(bookarmor.armor_class == ARMOR_CLASS_LIGHT)
			html += "<b>护甲等级：</b>轻甲<br>"
	else if(!isnull(bookweapon) && bookweapon.force > 1)
		html += "战斗属性<br>"
		if(bookweapon.minstr)
			html += "\n<b>最低力量：</b>[bookweapon.minstr]<br>"
		if(bookweapon.force)
			html += "\n<b>威力：</b>[bookweapon.force]<br>"
		if(bookweapon.gripped_intents && !bookweapon.wielded)
			if(bookweapon.force_wielded)
				html += "\n<b>双手威力：</b>[bookweapon.force_wielded]<br>"
		if(bookweapon.wbalance)
			html += "\n<b>平衡：</b>"
			if(bookweapon.wbalance == WBALANCE_HEAVY)
				html += "沉重<br>"
			if(bookweapon.wbalance == WBALANCE_SWIFT)
				html += "迅捷<br>"
		if(bookweapon.wlength != WLENGTH_NORMAL)
			html += "\n<b>长度：</b>"
			switch(bookweapon.wlength)
				if(WLENGTH_SHORT)
					html += "短<br>"
				if(WLENGTH_LONG)
					html += "长<br>"
				if(WLENGTH_GREAT)
					html += "巨型<br>"
		if(length(initial(bookweapon.alt_grips)))
			html += "\n<b>握法：变换握法（手持时右键／快捷键）"
			var/obj/item/preview_item = new item_path()
			var/grip_names = preview_item.get_altgrip_names()
			qdel(preview_item)
			if(grip_names)
				html += "：[grip_names]"
			html += "</b><br>"
		if(bookweapon.gripped_intents)
			html += "\n<b>双手：是</b><br>"
		var/shafttext = get_blade_dulling_text(bookweapon, verbose = TRUE)
		if(shafttext)
			html += "\n<b>杆柄：</b>[shafttext] <br>"
		if(bookweapon.twohands_required)
			html += "\n<b>笨重</b><br>"
		if(bookweapon.can_parry)
			html += "\n<b>防御：</b>[bookweapon.wdefense]<br>"
		if(bookweapon.associated_skill && bookweapon.associated_skill.name)
			html += "\n<b>技能：</b>[bookweapon.associated_skill.name]<br>"
		if(bookweapon.intdamage_factor != 1 && bookweapon.force >= 5)
			html += "\n<b>耐久伤害：</b>[bookweapon.intdamage_factor * 100]%<br>"
	return html
