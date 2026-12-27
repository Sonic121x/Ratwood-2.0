const statPanelLabels = new Map(Object.entries({
  'Round Info': '回合信息', Stats: '属性', MC: '主控制器', Tickets: '求助工单',
  'Debug Stat Panel': '状态面板调试', Admin: '管理', Special: '特殊指令',
  'Admin Prefs': '管理偏好', Debug: '调试', Mapping: '制图', Profile: '性能分析',
  Test: '调试工具', Emotes: '表情动作', Noises: '发声', Wildtongue: '荒野语',
  'Game Master': '游戏主持', Events: '事件', Misc: '杂项', Narration: '旁白',
  Memory: '记忆', Paper: '纸张', Preferences: '偏好设置', Options: '选项',
  Audio: '音频', Examine: '查看', RoleUnique: '角色专属', Antipope: '异端宗主',
  'Arcane Eye': '奥术之眼', Cleric: '神职者', Collar: '项圈', Crier: '镇报官',
  Gnoll: '豺狼人', Graggar: '格拉加尔', Guildmaster: '工匠行会长', Heretic: '异端',
  Inspiration: '鼓舞', Interrogation: '审讯', Japes: '戏法', Noble: '贵族',
  Priest: '神职事务', Stewardry: '总管事务', Vampire: '吸血鬼', Virtue: '美德',
  'Voice of Command': '号令之声', 'Winged Form': '有翼形态', Zizo: '齐佐',
  Zombie: '僵尸', Server: '服务器', Event: '事件', Ghost: '幽灵', Spirit: '灵体',
  Standard: '常规', Flight: '飞行', Register: '登记', Object: '物体',
  INHANDS: '手持显示', Spook: '惊吓', 'Fix Stat Panel': '修复状态面板',
  'Open Changelog': '打开更新日志', Changelog: '更新日志', Vote: '投票',
}));

function statPanelLabel(key) {
  return statPanelLabels.get(key) || key;
}

const statPanelStatClasses = new Map(Object.entries({
  力量: 'str', 感知: 'per', 智力: 'int', 体质: 'con', 意志: 'wil',
  速度: 'spd', 幸运: 'for', 血能: 'vitae', 信仰: 'patron',
}));

const legacyStatCategories = new Map(Object.entries({
  调试: 'Debug', 幽灵: 'Ghost', 灵魂: 'Spirit', 飞行: 'Flight',
}));

function statPanelCategory(key) {
  return legacyStatCategories.get(key) || key;
}

var __chronoStatusRows = null;
var __chronoOriginalDrawVerbs = draw_verbs;

draw_verbs = function(cat) {
  if (cat !== '时空守卫') {
    return __chronoOriginalDrawVerbs(cat);
  }
  var container = (typeof statcontentdiv !== 'undefined' && statcontentdiv) ? statcontentdiv : document.getElementById('statcontentdiv');
  if (!container) return;
  while (container.firstChild) {
    container.removeChild(container.firstChild);
  }
  if (__chronoStatusRows === null) {
    var loading = document.createElement('div');
    loading.textContent = '同步中';
    container.appendChild(loading);
    return;
  }
  for (var i = 0; i < __chronoStatusRows.length; i++) {
    var row = document.createElement('div');
    row.textContent = __chronoStatusRows[i];
    container.appendChild(row);
  }
};

Byond.subscribeTo('chrono_status', function(rows) {
  __chronoStatusRows = rows || [];
  if (typeof current_tab !== 'undefined' && current_tab === '时空守卫') {
    draw_verbs('时空守卫');
  }
});
