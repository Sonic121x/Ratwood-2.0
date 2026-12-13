#define SHIELD_BASH		/datum/intent/shield/bash
#define SHIELD_BLOCK		/datum/intent/shield/block
#define SHIELD_BASH_METAL 	/datum/intent/shield/bash/metal
#define SHIELD_BLOCK_METAL 	/datum/intent/shield/block/metal
#define SHIELD_SMASH 		/datum/intent/mace/smash/shield
#define SHIELD_SMASH_METAL 	/datum/intent/mace/smash/shield/metal
#define SHIELD_BANG_COOLDOWN (3 SECONDS)

/obj/item/rogueweapon/shield
	name = ""
	desc = ""
	icon_state = ""
	icon = 'icons/roguetown/weapons/shields32.dmi'
	slot_flags = ITEM_SLOT_BACK
	flags_1 = null
	force = 10
	throwforce = 5
	throw_speed = 1
	throw_range = 3
	w_class = WEIGHT_CLASS_BULKY
	possible_item_intents = list(SHIELD_BASH, SHIELD_BLOCK, SHIELD_SMASH)
	block_chance = 0
	sharpness = IS_BLUNT
	wlength = WLENGTH_SHORT
	resistance_flags = FLAMMABLE
	can_parry = TRUE
	associated_skill = /datum/skill/combat/shields		//Trained via blocking or attacking dummys with; makes better at parrying w/ shields.
	wdefense = 10										//should be pretty baller
	var/coverage = 50
	/// The icon state name of the heraldry that's currently applied to this shield
	var/heraldry_state = null
	/// The icon state name selected in the heraldry UI before it's applied
	var/heraldry_preview = null
	/// Horizontal pixel shift applied to flat heraldry for masking
	var/heraldry_x_offset = 0
	/// Vertical pixel shift applied to flat heraldry for masking
	var/heraldry_y_offset = 0
	parrysound = list('sound/combat/parry/shield/towershield (1).ogg','sound/combat/parry/shield/towershield (2).ogg','sound/combat/parry/shield/towershield (3).ogg')
	parrysound = list('sound/combat/parry/shield/towershield (1).ogg','sound/combat/parry/shield/towershield (2).ogg','sound/combat/parry/shield/towershield (3).ogg')
	max_integrity = 100
	anvilrepair = /datum/skill/craft/carpentry
	dropshrink = 0.9
	COOLDOWN_DECLARE(shield_bang)
	special = /datum/special_intent/limbguard

/obj/item/rogueweapon/shield/attackby(obj/item/attackby_item, mob/user, params)

	// Shield banging
	if(src == user.get_inactive_held_item())
		if(istype(attackby_item, /obj/item/rogueweapon))
			if(!COOLDOWN_FINISHED(src, shield_bang))
				return
			user.visible_message(span_danger("[user]用[attackby_item]猛砸[src]！"))
			playsound(user.loc, 'sound/combat/shieldbang.ogg', 50, TRUE)
			COOLDOWN_START(src, shield_bang, SHIELD_BANG_COOLDOWN)
			return

	return ..()

/obj/item/rogueweapon/shield/hit_reaction(mob/living/carbon/human/owner, atom/movable/hitby, attack_text = "the projectile", final_block_chance = 0, damage = 0, attack_type = MELEE_ATTACK)
	SEND_SIGNAL(src, COMSIG_ITEM_HIT_REACT, args)
	var/mob/attacker
	var/obj/item/I
	if(attack_type == THROWN_PROJECTILE_ATTACK)
		if(istype(hitby, /obj/item)) // can't trust mob -> item assignments
			I = hitby
		if(I?.get_thrownby())
			attacker = I.get_thrownby()
	if(attack_type == PROJECTILE_ATTACK)
		var/obj/projectile/P = hitby
		if(P?.firer)
			attacker = P.firer
	if(attacker && istype(attacker))
		if (!owner.can_see_cone(attacker))
			return FALSE
		if(obj_broken) // No blocking with a broken shield you fool
			return FALSE
		if((owner.client?.chargedprog == 100 && owner.used_intent?.tranged) || prob(coverage))
			owner.visible_message(span_danger("[owner]用[src]熟练地挡下了[hitby]！"))
			src.take_damage(floor(damage / 4))
			return TRUE
	return FALSE

/datum/intent/shield/bash
	name = "盾击"
	icon_state = "inbash"
	hitsound = list('sound/combat/shieldbash_wood.ogg')
	chargetime = 0
	penfactor = PEN_NONE
	item_d_type = "blunt"
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR

/datum/intent/shield/bash/metal
	hitsound = list('sound/combat/parry/shield/metalshield (1).ogg')

/datum/intent/shield/block
	name = "格挡"
	icon_state = "inblock"
	tranged = 1 //we can't attack directly with this intent, but we can charge it
	tshield = 1
	chargetime = 1
	hitsound = list('sound/combat/shieldbash_wood.ogg')
	warnie = "shieldwarn"
	item_d_type = "blunt"
	charge_pointer = 'icons/effects/mousemice/charge/shield_charging.dmi'
	charged_pointer = 'icons/effects/mousemice/charge/shield_charged.dmi'

/datum/intent/shield/block/metal
	hitsound = list('sound/combat/parry/shield/metalshield (1).ogg')

/datum/intent/mace/smash/shield
	hitsound = list('sound/combat/shieldbash_wood.ogg')

