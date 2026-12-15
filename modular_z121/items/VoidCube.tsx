import { useEffect, useRef, useState } from 'react';
import { DmIcon, Icon, NumberInput, Tooltip } from 'tgui-core/components';

import { useBackend } from '../../tgui/packages/tgui/backend';
import { Window } from '../../tgui/packages/tgui/layouts';
import './void_cube.scss';

type Item = {
  id: string;
  name: string;
  description?: string;
  icon?: string;
  icon_state?: string;
  mode: 'counted' | 'sealed';
  quantity: number;
  children: number;
  volume: number;
  liquids?: { name: string; volume: number }[];
  integrity?: number;
  max_integrity?: number;
  error?: string;
  legacy?: boolean;
  expanded?: boolean;
  contents?: Item[];
  tree_limited?: boolean;
};

type Selection = Pick<Item, 'id' | 'name' | 'mode' | 'quantity'> & {
  amount: number;
};

type Data = {
  hands: (Item & { hand: string })[];
  entries: Item[];
  detail: Item | null;
  kinds: number;
  units: number;
  sealed: number;
  query: string;
  filter: 'all' | 'counted' | 'sealed';
  sort: 'recent' | 'name' | 'quantity';
  page: number;
  pages: number;
  matches: number;
  message: string;
  tone: 'info' | 'success' | 'warning';
  busy: boolean;
  extract_limit: number;
  gather: 'one' | 'same' | 'off';
  can_gather: boolean;
  picks: Selection[];
};

type Drawer = 'detail' | 'picks' | 'help' | null;
type Destination = 'auto' | 'floor';

const filters = { all: '全部', counted: '数据化', sealed: '封存' };
const sorts = { recent: '最近存入', name: '名称', quantity: '数量' };
const gathering = { one: '单件', same: '同类', off: '关闭' };
const destinations = { auto: '优先到手', floor: '直接放脚下' };
const views = { list: '列表', grid: '网格' };

function Choices<T extends string>(props: {
  label: string;
  options: Record<T, string>;
  value: T;
  onChange: (value: T) => void;
  disabled?: boolean;
}) {
  const { label, options, value, onChange, disabled } = props;
  return (
    <div className="vc-choices" role="group" aria-label={label}>
      {(Object.keys(options) as T[]).map((key) => (
        <button
          key={key}
          type="button"
          aria-pressed={value === key}
          disabled={disabled}
          onClick={() => value !== key && onChange(key)}
        >
          {options[key]}
        </button>
      ))}
    </div>
  );
}

function useInventory() {
  const { data, act } = useBackend<Data>();
  const [drawer, setDrawer] = useState<Drawer>(null);
  const [view, setView] = useState<keyof typeof views>('list');
  const [destination, setDestination] = useState<Destination>('auto');
  const [drafts, setDrafts] = useState<Record<string, number>>({});
  const [pending, setPending] = useState(false);
  const picks = data.picks ?? [];
  const selected = new Map(picks.map((pick) => [pick.id, pick]));
  const total = picks.reduce((sum, pick) => sum + pick.amount, 0);
  const locked = !!data.busy || pending;

  // The DM operation can finish between UI snapshots. Block a second click
  // even if the client never saw busy=true.
  useEffect(() => {
    if (!pending) return;
    const timer = setTimeout(() => setPending(false), 750);
    return () => clearTimeout(timer);
  }, [pending]);

  function submit(action: 'store_all' | 'extract_selected', items?: string[]) {
    if (locked) return;
    setPending(true);
    act(action, action === 'store_all' ? { items } : { destination });
  }

  function inspect(id: string) {
    if (data.detail?.id !== id) act('inspect', { id });
    setDrawer('detail');
  }

  return {
    act, data, drawer, setDrawer, view, setView, destination, setDestination,
    drafts, setDrafts, picks, selected, total, locked, submit, inspect,
  };
}

type Inventory = ReturnType<typeof useInventory>;

function ItemIcon({ item }: { item: Item }) {
  const fallback = <Icon name="cube" />;
  return (
    <span className="vc-icon">
      {item.icon && item.icon_state ? (
        <DmIcon
          icon={item.icon}
          icon_state={item.icon_state}
          fallback={fallback}
        />
      ) : fallback}
    </span>
  );
}

