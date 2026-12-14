// Contains:
// Gavel Hammer
// Gavel Block

/obj/item/gavelhammer
	name = "法槌"
	desc = "一把打磨光亮的木制法槌。别看它个头不大，往槌座上使劲一敲，<i>啪</i>的一声，响得像打雷。上了法庭最好规矩点，免得亲自领教。"
	icon = 'icons/obj/items_and_weapons.dmi'
	icon_state = "gavelhammer"
	force = 5
	throwforce = 6
	w_class = WEIGHT_CLASS_SMALL
	attack_verb = list("猛砸", "痛打", "审判", "狠敲")
	resistance_flags = FLAMMABLE

/obj/item/gavelhammer/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("左键点击槌座，敲击一次。")
	. += span_info("右键点击槌座，连敲两次。")
	. += span_info("<b>迅捷：</b>左键点击槌座，快速连敲。")
	. += span_info("<b>强力：</b>左键点击槌座，重敲一声。")

/obj/item/gavelhammer/suicide_act(mob/user)
	user.visible_message(span_suicide("[user]用[src]判了自己死刑！看起来是在试图自杀！"))
	playsound(loc, 'sound/blank.ogg', 50, TRUE, -1)
	return (BRUTELOSS)

/obj/item/gavelblock
	name = "槌座"
	desc = "一块厚重的硬木槌座，表面打磨得十分光滑，能让法槌清脆的敲击声更加响亮。"
	icon = 'icons/obj/items_and_weapons.dmi'
	icon_state = "gavelblock"
	force = 2
	throwforce = 2
	w_class = WEIGHT_CLASS_TINY
	resistance_flags = FLAMMABLE

/obj/item/gavelblock/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/gavelhammer))
		var/sound/strike_sound = 'sound/items/gavelhammer1.ogg'
		var/strike_notice = "[user]敲了一下法槌！"
		if(istype(user.rmb_intent, /datum/rmb_intent/swift))
			strike_sound = 'sound/items/gavelhammerswift.ogg'
			strike_notice = "<font color='#ff9100'>[user]急促地连敲几下法槌，槌声响彻法庭！</font>"
		else if(istype(user.rmb_intent, /datum/rmb_intent/strong))
			strike_sound = 'sound/items/gavelhammerstrong.ogg'
			strike_notice = "<font color='#ff0000'>[user]把法槌重重砸在槌座上，发出一声巨响！</font>"
		else if(params2list(params)["right"])
			strike_sound = 'sound/items/gavelhammer2.ogg'
			strike_notice = "[user]连敲了两下法槌！"
		playsound(loc, strike_sound, 100, TRUE)
		to_chat(user, span_reallybigboldnotice(strike_notice))
		user.changeNext_move(CLICK_CD_MELEE)
	else
		return ..()

/obj/item/gavelblock/attack_right(mob/user, params)
	var/obj/item/gavelhammer/hammer = user.get_active_held_item()
	if(istype(hammer))
		attackby(hammer, user, params)
		return TRUE
	return ..()