/datum/intent/mace/smash/shield/metal
	hitsound = list('sound/combat/parry/shield/metalshield (1).ogg')

/datum/intent/mace/smash/shield/metal/great
	chargetime = 8
	chargedrain = 2
	hitsound = list('sound/combat/parry/shield/metalshield (1).ogg')

/obj/item/rogueweapon/shield/wood
	name = "木盾"
	desc = "一面结实的木盾。能挡下你能想到的任何东西。"
	icon_state = "woodsh"
	dropshrink = 0.8
	anvilrepair = /datum/skill/craft/carpentry
	coverage = 60
	max_integrity = 120
	smeltresult = /obj/item/ash
	dropshrink = 0.8
	heraldry_x_offset = 1
	heraldry_y_offset = -1 // 1px right and down to make it look centered

/// Returns list of heraldry names native to this shield type (stripped of prefix)
/obj/item/rogueweapon/shield/proc/get_heraldry_options()
	var/static/list/cached_by_type = list()
	if(!cached_by_type[icon_state])
		var/list/options = list()
		var/icon/heraldry_icon = new('icons/roguetown/weapons/legacy_shield_heraldry.dmi')
		for(var/heraldry_state_name in heraldry_icon.IconStates())
			if(findtext(heraldry_state_name, "[icon_state]_") == 1)
				options += copytext(heraldry_state_name, length("[icon_state]_") + 1)
		cached_by_type[icon_state] = sortList(options)
	return cached_by_type[icon_state]

/// Returns list of generic flat heraldry states from shield_heraldry_flat.dmi
/obj/item/rogueweapon/shield/proc/get_other_heraldry_options()
	var/static/list/cached_flat = null
	if(!cached_flat)
		cached_flat = list()
		var/icon/J = new('icons/roguetown/weapons/shield_heraldry_flat.dmi')
		for(var/s in J.IconStates())
			if(length(s))
				cached_flat += s
		cached_flat = sortList(cached_flat)
	return cached_flat

/**
* Mask a heraldry icon to only show within the paintable area of the shields. To create these masks, I copied the existing shield sprites and then applied a 7-color bright greyscale palette, mapping darkest to brightest in this order:
* #B8B8B8, #C2C2C2, #CCCCCC, #D6D6D6, #E2E2E2, #EFEFEF, #FFFFFF
* For kite shield I specifically applied dark edges to the side to create the illusion of edge
* This was done with Aseprite's Replace Color tool. Wooden Shield has 7 colors, Kite & Heater had 8, and Iron had something like 15. I compressed the rest's range.
* Iron Shield had like 7 colors that were just a tiny variation with one pixel it felt like - so I just compressed literally all of them into E2E2E2 with no actual loss of fidelity.
* If you want edge, boss, rims etc. to be dynamically excluded just paint them transparent.
* This applies a shading and 3D depth to a flat heraldry, and allows us to in the future uses heraldry across multiple shields. For now, since I have no art skills I cannot retroactively convert the existing per shield heraldry to a flat heraldry that is then, applied dynamically on top.
* But once artist catch up to my work this will enables us to share 1 heraldry across 4 or more shields with very simple work.
*/
/obj/item/rogueweapon/shield/proc/mask_heraldry_to_shield(heraldry_state_name)
	var/icon/heraldry
	var/list/flat_states = icon_states('icons/roguetown/weapons/shield_heraldry_flat.dmi')
	var/is_flat = (heraldry_state_name in flat_states)
	if(is_flat)
		heraldry = new /icon('icons/roguetown/weapons/shield_heraldry_flat.dmi', heraldry_state_name)
	else
		heraldry = new /icon('icons/roguetown/weapons/legacy_shield_heraldry.dmi', heraldry_state_name)

	if(is_flat && (heraldry_x_offset || heraldry_y_offset))
		if(heraldry_x_offset > 0)
			heraldry.Shift(EAST, heraldry_x_offset)
		else if(heraldry_x_offset < 0)
			heraldry.Shift(WEST, abs(heraldry_x_offset))
		if(heraldry_y_offset > 0)
			heraldry.Shift(NORTH, heraldry_y_offset)
		else if(heraldry_y_offset < 0)
			heraldry.Shift(SOUTH, abs(heraldry_y_offset))

	var/mask_state = "[icon_state]_mask"
	var/icon/mask = new /icon('icons/roguetown/weapons/shield_heraldry_masks.dmi', mask_state)
	heraldry.Blend(mask, ICON_MULTIPLY)
	return heraldry

/obj/item/rogueweapon/shield/proc/apply_heraldry(full_state)
	cut_overlays()
	heraldry_state = full_state
	heraldry_preview = null
	if(full_state)
		var/icon/masked = mask_heraldry_to_shield(full_state)
		var/mutable_appearance/heraldry_overlay = mutable_appearance(masked)
		heraldry_overlay.appearance_flags = NO_CLIENT_COLOR
		add_overlay(heraldry_overlay)
	update_icon()

/obj/item/rogueweapon/shield/get_onmob_overlay_signature()
	return "[..()]|[heraldry_state]|[heraldry_x_offset]|[heraldry_y_offset]"

