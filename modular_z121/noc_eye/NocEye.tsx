import { useBackend, useLocalState } from '../../tgui/packages/tgui/backend';
import { Box, Button, Section, Stack } from 'tgui-core/components';
import { Window } from '../../tgui/packages/tgui/layouts';

type Recipe = {
  id: string;
  name: string;
  school: string;
  tier: number;
  count: number;
  ready: number;
  cost: { name: string; have: number; need: number }[];
};

type Manuscript = {
  points: number;
  level: number;
  next: number | null;
  samples: {
    source: string;
    label: string;
    material: string;
    name: string;
    count: number;
    gain: number;
  }[];
  recipes: Recipe[];
  notes: string[];
  chants: { spell: string; title: string; original: string; custom: string | null }[];
};

const chapters = ['观测手记', '附魔学', '咒文学', '奇物学', '我的咒句'];

export const NocEye = () => {
  const { data, act } = useBackend<Manuscript>();
  const [chapter, select] = useLocalState('chapter', chapters[0]);
  return (
    <Window width={740} height={570} theme="parchment">
      <Window.Content>
        <Stack fill>
          <Stack.Item width="12em">
            <Section title="诺克之眼" fill>
              <Box bold mb={1}>第{data.level}重月相</Box>
              <Box mb={2}>
                研究点 {data.points}{data.next ? ` / ${data.next}` : ' · 已圆满'}
              </Box>
              {chapters.map((name) => (
                <Button key={name} fluid mb={0.5} selected={chapter === name}
                  disabled={name === '我的咒句' && !data.level}
                  onClick={() => select(name)}>{name}</Button>
              ))}
            </Section>
          </Stack.Item>
          <Stack.Item grow>
            <Section title={chapter} fill scrollable>
              {chapter === chapters[0] ? (
                <>
                  <Section title="手中样本">
                    {data.samples.map((sample) => (
                      <Box key={sample.source + sample.material} mb={0.5}>
                        <Button icon="feather-alt" onClick={() => act('study', {
                          source: sample.source,
                          material: sample.material,
                        })}>
                          投入一份{sample.name}（+{sample.gain} 点）
                        </Button>
                        <Box inline ml={1}>{sample.label} · 余 {sample.count} 份</Box>
                      </Box>
                    ))}
                    {!data.samples.length && (data.level === 4
                      ? '四重月相已圆满。'
                      : '将样本或装有样本的容器拿在任一只手中。')}
                  </Section>
                  <Box mt={1} mb={2}>
                    炼狱、仙灵、元素原料每份依阶位得 1／2／3／4 点，同阶融合材料得 4／8／12／16 点。
                    三科在 30／80／160／280 点时一同突破。
                  </Box>
                  <Section title="阵上批注">
                    {data.notes.length ? data.notes.map((note, i) => (
                      <Box key={i} mb={1}>{note}</Box>
                    )) : '眼纹初成，手稿尚空。'}
                  </Section>
                </>
              ) : chapter === '我的咒句' ? (
                data.chants.length ? data.chants.map((line) => (
                  <Section key={line.spell + line.original} title={line.title}>
                    <Box mb={0.5}>{line.original}</Box>
                    {!!line.custom && <Box mb={0.5}>亲笔 · {line.custom}</Box>}
                    <Button onClick={() => act('chant', { spell: line.spell, original: line.original })}>改写</Button>
                    <Button disabled={!line.custom} onClick={() => act('restore', { spell: line.spell, original: line.original })}>恢复原句</Button>
                  </Section>
                )) : <Box>你已学的奥术中尚无可改写的口头咒句。</Box>
              ) : (
                <>
                  <Box mb={1}>将配方所需的散件放在阵心。每项材料显示已有数量和所需数量。</Box>
                  {data.recipes.filter((recipe) => recipe.school === chapter).map((recipe) => (
                    <Section key={recipe.id} title={`T${recipe.tier} · ${recipe.name}`}>
                      <Box mb={0.5}>
                        {recipe.cost.map((item) => (
                          <Box inline mr={1} key={item.name} bold={item.have < item.need}>
                            {item.name} {item.have}/{item.need}
                          </Box>
                        ))}
                      </Box>
                      <Button disabled={!recipe.ready} onClick={() => act('craft', { id: recipe.id })}>
                        {recipe.tier > data.level ? '尚未解开' : '制作'} · 产出 ×{recipe.count}
                      </Button>
                    </Section>
                  ))}
                </>
              )}
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
