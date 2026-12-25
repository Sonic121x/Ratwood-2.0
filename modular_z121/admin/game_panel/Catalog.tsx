// Search controls and previews adapted from Bubberstation SpawnPanel, 1dc8656aebf.
import { matchesPinyin } from '../../pinyin';
import { storage } from 'common/storage';
import {
  memo,
  useCallback,
  useEffect,
  useLayoutEffect,
  useMemo,
  useRef,
  useState,
} from 'react';
import {
  Button,
  DmIcon,
  Dropdown,
  Icon,
  Input,
  Tooltip,
  VirtualList,
} from 'tgui-core/components';
import { useFuzzySearch } from 'tgui-core/fuzzysearch';
import { fetchRetry } from 'tgui-core/http';
import { resolveAsset } from '../../../tgui/packages/tgui/assets';

type Entry = {
  name: string;
  desc: string;
  icon: string | null;
  state: string | null;
  mapping: number;
};
type Catalog = Record<string, Entry>;
const roots = {
  '/obj': ['cube', '物体'],
  '/mob': ['paw', '生物'],
  '/turf': ['map', '地块'],
};
export type Root = keyof typeof roots;
export const defaults = {
  root: '/obj' as Root,
  category: '/obj',
  query: '',
  pathOnly: false,
  mapping: false,
  icons: true,
  preview: true,
};
type Filters = typeof defaults;

export function useFilters(ckey: string, categories: Record<string, string>) {
  const key = 'z121.gamePanel:' + ckey;
  const [filters, setFilters] = useState<Filters>(defaults);
  const touched = useRef(false);
  useEffect(() => {
    let active = true;
    if (!ckey || touched.current) return;
    storage.get(key).then((saved) => {
      if (!active || touched.current || !saved) return;
      setFilters({
        root: Object.hasOwn(roots, saved.root) ? saved.root : defaults.root,
        category: Object.hasOwn(categories, saved.category)
          ? saved.category
          : defaults.category,
        query: typeof saved.query === 'string' ? saved.query : '',
        pathOnly: saved.pathOnly === true,
        mapping: saved.mapping === true,
        icons: saved.icons !== false,
        preview: saved.preview !== false,
      });
    }).catch(() => {});
    return () => {
      active = false;
    };
  }, [ckey, key, categories]);

  const change = useCallback((patch: Partial<Filters>) => {
    touched.current = true;
    const next = { ...filters, ...patch };
    setFilters(next);
    if (ckey) storage.set(key, next).catch(() => {});
  }, [ckey, filters, key]);
  return { filters, change };
}

export function useCatalog() {
  const [catalog, setCatalog] = useState<Catalog>();
  const [attempt, retry] = useState(0);
  const [failed, setFailed] = useState(false);
  useEffect(() => {
    let active = true;
    setFailed(false);
    fetchRetry(resolveAsset('z121_game_catalog.json'))
      .then((response) => response.json())
      .then((data: Catalog) => {
        if (!active) return;
        if (!Object.keys(data).some((key) => key.startsWith('/obj/'))) {
          setFailed(true);
          return;
        }
        setCatalog(data);
      })
      .catch(() => active && setFailed(true));
    return () => {
      active = false;
    };
  }, [attempt]);
  const loading = failed ? (
    <div className="GamePanel__empty">
      生成目录加载失败
      <Button icon="rotate-right" onClick={() => retry(attempt + 1)}>
        重新加载
      </Button>
    </div>
  ) : (
    <div className="GamePanel__empty">
      <Icon name="spinner" spin /> 正在加载生成目录…
    </div>
  );
  return { catalog, loading };
}

export function under(path: string, root: string) {
  return path === root || path.startsWith(root + '/');
}

function Sprite({ entry, dir }: { entry: Entry; dir: number }) {
  const fallback = <Icon name="image" color="label" size={2} />;
  return (
    <div className="GamePanel__sprite">
      {entry.icon ? (
        <DmIcon
          icon={entry.icon}
          icon_state={entry.state || ''}
          direction={dir || 2}
          width="46px"
          height="46px"
          style={{ objectFit: 'contain', imageRendering: 'pixelated' }}
          fallback={fallback}
        />
      ) : fallback}
    </div>
  );
}

