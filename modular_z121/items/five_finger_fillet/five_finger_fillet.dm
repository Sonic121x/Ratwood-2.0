// 界面提交相对于本回合起点的毫秒数，DM 时钟以十分之一秒计。
#define FILLET_TURN_MS 12000
#define FILLET_GRACE_MS 300
#define FILLET_LOCK_MS 2000
#define FILLET_MIN_GAP_MS 40
#define FILLET_MAX_INPUTS (FILLET_TURN_MS / FILLET_MIN_GAP_MS)

#include "box.dm"
#include "availability.dm"
#include "seats.dm"
#include "match.dm"
#include "input.dm"
#include "injury.dm"
#include "records.dm"
#include "ui.dm"

#undef FILLET_TURN_MS
#undef FILLET_GRACE_MS
#undef FILLET_LOCK_MS
#undef FILLET_MIN_GAP_MS
#undef FILLET_MAX_INPUTS