/obj/item/rogueweapon/shield/proc/open_heraldry_ui(mob/user)
	var/list/native = get_heraldry_options()
	var/list/others = get_other_heraldry_options()
	if(!length(native) && !length(others))
		to_chat(user, span_warning("没有可用的纹章。"))
		return

	var/datum/browser/menu = new(user, "shield_heraldry", "盾牌纹章", 800, 650, src)
	var/list/dat = list()
	dat += "<head><style>"
	dat += "body { background-color: #2b2b2b; color: #d4d4d4; font-family: Arial, sans-serif; text-align: center; margin: 8px; }"
	dat += "h3 { margin: 4px 0; color: #c8a84e; }"
	dat += "h4 { margin: 8px 0 4px; color: #a89060; font-size: 13px; }"
	dat += ".preview img, .grid img { image-rendering: pixelated; image-rendering: crisp-edges; }"
	dat += ".grid { display: flex; flex-wrap: wrap; justify-content: center; gap: 4px; margin: 4px 0; }"
	dat += ".hopt { display: inline-block; padding: 3px; border: 2px solid #444; text-align: center; text-decoration: none; color: #d4d4d4; vertical-align: top; }"
	dat += ".hopt:hover { border-color: #c8a84e; }"
	dat += ".hopt.sel { border-color: #ffd700; background-color: #3a3520; }"
	dat += ".hopt small { font-size: 10px; display: block; }"
	dat += ".actions { margin-top: 10px; }"
	dat += ".actions a { color: #c8a84e; text-decoration: none; padding: 4px 12px; border: 1px solid #c8a84e; margin: 0 4px; }"
	dat += ".actions a:hover { background-color: #c8a84e; color: #1a1a1a; }"
	dat += "</style></head>"
	dat += "<body>"
	dat += "<h3>盾牌纹章</h3>"

	var/active = heraldry_preview || heraldry_state
	dat += "<div class='preview'>"
	if(active)
		var/icon/raw_preview
		var/list/flat_check = icon_states('icons/roguetown/weapons/shield_heraldry_flat.dmi')
		if(active in flat_check)
			raw_preview = new /icon('icons/roguetown/weapons/shield_heraldry_flat.dmi', active)
		else
			raw_preview = new /icon('icons/roguetown/weapons/legacy_shield_heraldry.dmi', active)
		var/icon/masked_heraldry = mask_heraldry_to_shield(active)
		var/icon/combined_preview = new /icon(icon, icon_state)
		combined_preview.Blend(masked_heraldry, ICON_OVERLAY)
		dat += "<img src='data:image/png;base64,[icon2base64(raw_preview)]' width='96' height='96'>"
		dat += "<img src='data:image/png;base64,[icon2base64(combined_preview)]' width='96' height='96'>"
		var/display_name = active
		if(findtext(active, "[icon_state]_") == 1)
			display_name = copytext(active, length("[icon_state]_") + 1)
		dat += "<br>[get_shield_heraldry_display_name(display_name)]"
	else
		var/icon/shield_preview = new /icon(icon, icon_state, SOUTH)
		dat += "<img src='data:image/png;base64,[icon2base64(shield_preview)]' width='96' height='96'>"
		dat += "<br><small>尚未选择纹章</small>"
	dat += "</div>"

	if(length(native))
		dat += "<h4>本盾专属纹章</h4>"
		dat += "<div class='grid'>"
		for(var/h_name in native)
			var/full = "[icon_state]_[h_name]"
			var/icon/h_icon = new /icon('icons/roguetown/weapons/legacy_shield_heraldry.dmi', full, SOUTH)
			var/sel_class = (active == full) ? " sel" : ""
			dat += "<a href='?src=\ref[src];pick_heraldry=[url_encode(full)]' class='hopt[sel_class]'>"
			dat += "<img src='data:image/png;base64,[icon2base64(h_icon)]' width='48' height='48'>"
			dat += "<small>[get_shield_heraldry_display_name(h_name)]</small></a>"
		dat += "</div>"

	if(length(others))
		dat += "<h4>通用纹章</h4>"
		dat += "<div class='grid'>"
		for(var/full_state in others)
			var/icon/o_raw = new /icon('icons/roguetown/weapons/shield_heraldry_flat.dmi', full_state)
			var/icon/o_masked = mask_heraldry_to_shield(full_state)
			var/sel_class = (active == full_state) ? " sel" : ""
			dat += "<a href='?src=\ref[src];pick_heraldry=[url_encode(full_state)]' class='hopt[sel_class]'>"
			dat += "<img src='data:image/png;base64,[icon2base64(o_raw)]' width='48' height='48'>"
			dat += "<img src='data:image/png;base64,[icon2base64(o_masked)]' width='48' height='48'>"
			dat += "<small>[get_shield_heraldry_display_name(full_state)]</small></a>"
		dat += "</div>"

	dat += "<div class='actions'>"
	if(active)
		dat += "<a href='?src=\ref[src];apply_heraldry=1'>应用</a>"
	if(heraldry_state)
		dat += "<a href='?src=\ref[src];clear_heraldry=1'>移除</a>"
	dat += "</div>"
	dat += "</body>"

	menu.set_content("<html>[dat.Join("")]</html>")
	menu.open()

/obj/item/rogueweapon/shield/proc/has_heraldry_mask()
	var/mask_state = "[icon_state]_mask"
	var/list/available = icon_states('icons/roguetown/weapons/shield_heraldry_masks.dmi')
	return (mask_state in available)

/obj/item/rogueweapon/shield/obj_break(damage_flag)
	. = ..()
	// Clear heraldry so the player can re-apply it after repairing
	heraldry_state = null
	heraldry_preview = null