function Stats({ item }: { item: Item }) {
  return (
    <span className="vc-stats">
      <b>× {item.quantity}</b>
      {item.children > 0 && <span>内含 {item.children} 件</span>}
      {item.volume > 0 && <span>试剂 {item.volume} 单位</span>}
    </span>
  );
}

function Tag({ item }: { item: Item }) {
  return (
    <span className={'vc-tag vc-' + item.mode}>
      {item.legacy ? '旧快照' : filters[item.mode]}
    </span>
  );
}

function Storage({ cube }: { cube: Inventory }) {
  const { act, data, drawer, setDrawer, locked, submit } = cube;
  const hands = data.hands ?? [];
  const storable = hands.filter((item) => !item.error).map((item) => item.id);
  return (
    <header>
      <div className="vc-line vc-head">
        <strong className="vc-brand"><Icon name="cube" /> 虚空魔方</strong>
        <div className="vc-stats vc-grow">
          <span>数据化 <b>{data.kinds}</b> 种 · <b>{data.units}</b> 个</span>
          <span>封存 <b>{data.sealed}</b> 件</span>
        </div>
        <Tooltip
          content={data.can_gather
            ? '空出另一只手，用魔方左键点击地面物品。右键手中魔方切换模式。'
            : '拿起魔方后可切换地面收取模式。'}
        >
          <div className="vc-line">
            <span>地面收取</span>
            <Choices
              label="地面收取"
              options={gathering}
              value={data.gather}
              disabled={locked || !data.can_gather}
              onChange={(mode) => act('gather', { mode })}
            />
          </div>
        </Tooltip>
        <button type="button" aria-label="刷新库存和手持物品" title="刷新"
          disabled={locked} onClick={() => act('refresh')}>
          <Icon name="sync" />
        </button>
        <button type="button" aria-pressed={drawer === 'help'}
          onClick={() => setDrawer(drawer === 'help' ? null : 'help')}>
          <Icon name="question-circle" /> 用法
        </button>
      </div>
      <div className="vc-line vc-storage">
        <div className="vc-hands vc-grow">
          {!hands.length && (
            <div className="vc-empty-hand">
              拿起物品即可存入，也可以用手中的物品直接点击魔方。
            </div>
          )}
          {hands.map((item) => (
            <div className="vc-line vc-hand" key={item.id}>
              <b className="vc-hand-label">{item.hand}</b>
              <ItemIcon item={item} />
              <div className="vc-grow">
                <div className="vc-name" title={item.name}>{item.name}</div>
                {item.error ? (
                  <div className="vc-warning">{item.error}</div>
                ) : <Stats item={item} />}
              </div>
              <button type="button" className="vc-store"
                disabled={locked || !!item.error}
                onClick={() => act('store', { item: item.id })}>
                {item.mode === 'counted' ? '数据化存入' : '封存原物'}
              </button>
            </div>
          ))}
        </div>
        <button type="button" className="vc-store"
          disabled={locked || !storable.length}
          onClick={() => submit('store_all', storable)}>
          <Icon name="arrow-down" /> 全部存入 ({storable.length})
        </button>
      </div>
      <div className="vc-rule">
        <b>数据化会重置耐久、血迹和改名等状态。</b>
        封存保留原物与内容，不暂停计时。
      </div>
    </header>
  );
}

function Search({ cube }: { cube: Inventory }) {
  const { act, data, view, setView } = cube;
  const [text, setText] = useState(data.query ?? '');
  const timer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined);
  useEffect(() => () => clearTimeout(timer.current), []);

  function search(query: string, immediate = false) {
    clearTimeout(timer.current);
    setText(query);
    const commit = () => act('search', { query });
    if (immediate || !query) commit();
    else timer.current = setTimeout(commit, 250);
  }

  return (
    <div className="vc-line vc-toolbar">
      <div className="vc-line vc-search vc-grow">
        <Icon name="search" />
        <input
          aria-label="搜索库存名称"
          placeholder="搜索物品…"
          maxLength={100}
          value={text}
          onChange={(event) => search(event.currentTarget.value)}
          onKeyDown={(event) => {
            if (event.nativeEvent.isComposing) return;
            if (event.key === 'Enter') search(text, true);
            if (event.key === 'Escape') search('');
          }}
        />
        <button type="button" aria-label="清空搜索" title="清空搜索"
          disabled={!text} onClick={() => search('')}>
          <Icon name="times" />
        </button>
      </div>
      <Choices label="存储方式" options={filters} value={data.filter}
        onChange={(filter) => act('filter', { filter })} />
      <div className="vc-line">
        <Icon name="sort-amount-down" />
        <Choices label="排序" options={sorts} value={data.sort}
          onChange={(sort) => act('sort', { sort })} />
      </div>
      <Choices label="显示方式" options={views} value={view} onChange={setView} />
    </div>
  );
}

