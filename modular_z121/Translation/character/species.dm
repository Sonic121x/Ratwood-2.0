/proc/get_species_display_name(internal_name)
	var/static/list/display_names = list(
		"Humanb" = "人类（基础）",
		"Humen" = "人类",
		"Elfb" = "精灵（基础）",
		"Elf" = "精灵",
		"Dark Elf" = "黑暗精灵",
		"Half-Elf" = "半精灵",
		"Dwarfb" = "矮人（基础）",
		"Dwarf" = "矮人",
		"Gnome" = "侏儒",
		"Constructb" = "构装体（基础）",
		"Metal Construct" = "金属构装体",
		"Doll" = "瓷偶",
		"Revenant" = "还魂者",
		"Goblin" = "哥布林",
		"goblin" = "哥布林",
		"hell goblin" = "地狱哥布林",
		"Orc" = "兽人",
		"Half Orc" = "半兽人",
		"Aasimar" = "亚斯玛尔",
		"Tiefling" = "提夫林",
		"gnoll" = "豺狼人",
		"verewolf" = "狼人",
		"Ooze" = "软泥",
		"Axian" = "阿克西安",
		"Wild-Kin" = "兽裔",
		"Avali" = "阿瓦利",
		"Critterkin" = "小兽裔",
		"Half-Kin" = "半兽裔",
		"Arachnid" = "蛛形族",
		"Drakian" = "龙裔",
		"Harpy" = "哈比",
		"Kobold" = "狗头人",
		"Lamia" = "拉弥亚",
		"Sissean" = "西塞亚",
		"Lupian" = "卢皮安",
		"Fluvian" = "弗卢维安",
		"Tabaxi" = "塔巴西",
		"Venardine" = "维纳丁",
		"volf" = "沃尔夫狼",
		"vernard" = "维纳德狐",
		"spider" = "蜘蛛",
		"saiga" = "赛加羚羊",
		"Lesser Mire Crawler" = "小型沼泽爬行者",
		"cat" = "猫",
		"cabbit" = "猫兔",
		"direbear" = "恐熊",
		"bat" = "蝙蝠",
		"crow" = "乌鸦",
		"None" = "无",
		"Homunculus" = "人造人",
		"Mannequin" = "人形偶",
		"Marionette" = "提线木偶",
		"Puppet" = "傀儡",
		"Cat-Kin" = "猫裔",
		"Dog-Kin" = "犬裔",
		"Volf-Kin" = "狼裔",
		"Lion-Kin" = "狮裔",
		"Venard-Kin" = "狐裔",
		"Tiger-Kin" = "虎裔",
		"Sheep-Kin" = "绵羊裔",
		"Goat-Kin" = "山羊裔",
		"Rous-Kin" = "巨鼠裔",
		"Possum-Kin" = "负鼠裔",
		"Pig-Kin" = "猪裔",
		"Boar-Kin" = "野猪裔",
		"Rabbit-Kin" = "兔裔",
		"Cabbit-Kin" = "猫兔裔",
		"Hare-Kin" = "野兔裔",
		"Horse-Kin" = "马裔",
		"Donkey-Kin" = "驴裔",
		"Hyena-Kin" = "鬣狗裔",
		"Deer-Kin" = "鹿裔",
		"Bear-Kin" = "熊裔",
		"Panda-Kin" = "熊猫裔",
		"Coyote-Kin" = "郊狼裔",
		"Moose-Kin" = "驼鹿裔",
		"Jackal-Kin" = "胡狼裔",
		"Panther-Kin" = "黑豹裔",
		"Lynx-Kin" = "猞猁裔",
		"Leopard-Kin" = "花豹裔",
		"Monkey-Kin" = "猴裔",
		"Bird-Kin" = "鸟裔",
		"Seal-Kin" = "海豹裔",
		"Frog-Kin" = "蛙裔",
		"Bat-Kin" = "蝙蝠裔",
		"Otter-Kin" = "水獭裔",
		"Cow-Kin" = "母牛裔",
		"Bull-Kin" = "公牛裔",
		"Bee-Kin" = "蜂裔",
		"Lizard-Kin" = "蜥蜴裔",
		"Drakian-Kin" = "龙人裔",
		"Dragon-Kin" = "巨龙裔",
		"Insect-Kin" = "虫裔",
		"Spider-Kin" = "蜘蛛裔",
		"Monster-Kin" = "魔物裔",
		"Chimera" = "奇美拉",
		"Chimera-Kin" = "奇美拉裔",
		"Zebra-Kin" = "斑马裔", "Pegasus-Kin" = "天马裔", "Alicorn-Kin" = "翼角马裔", "Griffon-Kin" = "狮鹫裔", "Unicorn-Kin" = "独角兽裔", "Jackalope-Kin" = "鹿角兔裔", "Chupacabra-Kin" = "卓柏卡布拉裔", "Raccoon-Kin" = "浣熊裔",
		"Zebravolk" = "小斑马裔", "Pegasusvolk" = "小天马裔", "Alicornvolk" = "小翼角马裔", "Griffonvolk" = "小狮鹫裔", "Unicornvolk" = "小独角兽裔", "Jackalopevolk" = "小鹿角兔裔", "Chupacabravolk" = "小卓柏卡布拉裔", "Raccoonvolk" = "小浣熊裔", "Half-Raccoon" = "半浣熊裔",
		"Moth-Kin" = "蛾裔",
		"Catvolk" = "小猫裔",
		"Dogvolk" = "小犬裔",
		"Volfvolk" = "小狼裔",
		"Lionvolk" = "小狮裔",
		"Venardvolk" = "小狐裔",
		"Tigervolk" = "小虎裔",
		"Sheepvolk" = "小绵羊裔",
		"Goatvolk" = "小山羊裔",
		"Rousvolk" = "小巨鼠裔",
		"Possumvolk" = "小负鼠裔",
		"Pigvolk" = "小猪裔",
		"Boarvolk" = "小野猪裔",
		"Rabbitvolk" = "小兔裔",
		"Cabbitvolk" = "小猫兔裔",
		"Harevolk" = "小野兔裔",
		"Horsevolk" = "小马裔",
		"Donkeyvolk" = "小驴裔",
		"Hyenavolk" = "小鬣狗裔",
		"Deervolk" = "小鹿裔",
		"Bearvolk" = "小熊裔",
		"Pandavolk" = "小熊猫裔",
		"Coyotevolk" = "小郊狼裔",
		"Moosevolk" = "小驼鹿裔",
		"Rakunvolk" = "小浣熊裔",
		"Jackalvolk" = "小胡狼裔",
		"Panthervolk" = "小黑豹裔",
		"Lynxvolk" = "小猞猁裔",
		"Leopardvolk" = "小花豹裔",
		"Monkeyvolk" = "小猴裔",
		"Birdvolk" = "小鸟裔",
		"Sealvolk" = "小海豹裔",
		"Frogvolk" = "小蛙裔",
		"Batvolk" = "小蝙蝠裔",
		"Ottervolk" = "小水獭裔",
		"Cowvolk" = "小母牛裔",
		"Bullvolk" = "小公牛裔",
		"Beevolk" = "小蜂裔",
		"Drakianvolk" = "小龙人裔",
		"Dragonvolk" = "小巨龙裔",
		"Monstervolk" = "小魔物裔",
		"Chimeravolk" = "小奇美拉裔",
		"Half-Cat" = "半猫裔",
		"Half-Dog" = "半犬裔",
		"Half-Volf" = "半狼裔",
		"Half-Lion" = "半狮裔",
		"Half-Venard" = "半狐裔",
		"Half-Tiger" = "半虎裔",
		"Half-Sheep" = "半绵羊裔",
		"Half-Goat" = "半山羊裔",
		"Half-Rous" = "半巨鼠裔",
		"Half-Possum" = "半负鼠裔",
		"Half-Pig" = "半猪裔",
		"Half-Boar" = "半野猪裔",
		"Half-Cabbit" = "半猫兔裔",
		"Half-Rabbit" = "半兔裔",
		"Half-Hare" = "半野兔裔",
		"Half-Horse" = "半马裔",
		"Half-Donkey" = "半驴裔",
		"Half-Hyena" = "半鬣狗裔",
		"Half-Deer" = "半鹿裔",
		"Half-Bear" = "半熊裔",
		"Half-Panda" = "半熊猫裔",
		"Half-Coyote" = "半郊狼裔",
		"Half-Moose" = "半驼鹿裔",
		"Half-Jackal" = "半胡狼裔",
		"Half-Panther" = "半黑豹裔",
		"Half-Lynx" = "半猞猁裔",
		"Half-Leopard" = "半花豹裔",
		"Half-Monkey" = "半猴裔",
		"Half-Bird" = "半鸟裔",
		"Half-Seal" = "半海豹裔",
		"Half-Frog" = "半蛙裔",
		"Half-Bat" = "半蝙蝠裔",
		"Half-Otter" = "半水獭裔",
		"Half-Cow" = "半母牛裔",
		"Half-Bull" = "半公牛裔",
		"Half-Bee" = "半蜂裔",
		"Half-Lizard" = "半蜥蜴裔",
		"Half-Insect" = "半虫裔",
		"Half-Spider" = "半蜘蛛裔",
		"Half-Monster" = "半魔物裔",
		"Half-Drakian" = "半龙裔"
	)
	return display_names[internal_name] || (internal_name == "White Stag" ? "白鹿" : internal_name)