/obj/item/rogueweapon/shield/attack_right(mob/user)
	if(!has_heraldry_mask())
		to_chat(user, span_warning("这面盾牌无法绘制纹章。"))
		return ..()
	if(heraldry_state)
		return ..()
	open_heraldry_ui(user)

/obj/item/rogueweapon/shield/Topic(href, href_list)
	. = ..()
	if(.)
		return
	if(!ishuman(usr))
		return
	if(!usr.canUseTopic(src, BE_CLOSE, NO_DEXTERITY))
		return

	if(href_list["pick_heraldry"])
		heraldry_preview = href_list["pick_heraldry"]
		open_heraldry_ui(usr)
	else if(href_list["apply_heraldry"])
		var/to_apply = heraldry_preview || heraldry_state
		if(to_apply)
			apply_heraldry(to_apply)
		open_heraldry_ui(usr)
	else if(href_list["clear_heraldry"])
		apply_heraldry(null)
		open_heraldry_ui(usr)

/obj/item/rogueweapon/shield/wood/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -5,"sy" = -1,"nx" = 6,"ny" = -1,"wx" = 0,"wy" = -2,"ex" = 0,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0)
			if("onback")
				return list("shrink" = 0.6,"sx" = 1,"sy" = 4,"nx" = 1,"ny" = 2,"wx" = 3,"wy" = 3,"ex" = 0,"ey" = 2,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)

/obj/item/rogueweapon/shield/tower
	name = "塔盾"
	desc = "一面覆盖全身的巨型铁加固盾牌，仿制自逝去年代的亚斯玛尔盾式。"
	icon_state = "shield_tower"
	force = 6
	throwforce = 10
	throw_speed = 1
	throw_range = 3
	wlength = WLENGTH_NORMAL
	resistance_flags = FLAMMABLE
	var/swapped = FALSE
	wdefense = 10
	coverage = 70
	heraldry_x_offset = 1 // Shift right by 1px to center flat heraldry.
	parrysound = list('sound/combat/parry/shield/towershield (1).ogg','sound/combat/parry/shield/towershield (2).ogg','sound/combat/parry/shield/towershield (3).ogg')
	max_integrity = 280
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/iron

/obj/item/rogueweapon/shield/tower/holysee
	name = "圣座塔盾"
	desc = "对抗黑暗的最后一道坚固防线。因为对持盾者而言，真正重要的不是身前之敌，而是身后之家。"
	icon_state = "gsshield"
	force = 20
	throwforce = 10
	throw_speed = 1
	throw_range = 3
	possible_item_intents = list(SHIELD_BASH_METAL, SHIELD_BLOCK, SHIELD_SMASH_METAL)
	wlength = WLENGTH_NORMAL
	resistance_flags = null
	flags_1 = CONDUCT_1
	wdefense = 11
	coverage = 70
	attacked_sound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	parrysound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	max_integrity = 300
	smeltresult = /obj/item/ingot/steelholy

/obj/item/rogueweapon/shield/tower/holysee/MiddleClick(mob/user, params)
	. = ..()
	swapped = !swapped
	update_icon()

/obj/item/rogueweapon/shield/tower/holysee/update_icon()
	. = ..()
	if(swapped)
		icon_state = "gsshielddark"
	else
		icon_state = "gsshield"


/obj/item/rogueweapon/shield/tower/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -5,"sy" = -1,"nx" = 6,"ny" = -1,"wx" = 0,"wy" = -2,"ex" = 0,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0)
			if("onback")
				return list("shrink" = 0.6,"sx" = 1,"sy" = 4,"nx" = 1,"ny" = 2,"wx" = 3,"wy" = 3,"ex" = 0,"ey" = 2,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)

/obj/item/rogueweapon/shield/tower/metal
	name = "鸢盾"
	desc = "一面鸢形铁盾。可靠而坚固。"
	icon_state = "kitesh"
	force = 20
	throwforce = 10
	throw_speed = 1
	throw_range = 3
	possible_item_intents = list(SHIELD_BASH_METAL, SHIELD_BLOCK, SHIELD_SMASH_METAL)
	wlength = WLENGTH_NORMAL
	resistance_flags = null
	flags_1 = CONDUCT_1
	wdefense = 12
	coverage = 70
	attacked_sound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	parrysound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	max_integrity = 300
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/steel

/obj/item/rogueweapon/shield/tower/metal/getonmobprop(tag)
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -5,"sy" = -1,"nx" = 6,"ny" = -1,"wx" = 0,"wy" = -2,"ex" = 0,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0)
			if("onback")
				return list("shrink" = 0.6,"sx" = 1,"sy" = 4,"nx" = 1,"ny" = 2,"wx" = 3,"wy" = 3,"ex" = 0,"ey" = 2,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)
	return ..()

/obj/item/rogueweapon/shield/tower/metal/ancient
	name = "远古盾"
	desc = "一面覆有抛光吉尔青铜的古老方盾。它是不死军团士兵最亲密的伙伴；无论箭矢还是弩矢，都会被它冷酷无情地弹开。它只是无数提醒中的一个，宣告她的野心无人能阻。"
	icon_state = "ancientsh"
	smeltresult = /obj/item/ingot/aaslag

