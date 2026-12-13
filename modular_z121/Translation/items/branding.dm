GLOBAL_LIST_INIT(branding_action_display_names, list(
	"Set symbol" = "设置符号",
	"Toggle permanent slave mark" = "切换永久奴隶标记",
	"Toggle remove existing brand" = "切换移除现有烙印",
	"Cancel" = "取消",
))

GLOBAL_LIST_INIT(branding_zone_display_names, list(
	"Head" = "头部", "Neck" = "颈部", "Chest" = "胸部", "Stomach" = "腹部", "Hind" = "臀部",
	"Left Arm" = "左臂", "Right Arm" = "右臂", "Left Leg" = "左腿", "Right Leg" = "右腿",
	"Tauric Half" = "兽形下身", "Breasts" = "乳房", "Dick" = "阴茎", "Vagina" = "阴道",
	"Testes" = "睾丸", "Mouth" = "嘴部", "Cancel" = "取消",
))

/proc/input_branding_zone(mob/user, prompt, list/zones, timeout)
	var/list/options = list()
	var/list/buttons = list()
	for(var/zone in zones)
		var/label = GLOB.branding_zone_display_names[zone] || zone
		if(label in options)
			label = "[label] ([zone])"
		options[label] = zone
		buttons += label
	var/choice = tgui_alert(user, prompt, "请于[DisplayTimeText(timeout)]内选择！", buttons, timeout)
	return choice ? options[choice] : null