type BrowserProps = {
  catalog: Catalog;
  categories: Record<string, string>;
  filters: Filters;
  update: (patch: Partial<Filters>) => void;
  selected: string[];
  select: (paths: string[]) => void;
  spawn: (paths: string[]) => void;
  locked: boolean;
  dir: number;
};

export const CatalogBrowser = memo(function CatalogBrowser(props: BrowserProps) {
  const { catalog, categories, filters, update, selected, select, locked, dir } = props;
  const { root, category, query, pathOnly, mapping, icons, preview } = filters;
  const scope = root === '/obj' ? category : root;
  const paths = useMemo(
    () => Object.keys(catalog).filter(
      (path) => under(path, scope) && (mapping || !catalog[path].mapping),
    ),
    [catalog, scope, mapping],
  );
  useEffect(() => {
    if (pathOnly || !window.z121Pinyin) return;
    return window.z121Pinyin.prepare(paths.map((path) => catalog[path].name));
  }, [catalog, paths, pathOnly]);
  const getSearchString = useCallback(
    (path: string) => pathOnly ? path : path + ' ' + catalog[path].name,
    [catalog, pathOnly],
  );
  const { results, setQuery } = useFuzzySearch({
    searchArray: paths,
    getSearchString,
  });
  // The core hook doesn't refresh old results when the search source changes.
  // Its setter also has a new identity every render.
  const search = useRef(setQuery);
  search.current = setQuery;
  const term = query.trim();
  useLayoutEffect(() => search.current(term), [term, paths, getSearchString]);
  const matches = useMemo(() => {
    if (!term) return paths;
    const ranked = results[0] === term || !results.includes(term)
      ? results : [term, ...results.filter((path) => path !== term)];
    if (pathOnly) return ranked;
    const seen = new Set(ranked);
    const extra = paths.filter((path) => !seen.has(path) && matchesPinyin(catalog[path].name, term));
    return ranked.concat(extra);
  }, [paths, term, results, pathOnly, catalog]);
  // VirtualList defers mounting but still expects an array of React elements.
  // Feed it small groups so a click never constructs thousands of row elements.
  const chunks = useMemo(() => {
    const groups: string[][] = [];
    for (let i = 0; i < matches.length; i += 16) {
      groups.push(matches.slice(i, i + 16));
    }
    return groups;
  }, [matches]);
  const current = selected[selected.length - 1];
  const entry = catalog[current];
  const full = selected.length >= 5;

  function switchScope(patch: Partial<Filters>) {
    select([]);
    update(patch);
  }
  function pick(path: string, multiple: boolean) {
    if (locked) return;
    if (!multiple) select([path]);
    else if (selected.includes(path)) select(selected.filter((p) => p !== path));
    else if (!full) select([...selected, path]);
  }

  return (
    <>
      <div className="GamePanel__card">
        <div className="GamePanel__line">
          <Button
            color="transparent"
            icon={preview ? 'chevron-down' : 'chevron-right'}
            disabled={locked}
            onClick={() => update({ preview: !preview })}
          >
            预览
          </Button>
          <span className="GamePanel__muted">已选 {selected.length}/5</span>
          <div className="GamePanel__chips">
            {selected.map((path) => (
              <button
                key={path}
                type="button"
                disabled={locked}
                title={path + ' · 点击移除'}
                onClick={() => pick(path, true)}
              >
                {catalog[path].name || path} ×
              </button>
            ))}
          </div>
          <Button
            color="transparent"
            icon="times"
            disabled={locked || !selected.length}
            tooltip="清空选择"
            onClick={() => select([])}
          />
        </div>
        {preview && (
          <div className="GamePanel__preview">
            {entry ? (
              <>
                <Sprite entry={entry} dir={dir} />
                <div key={current} className="GamePanel__detail">
                  <strong>{entry.name}</strong>
                  <div className="GamePanel__path">{current}</div>
                  {entry.desc || '暂无描述'}
                </div>
              </>
            ) : (
              <span className="GamePanel__muted">
                选择下方条目，查看图标、类型路径与描述
              </span>
            )}
          </div>
        )}
      </div>
      <div className="GamePanel__card">
        <div className="GamePanel__line">
          {(Object.keys(roots) as Root[]).map((tab) => (
            <Button
              key={tab}
              icon={roots[tab][0]}
              selected={root === tab}
              disabled={locked}
              onClick={() => tab !== root && switchScope({ root: tab })}
            >
              {roots[tab][1]}
            </Button>
          ))}
          {root === '/obj' && (
            <div className="GamePanel__grow">
              <Dropdown
                fluid
                selected={category}
                displayText={categories[category]}
                options={Object.entries(categories).map(([value, displayText]) => ({
                  value, displayText,
                }))}
                disabled={locked}
                onSelected={(value) => switchScope({ category: value })}
              />
            </div>
          )}
          <Button.Checkbox
            checked={mapping}
            disabled={locked}
            tooltip="显示地图编辑用的辅助类型"
            onClick={() => switchScope({ mapping: !mapping })}
          >
            地图辅助
          </Button.Checkbox>
          <Button.Checkbox
            checked={icons}
            disabled={locked}
            tooltip="悬停时显示图标"
            onClick={() => update({ icons: !icons })}
          >
            图标
          </Button.Checkbox>
        </div>
        <div className="GamePanel__line">
          <Button
            icon={pathOnly ? 'code' : 'search'}
            disabled={locked}
            onClick={() => update({ pathOnly: !pathOnly })}
          >
            {pathOnly ? '仅路径' : '名称及路径'}
          </Button>
          <div className="GamePanel__grow">
            <Input
              fluid
              value={query}
              disabled={locked}
              placeholder={'搜索' + roots[root][1] + (pathOnly ? '类型路径' : '名称或路径')}
              onChange={(value) => update({ query: value })}
            />
          </div>
          <Button
            icon="times"
            disabled={locked || !query}
            tooltip="清空搜索"
            onClick={() => update({ query: '' })}
          />
        </div>
        <div className="GamePanel__line GamePanel__muted">
          <span className="GamePanel__grow">{matches.length} 条结果</span>
          {full ? '已选满 5 种，按 Ctrl 点击移除' : '按 Ctrl 点击多选'} · 双击仅生成该行
        </div>
      </div>
      <div
        className="GamePanel__results"
        key={JSON.stringify([term, scope, pathOnly, mapping])}
      >
        {!matches.length ? (
          <div className="GamePanel__empty">没有匹配的类型，请调整搜索或筛选条件。</div>
        ) : (
          <VirtualList>
            {chunks.map((group) => (
              <CatalogGroup key={group[0]} {...props} paths={group} pick={pick} />
            ))}
          </VirtualList>
        )}
      </div>
    </>
  );
});