/obj/item/rogueweapon/shield/tower/metal/ancient/getonmobprop(tag)
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.8,"sx" = -5,"sy" = -1,"nx" = 6,"ny" = -1,"wx" = 0,"wy" = -2,"ex" = 0,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0)
			if("onback")
				return list("shrink" = 0.8,"sx" = 1,"sy" = 4,"nx" = 1,"ny" = 2,"wx" = 3,"wy" = 3,"ex" = 0,"ey" = 2,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)
	return ..()

/obj/item/rogueweapon/shield/tower/metal/zizo
	name = "阿凡廷黑暗盾"
	desc = "它是因果那脆弱不堪的洪流中的一名入侵者，由薄片编织而成，用以抵挡那些尚 \
	未准备好领悟  她门徒福音之人。齐佐曾试图庇护她的子嗣免于灭绝，却终究 \
	失败；在神圣狂乱的煎熬之中，她终于  意识到，这个世界已不再值得拯救。"
	unenchantable = TRUE
	max_integrity = 400
	force = 25
	throwforce = 20
	coverage = 75
	wdefense = 13
	icon_state = "zizoshield"

/obj/item/rogueweapon/shield/tower/metal/zizo/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_CABAL, "盾")

/obj/item/rogueweapon/shield/iron/graggar
	name = "凶暴圆盾"
	desc = "一面华饰圆盾，普赛多尼亚最危险猎手的战利品泼洒其上，为它献圣。无论冰雨，\
	无论酷暑，亦无论仇敌的怒火，格拉加尔从未动摇手中兵刃。当拉沃克斯背弃誓言、\
	放弃神格时，祂的感受已非悲痛二字可以形容。"
	icon_state = "graggarshield"
	unenchantable = TRUE
	max_integrity = 300

/obj/item/rogueweapon/shield/iron/graggar/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_HORDE, "盾牌", "撕裂")

/obj/item/rogueweapon/shield/tower/metal/ancient/decrepit
	name = "破旧盾"
	desc = "一面由磨损青铜打造的沉重塔盾。其上缠着干枯海藻，散发咸腥海味，让人不禁以为它是从某艘沉没已久的战船残骸里打捞出来的……连同它昔日的主人一起。"
	max_integrity = 120
	wdefense = 9
	blade_dulling = DULLING_SHAFT_CONJURED
	color = "#bb9696"
	anvilrepair = null

/obj/item/rogueweapon/shield/tower/metal/gold
	name = "黄金盾"
	desc = "一面华美的鸢形盾，由六块金色板甲拼合而成，它们被一枚熠熠生辉的神圣徽记钩连在 \
	一起。高贵或许脆弱，  但只要握柄依旧稳固，便无人能奢望斩断它最薄弱的一环。"
	icon_state = "goldshield"
	force = 25
	throwforce = 35
	throw_speed = 1
	throw_range = 3
	possible_item_intents = list(SHIELD_BASH_METAL, SHIELD_BLOCK, SHIELD_SMASH_METAL)
	wlength = WLENGTH_NORMAL
	resistance_flags = null
	flags_1 = CONDUCT_1
	wdefense = 14
	coverage = 90
	attacked_sound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	parrysound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	max_integrity = 50
	smeltresult = /obj/item/ingot/gold
	unenchantable = TRUE

/obj/item/rogueweapon/shield/tower/metal/gold/king
	name = "黄金盾"
	desc = "一面华美的鸢形盾，由六块金色板甲拼合而成，它们被一枚镶有多佩尔石的神圣徽记钩连 \
	在一起。高贵或许脆弱，  但只要握柄依旧稳固，便无人能奢望斩断它最薄弱的一环。"
	icon_state = "goldshieldking"
	max_integrity = 75
	sellprice = 300

/obj/item/rogueweapon/shield/tower/metal/psy
	name = "圣约"
	desc = "普赛顿之民忍耐不屈。普赛顿之民保全自身。普赛顿之民守护祂的羊群。"
	icon_state = "psyshield"
	force = 15
	throwforce = 5
	throw_speed = 1
	throw_range = 3
	possible_item_intents = list(SHIELD_BASH_METAL, SHIELD_BLOCK, SHIELD_SMASH_METAL)
	wlength = WLENGTH_NORMAL
	resistance_flags = null
	flags_1 = CONDUCT_1
	wdefense = 14
	coverage = 50
	attacked_sound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	parrysound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	max_integrity = 350
	is_silver = TRUE
	smeltresult = /obj/item/ingot/silverblessed

/obj/item/rogueweapon/shield/tower/metal/psy/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_PSYDONIAN,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = -3,\
		added_blade_int = 0,\
		added_int = 100,\
		added_def = 1,\
	)

/obj/item/rogueweapon/shield/tower/zyb
	name = "骑盾"
	desc = "一面兹班图风格的盾牌。木材、铁与皮革被巧妙结合，使其足以应对各类武器。"
	icon_state = "desert_rider"
	possible_item_intents = list(SHIELD_BASH_METAL, SHIELD_BLOCK)
	force = 25
	throwforce = 25 //for cosplaying captain Zybantine
	wdefense = 11
	max_integrity = 220 //not fully metal but not fully wood either
	anvilrepair = /datum/skill/craft/carpentry
	smeltresult = /obj/item/ingot/iron
	dropshrink = 0.75

/obj/item/rogueweapon/shield/tower/zyb/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -5,"sy" = -1,"nx" = 6,"ny" = -1,"wx" = 0,"wy" = -2,"ex" = 0,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 1,"eflip" = 0)
			if("onback")
				return list("shrink" = 0.6,"sx" = 1,"sy" = 4,"nx" = 1,"ny" = 2,"wx" = 3,"wy" = 3,"ex" = 0,"ey" = 2,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)

