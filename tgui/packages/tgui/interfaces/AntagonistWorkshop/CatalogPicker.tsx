import { matchesPinyin } from '../../../../../modular_z121/pinyin'; // 自定义修改：为名称搜索接入离线拼音匹配
import { useEffect, useState } from 'react';
import { Button, Dropdown, Icon, Input } from 'tgui-core/components';
import { useBackend } from '../../backend';

// 自定义修改：在属性、能力、装备及仪式奖励目录中跨页勾选，确认后一次写入草稿。
export type Names = Record<string, string>;
export type Group = 'stats' | 'skills' | 'traits' | 'abilities' | 'items';
export type CatalogData = {
  items: Names;
  query: string;
  page: number;
  more: boolean;
  catalog: Record<
    Exclude<Group, 'items'> | 'kinds' | 'patrons' | 'patterns' | 'patternIcons',
    Names
  > & { miraclePatrons: Record<string, string[]> };
};
export type Picker = {
  title: string;
  group: Group;
  skip: string[];
  limit: number;
  apply: (ids: string[]) => void;
};

const pageSize = 40;
export function CatalogPicker(props: {
  picker: Picker;
  cancel: () => void;
  commit: (choices: Names) => void;
}) {
  const { data, act } = useBackend<CatalogData>();
  const { group, skip, limit } = props.picker;
  const [selected, setSelected] = useState<Names>({});
  const [query, setQuery] = useState('');
  const [kind, setKind] = useState('全部');
  const [patron, setPatron] = useState('');
  const [page, setPage] = useState(0);
  const term = query.trim();
  const items = group === 'items';
  const waiting = items && (data.query !== term || data.page !== page);
  useEffect(() => {
    if (!items || !waiting) return;
    const timer = setTimeout(() => act('items', { query: term, page }), 240);
    return () => clearTimeout(timer);
  }, [act, items, waiting, term, page, data.query, data.page]);

  const selectedCount = Object.keys(selected).length;
  const excluded = new Set(skip);
  const entries = Object.entries(
    items ? data.items : data.catalog[group],
  ).filter(
    ([id, name]) =>
      !excluded.has(id) &&
      (items || (name + ' ' + id).toLowerCase().includes(term.toLowerCase()) ||
        matchesPinyin(name, term)) && // 自定义修改：非分页目录按名称补充拼音筛选
      (group !== 'abilities' ||
        kind === '全部' ||
        (kind === '神术'
          ? !!data.catalog.miraclePatrons[id]
          : data.catalog.kinds[id] === kind)) &&
      (!patron || data.catalog.miraclePatrons[id]?.includes(patron)),
  );
  const pages = Math.max(1, Math.ceil(entries.length / pageSize));
  const displayed = items
    ? entries
    : entries.slice(page * pageSize, (page + 1) * pageSize);
  return (
    <div className="aw-catalog">
      <div className="aw-catalog-head">
        <h2>{props.picker.title}</h2>
        <Input
          autoFocus
          fluid
          maxLength={256}
          value={query}
          placeholder="搜索名称或类型路径"
          onChange={(v) => {
            setQuery(v);
            setPage(0);
          }}
        />
        {group === 'abilities' && (
          <div className="aw-filters">
            {['全部', '法术', '神术', '主动技能'].map((k) => (
              <button
                type="button"
                key={k}
                aria-pressed={kind === k}
                onClick={() => {
                  setKind(k);
                  setPatron('');
                  setPage(0);
                }}
              >
                {k}
              </button>
            ))}
            {kind === '神术' && (
              <Dropdown
                options={[
                  { value: '', displayText: '全部神明' },
                  ...Object.entries(data.catalog.patrons).map(
                    ([value, displayText]) => ({ value, displayText }),
                  ),
                ]}
                selected={patron}
                displayText={data.catalog.patrons[patron] || '全部神明'}
                onSelected={(v) => {
                  setPatron(v);
                  setPage(0);
                }}
              />
            )}
          </div>
        )}
      </div>
      <div
        className="aw-catalog-scroll"
        key={page + ':' + term + ':' + kind + ':' + patron}
      >
        {waiting ? (
          <p role="status">正在查找物品…</p>
        ) : !displayed.length ? (
          <p>没有可添加的匹配条目。</p>
        ) : (
          <div className="aw-results">
            {displayed.map(([id, name]) => {
              const checked = Object.hasOwn(selected, id);
              return (
                <button
                  type="button"
                  key={id}
                  title={name + '\n' + id}
                  aria-pressed={checked}
                  disabled={!checked && selectedCount >= limit}
                  onClick={() =>
                    setSelected((current) => {
                      const next = { ...current };
                      if (Object.hasOwn(next, id)) delete next[id];
                      else next[id] = name;
                      return next;
                    })
                  }
                >
                  <Icon name={checked ? 'check-square' : 'square'} />
                  <span>
                    <strong>{name}</strong>
                    <small dir="ltr">{id}</small>
                  </span>
                </button>
              );
            })}
          </div>
        )}
      </div>
      <div className="aw-paging">
        <Button
          icon="chevron-left"
          disabled={!page || waiting}
          onClick={() => setPage(page - 1)}
        >
          上一页
        </Button>
        <span>
          {items
            ? `第 ${page + 1} 页`
            : `${page + 1} / ${pages} 页 · ${entries.length} 项`}
        </span>
        <Button
          icon="chevron-right"
          disabled={
            waiting || (items ? !data.more || page >= 1000 : page + 1 >= pages)
          }
          onClick={() => setPage(page + 1)}
        >
          下一页
        </Button>
      </div>
      <div className="aw-actions">
        <span className="aw-action-note" role="status">
          已选 {selectedCount} 项
        </span>
        <Button onClick={props.cancel}>取消</Button>
        <Button
          icon="check"
          disabled={!selectedCount}
          onClick={() => props.commit(selected)}
        >
          添加到草稿
        </Button>
      </div>
    </div>
  );
}
