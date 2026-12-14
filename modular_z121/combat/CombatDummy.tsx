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
type Report = {
  title: string;
  outcome: string;
  duration: string;
  score: number | null;
  grade: string;
  note: string;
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
  presets: Catalog;
  speciesList: Catalog;
  statNames: Catalog;
  skillList: { id: string; name: string }[];
  traitList: { id: string; name: string; desc: string }[];
  slots: Catalog;
  options: Record<string, Catalog>;
  preset: string;
  species: string;
  stats: Record<string, number>;
  skills: Record<string, number>;
  traits: string[];
  equipment: Catalog;
  labels: Catalog;
  lethal: BooleanLike;
  busy: BooleanLike;
  notice?: string;
  recap?: Report | null;
};

const accent = '#a9deff';
const tabs = ['属性与技能', '战斗特性', '装备', '上场复盘'];
const grid = {
  display: 'grid',
  gridTemplateColumns: 'repeat(auto-fit, minmax(17em, 1fr))',
  gap: '0.8em',
};

export function CombatDummy() {
  const { data, act } = useBackend<Data>();
  const [tab, setTab] = useState(data.recap ? '上场复盘' : '属性与技能');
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
              <Box bold color={accent} fontSize="1.15em">
                <Icon name="shield-halved" mr={1} />
                {data.intro[1]}
              </Box>
              <Box>{data.intro[0]}</Box>
              <Box>{data.intro[2]}</Box>
              <Box italic color="#cbb799">
                {data.intro[3]}
              </Box>
            </Box>
          </Stack.Item>
          <Stack.Item grow minHeight={0}>
            <Stack fill>
              <Stack.Item width="16em" shrink={0}>
                <Section
                  fill
                  scrollable
                  title="野怪预设"
                  buttons={
                    <Button.Confirm
                      icon="undo"
                      disabled={data.busy}
                      confirmContent="确认重置？"
                      onClick={() => act('reset')}
                    >
                      重置
                    </Button.Confirm>
                  }
                >
                  {Object.entries(data.presets).map(([id, name]) => (
                    <Box key={id} mb={0.75}>
                      <Button
                        fluid
                        lineHeight="2em"
                        selected={id === data.preset}
                        icon={id === data.preset ? 'check' : 'chess-pawn'}
                        disabled={data.busy}
                        onClick={() => {
                          act('preset', { id });
                          if (tab === '上场复盘') setTab('属性与技能');
                        }}
                      >
                        {name}
                      </Button>
                    </Box>
                  ))}
                  <Box color="#a7bad1" fontSize="0.93em">
                    套用预设会覆盖当前调整。
                  </Box>
                  <Box mt={1.5} bold color={accent}>
                    {data.speciesList[data.species]}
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
  return (
    <Section fill scrollable>
      <Box style={grid}>
        <Box>
          <Box color={accent} bold mb={1}>
            开场属性 · 1–20
          </Box>
          {Object.entries(data.statNames).map(([id, name]) => (
            <Level key={id} stat id={id} name={name} />
          ))}
          <Box mt={1} color="#a7bad1">
            属性按穿戴装备后的数值设置。技能按基础等级设置，最高可达传奇。
          </Box>
        </Box>
        <Box>
          <Box color={accent} bold mb={1}>
            基础技能 · 0–6
          </Box>
          {data.skillList.map(({ id, name }) => (
            <Level key={id} id={id} name={name} />
          ))}
        </Box>
      </Box>
    </Section>
  );
}

function Traits() {
  const { data, act } = useBackend<Data>();
  return (
    <Section fill scrollable>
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
  const slots = [
    '-1',
    '-2',
    ...Object.keys(data.slots).filter((id) => Number(id) > 0),
  ];
  return (
    <Section fill scrollable>
      <Box mb={2} color={accent}>
        双手留空可练徒手。选择必须双手持用的装备时，请留空另一只手。
      </Box>
      <Box style={grid}>
        {slots.map((id) => {
          const empty = Number(id) < 0 ? '空手' : '未穿戴';
          return (
            <Stack key={id} align="center">
              <Stack.Item width="4em">{data.slots[id]}</Stack.Item>
              <Stack.Item grow minWidth={0}>
                <Dropdown
                  fluid
                  width="100%"
                  menuWidth="18em"
                  selected={data.equipment[id] || ''}
                  displayText={data.labels[id] || empty}
                  disabled={!!data.busy}
                  options={[
                    { value: '', displayText: empty },
                    ...Object.entries(data.options[id]).map(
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
        {!!report.note && <Box my={1} color="#aac0da">{report.note}</Box>}
        {!!report.sections.length && <ScoreBreakdown sections={report.sections} />}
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

function Challenge() {
  const { data, act } = useBackend<Data>();
  const lethal = !!data.lethal;
  return (
    <Section>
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
            ? '关闭战斗模式仍会继续，直到一方失去战斗能力。越界判弃战。'
            : '关闭战斗模式即可让人偶停手。越界中止对练。'}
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
      <Box color="#ffbc96" mt={0.5}>
        <Icon name="triangle-exclamation" mr={1} />
        两种模式都可能造成真实伤亡和装备损耗，战后不会自动恢复。
      </Box>
      <Box color="#a7bad1">
        对手在建筑旁就位，{data.preparationSeconds} 秒后开战。请留在同层 10 格内。正常获得战斗经验，无战利品。
      </Box>
    </Section>
  );
}
