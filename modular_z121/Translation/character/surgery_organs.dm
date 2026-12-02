/proc/get_surgery_organ_slot_display(slot)
	var/static/list/display_names = list(
		ORGAN_SLOT_FRILLS = "颈褶",
		ORGAN_SLOT_HORNS = "角",
		ORGAN_SLOT_TUSKS = "獠牙",
		ORGAN_SLOT_ANTENNAS = "触角",
		ORGAN_SLOT_NECK_FEATURE = "颈部特征",
		ORGAN_SLOT_SOUL = "灵魂",
		ORGAN_SLOT_HEAD_FEATURE = "头部特征",
		ORGAN_SLOT_BACK_FEATURE = "背部特征",
		ORGAN_SLOT_TAIL_FEATURE = "尾部特征",
		ORGAN_SLOT_TAUR_BODY = "兽形下身",
		ORGAN_SLOT_WINGS = "翅膀",
		ORGAN_SLOT_SNOUT = "口鼻",
		ORGAN_SLOT_PENIS = "阴茎",
		ORGAN_SLOT_TESTICLES = "睾丸",
		ORGAN_SLOT_BREASTS = "乳房",
		ORGAN_SLOT_BELLY = "腹部",
		ORGAN_SLOT_VAGINA = "阴道",
		ORGAN_SLOT_EGGS = "卵",
		"zizo_graft_bleed" = /obj/item/organ/zizo_graft/bleed::name,
		"zizo_graft_crit" = /obj/item/organ/zizo_graft/crit::name,
		"zizo_graft_fatigue" = /obj/item/organ/zizo_graft/fatigue::name,
		"zizo_graft_health" = /obj/item/organ/zizo_graft/health::name,
	)
	return display_names[slot] || slot

/proc/add_surgery_organ_option(list/options, base_label, value)
	var/label = base_label
	var/index = 1
	while(label in options)
		index++
		label = "[base_label]（[index]）"
	options[label] = value