// Unchecked entries share one draft across list, grid and details. Once an
// entry is checked, all editors use the server's cross-page selection.
function Amount(props: {
  amount: number;
  limit: number;
  disabled: boolean;
  onChange: (amount: number) => void;
}) {
  const { amount, limit, disabled, onChange } = props;
  if (limit <= 1) return <b>× 1</b>;
  return (
    <span title="点击输入数量，也可以上下拖动">
      <NumberInput
        width="48px"
        lineHeight="24px"
        value={amount}
        minValue={1}
        maxValue={limit}
        step={1}
        disabled={disabled}
        onChange={(value) => {
          if (Number.isFinite(value)) onChange(Math.floor(value));
        }}
      />
    </span>
  );
}

function PickEditor({ cube, pick }: { cube: Inventory; pick: Selection }) {
  const { act, data, total, locked } = cube;
  const limit = Math.min(pick.quantity, data.extract_limit - total + pick.amount);
  const change = (amount: number) => act('pick', { id: pick.id, amount });
  return (
    <div className="vc-line vc-actions vc-picked">
      <span>已选</span>
      <Amount amount={pick.amount} limit={limit} disabled={locked} onChange={change} />
      {limit > 1 && (
        <button type="button" disabled={locked || pick.amount === limit}
          onClick={() => change(limit)}>
          最大 {limit}
        </button>
      )}
      <button type="button" disabled={locked} onClick={() => change(0)}>
        取消选择
      </button>
    </div>
  );
}

function draftAmount(cube: Inventory, item: Item) {
  if (item.mode === 'sealed') return 1;
  return Math.min(cube.drafts[item.id] || 1, item.quantity, cube.data.extract_limit);
}

function Select({ cube, item }: { cube: Inventory; item: Item }) {
  const { act, selected, locked, total, data } = cube;
  const checked = selected.has(item.id);
  const full = !checked && total >= data.extract_limit;
  const label = checked ? '取消选择' : '加入批量清单';
  return (
    <button type="button" className="vc-check" aria-pressed={checked}
      aria-label={label + item.name} title={full ? '本批数量已达上限' : label}
      disabled={locked || full || !!item.error}
      onClick={() => act('pick', {
        id: item.id,
        amount: checked ? 0 : draftAmount(cube, item),
      })}>
      <Icon name={checked ? 'check-square' : 'square-o'} />
    </button>
  );
}

function Actions({ cube, item }: { cube: Inventory; item: Item }) {
  const { act, data, selected, setDrafts, destination, locked } = cube;
  const pick = selected.get(item.id);
  if (pick) return <PickEditor cube={cube} pick={pick} />;
  const take = (amount: number) => act('extract', { id: item.id, amount, destination });
  const disabled = locked || !!item.error;
  const sealed = item.mode === 'sealed';
  const limit = sealed ? 1 : Math.min(item.quantity, data.extract_limit);
  const amount = draftAmount(cube, item);
  return (
    <div className="vc-line vc-actions">
      {limit > 1 && (
        <>
          <button type="button" disabled={disabled} onClick={() => take(1)}>
            取 1
          </button>
          {limit > 5 && (
            <button type="button" disabled={disabled} onClick={() => take(5)}>
              取 5
            </button>
          )}
          <button type="button" disabled={disabled} onClick={() => take(limit)}
            title={'一次取出 ' + limit + ' 个，' + destinations[destination]}>
            取最大 {limit}
          </button>
          <Amount amount={amount} limit={limit} disabled={disabled}
            onChange={(value) => setDrafts((old) => ({ ...old, [item.id]: value }))} />
        </>
      )}
      <button type="button" className="vc-primary" disabled={disabled}
        title={(sealed ? '完整取回原物品' : '取出 ' + amount + ' 个') + '，' + destinations[destination]}
        onClick={() => take(amount)}>
        {sealed ? '取回' : limit === 1 ? '取 1' : '取出'}
      </button>
    </div>
  );
}

