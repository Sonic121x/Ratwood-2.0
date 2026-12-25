import { matchesPinyin } from '../../pinyin';
import { type ReactNode, useEffect, useMemo, useState } from 'react';
import {
  Button,
  Icon,
  Input,
  NumberInput,
  ProgressBar,
} from 'tgui-core/components';
import { useBackend } from '../../../tgui/packages/tgui/backend';
import { Window } from '../../../tgui/packages/tgui/layouts';

type Entry = { id: string; name: string; alias?: string };
type Reagent = Entry & { color: string; description: string };
type Container = Entry & { capacity: number; image?: string };
type Data = {
  reagents: Reagent[];
  containers: Container[];
  defaultContainer: string;
  ticket: number;
  notice?: string;
  error: boolean | number;
};

const pageSize = 24;

function normalize(text: string) {
  return text.toLowerCase().replace(/[\s\p{P}\p{S}]+/gu, '');
}

function Catalog<T extends Entry>(props: {
  title: string;
  icon: string;
  items: T[];
  selected?: ReactNode;
  render: (item: T) => ReactNode;
}) {
  const { title, icon, items, selected, render } = props;
  const [query, setQuery] = useState('');
  const [page, setPage] = useState(0);
  const matches = useMemo(() => {
    const term = normalize(query);
    if (!term) return items;
    const exact: T[] = [];
    const partial: T[] = [];
    for (const entry of items) {
      const leaf = entry.id.slice(entry.id.lastIndexOf('/') + 1);
      const keys = [entry.name, entry.id, leaf, entry.alias || ''].map(normalize);
      if (keys.includes(term)) {
        exact.push(entry);
      } else if (keys.some((key) => key.includes(term)) ||
        matchesPinyin(keys[0], term) || matchesPinyin(keys[3], term)) {
        partial.push(entry);
      }
    }
    return exact.concat(partial);
  }, [items, query]);
  const pages = Math.ceil(matches.length / pageSize);

  function search(text: string) {
    setQuery(text);
    setPage(0);
  }

  return (
    <div className="rs-panel">
      <div className="rs-line">
        <strong>
          <Icon name={icon} /> {title}
        </strong>
        <span className="rs-grow">{matches.length} 项</span>
        {pages > 1 && (
          <>
            <Button
              icon="chevron-left"
              tooltip="上一页"
              disabled={!page}
              onClick={() => setPage(page - 1)}
            />
            {page + 1} / {pages}
            <Button
              icon="chevron-right"
              tooltip="下一页"
              disabled={page + 1 >= pages}
              onClick={() => setPage(page + 1)}
            />
          </>
        )}
      </div>
      {selected}
      <div className="rs-line">
        <Input
          fluid
          value={query}
          placeholder={'搜索' + title + '的中文名、英文名或路径'}
          onChange={search}
        />
        <Button
          icon="times"
          disabled={!query}
          tooltip="清空搜索"
          onClick={() => search('')}
        />
      </div>
      <div key={query + ':' + page} className="rs-scroll">
        {!matches.length && <div className="rs-empty">没有匹配项</div>}
        {matches.slice(page * pageSize, (page + 1) * pageSize).map(render)}
      </div>
    </div>
  );
}

function Swatch({ color }: { color: string }) {
  return <span className="rs-swatch" style={{ backgroundColor: color }} />;
}

function Vessel({ item }: { item: Container }) {
  return (
    <>
      {item.image ? (
        <img
          alt=""
          width={32}
          height={32}
          src={'data:image/png;base64,' + item.image}
        />
      ) : (
        <Icon name="wine-bottle" width="32px" textAlign="center" />
      )}
      <div className="rs-grow">
        <b>{item.name}</b>
        <div className="rs-path">{item.id}</div>
      </div>
      <b>{item.capacity} 单位</b>
    </>
  );
}

// Keep the entire recipe in tenths so a full container never overflows by rounding.
type Dose = { reagent: Reagent; tenths: number };

