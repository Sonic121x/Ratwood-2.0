import { useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Input,
  LabeledList,
  NumberInput,
  Section,
  Stack,
  Tabs,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

// 自定义修改：为金手指提供属性、特性与技能编辑界面。
type Trait = { id: string; symbol: string };
type Skill = {
  id: string;
  name: string;
  category: string;
  base: number;
  effective: number;
};
// 自定义修改：列出当前身体可独立调整的四项法术倍率。
const spellMultipliers = [
  ['charge', '蓄力时间倍率'],
  ['damage', '伤害倍率'],
  ['cost', '精力消耗倍率'],
  ['cooldown', '冷却时间倍率'],
] as const;
type SpellFactors = Record<(typeof spellMultipliers)[number][0], number> & {
  silent: number;
};
type Data = {
  spellFactors: SpellFactors;
  arcaneSpells: Record<string, { name: string; categories: string[] }>; // 自定义修改：按法术类型区分同名奥术及其变体。
  knownArcaneSpells: string[]; // 自定义修改：显示当前角色已经掌握的奥术。
  hasGrandcaster: number; // 自定义修改：区分首次授予和刷新大施法者资质。
  items: { id: string; name: string; category: string }[]; // 自定义修改：展示服务端允许领取的物品。
  stats: { id: string; name: string; value: number }[];
  catalog: Trait[];
  owned: string[];
  skills: Skill[];
};

export function GoldenFinger() {
  const { act, data } = useBackend<Data>();
  const [tab, setTab] = useState('属性');
  const [ownedOnly, setOwnedOnly] = useState(true);
  const [traitQuery, setTraitQuery] = useState('');
  const [skillQuery, setSkillQuery] = useState('');
  const [category, setCategory] = useState('全部分类');
  const [itemQuery, setItemQuery] = useState('');
  const { stats, skills, owned, catalog } = data;
  const ownedIds = new Set(owned);
  const symbols = new Map(catalog.map(({ id, symbol }) => [id, symbol]));
  const traitIds = ownedOnly ? owned : catalog.map((trait) => trait.id);
  const traits = traitIds.filter(
    (id) =>
      (ownedOnly || !ownedIds.has(id)) &&
      `${id} ${symbols.get(id) || ''}`
        .toLowerCase()
        .includes(traitQuery.trim().toLowerCase()),
  );
  const categories = [...new Set(skills.map((skill) => skill.category))];
  const visibleSkills = skills.filter(
    (skill) =>
      (category === '全部分类' || skill.category === category) &&
      `${skill.name} ${skill.id}`
        .toLowerCase()
        .includes(skillQuery.trim().toLowerCase()),
  );

  return (
    <Window title="金手指" width={620} height={610}>
      <Window.Content>
        <Stack fill vertical>
          <Stack.Item>
            <Tabs>
              {['属性', '特性', '技能', '法术', '获取物品'].map((label) => (
                <Tabs.Tab
                  key={label}
                  selected={tab === label}
                  onClick={() => setTab(label)}
                >
                  {label}
                </Tabs.Tab>
              ))}
            </Tabs>
          </Stack.Item>
          {tab === '特性' && (
            <Stack.Item>
              <Stack>
                <Stack.Item grow>
                  <Input
                    fluid
                    placeholder="搜索特性名称或标识"
                    value={traitQuery}
                    onChange={setTraitQuery}
                  />
                </Stack.Item>
                <Stack.Item>
                  <Button
                    selected={ownedOnly}
                    onClick={() => setOwnedOnly(true)}
                  >
                    已拥有
                  </Button>
                  <Button
                    selected={!ownedOnly}
                    onClick={() => setOwnedOnly(false)}
                  >
                    可添加
                  </Button>
                </Stack.Item>
              </Stack>
            </Stack.Item>
          )}
          {tab === '技能' && (
            <Stack.Item>
              <Stack>
                <Stack.Item grow>
                  <Input
                    fluid
                    placeholder="搜索技能"
                    value={skillQuery}
                    onChange={setSkillQuery}
                  />
                </Stack.Item>
                <Stack.Item>
                  <Dropdown
                    options={['全部分类', ...categories]}
                    selected={category}
                    onSelected={setCategory}
                  />
                </Stack.Item>
              </Stack>
            </Stack.Item>
          )}
          <Stack.Item grow>
            <Section fill scrollable>
              {tab === '法术' && <SpellFactorEditor />}
              {tab === '获取物品' && (
                <ItemCatalog
                  items={data.items}
                  query={itemQuery}
                  onQuery={setItemQuery}
                />
              )}
              {tab === '属性' && (
                <LabeledList>
                  {stats.map(({ id, name, value }) => (
                    <LabeledList.Item key={id} label={name}>
                      <Button
                        icon="minus"
                        tooltip="减少 1 点"
                        disabled={value <= 1}
                        onClick={() => act('step_stat', { id, value: -1 })}
                      />
                      <NumberInput
                        value={value}
                        minValue={1}
                        maxValue={20}
                        step={1}
                        width="5em"
                        onChange={(next) =>
                          act('set_stat', { id, value: next })
                        }
                      />
                      <Button
                        icon="plus"
                        tooltip="增加 1 点"
                        disabled={value >= 20}
                        onClick={() => act('step_stat', { id, value: 1 })}
                      />
                    </LabeledList.Item>
                  ))}
                </LabeledList>
              )}
              {tab === '特性' && (
                <>
                  {ownedOnly && (
                    <Box color="label" mb={1}>
                      移除会清除该特性的全部当前来源，包括职业、种族和装备。
                    </Box>
                  )}
                  {!traits.length && (
                    <Box color="label">没有符合条件的特性。</Box>
                  )}
                  {traits.map((id) => (
                    <Stack key={id} align="center" mb={0.5}>
                      <Stack.Item grow>
                        {id}
                        {symbols.has(id) && symbols.get(id) !== id && (
                          <Box color="label" fontSize="0.85em">
                            {symbols.get(id)}
                          </Box>
                        )}
                      </Stack.Item>
                      <Stack.Item>
                        <Button
                          color={ownedOnly ? 'bad' : 'good'}
                          onClick={() =>
                            act(ownedOnly ? 'remove_trait' : 'add_trait', {
                              id,
                            })
                          }
                        >
                          {ownedOnly ? '移除' : '添加'}
                        </Button>
                      </Stack.Item>
                    </Stack>
                  ))}
                </>
              )}
              {tab === '技能' && (
                <>
                  {!visibleSkills.length && (
                    <Box color="label">没有符合条件的技能。</Box>
                  )}
                  {visibleSkills.map((skill) => (
                    <Stack key={skill.id} align="center" mb={0.5}>
                      <Stack.Item grow>
                        {skill.name}
                        <Box color="label" fontSize="0.85em">
                          {skill.category} · 基础 {skill.base} 级
                          {skill.effective !== skill.base &&
                            ` · 生效 ${skill.effective} 级`}
                        </Box>
                      </Stack.Item>
                      <Stack.Item>
                        {[0, 1, 2, 3, 4, 5, 6].map((level) => (
                          <Button
                            key={level}
                            selected={skill.base === level}
                            onClick={() =>
                              act('set_skill', { id: skill.id, value: level })
                            }
                          >
                            {level}
                          </Button>
                        ))}
                      </Stack.Item>
                    </Stack>
                  ))}
                </>
              )}
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
}

// 自定义修改：直接编辑角色的基础施法因数，保留小数与零倍率。
function SpellFactorEditor() {
  const { act, data } = useBackend<Data>();
  const factors = data.spellFactors;
  return (
    <>
      <Box color="label" mb={1}>
        基础倍率默认为 1，可输入 0 或小数。已开始的冷却沿用原倍率。
      </Box>
      <LabeledList>
        {spellMultipliers.map(([id, label]) => (
          <LabeledList.Item key={id} label={label}>
            <NumberInput
              value={factors[id]}
              minValue={0}
              maxValue={Infinity}
              step={0.1}
              width="7em"
              unit="×"
              onChange={(value) => {
                if (Number.isFinite(value)) {
                  act('set_spell_factor', { id, value });
                }
              }}
            />
          </LabeledList.Item>
        ))}
        <LabeledList.Item label="无声施法">
          <Button.Checkbox
            checked={!!factors.silent}
            onClick={() =>
              act('set_spell_factor', {
                id: 'silent',
                value: factors.silent ? 0 : 1,
              })
            }
          >
            启用
          </Button.Checkbox>
        </LabeledList.Item>
      </LabeledList>
      <Box mt={2}>
        <Button
          icon="magic"
          tooltip="保留已学法术，补足基础戏法、法相容量和可用点数。"
          onClick={() => act('grant_grandcaster')}
        >
          {data.hasGrandcaster ? '刷新大施法者资质' : '授予大施法者资质'}
        </Button>
      </Box>
      {/* 自定义修改：在法术页提供按名称和法相搜索的奥术添加入口。 */}
      <ArcaneSpellCatalog />
    </>
  );
}

function ArcaneSpellCatalog() {
  const { act, data } = useBackend<Data>();
  const [query, setQuery] = useState('');
  const search = query.trim().toLowerCase();
  const known = new Set(data.knownArcaneSpells);
  const matches = Object.entries(data.arcaneSpells).filter(([id, spell]) =>
    [spell.name, ...spell.categories, id].some((text) =>
      text.toLowerCase().includes(search),
    ),
  );

  return (
    <Section title="添加奥术法术" mt={2}>
      <Input
        fluid
        placeholder="搜索法术名称或法相"
        value={query}
        onChange={setQuery}
      />
      {!matches.length && <Box color="label">没有符合条件的奥术。</Box>}
      {matches.map(([id, spell]) => (
        <Stack key={id} align="center" mt={0.5}>
          <Stack.Item grow>
            {spell.name}
            <Box color="label" fontSize="0.85em">
              {spell.categories.join(' · ')}
            </Box>
          </Stack.Item>
          <Stack.Item>
            <Button
              disabled={known.has(id)}
              onClick={() => act('grant_arcane_spell', { id })}
            >
              {known.has(id) ? '已掌握' : '添加'}
            </Button>
          </Stack.Item>
        </Stack>
      ))}
    </Section>
  );
}

// 自定义修改：按种类领取固定数量，并按名称筛选。
function ItemCatalog({
  items,
  query,
  onQuery,
}: {
  items: Data['items'];
  query: string;
  onQuery: (value: string) => void;
}) {
  const { act } = useBackend<Data>();
  const matches = items.filter((item) =>
    item.name.toLowerCase().includes(query.trim().toLowerCase()),
  );
  return (
    <>
      <Input
        fluid
        placeholder="搜索物品名称"
        value={query}
        onChange={onQuery}
      />
      {!matches.length && <Box color="label">没有符合条件的物品。</Box>}
      {['钱币', '药水', '宝石'].map((category) => {
        const rows = matches.filter((item) => item.category === category);
        if (!rows.length) return null;
        const amount =
          category === '钱币' ? '20 枚' : category === '药水' ? '1 瓶' : '1 颗';
        return (
          <Section title={category} key={category} mt={1}>
            {rows.map((item) => (
              <Stack key={item.id} align="center" mb={0.5}>
                <Stack.Item grow>{item.name}</Stack.Item>
                <Stack.Item>
                  <Button
                    icon="hand"
                    onClick={() => act('claim_item', { id: item.id })}
                  >
                    领取 {amount}
                  </Button>
                </Stack.Item>
              </Stack>
            ))}
          </Section>
        );
      })}
    </>
  );
}