/obj/item/rogueweapon/shield/tower/spidershield
	name = "蜘蛛盾"
	desc = "一面由尖刺般的金属条熔接而成的厚重盾牌。它的纹样让人联想到的绝不是安全与庇护。"
	icon_state = "spidershield"
	coverage = 55
	force = 25//it's a big spikey shield, it should hurt people
	resistance_flags = FIRE_PROOF//need this so it doesnt inherit flammability from tower shield parent
	possible_item_intents = list(SHIELD_BASH_METAL, SHIELD_BLOCK, SHIELD_SMASH_METAL)

/obj/item/rogueweapon/shield/buckler
	name = "小圆盾"
	desc = "一面结实的小圆盾。能挡下你能想到的任何东西。"
	icon_state = "bucklersh"
	slot_flags = ITEM_SLOT_HIP | ITEM_SLOT_BACK
	force = 20
	throwforce = 10
	dropshrink = 0.8
	resistance_flags = null
	possible_item_intents = list(SHIELD_BASH_METAL, SHIELD_BLOCK, SHIELD_SMASH_METAL)
	wdefense = 9
	coverage = 10
	attacked_sound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	parrysound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	max_integrity = 130
	associated_skill = /datum/skill/combat/shields
	grid_width = 32
	grid_height = 64
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/steel

/obj/item/rogueweapon/shield/buckler/equipped(mob/user, slot, initial)
	. = ..()
	if(HAS_TRAIT(user, TRAIT_GNARLYDIGITS))
		to_chat(user, span_danger("糟了！[src]的握把太小，我抓不住！"))
		forceMove(user.loc)

/obj/item/rogueweapon/shield/buckler/examine(mob/living/user)
	. = ..()
	. += "小圆盾会使用你当前主手武器的招架技能；否则改用你的盾牌技能。"

/// Returns the associated skill to be used to parry with. Changes based on the associated_skill of the main hand so long as it's a combat skill
/obj/item/rogueweapon/shield/buckler/proc/bucklerskill(mob/living/blocker)
	if(!ishuman(blocker))
		return
	associated_skill = /datum/skill/combat/shields
	var/obj/item/mainhand = blocker.get_active_held_item()
	if(!isitem(mainhand) || istype(mainhand, /obj/item/rogueweapon/shield/buckler))
		return
	if(mainhand.can_parry && mainhand.associated_skill && ispath(mainhand.associated_skill, /datum/skill/combat))
		associated_skill = mainhand.associated_skill

/obj/item/rogueweapon/shield/buckler/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -5,"sy" = -1,"nx" = 6,"ny" = -1,"wx" = 0,"wy" = -2,"ex" = 0,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 1,"eflip" = 0)
			if("onback")
				return list("shrink" = 0.6,"sx" = 1,"sy" = 4,"nx" = 1,"ny" = 2,"wx" = 3,"wy" = 3,"ex" = 0,"ey" = 2,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)

/obj/item/rogueweapon/shield/buckler/ancient
	name = "远古小圆盾"
	desc = "它曾领先于时代，如今却已被时代抛下。工匠锤击留下的痕迹仍 \
	在斑驳表面上可见，然而  锈蚀与腐朽连这点记忆都不肯放过。"
	icon_state = "ancient_buckler"
	smeltresult = /obj/item/ingot/aaslag

/obj/item/rogueweapon/shield/buckler/ancient/decrepit
	name = "破旧的小圆盾"
	desc = "它曾领先于时代，如今却已被时代抛下。工匠锤击留下的痕迹仍 \
	在斑驳表面上可见，然而  锈蚀与腐朽连这点记忆都不肯放过。"
	force = 12
	throwforce = 6
	max_integrity = 40

/obj/item/rogueweapon/shield/heater
	name = "熨斗盾"
	desc = "一面结实的木皮盾。设计上尽量减轻负担，同时仍能提供不错的防护。"
	icon_state = "heatersh"
	force = 15
	throwforce = 10
	dropshrink = 0.8
	coverage = 50
	attacked_sound = list('sound/combat/parry/shield/towershield (1).ogg','sound/combat/parry/shield/towershield (2).ogg','sound/combat/parry/shield/towershield (3).ogg')
	parrysound = list('sound/combat/parry/shield/towershield (1).ogg','sound/combat/parry/shield/towershield (2).ogg','sound/combat/parry/shield/towershield (3).ogg')
	max_integrity = 220
	smeltresult = /obj/item/ash

/obj/item/rogueweapon/shield/heater/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -5,"sy" = -1,"nx" = 6,"ny" = -1,"wx" = 0,"wy" = -2,"ex" = 0,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0)
			if("onback")
				return list("shrink" = 0.6,"sx" = 1,"sy" = 4,"nx" = 1,"ny" = 2,"wx" = 3,"wy" = 3,"ex" = 0,"ey" = 2,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)


/obj/item/rogueweapon/shield/iron
	name = "铁盾"
	desc = "一面沉重的铁盾。它比钢盾便宜，但也更累赘。"
	icon_state = "ironsh"
	force = 20
	throwforce = 25 // "I can do this all day."
	dropshrink = 0.8
	coverage = 50
	attacked_sound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	parrysound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	possible_item_intents = list(SHIELD_SMASH_METAL, SHIELD_BLOCK) // No SHIELD_BASH. Too heavy to swing quickly, or something.
	max_integrity = 220
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/iron