export function ReagentSpawner() {
  const { data, act } = useBackend<Data>();
  const [containerId, setContainerId] = useState(data.defaultContainer);
  const [doses, setDoses] = useState<Dose[]>([]);
  const [noReact, setNoReact] = useState(false);
  const [cooldown, setCooldown] = useState(false);
  const container = data.containers.find((item) => item.id === containerId);
  const capacity = Math.round((container?.capacity || 0) * 10);
  const total = doses.reduce((sum, dose) => sum + dose.tenths, 0);
  const remaining = capacity - total;
  const addAmount = remaining > 0 ? Math.min(remaining, 100) : 100;
  const ready = !!container && total > 0 && remaining >= 0 && !cooldown;

  useEffect(() => {
    if (!cooldown) return;
    const timer = setTimeout(() => setCooldown(false), 600);
    return () => clearTimeout(timer);
  }, [cooldown]);

  function add(reagent: Reagent, delta: number) {
    setDoses((old) => {
      const present = old.find((dose) => dose.reagent.id === reagent.id);
      if (!present) return [...old, { reagent, tenths: delta }];
      const tenths = present.tenths + delta;
      if (tenths === 0) return old.filter((dose) => dose !== present);
      return old.map((dose) => (dose === present ? { reagent, tenths } : dose));
    });
  }

  function spawn() {
    if (!ready || !container) return;
    act('spawn', {
      container: container.id,
      recipe: JSON.stringify(
        doses.map(({ reagent, tenths }) => ({ id: reagent.id, tenths })),
      ),
      noReact: Number(noReact),
      ticket: data.ticket,
    });
    setCooldown(true);
  }

  return (
    <Window title="生成试剂" width={960} height={680} fitWorkArea>
      <Window.Content>
        <style>{styles}</style>
        <div className="ReagentSpawner">
          <Catalog
            title="试剂库"
            icon="flask"
            items={data.reagents}
            render={(reagent) => (
              <div key={reagent.id} className="rs-row">
                <div className="rs-line">
                  <Swatch color={reagent.color} />
                  <b className="rs-grow">{reagent.name}</b>
                  <Button icon="plus" onClick={() => add(reagent, addAmount)}>
                    {addAmount / 10} 单位
                  </Button>
                  <Button
                    disabled={remaining <= 0}
                    tooltip="用此试剂填满剩余容量"
                    onClick={() => add(reagent, remaining)}
                  >
                    填满
                  </Button>
                </div>
                <div className="rs-path">{reagent.id}</div>
                {reagent.description && (
                  <div className="rs-description" title={reagent.description}>
                    {reagent.description}
                  </div>
                )}
              </div>
            )}
          />
          <Catalog
            title="容器"
            icon="wine-bottle"
            items={data.containers}
            selected={
              container && (
                <div className="rs-line rs-selected">
                  <Icon name="check" />
                  <Vessel item={container} />
                </div>
              )
            }
            render={(item) => (
              <button
                key={item.id}
                type="button"
                className="rs-row rs-line"
                aria-pressed={item.id === containerId}
                onClick={() => setContainerId(item.id)}
              >
                <Vessel item={item} />
              </button>
            )}
          />
          <div className="rs-panel">
            <div className="rs-line">
              <strong>
                <Icon name="vials" /> 当前配方
              </strong>
              <span className="rs-grow">{doses.length} 种</span>
              <Button
                icon="trash"
                disabled={!doses.length}
                onClick={() => setDoses([])}
              >
                清空配方
              </Button>
            </div>
            <div className="rs-scroll">
              {!doses.length && (
                <div className="rs-empty">
                  从试剂库添加试剂，或点击「填满」装满容器。
                  <br />
                  生成时会清空新容器的预装液体。
                </div>
              )}
              {doses.map(({ reagent, tenths }) => (
                <div className="rs-row" key={reagent.id}>
                  <div className="rs-line">
                    <Swatch color={reagent.color} />
                    <b className="rs-grow">{reagent.name}</b>
                    <Button
                      icon="minus"
                      disabled={tenths <= 1}
                      tooltip="减少 0.1 单位"
                      onClick={() => add(reagent, -1)}
                    />
                    <NumberInput
                      value={tenths / 10}
                      minValue={0.1}
                      maxValue={Math.max(9999, tenths / 10)}
                      step={0.1}
                      width="6em"
                      format={(value) => value.toFixed(1)}
                      onChange={(value) =>
                        add(reagent, Math.round(value * 10) - tenths)
                      }
                    />
                    <Button
                      icon="plus"
                      tooltip="增加 0.1 单位"
                      onClick={() => add(reagent, 1)}
                    />
                    <Button
                      disabled={remaining <= 0}
                      tooltip="填满剩余容量"
                      onClick={() => add(reagent, remaining)}
                    >
                      填满
                    </Button>
                    <Button
                      icon="times"
                      color="bad"
                      tooltip="移除试剂"
                      onClick={() => add(reagent, -tenths)}
                    />
                  </div>
                  <div className="rs-path">{reagent.id}</div>
                </div>
              ))}
            </div>
          </div>
          <div className="rs-footer rs-panel">
            <div className="rs-line">
              <ProgressBar
                value={total}
                maxValue={capacity || 1}
                color={remaining < 0 ? 'bad' : '#24776f'}
              >
                {total / 10} / {capacity / 10} 单位
              </ProgressBar>
              {remaining < 0 ? (
                <b className="rs-error">
                  超出 {-remaining / 10} 单位，请减量或更换容器
                </b>
              ) : (
                <b>剩余 {remaining / 10} 单位</b>
              )}
              <Button.Checkbox
                checked={noReact}
                tooltip="保留本次装填的配比，之后的混合仍按游戏规则反应"
                onClick={() => setNoReact(!noReact)}
              >
                本次装填不反应
              </Button.Checkbox>
              <Button
                className="rs-spawn"
                icon="flask"
                disabled={!ready}
                onClick={spawn}
              >
                生成试剂
              </Button>
            </div>
            {data.notice && (
              <div
                role="status"
                className={data.error ? 'rs-error' : 'rs-result'}
              >
                {data.notice}
              </div>
            )}
          </div>
        </div>
      </Window.Content>
    </Window>
  );
}

