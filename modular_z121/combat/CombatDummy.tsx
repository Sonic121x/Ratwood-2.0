import { useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Icon,
  NumberInput,
  ProgressBar,
  Section,
  Stack,
  Tabs,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../../tgui/packages/tgui/backend';
import { Window } from '../../tgui/packages/tgui/layouts';

type Catalog = Record<string, string>;
type Difficulty = {
  name: string;
  title: string;
  description: string;
  interval: number;
  tactics: string;
};
type Report = {
  title: string;
  outcome: string;
  duration: string;
  score: number | null;
  grade: string;
  note: string;
  recovery?: string[];
  mirrorDifferences?: string[];
  habits?: string[];
  sections: {
    title: string;
    points: number | null;
    maxPoints: number;
    summary: string;
    details: string[];
  }[];
  tips: {
    title: string;
    evidence: string;
    practice: string;
    goal: string;
  }[];
};

type Data = {
  intro: string[];
  preparationSeconds: number;
  difficulties: Record<string, Difficulty>;
  difficulty: string;
  presets: Catalog;
  styles: Record<string, { description: string; armor: string }>;
  tiers: Record<string, { name: string; skill: number }>;
  tier: string | null;
  customized: BooleanLike;
  legendaryTraits: string[];
  speciesList: Catalog;
  statNames: Catalog;
  skillList: { id: string; name: string; group: string }[];
  traitList: { id: string; name: string; desc: string }[];
  slots: Catalog;
  options: Record<string, Catalog>;
  preset: string;
  hasMirror: BooleanLike;
  mirror?: {
    species: string;
    size: string;
    hand: string;
    slots: Catalog;
    notes: string[];
  } | null;
  species: string;
  stats: Record<string, number>;
  skills: Record<string, number>;
  traits: string[];
  equipment: Catalog;
  labels: Catalog;
  lethal: BooleanLike;
  busy: BooleanLike;
  materialCount: number;
  notice?: string;
  recap?: Report | null;
};

const accent = '#a9deff';
const violet = '#dcbdff';
const tierColors: Catalog = {
  novice: '#90e5b6',
  skilled: '#90cdff',
  elite: violet,
  legendary: '#ffda82',
};
const difficultyColors: Catalog = {
  beginner: '#90e5b6',
  normal: '#90cdff',
  advanced: '#ffb66b',
  master: '#ff9189',
};
const tabs = ['属性与技能', '战斗特性', '装备', '上场复盘'];
const grid = {
  display: 'grid',
  gridTemplateColumns: 'repeat(auto-fit, minmax(17em, 1fr))',
  gap: '0.8em',
};

export function CombatDummy() {
  const { data, act } = useBackend<Data>();
  const [tab, setTab] = useState(data.recap ? '上场复盘' : '属性与技能');
  function selectOpponent(action: 'mirror' | 'preset' | 'tier', id?: string) {
    act(action, id ? { id } : undefined);
    if (tab === '上场复盘') setTab('属性与技能');
  }
  return (
    <Window
      title="战斗人偶"
      theme="azure_lane"
      width={940}
      height={710}
      fitWorkArea
    >
      <Window.Content scrollable overflowX="auto">
        <Stack vertical fill minHeight="34em" minWidth="44em">
          <Stack.Item shrink={0}>
            <Box
              px={2}
              py={1}
              lineHeight="1.55"
              style={{
                background: 'linear-gradient(100deg, #203b52, #16202e)',
                borderLeft: '3px solid #77bde7',
              }}
            >
              <Stack align="center">
                <Stack.Item grow minWidth={0}>
                  <Box bold color={accent} fontSize="1.15em">
                    <Icon name="shield-halved" mr={1} />
                    {data.intro[1]}
                  </Box>
                  <Box>{data.intro[0]}</Box>
                  <Box>{data.intro[2]}</Box>
                  <Box italic color="#cbb799">
                    {data.intro[3]}
                  </Box>
                </Stack.Item>
                <Stack.Divider />
                <Stack.Item shrink={0} pl={1} textAlign="center">
                  <Button
                    fluid
                    icon="box-open"
                    color="bad"
                    lineHeight="2.3em"
                    disabled={data.busy}
                    tooltip="点击立即拆除，原料会留在原地。"
                    onClick={() => act('dismantle')}
                  >
                    {data.materialCount === 4
                      ? '拆除人偶（全额返料）'
                      : '拆除人偶'}
                  </Button>
                  <Box mt={0.5} color="#efc8b1" fontSize="0.93em">
                    {data.materialCount === 4
                      ? '灵辉 ×1、钢锭 ×2、小原木 ×1'
                      : data.materialCount
                        ? `仅返还现有的 ${data.materialCount} 件材料`
                        : '此人偶没有可返还的材料'}
                  </Box>
                </Stack.Item>
              </Stack>
            </Box>
          </Stack.Item>
          <Stack.Item grow minHeight={0}>
            <Stack fill>
              <Stack.Item width="20em" shrink={0}>
                <Section
                  fill
                  scrollable
                  title={
                    (data.mirror ? '镜像挑战' : '近战流派') +
                    (data.customized ? ' · 已修改' : '')
                  }
                  buttons={
                    <Button.Confirm
                      icon="undo"
                      disabled={data.busy}
                      tooltip={
                        data.mirror
                          ? '还原上次复制的镜像'
                          : '还原当前流派和实力的默认配置'
                      }
                      confirmContent={data.mirror ? '还原快照？' : '确认重置？'}
                      onClick={() => act('reset')}
                    >
                      重置
                    </Button.Confirm>
                  }
                >
                  <Box mb={1} backgroundColor="#302645" p={0.6}>
                    <Button
                      fluid
                      lineHeight="2em"
                      icon={data.mirror ? 'check' : 'clone'}
                      textColor={data.mirror ? '#221632' : violet}
                      backgroundColor={data.mirror ? violet : '#503a70'}
                      disabled={data.busy}
                      tooltip={
                        data.hasMirror
                          ? '继续编辑保存的镜像'
                          : '复制当前角色的战斗数据和装备'
                      }
                      onClick={() => selectOpponent('mirror')}
                    >
                      镜像 · 战胜自己
                    </Button>
                    {!!data.mirror && (
                      <Box mt={0.5} lineHeight="1.45">
                        <Box bold color={violet}>
                          {data.mirror.species} · {data.mirror.size}
                        </Box>
                        <Box mb={0.5}>上次复制时主手为{data.mirror.hand}，未手调的项目随开战更新。</Box>
                        <Button.Confirm
                          icon="rotate"
                          fluid
                          disabled={data.busy}
                          confirmContent="覆盖已保存的镜像？"
                          onClick={() => act('recopy')}
                        >
                          重新复制
                        </Button.Confirm>
                        {!!data.mirror.notes.length && (
                          <Button
                            mt={0.5}
                            fluid
                            icon="circle-info"
                            textColor="#ffd199"
                            onClick={() => setTab('装备')}
                          >
                            查看镜像说明（{data.mirror.notes.length}）
                          </Button>
                        )}
                      </Box>
                    )}
                  </Box>
                  <Box
                    style={{
                      display: 'grid',
                      gridTemplateColumns: '1fr 1fr',
                      gap: '0.4em',
                    }}
                  >
                    {Object.entries(data.presets).map(([id, name]) => {
                      const style = data.styles[id];
                      const selected = !data.mirror && id === data.preset;
                      return (
                        <Button
                          key={id}
                          fluid
                          textAlign="center"
                          lineHeight="2em"
                          selected={selected}
                          icon={selected ? 'check' : undefined}
                          disabled={data.busy}
                          tooltip={`${style.armor} · ${style.description}`}
                          onClick={() => selectOpponent('preset', id)}
                        >
                          {name}
                        </Button>
                      );
                    })}
                  </Box>
                  {!data.mirror && (
                    <TierSelector onSelect={(id) => selectOpponent('tier', id)} />
                  )}
                  <Box mt={1} bold color={accent}>
                    {data.mirror?.species ?? data.speciesList[data.species]}
                  </Box>
                  {['-1', '-2'].map((id) => (
                    <Box key={id}>
                      {data.slots[id]}　{data.labels[id] || '空手'}
                    </Box>
                  ))}
                  <Box color="#a7bad1">
                    特性 {data.traits.length} 项　装备{' '}
                    {Object.keys(data.equipment).length} 件
                  </Box>
                  <Box mt={1} color="#a7bad1" fontSize="0.93em">
                    镜像与流派配置分开保存。更换流派或实力会套用新配置，保留 AI 难度和对练模式。
                  </Box>
                </Section>
              </Stack.Item>
              <Stack.Item grow minWidth={0}>
                <Stack fill vertical>
                  <Stack.Item>
                    <Tabs fluid>
                      {tabs.map((name) => (
                        <Tabs.Tab
                          key={name}
                          selected={tab === name}
                          onClick={() => setTab(name)}
                        >
                          {name}
                        </Tabs.Tab>
                      ))}
                    </Tabs>
                  </Stack.Item>
                  <Stack.Item grow minHeight={0}>
                    {tab === '属性与技能' && <Levels />}
                    {tab === '战斗特性' && <Traits />}
                    {tab === '装备' && <Equipment />}
                    {tab === '上场复盘' && <Recap />}
                  </Stack.Item>
                </Stack>
              </Stack.Item>
            </Stack>
          </Stack.Item>
          <Stack.Item shrink={0}>
            <Challenge />
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
}

function TierSelector({ onSelect }: { onSelect: (id: string) => void }) {
  const { data } = useBackend<Data>();
  const style = data.styles[data.preset];
  if (!data.tier || !style) return null;
  const tier = data.tiers[data.tier];
  return (
    <Box mt={0.75} lineHeight="1.5">
      <Box color="#c3d8ef">
        {style.armor} · {style.description}
      </Box>
      <Stack mt={1} mb={0.5} align="center">
        <Stack.Item grow bold color={accent}>
          角色实力
        </Stack.Item>
        <Stack.Item color={tierColors[data.tier]}>
          默认主武器技能 {tier.skill} 级
        </Stack.Item>
      </Stack>
      <Stack>
        {Object.entries(data.tiers).map(([id, level]) => {
          const selected = id === data.tier;
          return (
            <Stack.Item key={id} grow basis={0}>
              <Button
                fluid
                textAlign="center"
                selected={selected}
                disabled={data.busy}
                textColor={selected ? '#102132' : tierColors[id]}
                backgroundColor={selected ? tierColors[id] : undefined}
                tooltip={`${level.name} · 默认主武器技能 ${level.skill} 级`}
                onClick={() => onSelect(id)}
              >
                {level.name}
              </Button>
            </Stack.Item>
          );
        })}
      </Stack>
      {data.tier === 'legendary' && (
        <Box mt={0.75} p={0.75} backgroundColor="#392f21">
          <Box bold color={tierColors.legendary}>
            <Icon name="crown" mr={0.75} />
            传奇级战士
          </Box>
          <Box>
            默认拥有传奇级武器技艺、优秀的身体素质与完整的流派装备。
          </Box>
          <Box color={tierColors.legendary}>
            {data.legendaryTraits.length
              ? `已启用 · ${data.legendaryTraits.join(' · ')}`
              : '传奇核心特性已全部关闭'}
          </Box>
        </Box>
      )}
    </Box>
  );
}

function Level({ id, name, stat }: { id: string; name: string; stat?: boolean }) {
  const { data, act } = useBackend<Data>();
  const min = stat ? 1 : 0;
  const max = stat ? 20 : 6;
  const level = (stat ? data.stats[id] : data.skills[id]) ?? min;
  const setLevel = (value: number) => act(stat ? 'stat' : 'skill', { id, value });
  return (
    <Stack align="center" mb={0.6}>
      <Stack.Item grow>{name}</Stack.Item>
      <Stack.Item>
        <Button
          icon="minus"
          disabled={data.busy || level <= min}
          onClick={() => setLevel(level - 1)}
        />
        <NumberInput
          width="3.6em"
          disabled={!!data.busy}
          minValue={min}
          maxValue={max}
          step={1}
          value={level}
          onChange={setLevel}
        />
        <Button
          ml={0.5}
          icon="plus"
          disabled={data.busy || level >= max}
          onClick={() => setLevel(level + 1)}
        />
      </Stack.Item>
    </Stack>
  );
}

function Levels() {
  const { data } = useBackend<Data>();
  const groups = [...new Set(data.skillList.map((skill) => skill.group))];
  return (
    <Section fill scrollable>
      {!!data.mirror && (
        <Box mb={1.5} p={1} backgroundColor="#302645" lineHeight="1.5">
          战斗人偶会复制你的装备、属性、技能和特性。无法生成同族人偶时，改用人类身体。
          <Box italic color={violet}>
            「如果连昨日的自己都无法战胜，又谈何成为传奇？」
          </Box>
          <Box color="#c5bddc">
            镜像满耐力、满精力出战。增益和减益按剩余时间生效，不复制伤势、身份和权限。更换角色或断线后清除镜像。
          </Box>
        </Box>
      )}
      <Box style={grid}>
        <Box>
          <Box color={accent} bold mb={1}>
            {data.mirror ? '基础属性' : '开场属性'} · 1–20
          </Box>
          {Object.entries(data.statNames).map(([id, name]) => (
            <Level key={id} stat id={id} name={name} />
          ))}
          <Box mt={1} color="#a7bad1">
            {data.mirror
              ? '手调范围为 1–20。未手调的属性保留实际值，另计装备和临时效果。'
              : '属性按穿戴装备后的数值设置。'}
            技能按基础等级设置，最高可达传奇。
          </Box>
        </Box>
        {(data.mirror ? groups : [null]).map((group) => (
          <Box key={group ?? 'base'}>
            <Box color={accent} bold mb={1}>
              {group ?? '基础技能'} · 0–6
            </Box>
            {data.skillList
              .filter((skill) => group === null || skill.group === group)
              .map(({ id, name }) => (
                <Level key={id} id={id} name={name} />
              ))}
          </Box>
        ))}
      </Box>
    </Section>
  );
}

function Traits() {
  const { data, act } = useBackend<Data>();
  return (
    <Section fill scrollable>
      {!!data.mirror && (
        <Box mb={1.5} color={violet}>
          这里列出可手动调整的特性。其余特性自动复制，可在镜像说明中查看。
        </Box>
      )}
      <Box style={grid}>
        {data.traitList.map(({ id, name, desc }) => {
          const enabled = data.traits.includes(id);
          return (
            <Box key={id}>
              <Button
                fluid
                icon={enabled ? 'check-square' : 'square'}
                selected={enabled}
                disabled={data.busy}
                onClick={() => act('trait', { id })}
              >
                {name}
              </Button>
              <Box mt={0.5} lineHeight="1.5">
                {desc}
              </Box>
            </Box>
          );
        })}
      </Box>
    </Section>
  );
}

function Equipment() {
  const { data, act } = useBackend<Data>();
  const names = { ...data.slots, ...data.mirror?.slots };
  const slots = [
    '-1',
    '-2',
    ...Object.keys(names).filter((id) => Number(id) > 0),
  ];
  return (
    <Section fill scrollable>
      <Box mb={1} color={accent}>
        双手留空可练徒手。副手空闲时，AI 会在开战后选择有利的双手握法。双手必需的武器请留空另一只手。
      </Box>
      {!!data.mirror && (
        <Box mb={1.5} p={1} backgroundColor="#302645" lineHeight="1.5">
          <Box color={violet}>
            开战时同步装备、属性、技能和特性。手调项目和主动留空的槽位保留，重置后恢复同步。读取失败时只补齐缺失项。容器内容和液体不复制。人偶使用近战 AI，无法主动施法或射击。特殊效果的差异会在开战时提示。
          </Box>
          {data.mirror.notes.map((line, index) => (
            <Box key={index} color="#ffd199">{line}</Box>
          ))}
        </Box>
      )}
      <Box style={grid}>
        {slots.map((id) => {
          const empty = Number(id) < 0 ? '空手' : '未穿戴';
          return (
            <Stack key={id} align="center">
              <Stack.Item width="4em">{names[id]}</Stack.Item>
              <Stack.Item grow minWidth={0}>
                <Dropdown
                  fluid
                  width="100%"
                  menuWidth="18em"
                  selected={data.equipment[id] || ''}
                  displayText={
                    data.equipment[id] === 'mirror'
                      ? '镜像 · ' + data.labels[id]
                      : data.labels[id] || empty
                  }
                  disabled={!!data.busy || (!data.options[id] && !data.equipment[id])}
                  options={[
                    { value: '', displayText: empty },
                    ...Object.entries(data.options[id] ?? {}).map(
                      ([value, displayText]) => ({ value, displayText }),
                    ),
                  ]}
                  onSelected={(value) =>
                    act('equip', { id, value: value || null })
                  }
                />
              </Stack.Item>
            </Stack>
          );
        })}
      </Box>
    </Section>
  );
}

function Recap() {
  const { data } = useBackend<Data>();
  const report = data.recap;
  if (!report) {
    return (
      <Section fill title="战斗人偶 · 对练评价">
        本次连接还没有完成过对练。
      </Section>
    );
  }
  return (
    <Section fill scrollable>
      <Box lineHeight="1.5" style={{ overflowWrap: 'anywhere' }}>
        <Stack align="center" backgroundColor="#20384e" p={1.5}>
          <Stack.Item shrink={0} textAlign="center" px={1.5}>
            {report.score === null ? (
              <Box bold color={accent}>未评分</Box>
            ) : (
              <>
                <Box inline bold fontSize="1.9em" color={accent} lineHeight="1.1">
                  {report.score}
                </Box>
                {' / 100'}
                <Box bold color="#f0ce94">{report.grade}</Box>
              </>
            )}
          </Stack.Item>
          <Stack.Divider />
          <Stack.Item grow minWidth={0} ml={1}>
            <Box color="#b7d1e7">{report.title}</Box>
            <Box bold>{report.outcome}</Box>
          </Stack.Item>
          <Stack.Item shrink={0}>
            <Icon name="clock" mr={0.75} />
            {report.duration}
          </Stack.Item>
        </Stack>
        {!!report.recovery?.length && (
          <Box my={1} px={1.5} py={1} backgroundColor="#163637">
            <Box bold color="#a5e8da">
              <Icon name="heart-pulse" mr={0.75} />
              {report.recovery[0]}
            </Box>
            {report.recovery.slice(1).map((line, index) => (
              <Box key={index} mt={0.25}>{line}</Box>
            ))}
          </Box>
        )}
        {!!report.mirrorDifferences?.length && (
          <Box my={1} px={1.5} py={1} backgroundColor="#302645">
            <Box bold color={violet}>镜像开场差异</Box>
            {report.mirrorDifferences.map((line, index) => (
              <Box key={index} mt={0.25}>{line}</Box>
            ))}
          </Box>
        )}
        {!!report.note && <Box my={1} color="#aac0da">{report.note}</Box>}
        {!!report.sections.length && <ScoreBreakdown sections={report.sections} />}
        {!!report.habits?.length && (
          <Box mt={1.5} p={1.5} backgroundColor="#302645">
            <Box bold color={violet} mb={0.5}>
              <Icon name="crosshairs" mr={0.75} />
              攻击习惯分析
            </Box>
            {report.habits.map((line, index) => (
              <Box key={index} mt={0.25}>{line}</Box>
            ))}
          </Box>
        )}
        {!!report.tips.length && (
          <Box mt={1.5} style={grid}>
            {report.tips.map((tip, index) => (
              <Box key={tip.title} p={1.5} backgroundColor="#19293b">
                <Box bold color="#f0ce94">
                  <Icon name="bullseye" mr={0.75} />
                  建议 {index + 1} · {tip.title}
                </Box>
                <Box my={0.75} color="#b4c9de">{tip.evidence}</Box>
                <Box>
                  <Box inline bold mr={1} color={accent}>练法</Box>
                  {tip.practice}
                </Box>
                <Box mt={0.75}>
                  <Box inline bold mr={1} color={accent}>目标</Box>
                  {tip.goal}
                </Box>
              </Box>
            ))}
          </Box>
        )}
      </Box>
    </Section>
  );
}

function ScoreBreakdown({ sections }: Pick<Report, 'sections'>) {
  const [expanded, setExpanded] = useState<string | null>(null);
  const selected = sections.find((item) => item.title === expanded);
  return (
    <Box mt={1}>
      <Stack>
        {sections.map(({ title, points, maxPoints, summary, details }) => (
          <Stack.Item key={title} grow basis={0} minWidth={0}>
            <Button
              fluid
              selected={expanded === title}
              disabled={!details.length}
              tooltip={details.length ? '展开或收起' + title + '明细' : undefined}
              style={{ whiteSpace: 'normal' }}
              onClick={() => setExpanded(expanded === title ? null : title)}
            >
              <Stack align="center" py={0.5}>
                <Stack.Item grow bold>{title}</Stack.Item>
                <Stack.Item>
                  {points === null ? '未计分' : points + ' / ' + maxPoints}
                </Stack.Item>
                {!!details.length && (
                  <Icon name={expanded === title ? 'chevron-up' : 'chevron-down'} />
                )}
              </Stack>
            </Button>
            {points !== null && (
              <ProgressBar
                empty
                minHeight="0.25em"
                color="#80bfec"
                style={{ display: 'block', border: 0 }}
                value={points}
                maxValue={maxPoints}
              />
            )}
            <Box mt={0.5}>{summary}</Box>
          </Stack.Item>
        ))}
      </Stack>
      {selected && (
        <Box mt={1} px={1.5} py={1} backgroundColor="#20384e">
          {selected.details.map((line) => (
            <Box key={line} my={0.5}>{line}</Box>
          ))}
        </Box>
      )}
    </Box>
  );
}

function DifficultySelector() {
  const { data, act } = useBackend<Data>();
  const current = data.difficulties[data.difficulty];
  const color = difficultyColors[data.difficulty];
  return (
    <Box mb={1} px={1.5} py={1} backgroundColor="#19293b" lineHeight="1.45">
      <Stack align="center" wrap="wrap" mb={0.5}>
        <Stack.Item bold color={accent} mr={1}>
          AI 作战难度
        </Stack.Item>
        {Object.entries(data.difficulties).map(([id, level]) => {
          const selected = data.difficulty === id;
          return (
            <Stack.Item key={id}>
              <Button
                selected={selected}
                disabled={data.busy}
                icon={selected ? 'check-circle' : 'circle'}
                textColor={selected ? '#102132' : difficultyColors[id]}
                backgroundColor={selected ? difficultyColors[id] : undefined}
                onClick={() => act('difficulty', { id })}
              >
                {level.name}
                {id === 'normal' && '（默认）'}
              </Button>
            </Stack.Item>
          );
        })}
        {current && (
          <Stack.Item grow basis="12em" textAlign="right" bold color={color}>
            <Icon name="clock" mr={0.75} />
            {current.interval
              ? `最短出手间隔 ${current.interval} 秒`
              : '原生出手速度'}
          </Stack.Item>
        )}
      </Stack>
      {current && (
        <>
          <Box>
            <Box inline bold color={color} mr={1}>
              {current.title}
            </Box>
            {current.description}
          </Box>
          <Box color="#b4c9de">{current.tactics}</Box>
        </>
      )}
    </Box>
  );
}

function Challenge() {
  const { data, act } = useBackend<Data>();
  const lethal = !!data.lethal;
  return (
    <Section>
      <DifficultySelector />
      {!!data.notice && (
        <Box color="average" mb={1}>
          {data.notice}
        </Box>
      )}
      <Stack align="center">
        <Stack.Item>
          <Button
            icon="hand"
            selected={!lethal}
            disabled={data.busy}
            onClick={() => act('mode', { lethal: 0 })}
          >
            安全对练
          </Button>
          <Button
            icon="skull"
            selected={lethal}
            disabled={data.busy}
            onClick={() => act('mode', { lethal: 1 })}
          >
            真实厮杀
          </Button>
        </Stack.Item>
        <Stack.Item grow bold color={lethal ? '#ffa49b' : accent}>
          {lethal
            ? '昏迷、入睡或濒死后，人偶仍会攻击你，可能致死。'
            : '对练中可能断肢或死亡。关闭战斗模式可叫停，换层会中止对练。'}
        </Stack.Item>
        <Stack.Item>
          <Button
            icon="play"
            color={lethal ? 'bad' : 'good'}
            lineHeight="2.3em"
            disabled={data.busy}
            onClick={() => act('start')}
          >
            {data.busy ? '人偶忙碌中' : data.recap ? '再次挑战' : '开始挑战'}
          </Button>
        </Stack.Item>
      </Stack>
      {lethal ? (
        <Box color="#ffa49b" mt={0.5}>
          <Icon name="triangle-exclamation" mr={1} />
          关闭战斗模式无法叫停，换层判弃战。伤势、残疾、装备磨损和物资消耗均不会恢复。
        </Box>
      ) : (
        <Box lineHeight="1.5" mt={0.5}>
          <Box color="#a5e8da">
            <Icon name="heart-pulse" mr={1} />
            人偶的攻击会正常造成重创、断肢和死亡。结算时将尝试接回原肢体和器官，复活因对练死亡的挑战者。身体被毁或原部件丢失可能无法恢复。
          </Box>
          <Box>
            战后仅恢复本场人偶造成的伤势。旧伤、耐力和精力消耗、装备磨损及物资消耗均保留。
          </Box>
          <Box color="#ffbc96">
            <Icon name="triangle-exclamation" mr={1} />
            外来攻击和环境伤害不会中止对练。外伤保留，因外伤死亡不会复活。
          </Box>
        </Box>
      )}
      <Box color="#a7bad1">
        对手在建筑旁就位，{data.preparationSeconds} 秒后开战。开战时须在人偶视野内，开战后同层不限距离。对练期间不获得战斗或运动技能经验，无战利品。
      </Box>
    </Section>
  );
}
