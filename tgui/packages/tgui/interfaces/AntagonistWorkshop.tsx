import { matchesPinyin } from '../../../../modular_z121/pinyin'; // 自定义修改：为名称搜索接入离线拼音匹配
import { useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Input,
  NumberInput,
  Section,
  Stack,
  Icon,
  TextArea,
} from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  CatalogPicker,
  type CatalogData,
  type Group,
  type Names,
  type Picker,
} from './AntagonistWorkshop/CatalogPicker';

// 自定义修改：为管理员提供反派预设编辑、阵营配置、目标锁定与发放预览。
type Row = { id: string; n: number };
type Command = { name: string; text: string };
// 自定义修改：模板只序列化名额，本轮绑定按独立的角色标识发给服务器。
type TargetKind = 'kill' | 'sacrifice';
type TargetSlot = {
  id: string;
  source: string;
  kind: TargetKind;
  index: number;
};
const targetKinds = ['kill', 'sacrifice'] as const;
const targetNames = { kill: '击杀', sacrifice: '献祭' };
const slotKey = (kind: TargetKind, index: number) => kind + ':' + index + ':';
type Rite = {
  name: string;
  mode: string;
  count: number;
  offerings: Row[];
  rewards: Row[];
  abilities: string[];
  stats: Row[];
  traits: string[]; // 自定义修改：记录每次献祭授予主持者的属性修正和特性。
};
type Config = {
  killSlots: number;
  sacrificeSlots: number;
  pattern: string;
  recruit: number;
  sacrifice: number;
  name: string;
  goals: string[];
  commands: Command[];
  member: string;
  limit: number;
  stats: Row[];
  skills: Row[];
  items: Row[];
  add: string[];
  remove: string[];
  abilities: string[];
  rites: Rite[];
};
type Data = CatalogData & {
  characters: {
    id: string;
    key: string;
    name: string;
    dead: boolean;
    online: boolean;
  }[];
  slots: TargetSlot[];
  slotsJson?: string;
  recipientId?: string;
  previewBindings?: string;
  players: { key: string; name: string; ref: string; mind: string }[];
  target?: string;
  presets: Record<string, number>;
  config?: Config;
  loadId: number;
  loadedKey?: string;
  revision: number;
  notice?: string;
  preview?: string[];
  previewJson?: string;
  ticket: number;
  itemNames: Names;
};
const fresh = (): Config => ({
  killSlots: 0,
  sacrificeSlots: 0,
  pattern: 'psydon_chalky',
  recruit: 0,
  sacrifice: 0,
  name: '',
  goals: [],
  commands: [],
  member: '',
  limit: 3,
  stats: [],
  skills: [],
  items: [],
  add: [],
  remove: [],
  abilities: [],
  rites: [],
});
const newRite = (): Rite => ({
  name: '',
  mode: 'item',
  count: 1,
  offerings: [],
  rewards: [],
  abilities: [],
  stats: [],
  traits: [], // 自定义修改：新仪式默认没有属性或特性奖励。
});
const modes: Names = {
  item: '消耗物品',
  corpse: '遗体献祭',
  living: '活体非致死',
  lethal: '活体致死',
};
const sections = [
  { id: 'identity', label: '身份与目标', icon: 'id-card' },
  { id: 'skills', label: '属性与技能', icon: 'sliders-h' },
  { id: 'equipment', label: '能力与装备', icon: 'wand-magic-sparkles' },
  { id: 'traits', label: '特性', icon: 'fingerprint' },
  { id: 'rituals', label: '招募与献祭', icon: 'circle-nodes' },
  { id: 'presets', label: '共享预设', icon: 'book-open' },
  { id: 'review', label: '发放预览', icon: 'clipboard-check' },
] as const;
type SectionId = (typeof sections)[number]['id'];
const replace = <T,>(rows: T[], index: number, value: T) =>
  rows.map((row, i) => (i === index ? value : row));
const omit = <T,>(rows: T[], index: number) =>
  rows.filter((_, i) => i !== index);