/proc/get_legacy_church_lineage_display(key)
	switch(lowertext(key))
		if("doll")
			return get_species_display_name("Doll")
		if("golem")
			return get_species_display_name("Metal Construct")
		if("vermin")
			return get_species_display_name("Critterkin")
	return key

/proc/input_species_display_name(mob/user, message, display_title, list/options)
	var/list/display_options = list()
	for(var/internal_name in options)
		var/display_name = get_species_display_name(internal_name)
		if(display_name == internal_name)
			for(var/species_name in GLOB.species_list)
				var/datum/species/species_type = GLOB.species_list[species_name]
				if(initial(species_type.id) == internal_name)
					display_name = get_species_display_name(species_name)
					break
		if(display_name in display_options)
			display_name = "[display_name] ([internal_name])"
		display_options[display_name] = internal_name
	var/choice = input(user, message, display_title) as null|anything in display_options
	return display_options[choice]

// 原版这三个入口直接把种族存档键交给 input。统一使用显示映射，取消时不变更选择。
/obj/item/debug/human_spawner/attack_self(mob/user)
	if(SEND_SIGNAL(src, COMSIG_ITEM_ATTACK_SELF, user) & COMPONENT_NO_INTERACT)
		return
	interact(user)
	var/choice = input_species_display_name(user, "选择一个种族", "人类生成器", GLOB.species_list)
	if(choice)
		selected_species = GLOB.species_list[choice]

