/datum/emote/living/mah
	key = "mah"
	key_third_person = "mahs!"
	message = "像鹿一样咩咩叫着！"
	emote_type = EMOTE_AUDIBLE | EMOTE_VISIBLE
	message_muffled = "发出一声闷响！"
	vary = TRUE
	show_runechat = FALSE
	anthro_noise = TRUE

/mob/living/carbon/human/verb/emote_mah()
	if(istype(usr.getorganslot(ORGAN_SLOT_TONGUE), /obj/item/organ/tongue/wild_tongue) || istype(usr.getorganslot(ORGAN_SLOT_TONGUE), /obj/item/organ/tongue/harpy))
		set name = "鹿咩"
		set category = "Emotes.Noises"
		emote("mah", intentional = TRUE, anthro_noise = TRUE)
	else
		show_tongue_noise_warning()
		return