function CatalogGroup(props: BrowserProps & {
  paths: string[];
  pick: (path: string, multiple: boolean) => void;
}) {
  return (
    <>
      {props.paths.map((path) => (
        <CatalogRow
          key={path}
          path={path}
          entry={props.catalog[path]}
          selected={props.selected.includes(path)}
          locked={props.locked}
          icons={props.icons}
          pick={props.pick}
          spawn={props.spawn}
        />
      ))}
    </>
  );
}

function CatalogRow(props: {
  path: string;
  entry: Entry;
  selected: boolean;
  locked: boolean;
  icons: boolean;
  pick: (path: string, multiple: boolean) => void;
  spawn: (paths: string[]) => void;
}) {
  const { path, entry, selected, locked, icons, pick, spawn } = props;
  return (
    <Tooltip
      position="top-start"
      content={
        <div className="GamePanel__tooltip">
          {icons && <Sprite entry={entry} dir={2} />}
          <div>{entry.name}<div className="GamePanel__path">{path}</div></div>
        </div>
      }
    >
      <button
        className="GamePanel__row"
        type="button"
        aria-pressed={selected}
        disabled={locked}
        onClick={(event) => pick(path, event.ctrlKey)}
        onDoubleClick={() => spawn([path])}
      >
        <Icon name={selected ? 'check-square' : 'square'} />
        <div className="GamePanel__truncate">
          <div className="GamePanel__truncate">{entry.name || path}</div>
          <div className="GamePanel__truncate GamePanel__path">{path}</div>
        </div>
        {!!entry.mapping && <span className="GamePanel__muted">地图辅助</span>}
      </button>
    </Tooltip>
  );
}