const styles = `
  .ReagentSpawner {
    --button-background-default: #305069;
    --button-background-selected: #16766d;
    --button-color-transparent: #c5f5ed;
    --input-background: #101b26;
    --input-border-color: #456277;
    --input-border-color-focus: #64cabb;
    --input-color: #edf6f6;
    --input-color-placeholder: #a2bece;
    --number-input-background: #162331;
    --number-input-border-color: #456277;
    --number-input-border-color-active: #c5f5ed;
    --number-input-color: #edf6f6;
    --progress-bar-background: #101b26;
    display: grid;
    grid-template-columns: minmax(310px, 45fr) minmax(370px, 55fr);
    grid-template-rows: minmax(190px, 46fr) minmax(140px, 54fr) auto;
    gap: 7px;
    height: 100%;
    overflow: auto;
    line-height: 1.4;
    color: #edf6f6;
    font-variant-numeric: tabular-nums;
  }
  .ReagentSpawner > :first-child { grid-row: span 2; }
  .ReagentSpawner .Button, .ReagentSpawner .NumberInput { margin: 0; }
  .ReagentSpawner .Input { flex: 1; min-width: 0; }
  .rs-panel {
    display: flex;
    flex-direction: column;
    gap: 7px;
    padding: 8px;
    min-height: 0;
    background: #162331;
    border: 1px solid #385064;
    border-radius: 4px;
  }
  .rs-panel strong { color: #abe2da; font-size: 14px; }
  .rs-panel span.rs-grow, .rs-empty { color: #b3c4d3; }
  .rs-line { display: flex; align-items: center; gap: 6px; }
  .rs-grow { flex: 1; min-width: 0; overflow-wrap: anywhere; }
  .rs-scroll { flex: 1; overflow-y: auto; background: #101b26; }
  .rs-empty { text-align: center; padding: 22px 6px; }
  .rs-row { padding: 7px 9px; border-bottom: 1px solid #2b4051; }
  .rs-row:hover { background: #213548; }
  button.rs-row {
    font: inherit;
    color: inherit;
    cursor: var(--cursor-pointer);
    background: transparent;
    width: 100%;
    text-align: left;
    border: 0;
    border-bottom: 1px solid #2b4051;
  }
  button.rs-row[aria-pressed=true] { background: #204345; }
  .rs-line img { image-rendering: pixelated; object-fit: contain; }
  .rs-selected {
    padding: 4px 8px;
    background: #204345;
    color: #c5f5ed;
    border-left: 3px solid #64cabb;
  }
  .rs-swatch {
    width: 13px;
    height: 13px;
    flex-shrink: 0;
    border-radius: 50%;
    border: 1px solid #ffffff70;
  }
  .rs-path {
    font: 12px/1.35 Consolas, monospace;
    overflow-wrap: anywhere;
    color: #a2bece;
    user-select: text;
    margin-top: 2px;
  }
  .rs-description {
    color: #d1dee6;
    margin-top: 3px;
    overflow-wrap: anywhere;
    display: -webkit-box;
    -webkit-line-clamp: 2;
    -webkit-box-orient: vertical;
    overflow: hidden;
  }
  .rs-footer { grid-column: span 2; }
  .rs-footer .ProgressBar { flex: 1; }
  .rs-footer .rs-spawn {
    min-width: 116px;
    text-align: center;
    font-weight: bold;
    line-height: 30px;
  }
  .rs-spawn:not(.Button--disabled) { --color: #16766d; }
  .rs-error { color: #ff998d; }
  .rs-result { color: #a5e7c3; }
  .rs-footer [role=status] { overflow-wrap: anywhere; max-height: 4em; overflow-y: auto; }
`;
