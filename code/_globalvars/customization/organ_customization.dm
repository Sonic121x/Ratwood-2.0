GLOBAL_LIST_INIT(named_penis_sizes, list(
	"细小" = MIN_PENIS_SIZE,
	"偏小" = SMALL_PENIS_SIZE,
	"普通" = DEFAULT_PENIS_SIZE,
	"硕大" = MAX_PENIS_SIZE,
))

GLOBAL_LIST_INIT(named_ball_sizes, list(
	"小" = 1,
	"中等" = 2,
	"大" = 3,
))

GLOBAL_LIST_INIT(named_breast_sizes, list(
	"平坦" = 0,
	"微隆" = 1,
	"小" = 2,
	"中等" = 3,
	"大" = 4,
	"丰满" = 5,
	"沉甸" = 6,
	"巨大" = 7,
	"庞然" = 8,
	"夸张" = 9
))

GLOBAL_LIST_INIT(named_butt_sizes, list(
	"Flat" = 0,
	"Small" = 1,
	"Medium" = 2,
	"Large" = 3,
	"Extra-large" = 4,
))

GLOBAL_LIST_INIT(customizer_choices, build_customizer_choices())
GLOBAL_LIST_INIT(customizers, build_customizers())

/proc/build_customizer_choices()
	. = list()
	for(var/type in typesof(/datum/customizer_choice))
		if(is_abstract(type))
			continue
		.[type] = new type()
	return .

/proc/build_customizers()
	. = list()
	for(var/type in typesof(/datum/customizer))
		if(is_abstract(type))
			continue
		.[type] = new type()
	return .

/proc/color_pick_sanitized(mob/user, description, title, default_value, min_tag = 0.07, max_tag = 1)
	var/color = input(user, description, title, default_value) as color|null
	var/good = TRUE
	if(!color)
		return
	color = sanitize_hexcolor(color)
	var/list/hsl = rgb2hsl(hex2num(copytext(color,1,3)),hex2num(copytext(color,3,5)),hex2num(copytext(color,5,7)))
	if(hsl[3] < min_tag)
		to_chat(user, span_warning("所选颜色过暗！亮度已提高至最低值20%。"))
		hsl[3] = min_tag
		good = FALSE
	if(hsl[2] > max_tag)
		to_chat(user, span_warning("所选颜色过亮！将饱和度降低至最高 100%。"))
		hsl[2] = max_tag
		good = FALSE
	if(!good)
		var/list/rgb = hsl2rgb(arglist(hsl))
		color = sanitize_hexcolor("[num2hex(rgb[1])][num2hex(rgb[2])][num2hex(rgb[3])]")

	return color