function Catalog({ cube }: { cube: Inventory }) {
  const { data, act, inspect, selected, view, drawer } = cube;
  const { page, pages, entries, matches, query, filter, sort } = data;
  const empty = !data.kinds && !data.sealed;
  return (
    <section className="vc-inventory" aria-label="已存物品">
      <div className={'vc-catalog vc-' + view}
        key={JSON.stringify([page, query, filter, sort, view])}>
        {!entries?.length && (
          <div className="vc-empty">
            <Icon name="cube" size={2} />
            <b>{empty ? '魔方里还没有物品' : '没有匹配的物品'}</b>
            <span>{empty ? '拿起物品，从上方存入。' : '请换个关键词或筛选条件。'}</span>
          </div>
        )}
        {entries?.map((item) => (
          <article key={item.id} className="vc-entry"
            data-checked={selected.has(item.id)}
            data-current={drawer === 'detail' && data.detail?.id === item.id}>
            <Select cube={cube} item={item} />
            <button type="button" className="vc-line vc-inspect" title={item.name + ' · 查看详情'}
              onClick={() => inspect(item.id)}>
              <ItemIcon item={item} />
              <span className="vc-grow">
                <span className="vc-name">{item.name}</span>
                <span className="vc-meta"><Tag item={item} /><Stats item={item} /></span>
              </span>
              <Icon name="chevron-right" />
            </button>
            <Actions cube={cube} item={item} />
            {item.error && <div className="vc-warning">{item.error}</div>}
          </article>
        ))}
      </div>
      <div className="vc-line vc-pager">
        <span className="vc-grow">共 {matches} 条</span>
        <button type="button" aria-label="上一页" disabled={page <= 1}
          onClick={() => act('page', { page: page - 1 })}>
          <Icon name="chevron-left" /> 上一页
        </button>
        <span>{page} / {pages}</span>
        <button type="button" aria-label="下一页" disabled={page >= pages}
          onClick={() => act('page', { page: page + 1 })}>
          下一页 <Icon name="chevron-right" />
        </button>
      </div>
    </section>
  );
}

function Liquids({ item }: { item: Item }) {
  return (
    <>
      {item.liquids?.map((liquid, index) => (
        <div className="vc-liquid" key={index}>
          {liquid.name} · {liquid.volume} 单位
        </div>
      ))}
    </>
  );
}

function Contents({ items }: { items: Item[] }) {
  const { act } = useBackend<Data>();
  return (
    <div className="vc-tree">
      {items.map((item) => (
        <div className="vc-node" key={item.id}>
          <div className="vc-line">
            <div className="vc-grow">{item.name}<Stats item={item} /></div>
            {(item.children > 0 || item.volume > 0) && (
              <button type="button" aria-label={item.expanded ? '收起内容' : '展开内容'}
                aria-expanded={!!item.expanded}
                onClick={() => act('expand', { node: item.id })}>
                <Icon name={item.expanded ? 'chevron-down' : 'chevron-right'} />
              </button>
            )}
          </div>
          {!!item.expanded && (
            <>
              <Liquids item={item} />
              <Contents items={item.contents ?? []} />
            </>
          )}
        </div>
      ))}
    </div>
  );
}

function Details({ cube }: { cube: Inventory }) {
  const item = cube.data.detail;
  if (!item) return <p>点击库存中的图标或名称查看详情。</p>;
  return (
    <>
      <div className="vc-line">
        <ItemIcon item={item} />
        <div className="vc-grow">
          <b>{item.name}</b>
          <div className="vc-meta"><Tag item={item} /><Stats item={item} /></div>
        </div>
      </div>
      {item.error && <p className="vc-warning">{item.error}</p>}
      <div className="vc-detail-actions">
        <Select cube={cube} item={item} />
        <Actions cube={cube} item={item} />
      </div>
      <p className="vc-description">{item.description || '没有额外描述。'}</p>
      {item.mode === 'counted' ? (
        <p>取出时恢复默认状态，不保留原耐久、血迹、改名等自定义属性。</p>
      ) : (
        <>
          {item.integrity != null && (
            <p>耐久 {item.integrity}
              {item.max_integrity != null && ' / ' + item.max_integrity}
            </p>
          )}
          <Liquids item={item} />
          {!!item.legacy && <p>旧版快照仅恢复当时记录的属性。</p>}
          {!!item.contents?.length && (
            <>
              <h4>封存内容</h4>
              <p>随容器整体取回。最多显示 20 层、200 项。</p>
              <Contents items={item.contents} />
            </>
          )}
          {!!item.tree_limited && <p>其余内容已保留，取回容器后可查看。</p>}
        </>
      )}
    </>
  );
}

