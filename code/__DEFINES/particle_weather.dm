#define SKY_BLOCKED 0
#define SKY_VISIBLE 1
#define SKY_VISIBLE_BORDER 2

#define CEILING_SKY_VISIBLE (1<<0)
#define CEILING_WEATHERPROOF (1<<1)

#define PARTICLEWEATHER_RAIN "weather_rain"
#define PARTICLEWEATHER_SNOW "weather_snow"
#define PARTICLEWEATHER_BLOODRAIN "weather_blood"
#define PARTICLEWEATHER_LEAVES "weather_leaves"
#define PARTICLEWEATHER_SAKURA "weather_sakura"
#define PARTICLEWEATHER_SAND "weather_sand"
#define PARTICLEWEATHER_FIREFLY "weather_firefly"
#define PARTICLEWEATHER_ASH "weather_ashstorm"
GLOBAL_LIST_EMPTY(weather_act_upon_list)

/// Weather immunities, also protect mobs inside them.
#define TRAIT_SNOWSTORM_IMMUNE "暴风雪免疫"
#define TRAIT_SANDSTORM_IMMUNE "沙尘暴免疫"
#define TRAIT_WEATHER_IMMUNE "天气影响免疫" //Immune to ALL weather effects.
#define TRAIT_RAINSTORM_IMMUNE "暴雨免疫"

#define SUNLIGHT_DARK_MATRIX \
	list                     \
	(                        \
		0, 0, 0, 0, \
		0, 0, 0, 0, \
		0, 0, 0, 0, \
		0, 0, 0, 0, \
		0, 0, 0, 1           \
	)
