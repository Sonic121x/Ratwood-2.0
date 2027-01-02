const filterLabels = new Map([
  ['All', '全部'],
  ['Standing', '常设'],
  ['Easy', '简单'],
  ['Medium', '中等'],
  ['Hard', '困难'],
  ['Hell', '地狱'],
  ['Notorious', '恶名昭著'],
]);

const questTypeLabels = new Map([
  ['Retrieval', '寻回'],
  ['Courier', '递送'],
  ['Kill', '击杀'],
  ['Clear Out', '清剿'],
  ['Raid', '突袭'],
  ['Hell Raid', '地狱突袭'],
  ['Bounty', '悬赏'],
  ['Recovery', '追回'],
  ['Blockade Defense', '封锁防御'],
  ['Hoard Recovery', '寻宝'],
  ['Smith Caravan', '铁匠商队'],
  ['Ore Vein', '矿脉'],
  ['Notorious Bounty', '恶名悬赏'],
]);

export function getFilterLabel(key: string) {
  return filterLabels.get(key) ?? key;
}

export function getQuestTypeLabel(key: string) {
  return questTypeLabels.get(key) ?? key;
}
