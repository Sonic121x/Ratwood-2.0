import { useMemo, useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Input,
  LabeledList,
  NumberInput,
  Section,
  Stack,
  TextArea,
} from 'tgui-core/components';
import { useBackend } from '../../../tgui/packages/tgui/backend';
import { Window } from '../../../tgui/packages/tgui/layouts';

type Species = { id: string; cap: number };
type Config = {
  name: string;
  desc: string;
  maximum: number;
  current: number;
  seconds: number;
  mode: 'random' | 'cycle' | 'together';
  unify: number;
  faction: string;
  rows: Species[];
};
type Data = {
  catalog: Record<string, string>;
  gallery: { id: string; name: string; image: string }[];
  look: string;
  sample?: string;
  sampling: number;
  cap: number;
  presets: string[];
  loaded?: string;
  config?: Config;
  loadId: number;
  ticket: number;
  notice?: string;
  here?: string;
  bounds: number[];
};

const modes = {
  random: '随机一种',
  cycle: '按顺序轮询',
  together: '每种各一只',
} as const;
const fresh: Config = {
  name: '怪物巢穴',
  desc: '',
  maximum: 100,
  current: 100,
  seconds: 30,
  mode: 'random',
  unify: 0,
  faction: '',
  rows: [],
};

function Amount(props: {
  value: number;
  max: number;
  change: (n: number) => void;
}) {
  return (
    <NumberInput
      width="6em"
      value={props.value}
      minValue={1}
      maxValue={props.max}
      step={1}
      onChange={props.change}
    />
  );
}

function parseTiles(raw: string, bounds: number[]) {
  const tiles = new Set<string>();
  const invalid: number[] = [];
  raw.split('\n').forEach((text, i) => {
    if (!text.trim()) return;
    const values = text.split(',').map((v) => v.trim());
    if (
      values.length !== 3 ||
      values.some(
        (v, axis) =>
          !/^\d+$/.test(v) || Number(v) < 1 || Number(v) > bounds[axis],
      )
    ) {
      invalid.push(i + 1);
    } else {
      tiles.add(values.map(Number).join(','));
    }
  });
  return { tiles: Array.from(tiles), invalid };
}

export function MonsterNest() {
  const { data } = useBackend<Data>();
  return (
    <Window title="怪物巢穴生成" width={820} height={680} fitWorkArea>
      <Window.Content>
        <Editor key={data.loadId} />
      </Window.Content>
    </Window>
  );
}