/mob/living/carbon/human/vv_do_topic(list/href_list)
	if(!href_list[VV_HK_SET_SPECIES])
		return ..()
	// 只接管种族选择，其他 VV 操作仍走原处理链。
	var/list/other_actions = href_list.Copy()
	other_actions -= VV_HK_SET_SPECIES
	. = ..(other_actions)
	if(!check_rights(R_SPAWN))
		return
	var/choice = input_species_display_name(usr, "请选择新的种族", "种族", GLOB.species_list)
	if(choice && !QDELETED(src) && check_rights(R_SPAWN))
		admin_ticket_log("[key_name_admin(usr)] 将 [src] 的种族改为 [get_species_display_name(choice)]")
		set_species(GLOB.species_list[choice])

/datum/admins/Secrets_topic(item, href_list)
	if(item != "allspecies")
		return ..()
	if(!check_rights(R_FUN))
		return
	var/choice = input_species_display_name(usr, "请选择新的种族", "种族", GLOB.species_list)
	if(choice && check_rights(R_FUN))
		SSblackbox.record_feedback("nested tally", "admin_secrets_fun_used", 1, list("Mass Species Change", "[choice]"))
		var/display_name = get_species_display_name(choice)
		log_admin("[key_name(usr)] 将所有人类变为 [display_name]", 1)
		message_admins("\blue [key_name_admin(usr)] 将所有人类变为 [display_name]")
		var/newtype = GLOB.species_list[choice]
		for(var/mob/living/carbon/human/H as anything in GLOB.human_list)
			H.set_species(newtype)
	if(usr)
		log_admin("[key_name(usr)] 使用了秘密功能 [item]")
