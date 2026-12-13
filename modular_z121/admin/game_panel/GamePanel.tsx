// Layout and map tools inspired by Bubberstation SpawnPanel, 1dc8656aebf.
import { useCallback, useEffect, useRef, useState } from 'react';
import { Button, Dropdown, Icon, Input, NumberInput } from 'tgui-core/components';
import { useBackend } from '../../../tgui/packages/tgui/backend';
import { Window } from '../../../tgui/packages/tgui/layouts';
import { CatalogBrowser, defaults, under, useCatalog, useFilters } from './Catalog';
import { panelStyles } from './Styles';

type Coordinates = [number, number, number];
type Data = {
  canSpawn: number;
  canMode: number;
  canSecret: number;
  marked: string | null;
  mode: '' | 'target' | 'mark' | 'sample';
  samplePath: string | null;
  sampleId: number;
  notice: string | null;
  cap: number;
  bounds: Coordinates;
  nameMax: number;
  qualities: Record<string, string>;
  categories: Record<string, string>;
};
const destinations = {
  onfloor: '所在位置',
  // 自定义修改：因管理员游戏面板更新，注释保留原空投选项。
  // frompod: '所在位置空投',
  portal: '当前位置传送门',
  inhand: '自己手中',
  atmarked: '标记对象所在位置',
  inmarked: '标记对象内部',
  target: '地图点选位置',
  // 自定义修改：因管理员游戏面板更新，注释保留原点选空投选项。
  // targetpod: '地图点选空投',
  targetportal: '地图点选传送门',
  targethand: '点选生物手中',
};
type Destination = keyof typeof destinations;
const directions = {
  0: '默认',
  1: '↑ 北',
  5: '↗ 东北',
  4: '→ 东',
  6: '↘ 东南',
  2: '↓ 南',
  10: '↙ 西南',
  8: '← 西',
  9: '↖ 西北',
};
const initialSettings = {
  count: 1,
  dir: 0,
  name: '',
  quality: null as number | null,
  taint: true,
  where: 'onfloor' as Destination,
  offsetType: 'relative' as 'relative' | 'absolute',
  offset: [0, 0, 0] as Coordinates,
  continuous: true,
};

export function GamePanel() {
  const { data, act, config } = useBackend<Data>();
  const locked = !!data.mode;
  return (
    <Window title="游戏面板" theme="admin" width={540} height={650} fitWorkArea>
      <Window.Content scrollable>
        <style>{panelStyles}</style>
        <div className="GamePanel">
          <div className="GamePanel__line GamePanel__tools">
            <Button
              icon="dice"
              disabled={locked || !data.canMode}
              onClick={() => act('gameMode')}
            >
              游戏模式
            </Button>
            <Button
              icon="user-secret"
              disabled={locked || !data.canSecret}
              onClick={() => act('secret')}
            >
              强制秘密模式
            </Button>
            <Button
              icon="thumbtack"
              disabled={locked}
              tooltip="在地图上选择标记对象"
              onClick={() => act('mark')}
            >
              标记
            </Button>
            <Button
              icon="clone"
              disabled={locked || !data.canSpawn || !data.marked}
              tooltip={data.marked ? '复制 ' + data.marked : '请先标记对象'}
              onClick={() => act('duplicate')}
            >
              复制标记
            </Button>
            <Button
              icon="eye-dropper"
              disabled={locked || !data.canSpawn}
              tooltip="从地图对象读取类型并在目录中定位"
              onClick={() => act('sample')}
            >
              地图取样
            </Button>
          </div>
          {locked && (
            <div className="GamePanel__line GamePanel__active" role="status">
              <Icon name="crosshairs" />
              <span className="GamePanel__grow">
                {data.mode === 'mark' && '点击地图上的对象进行标记'}
                {data.mode === 'sample' && '点击地图上的对象读取类型'}
                {data.mode === 'target' && '正在点选生成，点击地图选择目标'}
              </span>
              <Button color="bad" icon="times" onClick={() => act('cancel')}>
                取消点选
              </Button>
            </div>
          )}
          {data.notice && (
            <div className="GamePanel__notice" role="status" title={data.notice}>
              {data.notice}
            </div>
          )}
          {data.canSpawn ? (
            <SpawnEditor key={config.client.ckey} ckey={config.client.ckey} />
          ) : (
            <div className="GamePanel__empty">
              <Icon name="lock" /> 当前账号没有生成权限。
              {data.marked && <span className="GamePanel__truncate">已标记 {data.marked}</span>}
            </div>
          )}
        </div>
      </Window.Content>
    </Window>
  );
}