function Editor() {
  const { data, act } = useBackend<Data>();
  const [draft, setDraft] = useState<Config>(data.config || fresh);
  const [tab, setTab] = useState('巢穴');
  const [query, setQuery] = useState('');
  const [page, setPage] = useState(0);
  const [rawTiles, setRawTiles] = useState('');
  const [key, setKey] = useState(data.loaded || '');
  const [loadKey, setLoadKey] = useState(data.loaded || '');
  const patch = (values: Partial<Config>) =>
    setDraft((old) => ({ ...old, ...values }));
  const send = (action: string, params: Record<string, unknown> = {}) =>
    act(action, { ...params, loadId: data.loadId });
  const matches = useMemo(() => {
    const needle = query.trim().toLowerCase();
    return Object.entries(data.catalog).filter(
      ([id, name]) =>
        name.toLowerCase().includes(needle) ||
        id.toLowerCase().includes(needle),
    );
  }, [query, data.catalog]);
  const pageSize = 10;
  const { tiles, invalid } = parseTiles(rawTiles, data.bounds);
  const styles = data.sample
    ? [...data.gallery, { id: 'sample', name: '场景取样', image: data.sample }]
    : data.gallery;
  const ready =
    !!draft.name.trim() &&
    draft.rows.length > 0 &&
    draft.current <= draft.maximum;
  const json = JSON.stringify(draft);

  function move(index: number, distance: number) {
    const rows = [...draft.rows];
    const [row] = rows.splice(index, 1);
    rows.splice(index + distance, 0, row);
    patch({ rows });
  }

  return (
    <Stack vertical fill>
      <Stack.Item>
        {['巢穴', '生物', '放置与预设'].map((name) => (
          <Button
            key={name}
            selected={tab === name}
            onClick={() => setTab(name)}
          >
            {name}
            {name === '生物' ? ' · ' + draft.rows.length : ''}
          </Button>
        ))}
      </Stack.Item>
      <Stack.Item grow overflowY="auto">
        {tab === '巢穴' && (
          <>
            <Section
              title="外观"
              buttons={
                <Button
                  icon="eye-dropper"
                  selected={!!data.sampling}
                  onClick={() => send('sample')}
                >
                  {data.sampling ? '取消取样' : '从地图物体取样'}
                </Button>
              }
            >
              {styles.map((style) => (
                <Button
                  key={style.id}
                  selected={style.id === data.look}
                  onClick={() => send('look', { id: style.id })}
                >
                  <img
                    alt=""
                    width="32"
                    height="32"
                    style={{
                      objectFit: 'contain',
                      verticalAlign: 'middle',
                    }}
                    src={'data:image/png;base64,' + style.image}
                  />{' '}
                  {style.name}
                </Button>
              ))}
            </Section>
            <Section title="巢穴属性">
              <LabeledList>
                <LabeledList.Item label="名称">
                  <Input
                    fluid
                    value={draft.name}
                    maxLength={64}
                    onChange={(name) => patch({ name })}
                  />
                </LabeledList.Item>
                <LabeledList.Item label="介绍">
                  <TextArea
                    fluid
                    height="5em"
                    value={draft.desc}
                    maxLength={1024}
                    onChange={(desc) => patch({ desc })}
                  />
                </LabeledList.Item>
                <LabeledList.Item label="最大耐久">
                  <Amount
                    value={draft.maximum}
                    max={1000000}
                    change={(maximum) =>
                      patch({
                        maximum,
                        current: Math.min(draft.current, maximum),
                      })
                    }
                  />
                </LabeledList.Item>
                <LabeledList.Item label="当前耐久">
                  <Amount
                    value={draft.current}
                    max={draft.maximum}
                    change={(current) => patch({ current })}
                  />
                </LabeledList.Item>
                <LabeledList.Item label="刷新间隔">
                  <Amount
                    value={draft.seconds}
                    max={86400}
                    change={(seconds) => patch({ seconds })}
                  />{' '}
                  秒（放置后立即首刷）
                </LabeledList.Item>
                <LabeledList.Item label="生成方式">
                  {Object.entries(modes).map(([id, label]) => (
                    <Button
                      key={id}
                      selected={draft.mode === id}
                      onClick={() =>
                        patch({
                          mode: id as Config['mode'],
                        })
                      }
                    >
                      {label}
                    </Button>
                  ))}
                </LabeledList.Item>
                <LabeledList.Item label="阵营">
                  <Button.Checkbox
                    checked={!!draft.unify}
                    onClick={() =>
                      patch({
                        unify: Number(!draft.unify),
                      })
                    }
                  >
                    统一阵营
                  </Button.Checkbox>
                  {draft.unify ? (
                    <Input
                      width="22em"
                      value={draft.faction}
                      maxLength={64}
                      placeholder="留空时，同批放置的巢穴共享阵营"
                      onChange={(faction) => patch({ faction })}
                    />
                  ) : (
                    ' 保留每种生物的原阵营'
                  )}
                </LabeledList.Item>
              </LabeledList>
            </Section>
          </>
        )}
        {tab === '生物' && (
          <>
            <Section title="巢穴生物与存活上限">
              {!draft.rows.length && '请从下方目录添加生物。'}
              {draft.rows.map((row, index) => (
                <Box key={row.id} mb={1}>
                  <Box bold>
                    {index + 1}. {data.catalog[row.id]}
                  </Box>
                  <Box color="label" mb={0.5}>
                    {row.id}
                  </Box>
                  每座上限{' '}
                  <Amount
                    value={row.cap}
                    max={data.cap}
                    change={(cap) =>
                      patch({
                        rows: draft.rows.map((item) =>
                          item.id === row.id ? { ...item, cap } : item,
                        ),
                      })
                    }
                  />
                  <Button
                    icon="arrow-up"
                    tooltip="上移"
                    disabled={!index}
                    onClick={() => move(index, -1)}
                  />
                  <Button
                    icon="arrow-down"
                    tooltip="下移"
                    disabled={index + 1 === draft.rows.length}
                    onClick={() => move(index, 1)}
                  />
                  <Button
                    icon="times"
                    tooltip="移除"
                    onClick={() =>
                      patch({
                        rows: draft.rows.filter((item) => item.id !== row.id),
                      })
                    }
                  />
                </Box>
              ))}
            </Section>
            <Section title="生物目录">
              <Input
                fluid
                value={query}
                placeholder="搜索生物名称或类型路径"
                onChange={(v) => {
                  setQuery(v);
                  setPage(0);
                }}
              />
              {matches
                .slice(page * pageSize, (page + 1) * pageSize)
                .map(([id, name]) => (
                  <Box key={id} mt={0.5}>
                    <Button
                      icon="plus"
                      disabled={
                        draft.rows.some((row) => row.id === id) ||
                        draft.rows.length >= data.cap
                      }
                      onClick={() =>
                        patch({
                          rows: [...draft.rows, { id, cap: 1 }],
                        })
                      }
                    >
                      {name}
                    </Button>
                    <Box inline ml={1} color="label">
                      {id}
                    </Box>
                  </Box>
                ))}
              <Box mt={1}>
                <Button disabled={!page} onClick={() => setPage(page - 1)}>
                  上一页
                </Button>
                {matches.length
                  ? page + 1 + ' / ' + Math.ceil(matches.length / pageSize)
                  : '没有匹配的生物'}
                <Button
                  disabled={(page + 1) * pageSize >= matches.length}
                  onClick={() => setPage(page + 1)}
                >
                  下一页
                </Button>
              </Box>
            </Section>
          </>
        )}
        {tab === '放置与预设' && (
          <>
            <Section
              title="放置坐标"
              buttons={
                <Button
                  disabled={!data.here}
                  onClick={() =>
                    setRawTiles(
                      [rawTiles.trim(), data.here].filter(Boolean).join('\n'),
                    )
                  }
                >
                  添加脚下坐标 {data.here}
                </Button>
              }
            >
              <TextArea
                fluid
                height="7em"
                value={rawTiles}
                maxLength={16000}
                placeholder="每行填写 x,y,z"
                onChange={setRawTiles}
              />
              {!!invalid.length && (
                <Box color="bad">
                  请检查第 {invalid.join('、')} 行的格式或地图范围。
                </Box>
              )}
              <Box mt={1}>
                共 {tiles.length} 座，单次最多 {data.cap} 座
              </Box>
              <Box color="label">{tiles.join(' ／ ')}</Box>
              {!ready && (
                <Box color="average">请填写巢穴名称，并至少添加一种生物。</Box>
              )}
              <Button
                mt={1}
                icon="map-marker-alt"
                disabled={
                  !ready ||
                  !tiles.length ||
                  !!invalid.length ||
                  tiles.length > data.cap
                }
                onClick={() =>
                  send('place', {
                    config: json,
                    tiles: rawTiles,
                    ticket: data.ticket,
                  })
                }
              >
                放置 {tiles.length} 座「{draft.name}」
              </Button>
            </Section>
            <Section title="管理员共享预设">
              <LabeledList>
                <LabeledList.Item label="读取">
                  <Dropdown
                    selected={loadKey}
                    options={data.presets}
                    placeholder="选择预设"
                    onSelected={setLoadKey}
                  />
                  <Button
                    disabled={!loadKey}
                    onClick={() => send('load', { key: loadKey })}
                  >
                    读取并清空坐标
                  </Button>
                </LabeledList.Item>
                <LabeledList.Item label="保存">
                  <Input
                    value={key}
                    placeholder="预设名称"
                    maxLength={64}
                    onChange={setKey}
                  />
                  <Button
                    disabled={!ready || !key.trim()}
                    onClick={() =>
                      send('save', {
                        key: key.trim(),
                        config: json,
                      })
                    }
                  >
                    {data.loaded === key.trim()
                      ? '更新已加载的预设'
                      : '另存为共享预设'}
                  </Button>
                </LabeledList.Item>
              </LabeledList>
            </Section>
          </>
        )}
      </Stack.Item>
      {!!data.notice && (
        <Stack.Item>
          <Box role="status">{data.notice}</Box>
        </Stack.Item>
      )}
    </Stack>
  );
}
