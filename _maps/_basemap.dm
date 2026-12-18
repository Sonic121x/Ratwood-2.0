//#define LOWMEMORYMODE //uncomment this to load centcom and runtime station and thats it.
#include "map_files\generic\CentCom.dmm"

#ifndef LOWMEMORYMODE
	#ifdef ALL_MAPS
		// 自定义修改：全地图编译也检查朝圣城专用附图，正常开服由 other_z 按需加载
		#include "map_files\roguetest\roguetest.dmm"
		#include "map_files\deserttown\deserttown.dmm"
		#include "map_files\dun_world\dun_world.dmm"
		#include "map_files\rockhill\rockhill.dmm"
		#include "map_files\jagged_jaw\jagged_jaw.dmm" // 自定义修改：全地图编译包含朝圣城
		#include "map_files\jagged_jaw\wretch_coast.dmm" // 自定义修改：检查弃民海岸的三层据点
		#include "map_files\jagged_jaw\pilgrim_lichlair.dmm" // 自定义修改：检查朝圣城的玩家巫妖巢穴
		#include "map_files\byos\byos.dmm"
		#include "map_files\voyager\voyager.dmm" // 自定义修改：全地图编译包含远航主船与三个岛位
		#include "map_files\voyager\islands.dmm" // 自定义修改：两组远航附图复用一份底图，仅纳入一次
		#include "map_files\voyager\island_boat.dmm" // 自定义修改：核对远航停靠时放下的小艇
	#endif

	#ifdef ALL_TEMPLATES
		#include "templates.dm"
	#endif
#endif