function SpawnEditor({ ckey }: { ckey: string }) {
  const { data, act } = useBackend<Data>();
  const { catalog, loading } = useCatalog();
  const { filters, change } = useFilters(ckey, data.categories);
  const [selected, select] = useState<string[]>([]);
  const [settings, setSettings] = useState(initialSettings);
  const [error, setError] = useState('');
  const sample = useRef(data.sampleId);
  const locked = !!data.mode;
  const { count, where, dir, name, offsetType, offset, quality, continuous } = settings;
  const aiming = where.startsWith('target');
  const hand = where === 'inhand' || where === 'targethand';
  const needsMark = where === 'atmarked' || where === 'inmarked';
  // 自定义修改：因管理员游戏面板更新，注释保留原空投坐标条件。
  // const coordinates = where === 'onfloor' || where === 'frompod';
  const coordinates = where === 'onfloor' || where === 'portal';
  const portal = where === 'portal' || where === 'targetportal';
  const absolute = offsetType === 'absolute';
  const turf = filters.root === '/turf';

  // A repeated sample of the same type still moves the browser to that entry.
  useEffect(() => {
    if (!catalog || sample.current === data.sampleId) return;
    sample.current = data.sampleId;
    const path = data.samplePath;
    if (!path || !catalog[path]) {
      setError('目录中未找到取样类型。');
      return;
    }
    change({
      root: under(path, '/mob') ? '/mob' : under(path, '/turf') ? '/turf' : '/obj',
      category: '/obj',
      query: path,
      mapping: !!catalog[path].mapping || filters.mapping,
    });
    select([path]);
    setError('');
  }, [catalog, data.sampleId, data.samplePath, change, filters.mapping]);

  const choose = useCallback((paths: string[]) => {
    select(paths);
    setError('');
  }, []);
  const invalid = useCallback((paths: string[]) => {
    if (!paths.length) return '请先选择要生成的类型。';
    if (needsMark && !data.marked) return '请先在地图上标记一个对象。';
    if (hand && paths.some((path) => !under(path, '/obj/item'))) {
      return '手中只能生成物品。';
    }
    if (turf && !['onfloor', 'atmarked', 'target'].includes(where)) {
      return '地块只能生成在所在位置、标记对象所在位置或地图点选位置。';
    }
    return '';
  }, [data.marked, needsMark, hand, turf, where]);
  const spawn = useCallback((paths: string[]) => {
    if (locked) return;
    const problem = invalid(paths);
    setError(problem);
    if (problem) return;
    act('spawn', {
      ...settings,
      paths,
      quality: filters.root === '/obj' ? settings.quality : null,
      taint: filters.root !== '/mob' || settings.taint,
      dir: turf ? 0 : settings.dir,
      offsetType: coordinates ? settings.offsetType : 'relative',
      offset: coordinates ? settings.offset : [0, 0, 0],
    });
  }, [act, locked, settings, filters.root, invalid, coordinates, turf]);

  if (!catalog) return loading;

  function patch(values: Partial<typeof settings>) {
    if (locked) return;
    setSettings((current) => ({ ...current, ...values }));
    setError('');
  }
  function reset() {
    change(defaults);
    setSettings(initialSettings);
    select([]);
    setError('');
  }
  const problem = invalid(selected);
  const qualities = Object.keys(data.qualities)
    .sort((a, b) => Number(a) - Number(b))
    .map((value) => ({ value, displayText: data.qualities[value] }));

  return (
    <>
      <div className="GamePanel__card">
        <div className="GamePanel__line">
          <strong>生成参数</strong>
          <span
            className="GamePanel__truncate GamePanel__muted"
            title={data.marked || ''}
          >
            <Icon name="thumbtack" /> {data.marked || '未标记对象'}
          </span>
          <Button
            color="transparent"
            icon="undo"
            disabled={locked}
            tooltip="恢复默认参数与筛选，清空搜索和选择"
            onClick={reset}
          >
            重置
          </Button>
        </div>
        <div className="GamePanel__line">
          每种
          <NumberInput
            width="4.5em"
            disabled={locked}
            value={count}
            minValue={1}
            maxValue={data.cap}
            step={1}
            onChange={(value) => patch({ count: Math.round(value) })}
          />
          朝向
          <div className="GamePanel__grow">
            <Dropdown
              fluid
              selected={String(dir)}
              displayText={directions[dir]}
              options={[0, 1, 5, 4, 6, 2, 10, 8, 9].map((value) => ({
                value: String(value),
                displayText: directions[value],
              }))}
              disabled={locked || turf}
              onSelected={(value) => patch({ dir: Number(value) })}
            />
          </div>
          {filters.root === '/obj' && (
            <>
              物品品质
              <div className="GamePanel__grow">
                <Dropdown
                  fluid
                  selected={quality === null ? 'default' : String(quality)}
                  displayText={quality === null ? '默认' : data.qualities[quality]}
                  options={[{ value: 'default', displayText: '默认' }, ...qualities]}
                  disabled={locked}
                  onSelected={(value) => patch({
                    quality: value === 'default' ? null : Number(value),
                  })}
                />
              </div>
            </>
          )}
          {filters.root === '/mob' && (
            <Button.Checkbox
              checked={settings.taint}
              disabled={locked}
              tooltip="仅对人类生效，穿戴装备只能卖出原价的 25%"
              onClick={() => patch({ taint: !settings.taint })}
            >
              污染战利品
            </Button.Checkbox>
          )}
        </div>
        <div className="GamePanel__line">
          名称
          <div className="GamePanel__grow">
            <Input
              fluid
              disabled={locked}
              maxLength={data.nameMax}
              value={name}
              placeholder="留空使用初始名称"
              onChange={(value) => patch({ name: value })}
            />
          </div>
        </div>
        {coordinates && (
          <div className="GamePanel__line">
            <Button
              icon="arrows-alt"
              disabled={locked}
              tooltip="切换相对偏移与绝对坐标，重置三个坐标值"
              onClick={() => patch({
                offsetType: absolute ? 'relative' : 'absolute',
                offset: absolute ? [0, 0, 0] : [1, 1, 1],
              })}
            >
              {absolute ? '绝对坐标' : '相对偏移'}
            </Button>
            {['X', 'Y', 'Z'].map((axis, i) => (
              <div key={axis} className="GamePanel__axis">
                {axis}
                <div className="GamePanel__grow">
                  <NumberInput
                    fluid
                    value={offset[i]}
                    disabled={locked}
                    minValue={absolute ? 1 : -data.bounds[i]}
                    maxValue={data.bounds[i]}
                    step={1}
                    onChange={(value) => {
                      const next: Coordinates = [...offset];
                      next[i] = Math.round(value);
                      patch({ offset: next });
                    }}
                  />
                </div>
              </div>
            ))}
          </div>
        )}
        <div className="GamePanel__line GamePanel__action">
          <div className="GamePanel__grow">
            <Dropdown
              fluid
              icon={portal ? 'door-open' : aiming ? 'crosshairs' : 'map-marker-alt'}
              selected={where}
              displayText={destinations[where]}
              options={Object.entries(destinations).map(([value, displayText]) => ({
                value, displayText,
              }))}
              disabled={locked}
              onSelected={(value) => patch({ where: value })}
            />
          </div>
          {aiming && (
            <Button
              disabled={locked}
              icon={continuous ? 'sync' : 'bullseye'}
              tooltip="切换连续点选或单次点选"
              onClick={() => patch({ continuous: !continuous })}
            >
              {continuous ? '连续' : '单次'}
            </Button>
          )}
          <Button
            className="GamePanel__create"
            icon={aiming ? 'crosshairs' : 'plus'}
            disabled={locked || !!problem}
            tooltip={problem || (portal ? '打开短暂的单向传送门，仅送出本批生成的对象。' : destinations[where])}
            onClick={() => spawn(selected)}
          >
            {aiming ? '点选生成' : '生成'} · {count * selected.length}
          </Button>
        </div>
        {(error || (selected.length > 0 && problem)) && (
          <div className="GamePanel__warning">{error || problem}</div>
        )}
      </div>
      <CatalogBrowser
        key={data.sampleId}
        catalog={catalog}
        filters={filters}
        categories={data.categories}
        selected={selected}
        select={choose}
        update={change}
        locked={locked}
        dir={turf ? 0 : dir}
        spawn={spawn}
      />
    </>
  );
}