function PickList({ cube }: { cube: Inventory }) {
  return (
    <>
      <p>跨页保留已选物品。每件封存物占 1 个单位。</p>
      {!cube.picks.length && <p>勾选物品左侧的方框，可同时取出多种物品。</p>}
      {cube.picks.map((pick) => (
        <div className="vc-pick" key={pick.id}>
          <div className="vc-line">
            <b className="vc-grow">{pick.name}</b>
            <span>{pick.mode === 'sealed' ? '封存' : '库存 ' + pick.quantity}</span>
          </div>
          <PickEditor cube={cube} pick={pick} />
        </div>
      ))}
    </>
  );
}

function DrawerPanel({ cube }: { cube: Inventory }) {
  const { drawer, setDrawer, data } = cube;
  if (!drawer) return null;
  const titles = { detail: '物品详情', picks: '批量清单', help: '魔方用法' };
  return (
    <aside>
      <div className="vc-line vc-drawer-head">
        <b className="vc-grow">{titles[drawer]}</b>
        <button type="button" aria-label="收起侧栏" onClick={() => setDrawer(null)}>
          收起 <Icon name="chevron-right" />
        </button>
      </div>
      <div className="vc-drawer-body" key={drawer === 'detail' ? data.detail?.id : drawer}>
        {drawer === 'detail' && <Details cube={cube} />}
        {drawer === 'picks' && <PickList cube={cube} />}
        {drawer === 'help' && (
          <>
            <h4>开窗与存入</h4>
            <p>使用手中魔方或右键点击地上的魔方打开库存。拿物品点击魔方可以直接存入。</p>
            <h4>地面收取</h4>
            <p>主手拿魔方，另一只手留空。左键点击脚下或邻格的物品即可收取。</p>
            <p>右键手中的魔方可在单件、同类和关闭之间切换。魔方离手后恢复单件。</p>
            <p>同类模式每次最多收取同一格的 25 件同类物资。封存物只收点中的那件。</p>
            <h4>单件与批量取出</h4>
            <p>点击名称查看详情。数量可以直接输入或上下拖动。优先到手时，放不下的物品会落在脚下。</p>
            <p>勾选物品后可修改批量数量。每批最多 {data.extract_limit} 个单位，封存物整件取回。</p>
          </>
        )}
      </div>
    </aside>
  );
}

function Checkout({ cube }: { cube: Inventory }) {
  const { act, data, drawer, setDrawer, picks, total, destination, setDestination, submit, locked } = cube;
  const disabled = locked || !total;
  return (
    <footer>
      <div className="vc-line vc-checkout">
        <div className="vc-line">
          <span>取出位置</span>
          <Choices label="取出位置" options={destinations}
            value={destination} onChange={setDestination} disabled={locked} />
        </div>
        <b className="vc-grow">
          已选 {picks.length} 项 · {total} / {data.extract_limit}
        </b>
        <button type="button" aria-pressed={drawer === 'picks'}
          onClick={() => setDrawer(drawer === 'picks' ? null : 'picks')}>
          <Icon name="list-check" /> {drawer === 'picks' ? '收起清单' : '展开清单'}
        </button>
        <button type="button" disabled={disabled} onClick={() => act('clear_picks')}>
          清空选择
        </button>
        <button type="button" className="vc-primary" disabled={disabled}
          onClick={() => submit('extract_selected')}>
          <Icon name="arrow-up" /> 批量取出
        </button>
      </div>
      <div role="status" className={'vc-message vc-' + data.tone}>
        <Icon name={data.tone === 'warning' ? 'exclamation-triangle'
          : data.tone === 'success' ? 'check-circle' : 'info-circle'} />
        {data.message}
      </div>
    </footer>
  );
}

function Workspace() {
  const cube = useInventory();
  return (
    <div className="VoidCube">
      <Storage cube={cube} />
      <Search cube={cube} />
      <main>
        <Catalog cube={cube} />
        <DrawerPanel cube={cube} />
      </main>
      <Checkout cube={cube} />
    </div>
  );
}

export function VoidCube() {
  return (
    <Window width={900} height={650} title="虚空魔方" fitWorkArea>
      <Window.Content fitted>
        <Workspace />
      </Window.Content>
    </Window>
  );
}