/obj/item/rogueweapon/shield/iron/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -5,"sy" = -1,"nx" = 6,"ny" = -1,"wx" = 0,"wy" = -2,"ex" = 0,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0)
			if("onback")
				return list("shrink" = 0.6,"sx" = 1,"sy" = 4,"nx" = 1,"ny" = 2,"wx" = 3,"wy" = 3,"ex" = 0,"ey" = 2,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)

#undef SHIELD_BANG_COOLDOWN

/obj/item/rogueweapon/shield/iron/steppesman
	name = "草原民铁盾"
	desc = "一面饰有传统阿夫尼配色的箍铁盾牌，常见于草原民手中。"
	icon_state = "ironsh_steppeman"
	max_integrity = 250 //+30

/obj/item/rogueweapon/shield/iron/nomad
	name = "游牧盾"
	desc = "一面纤薄的盾牌，似乎同时以吉尔青铜与铁打造而成。那是种不祥的 \
	组合。  它的工艺仿佛来自另一个时代，自第一纪元后便再未现世。"
	icon_state = "ironsh_nomad"//Temp, but it works.
	coverage = 40//+10
	max_integrity = 200//-20

/*/obj/item/rogueweapon/shield/buckler/freelancer
	name = "击剑披布"
	desc = "一块传统的伊特鲁里亚绗缝方布，外覆羊毛。它可以凭借鲜艳色彩与垂挂钢球来晃花并干扰对手。"
	force = 10
	throwforce = 10
	coverage = 15
	max_integrity = 200
	possible_item_intents = list(SHIELD_BLOCK, FENCER_DAZE) */

/obj/item/rogueweapon/shield/capbuckler // unique, better buckler for knight captain
	name = "“秩序”"
	desc = "一面为卫队长打造的特制黑钢小圆盾，饰有国度徽记。"
	icon_state = "capbuckler"
	icon = 'icons/roguetown/weapons/special/captain.dmi'
	slot_flags = ITEM_SLOT_HIP | ITEM_SLOT_BACK
	force = 20
	throwforce = 10
	dropshrink = 0.8
	resistance_flags = null
	possible_item_intents = list(SHIELD_BASH_METAL, SHIELD_BLOCK, SHIELD_SMASH_METAL)
	wdefense = 10
	coverage = 10
	attacked_sound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	parrysound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	max_integrity = 215 // more integrity cuz blacksteel
	blade_dulling = DULLING_SHAFT_METAL
	associated_skill = /datum/skill/combat/shields
	grid_width = 32
	grid_height = 64
	sellprice = 100 // lets not make it too profitable
	smeltresult = /obj/item/ingot/blacksteel

/obj/item/rogueweapon/shield/capbuckler/examine(mob/living/user)
	. = ..()
	. += "小圆盾会使用你当前主手武器的招架技能；否则改用你的盾牌技能。"

/obj/item/rogueweapon/shield/capbuckler/proc/bucklerskill(mob/living/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/bucklerer = user
	var/obj/item/mainhand = bucklerer.get_active_held_item()
	var/weapon_parry = FALSE
	if(mainhand)
		if(mainhand.can_parry)
			weapon_parry = TRUE
	if(istype(mainhand, /obj/item/rogueweapon/shield/capbuckler))
		associated_skill = /datum/skill/combat/shields
	if(weapon_parry && mainhand.associated_skill)
		associated_skill = mainhand.associated_skill
	else
		associated_skill = /datum/skill/combat/shields

/obj/item/rogueweapon/shield/capbuckler/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -5,"sy" = -1,"nx" = 6,"ny" = -1,"wx" = 0,"wy" = -2,"ex" = 0,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 1,"eflip" = 0)
			if("onback")
				return list("shrink" = 0.6,"sx" = 1,"sy" = 4,"nx" = 1,"ny" = 2,"wx" = 3,"wy" = 3,"ex" = 0,"ey" = 2,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)

/obj/item/rogueweapon/shield/bronze
	name = "霍普隆盾"
	desc = "标枪、短剑与战棍的最佳搭档；一面厚重而坚固的青铜盾。"
	icon_state = "bronzeshield"
	force = 25
	throwforce = 30 // DO NOT GIVE ANYTHING; BUT TAKE FROM THEM.. EVERYTHING!
	dropshrink = 0.8 // Free free to add actual designs to this shield, too, if-or-whenever.
	coverage = 60
	resistance_flags = null
	flags_1 = CONDUCT_1
	minstr = 11 //Particularly heavy to use as a melee weapon.
	attacked_sound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	parrysound = list('sound/combat/parry/shield/metalshield (1).ogg','sound/combat/parry/shield/metalshield (2).ogg','sound/combat/parry/shield/metalshield (3).ogg')
	possible_item_intents = list(/datum/intent/shield/block, /datum/intent/mace/smash/shield/metal, /datum/intent/effect/daze) // No SHIELD_BASH. Able to inflict Daze due to its weight.
	max_integrity = 260
	anvilrepair = /datum/skill/craft/weaponsmithing

/obj/item/rogueweapon/shield/bronze/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -5,"sy" = -1,"nx" = 6,"ny" = -1,"wx" = 0,"wy" = -2,"ex" = 0,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0)
			if("onback")
				return list("shrink" = 0.6,"sx" = 1,"sy" = 4,"nx" = 1,"ny" = 2,"wx" = 3,"wy" = 3,"ex" = -3,"ey" = 3,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)