function Amount(props: {
  value: number;
  min: number;
  max: number;
  change: (n: number) => void;
}) {
  return (
    <NumberInput
      value={props.value}
      minValue={props.min}
      maxValue={props.max}
      step={1}
      width="66px"
      onChange={props.change}
    />
  );
}

// 自定义修改：按窗口宽度切换导航排布，并保留目录打开前的草稿与滚动位置。
export function AntagonistWorkshop() {
  const { data } = useBackend<Data>();
  return (
    <Window title="通用反派生成面板" width={960} height={720} fitWorkArea>
      <Window.Content fitted>
        <Editor key={data.loadId} />
      </Window.Content>
    </Window>
  );
}

function Editor() {
  const { data, act } = useBackend<Data>();
  const [draft, setDraft] = useState<Config>(() => ({
    ...fresh(),
    ...data.config,
  }));
  const [bindings, setBindings] = useState<Names>({});
  const [selectingSlot, setSelectingSlot] = useState('');
  const [characterQuery, setCharacterQuery] = useState('');
  const [tab, setTab] = useState<SectionId>('identity');
  const [search, setSearch] = useState('');
  const [showPlayers, setShowPlayers] = useState(!data.target);
  const [preset, setPreset] = useState(data.loadedKey || '');
  const [loadPreset, setLoadPreset] = useState(data.loadedKey || '');
  const [confirm, setConfirm] = useState<{
    key: string;
    revision: number;
    json: string;
  }>();
  const [picker, setPicker] = useState<Picker>();
  const [openRite, setOpenRite] = useState<number | null>(0);
  const [showPatterns, setShowPatterns] = useState(false);
  const [cache, setCache] = useState<Names>(data.itemNames);
  const json = JSON.stringify(draft);
  const bindingJson = JSON.stringify(bindings);
  const previewCurrent =
    data.previewJson === json && data.previewBindings === bindingJson;
  const rootSlots: TargetSlot[] = targetKinds.flatMap((kind) =>
    Array.from({ length: draft[`${kind}Slots`] }, (_, i) => ({
      kind,
      index: i + 1,
      id: slotKey(kind, i + 1),
      source: '',
    })),
  );
  const templateSlots =
    data.slotsJson === json ? data.slots.filter((s) => s.source) : [];
  const players = data.players.filter((p) =>
    (p.key + ' ' + p.name).toLowerCase().includes(search.trim().toLowerCase()) ||
      matchesPinyin(p.name, search), // 自定义修改：在线玩家按姓名拼音搜索
  );
  const patch = (change: Partial<Config>) => setDraft({ ...draft, ...change });
  const lookup = (group: Group, id: string) =>
    (group === 'items'
      ? cache[id] || data.items[id]
      : data.catalog[group][id]) || id;
  const saved = JSON.stringify({ ...fresh(), ...data.config }) === json;
  const sectionCounts: Partial<Record<SectionId, number>> = {
    identity: draft.goals.length + rootSlots.length + draft.commands.length,
    skills: draft.stats.length + draft.skills.length,
    equipment: draft.abilities.length + draft.items.length,
    traits: draft.add.length + draft.remove.length,
    rituals: Number(!!draft.recruit) + Number(!!draft.sacrifice),
  };
  const characters = new Map(data.characters.map((c) => [c.id, c]));
  function navigate(section: SectionId) {
    setTab(section);
    setSelectingSlot('');
    setShowPlayers(false);
  }
  function preview() {
    navigate('review');
    act('preview', { json, bindings: bindingJson });
  }
  function removeSlot(slot: TargetSlot) {
    const field = `${slot.kind}Slots` as const;
    const count = draft[field];
    const next = { ...bindings };
    for (let i = slot.index; i < count; i++) {
      const key = slotKey(slot.kind, i);
      const following = bindings[slotKey(slot.kind, i + 1)];
      if (following) next[key] = following;
      else delete next[key];
    }
    delete next[slotKey(slot.kind, count)];
    setSelectingSlot('');
    setBindings(next);
    patch({ [field]: count - 1 });
  }

  function targetRow(slot: TargetSlot, removable = false) {
    const selected = characters.get(bindings[slot.id]);
    const choosing = selectingSlot === slot.id;
    const query = characterQuery.trim().toLowerCase();
    const occupied = choosing
      ? new Set(
          [...rootSlots, ...templateSlots]
            .filter((s) => s.kind === slot.kind && s.id !== slot.id)
            .map((s) => bindings[s.id]),
        )
      : undefined;
    const valid =
      selected &&
      selected.id !== data.recipientId &&
      (slot.kind !== 'kill' || !selected.dead);
    const choices = choosing
      ? data.characters.filter(
          (c) =>
            c.id !== data.recipientId &&
            !occupied?.has(c.id) &&
            (slot.kind !== 'kill' || !c.dead) &&
            ((c.name + ' ' + c.key).toLowerCase().includes(query) ||
              matchesPinyin(c.name, query)), // 自定义修改：保留目标资格限制并匹配角色名拼音
        )
      : [];
    return (
      <Box key={slot.id} mb={1}>
        {slot.source && '「' + slot.source + '」 · '}
        {targetNames[slot.kind]}目标 {slot.index}{' '}
        <Button
          onClick={() => {
            setSelectingSlot(choosing ? '' : slot.id);
            setCharacterQuery('');
          }}
        >
          {valid
            ? selected.name + '（' + selected.key + '）'
            : bindings[slot.id]
              ? '目标已失效 · 重选'
              : '选择角色'}
        </Button>
        {removable && (
          <Button
            icon="times"
            tooltip="移除此目标"
            onClick={() => removeSlot(slot)}
          />
        )}
        {choosing && (
          <Box mt={0.5}>
            <Input
              fluid
              placeholder="输入角色名或 ckey"
              value={characterQuery}
              onChange={setCharacterQuery}
            />
            <div className="aw-characters">
              {choices.map((c) => (
                <button
                  type="button"
                  key={c.id}
                  onClick={() => {
                    setBindings({ ...bindings, [slot.id]: c.id });
                    setSelectingSlot('');
                  }}
                >
                  <strong>{c.name}</strong>
                  <small>
                    {c.key} · {c.dead ? '遗体' : c.online ? '在线' : '离线'}
                  </small>
                </button>
              ))}
              {!choices.length && '没有匹配的角色。'}
            </div>
          </Box>
        )}
      </Box>
    );
  }

  function quantities(
    title: string,
    group: Group,
    rows: Row[],
    change: (rows: Row[]) => void,
    min: number,
    max: number,
  ) {
    return (
      <Section
        title={title}
        buttons={
          <Button
            icon="plus"
            disabled={rows.length >= 60}
            onClick={() =>
              setPicker({
                title,
                group,
                skip: rows.map((r) => r.id),
                limit: 60 - rows.length,
                apply: (ids) =>
                  change([...rows, ...ids.map((id) => ({ id, n: 1 }))]),
              })
            }
          >
            添加
          </Button>
        }
      >
        {rows.map((row, i) => (
          <Stack key={row.id} align="center" mb={0.5}>
            <Stack.Item grow>
              <span title={row.id}>{lookup(group, row.id)}</span>
            </Stack.Item>
            <Stack.Item>
              <Amount
                min={min}
                max={max}
                value={row.n}
                change={(n) => change(replace(rows, i, { ...row, n }))}
              />
            </Stack.Item>
            <Stack.Item>
              <Button icon="times" onClick={() => change(omit(rows, i))} />
            </Stack.Item>
          </Stack>
        ))}
      </Section>
    );
  }

  function keys(
    title: string,
    group: Group,
    ids: string[],
    change: (ids: string[]) => void,
    unavailable: string[] = [],
  ) {
    return (
      <Section
        title={title}
        buttons={
          <Button
            icon="plus"
            disabled={ids.length >= 100}
            onClick={() =>
              setPicker({
                title,
                group,
                skip: [...ids, ...unavailable],
                limit: 100 - ids.length,
                apply: (added) => change([...ids, ...added]),
              })
            }
          >
            添加
          </Button>
        }
      >
        {ids.map((id, i) => (
          <Box key={id} mb={0.5}>
            <Button
              icon="times"
              tooltip="移除此项"
              onClick={() => change(omit(ids, i))}
            />
            {lookup(group, id)}
          </Box>
        ))}
      </Section>
    );
  }

  function editRite(i: number, fields: Partial<Rite>) {
    patch({ rites: replace(draft.rites, i, { ...draft.rites[i], ...fields }) });
  }

  const save = () => {
    const existing = data.presets[preset] || 0;
    if (existing && (confirm?.key !== preset || confirm?.json !== json)) {
      setConfirm({
        key: preset,
        json,
        revision: preset === data.loadedKey ? data.revision : existing,
      });
      return;
    }
    act('save', {
      key: preset,
      json,
      revision: existing ? confirm?.revision : 0,
    });
    setConfirm(undefined);
  };
  return (
    <div className="AntagonistWorkshop">
      <header className="aw-header">
        <div className="aw-emblem">
          <Icon name="user-secret" />
        </div>
        <div className="aw-header-title">
          <small>反派草稿</small>
          <h1>{draft.name.trim() || '未命名反派'}</h1>
        </div>
        <button
          type="button"
          className="aw-recipient"
          aria-expanded={showPlayers}
          onClick={() => setShowPlayers(!showPlayers)}
        >
          <Icon name={data.target ? 'user-lock' : 'user-plus'} />
          <span>
            <small>发放对象</small>
            <strong>{data.target || '选择在线角色'}</strong>
          </span>
          <Icon name={showPlayers ? 'chevron-up' : 'chevron-down'} />
        </button>
      </header>
      {showPlayers && (
        <section className="aw-player-search">
          <Input
            autoFocus
            fluid
            value={search}
            placeholder="按角色名或 ckey 搜索在线玩家"
            onChange={setSearch}
          />
          <div className="aw-characters">
            {players.map((p) => (
              <button
                type="button"
                key={p.ref}
                onClick={() => {
                  act('lock', p);
                  setShowPlayers(false);
                }}
              >
                <strong>{p.name}</strong>
                <small>{p.key}</small>
              </button>
            ))}
            {!players.length && <span>没有匹配的在线角色。</span>}
          </div>
        </section>
      )}
      <div className="aw-body">
        <nav className="aw-nav" aria-label="配置分区">
          {sections.map(({ id, icon, label }) => (
            <button
              type="button"
              id={'aw-nav-' + id}
              key={id}
              disabled={!!picker}
              aria-current={tab === id ? 'page' : undefined}
              onClick={() => navigate(id)}
            >
              <Icon name={icon} />
              <span>{label}</span>
              {!!sectionCounts[id] && <small>{sectionCounts[id]}</small>}
            </button>
          ))}
        </nav>
        {picker && (
          <CatalogPicker
            picker={picker}
            cancel={() => setPicker(undefined)}
            commit={(choices) => {
              if (picker.group === 'items')
                setCache((current) => ({ ...current, ...choices }));
              picker.apply(Object.keys(choices));
              setPicker(undefined);
            }}
          />
        )}
        <main
          key={tab}
          className="aw-content"
          aria-labelledby={'aw-nav-' + tab}
          hidden={!!picker}
        >
          {tab === 'identity' && (
            <>
              <Section title="反派名称">
                <Input
                  fluid
                  maxLength={64}
                  placeholder="输入玩家看到的反派名称"
                  value={draft.name}
                  onChange={(name) => patch({ name })}
                />
              </Section>
              <Section
                title="反派目标"
                buttons={
                  <Button
                    icon="plus"
                    disabled={draft.goals.length >= 30}
                    onClick={() => patch({ goals: [...draft.goals, ''] })}
                  >
                    添加目标
                  </Button>
                }
              >
                {draft.goals.map((goal, i) => (
                  <Stack key={i} mb={0.5}>
                    <Stack.Item>{i + 1}</Stack.Item>
                    <Stack.Item grow>
                      <Input
                        fluid
                        maxLength={512}
                        placeholder="输入本条目标"
                        value={goal}
                        onChange={(v) =>
                          patch({ goals: replace(draft.goals, i, v) })
                        }
                      />
                    </Stack.Item>
                    <Stack.Item>
                      <Button
                        icon="arrow-up"
                        tooltip="上移目标"
                        disabled={!i}
                        onClick={() => {
                          const goals = [...draft.goals];
                          [goals[i - 1], goals[i]] = [goals[i], goals[i - 1]];
                          patch({ goals });
                        }}
                      />
                      <Button
                        icon="times"
                        onClick={() => patch({ goals: omit(draft.goals, i) })}
                      />
                    </Stack.Item>
                  </Stack>
                ))}
              </Section>
              <Section
                title="阵营指定角色目标"
                buttons={targetKinds.map((kind) => (
                  <Button
                    key={kind}
                    icon="plus"
                    disabled={draft[`${kind}Slots`] >= 30}
                    onClick={() =>
                      patch({ [`${kind}Slots`]: draft[`${kind}Slots`] + 1 })
                    }
                  >
                    {targetNames[kind]}目标
                  </Button>
                ))}
              >
                {rootSlots.map((slot) => targetRow(slot, true))}
                <Box color="label">
                  保存预设时仅记录目标数量，加载后可重新指定角色。
                </Box>
              </Section>
              <Section
                title="剧情文本指令"
                buttons={
                  <Button
                    icon="plus"
                    disabled={draft.commands.length >= 30}
                    onClick={() =>
                      patch({
                        commands: [...draft.commands, { name: '', text: '' }],
                      })
                    }
                  >
                    添加指令
                  </Button>
                }
              >
                {draft.commands.map((cmd, i) => (
                  <Box key={i} mb={1}>
                    <Input
                      maxLength={64}
                      value={cmd.name}
                      placeholder="指令名"
                      onChange={(name) =>
                        patch({
                          commands: replace(draft.commands, i, {
                            ...cmd,
                            name,
                          }),
                        })
                      }
                    />
                    <Button
                      icon="times"
                      onClick={() =>
                        patch({ commands: omit(draft.commands, i) })
                      }
                    />
                    <TextArea
                      fluid
                      maxLength={1024}
                      value={cmd.text}
                      placeholder="玩家执行时看到的文本"
                      onChange={(text) =>
                        patch({
                          commands: replace(draft.commands, i, {
                            ...cmd,
                            text,
                          }),
                        })
                      }
                    />
                  </Box>
                ))}
              </Section>
            </>
          )}
          {tab === 'skills' && (
            <div className="aw-pair">
              {quantities(
                '属性修正',
                'stats',
                draft.stats,
                (stats) => patch({ stats }),
                -100,
                100,
              )}
              {quantities(
                '技能增加等级（最高 6 级）',
                'skills',
                draft.skills,
                (skills) => patch({ skills }),
                1,
                6,
              )}
            </div>
          )}
          {tab === 'equipment' && (
            <div className="aw-pair">
              {keys(
                '法术、神术与主动技能',
                'abilities',
                draft.abilities,
                (abilities) => patch({ abilities }),
              )}
              {quantities(
                '装备与数量',
                'items',
                draft.items,
                (items) => patch({ items }),
                1,
                50,
              )}
            </div>
          )}
          {tab === 'traits' && (
            <div className="aw-pair">
              {keys(
                '添加特性',
                'traits',
                draft.add,
                (add) => patch({ add }),
                draft.remove,
              )}
              {keys(
                '删除特性（移除当前来源）',
                'traits',
                draft.remove,
                (remove) => patch({ remove }),
                draft.add,
              )}
            </div>
          )}
          {tab === 'rituals' && (
            <>
              <Section title="招募成员">
                <Button.Checkbox
                  checked={!!draft.recruit}
                  onClick={() => patch({ recruit: draft.recruit ? 0 : 1 })}
                >
                  授予招募成员
                </Button.Checkbox>
                <Box my={1}>成员模板</Box>
                <Input
                  value={draft.member}
                  onChange={(member) => patch({ member })}
                  maxLength={64}
                  placeholder="可填写当前预设名以接力招募"
                />
                <Dropdown
                  options={Object.keys(data.presets)}
                  selected={draft.member || '选择模板'}
                  onSelected={(member) => patch({ member })}
                />
                <Box mt={1}>
                  阵营招募总名额{' '}
                  <Amount
                    min={0}
                    max={100}
                    value={draft.limit}
                    change={(limit) => patch({ limit })}
                  />
                </Box>
              </Section>
              <Section
                title="绘阵献祭"
                buttons={
                  <Button
                    icon="plus"
                    disabled={draft.rites.length >= 30}
                    onClick={() => {
                      setOpenRite(draft.rites.length);
                      patch({ rites: [...draft.rites, newRite()] });
                    }}
                  >
                    添加仪式
                  </Button>
                }
              >
                <Button.Checkbox
                  checked={!!draft.sacrifice}
                  onClick={() => patch({ sacrifice: draft.sacrifice ? 0 : 1 })}
                >
                  授予绘阵献祭
                </Button.Checkbox>
                {!!draft.sacrifice && (
                  <div className="aw-pattern">
                    <button
                      type="button"
                      className="aw-pattern-toggle"
                      aria-expanded={showPatterns}
                      onClick={() => setShowPatterns(!showPatterns)}
                    >
                      <img
                        src={
                          'data:image/png;base64,' +
                          data.catalog.patternIcons[draft.pattern]
                        }
                        alt=""
                      />
                      <span>
                        <small>法阵图案</small>
                        <strong>{data.catalog.patterns[draft.pattern]}</strong>
                      </span>
                      <Icon
                        name={showPatterns ? 'chevron-up' : 'chevron-down'}
                      />
                    </button>
                    {showPatterns && (
                      <div className="aw-patterns">
                        {Object.entries(data.catalog.patterns).map(
                          ([id, name]) => (
                            <button
                              type="button"
                              key={id}
                              aria-pressed={id === draft.pattern}
                              onClick={() => {
                                patch({ pattern: id });
                                setShowPatterns(false);
                              }}
                            >
                              <img
                                alt=""
                                src={
                                  'data:image/png;base64,' +
                                  data.catalog.patternIcons[id]
                                }
                              />
                              <span>{name}</span>
                            </button>
                          ),
                        )}
                      </div>
                    )}
                  </div>
                )}
                {draft.rites.map((rite, i) => (
                  <div className="aw-rite" key={i}>
                    <div className="aw-rite-head">
                      <button
                        type="button"
                        aria-expanded={openRite === i}
                        onClick={() => setOpenRite(openRite === i ? null : i)}
                      >
                        <Icon
                          name={
                            openRite === i ? 'chevron-down' : 'chevron-right'
                          }
                        />
                        <strong>{rite.name || '未命名仪式'}</strong>
                        <small>
                          {modes[rite.mode]} · {rite.count} 次
                        </small>
                      </button>
                      <Button
                        icon="times"
                        tooltip="移除仪式"
                        onClick={() => {
                          patch({ rites: omit(draft.rites, i) });
                          if (openRite !== null && openRite >= i)
                            setOpenRite(openRite === i ? null : openRite - 1);
                        }}
                      />
                    </div>
                    {openRite === i && (
                      <div className="aw-rite-body">
                        <Input
                          maxLength={64}
                          placeholder="仪式名称"
                          value={rite.name}
                          onChange={(name) => editRite(i, { name })}
                        />
                        <Dropdown
                          options={Object.values(modes)}
                          selected={modes[rite.mode]}
                          onSelected={(label) =>
                            editRite(i, {
                              mode: Object.keys(modes).find(
                                (k) => modes[k] === label,
                              )!,
                            })
                          }
                        />
                        <Box my={1}>
                          完成次数{' '}
                          <Amount
                            min={1}
                            max={999}
                            value={rite.count}
                            change={(count) => editRite(i, { count })}
                          />
                        </Box>
                        {rite.mode === 'item' &&
                          quantities(
                            '祭品',
                            'items',
                            rite.offerings,
                            (offerings) => editRite(i, { offerings }),
                            1,
                            100,
                          )}
                        {quantities(
                          '主持者物品奖励',
                          'items',
                          rite.rewards,
                          (rewards) => editRite(i, { rewards }),
                          1,
                          50,
                        )}
                        {keys(
                          '主持者能力奖励',
                          'abilities',
                          rite.abilities,
                          (abilities) => editRite(i, { abilities }),
                        )}
                        {quantities(
                          '主持者属性奖励（每次修正）',
                          'stats',
                          rite.stats,
                          (stats) => editRite(i, { stats }),
                          -100,
                          100,
                        )}
                        {keys(
                          '主持者特性奖励',
                          'traits',
                          rite.traits,
                          (traits) => editRite(i, { traits }),
                        )}
                        {/* 自定义修改：复用目录选择器配置每条仪式的属性和特性奖励。 */}
                      </div>
                    )}
                  </div>
                ))}
              </Section>
            </>
          )}
          {tab === 'presets' && (
            <>
              <Section title="加载共享预设">
                <Dropdown
                  options={Object.keys(data.presets)}
                  selected={loadPreset}
                  placeholder="选择已保存的预设"
                  onSelected={setLoadPreset}
                />
                <Button
                  disabled={!data.presets[loadPreset]}
                  onClick={() => act('load', { key: loadPreset })}
                >
                  加载到草稿
                </Button>
              </Section>
              <Section title="保存当前草稿">
                <Box>
                  <Input
                    value={preset}
                    maxLength={64}
                    placeholder="预设名"
                    onChange={setPreset}
                  />
                  <Button icon="save" disabled={!preset.trim()} onClick={save}>
                    {confirm?.key === preset && confirm.json === json
                      ? '确认覆盖预设'
                      : '保存草稿为预设'}
                  </Button>
                </Box>
              </Section>
            </>
          )}
          {tab === 'review' && (
            <>
              {rootSlots.length + templateSlots.length > 0 && (
                <Section title="本轮指定角色">
                  {[...rootSlots, ...templateSlots].map((slot) =>
                    targetRow(slot),
                  )}
                </Section>
              )}
              <Section title="发放预览">
                {draft.goals.length > 0 && (
                  <ol className="aw-goals">
                    {draft.goals.map((g, i) => (
                      <li key={i}>{g}</li>
                    ))}
                  </ol>
                )}
                {previewCurrent ? (
                  data.preview?.length ? (
                    <ul className="aw-preview">
                      {data.preview.map((n, i) => (
                        <li key={i}>{n}</li>
                      ))}
                    </ul>
                  ) : (
                    <Box color="good">预览已通过，可以生成反派。</Box>
                  )
                ) : (
                  <Box color="label">
                    {!data.target
                      ? '先选择发放对象，即可预览该角色的实际变更。'
                      : data.previewJson
                        ? '草稿或角色绑定已更改，请重新预览。'
                        : '点击下方「预览发放」核对实际变更。'}
                  </Box>
                )}
              </Section>
            </>
          )}
        </main>
      </div>
      {data.notice && data.notice !== '请核对预览后生成。' && (
        <div className="aw-notice" role="status">
          {data.notice}
        </div>
      )}
      {!picker && (
        <footer className="aw-actions">
          <span className="aw-action-note">
            <Icon name={saved && data.loadedKey ? 'book' : 'pen'} />{' '}
            {data.loadedKey || '本地草稿'}
            {!saved && ' · 未保存'}
          </span>
          <Button icon="eye" disabled={!data.target} onClick={preview}>
            预览发放
          </Button>
          <Button
            icon="user-check"
            color="good"
            disabled={!data.target || !previewCurrent || tab !== 'review'}
            tooltip={
              !data.target
                ? '请先选择在线角色'
                : !previewCurrent || tab !== 'review'
                  ? '请先核对发放预览'
                  : undefined
            }
            onClick={() =>
              act('generate', {
                json,
                bindings: bindingJson,
                ticket: data.ticket,
              })
            }
          >
            生成反派
          </Button>
        </footer>
      )}
    </div>
  );
}
