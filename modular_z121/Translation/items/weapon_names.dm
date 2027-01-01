/obj/item/rogueweapon/flail/sflail
	name = "钢连枷"

/// Recover the material words used by get_touch_material() from translated item names only.
/proc/get_touch_material_lookup_name(obj/item/target)
	var/item_name = target.name
	if(!item_name || item_name != initial(target.name))
		return item_name
	switch(item_name)
		if("铁锤堡毛衬皮手套")
			return "fur-lined leather gloves"
		if("铁锤堡毛衬骨手套", "轻薄毛衬骨手套")
			return "fur-lined bone gloves"
		if("靛纹斗篷", "黑色斗篷", "毛织哈坦嘎大衣", "精灵皮草外套")
			return "fur"
		if("柔缎长裙", "王者丝袍", "华饰丝裙", "婚礼丝裙", "丝裹锁甲紧身裤")
			return "silk"
		if("龙鳞结界", "晶肤结界")
			return "hide"
		if("沙漏", "时序沙漏", "放大镜", "眼镜")
			return "glass"
		if("风郡烧酎瓶", "一瓶复活灵药", "香水瓶")
			return "bottle"
		if("石斧", "石刀", "石矛", "石剑", "石箭", "毒石箭", "石锄", "石镐", "石锤", "石锅", "磨石", "磨刀石", "飞翔石", "坚忍之石", "话石", "传讯石", "农奴石", "猎犬石", "虚空石", "玫石手镯", "龙石戒指")
			return "stone"
	var/static/list/keywords = build_touch_material_keywords()
	for(var/word in keywords)
		if(findtextEx(item_name, word))
			return keywords[word]
	return item_name

// Match specific terms first, e.g. 毛皮斗篷 (fur cloak) before 皮斗篷 (leather cloak).
/proc/build_touch_material_keywords()
	return list(
		"毛皮" = "fur", "皮毛" = "fur", "毛衬" = "fur", "兽皮" = "hide",
		"皮革" = "leather", "皮甲" = "leather", "皮胸" = "leather", "皮臂甲" = "leather", "皮背心" = "leather",
		"皮手套" = "leather", "皮束衣" = "leather", "皮夹克" = "leather", "皮大衣" = "leather", "皮面罩" = "leather",
		"皮质" = "leather", "皮制" = "leather", "皮围裙" = "leather", "皮斗篷" = "leather", "皮挎包" = "leather",
		"皮裤" = "leather", "皮短裤" = "leather", "皮靴" = "leather", "皮凉鞋" = "leather",
		"丝绸" = "silk", "丝质" = "silk", "丝制" = "silk", "蛛丝" = "silk",
		"羊毛" = "wool", "毛织颈圈" = "wool", "亚麻" = "linen",
		"玻璃" = "glass", "甜晶" = "glass", "酒瓶" = "bottle", "瓶子" = "bottle", "瓶装" = "bottle", "陶瓶" = "bottle",
		"骨头" = "bone", "骨斧" = "bone", "骨矛" = "bone", "骨刺" = "bone", "骨钳" = "bone", "骨质" = "bone", "T骨" = "bone",
		"石制" = "stone", "石块" = "stone", "石头" = "stone", "玫瑰石" = "stone", "心石" = "stone", "王冠石" = "stone",
	)

/// Keep the original material keys for armour checks and translate only at the point of display.
/proc/get_touch_material_display(material)
	if(!material)
		return material
	var/static/list/labels = list(
		"cold metal" = "冰凉的金属", "fitted metal parts" = "紧密咬合的金属零件",
		"smooth wood" = "光滑的木料", "glazed clay" = "上了釉的陶土",
		"supple leather" = "柔韧的皮革", "soft fur" = "柔软的毛皮",
		"smooth silk" = "滑润的丝绸", "rough wool" = "粗糙的羊毛", "light linen" = "轻薄的亚麻布",
		"woven cloth" = "纺织布料", "smooth glass" = "光滑的玻璃", "dry bone" = "干燥的骨头",
		"cold stone" = "冰凉的石头", "heavy metal plates" = "厚重的金属板", "interlocking metal" = "环环相扣的金属",
	)
	return labels[material] || material