/obj/item/rogueweapon/shield/bronze/great
	name = "霍普隆巨盾"
	desc = "一面沉重的盾牌，比同时代的大多数同类都更高更厚。它挺过了大灾变，熬过了神化 \
	，也挡下了大裂解；  而最后一次，它将为这个垂死的世界挡住更为残酷的命运。"
	icon_state = "bronzegreatshield"
	item_state = "bronzegreatshield"
	max_integrity = 360 //Highest integrity and passive projectile-blocking chance of most non-unique shields.
	possible_item_intents = list(/datum/intent/shield/block, /datum/intent/mace/smash/shield/metal/great, /datum/intent/effect/daze) // No SHIELD_BASH. Able to inflict Daze due to its weight.
	force = 28
	coverage = 75//for dealing with MANY persian archers
	wdefense = 10
	minstr = 12 //Requires a natural +STR modifier or statpack to double as a melee weapon, for its given class. Note that it has a heavier charge time and active stamina drain, too, as.. well, it's quite heavy.

/obj/item/rogueweapon/shield/tower/metal/blacksteel
	name = "黑钢盾"
	desc = "一面华美的黑钢鸢形盾。无论骑士还是恶棍，凡有力气将其举起者，都仍能挺身对抗毁灭。"
	icon_state = "blacksteelsh"
	max_integrity = 400
	force = 25
	throwforce = 30 // Funny. in a perfect world I would set this to 50
	coverage = 85//i raised this so it beats out the bronze greatshield
	smeltresult = /obj/item/ingot/blacksteel
	possible_item_intents = list(SHIELD_BASH_METAL, SHIELD_BLOCK, SHIELD_SMASH_METAL, /datum/intent/effect/daze)
	minstr = 11
	wdefense = 14

/obj/item/rogueweapon/shield/steam
	name = "蒸汽盾"
	desc = "一面被工匠大幅改造过的结实木盾。其内部似乎嵌入了多根管道与齿轮。"
	icon_state = "artificershield"
	force = 15
	throwforce = 10
	dropshrink = 0.8
	coverage = 60
	attacked_sound = list('sound/combat/parry/shield/towershield (1).ogg','sound/combat/parry/shield/towershield (2).ogg','sound/combat/parry/shield/towershield (3).ogg')
	parrysound = list('sound/combat/parry/shield/towershield (1).ogg','sound/combat/parry/shield/towershield (2).ogg','sound/combat/parry/shield/towershield (3).ogg')
	max_integrity = 200
	var/smoke_path = /obj/effect/particle_effect/smoke
	var/cooldowny
	var/cdtime = 20 SECONDS

/obj/item/rogueweapon/shield/steam/attack_self(mob/user)
	if(cooldowny)
		if(world.time < cooldowny + cdtime)
			to_chat(user, span_warning("[src]发出微弱的嘶响，它还在积攒蒸汽！"))
			return
	if(prob(25))
		smoke_path = /obj/effect/particle_effect/smoke/bad
	else
		smoke_path = /obj/effect/particle_effect/smoke
	var/list/thrownatoms = list()
	var/atom/throwtarget
	var/distfromcaster
	user.visible_message(span_notice("[src]内部传出刺耳的齿轮嗡鸣与蒸汽嘶响。"))
	to_chat(user, span_warning("[user]启动了[src]上的一个机关！"))
	sleep(15)
	playsound(user, 'sound/items/steamrelease.ogg', 100, FALSE, -1)
	cooldowny = world.time
	addtimer(CALLBACK(src,PROC_REF(steamready), user), cdtime)
	for(var/atom/movable/AM in oview(1, user))
		thrownatoms += AM
	for(var/turf/T in oview(2, user))
		new smoke_path(T) //smoke everywhere!

	for(var/atom/movable/AM as anything in thrownatoms)
		if(AM == user || AM.anchored)
			continue
		throwtarget = get_edge_target_turf(user, get_dir(user, get_step_away(AM, user)))
		distfromcaster = get_dist(user, AM)

		if(distfromcaster == 0)
			if(isliving(AM))
				var/mob/living/M = AM
				M.Paralyze(10)
				M.adjustFireLoss(25)
				to_chat(M, span_danger("我被[user]猛地砸倒在地！"))
		else
			if(isliving(AM))
				var/mob/living/M = AM
				M.adjustFireLoss(25)
				to_chat(M, span_danger("我被[user]猛地掀飞了出去！"))
			AM.safe_throw_at(throwtarget, 4, 2, user, TRUE, force = MOVE_FORCE_OVERPOWERING)

/obj/item/rogueweapon/shield/steam/proc/steamready(mob/user)
	playsound(user, 'sound/items/steamcreation.ogg', 100, FALSE, -1)
	to_chat(user, span_warning("[src]已经可以再次使用了！"))
/obj/item/rogueweapon/shield/steam/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -5,"sy" = -1,"nx" = 6,"ny" = -1,"wx" = 0,"wy" = -2,"ex" = 0,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0)
			if("onback")
				return list("shrink" = 0.6,"sx" = 1,"sy" = 4,"nx" = 1,"ny" = 2,"wx" = 3,"wy" = 3,"ex" = 0,"ey" = 2,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)
