import { useState } from 'react';

import type { Choice, TableProps } from './MahjongTable';
import { orderedHand, Tile, tileName } from './Tiles';

const labels = {
  tsumo: '自摸', ron: '荣和', riichi: '立直',
  chi: '吃', pon: '碰', kan: '明杠', ankan: '暗杠', kakan: '加杠',
  abort: '九种九牌', pass: '过', discard: '打出',
};

const assists = [
  ['auto_win', '自动和牌', '可荣和或自摸时自动和牌'],
  ['auto_discard', '自动摸切', '摸牌后自动打出新牌，自摸选择优先'],
  ['no_calls', '禁止鸣牌', '自动跳过吃、碰、明杠，仍可荣和'],
] as const;

function Timer({ data }: Pick<TableProps, 'data'>) {
  if (data.clock === 'unlimited') return <span className="mj-sub">不限时</span>;
  if (data.seconds < 0) return null;
  return (
    <span className={'mj-time' + (data.seconds + data.bank <= 5 ? ' mj-urgent' : '')}>
      {Math.ceil(data.seconds)} 秒
      <span>长考 {Math.ceil(data.bank)} 秒</span>
    </span>
  );
}

// Mounted anew when the server changes the turn or control token. A timer
// refresh for this choice must not lose the player's pending selection.
export function Controls({ data, send, selected, select }: TableProps & {
  selected: number;
  select: (tile: number) => void;
}) {
  const [declare, setDeclare] = useState(false);
  const [preview, setPreview] = useState<number[]>([]);
  const options = data.options;
  const discards = new Map<number, number>();
  const actions: Choice[] = [];
  let canDeclare = false;
  for (const [i, option] of options.entries()) {
    if (option.type === 'riichi' || option.type === 'discard') {
      if (option.type === 'riichi') canDeclare = true;
      if (option.type === (declare ? 'riichi' : 'discard')) {
        discards.set(option.tiles[0], i + 1);
      }
    } else {
      actions.push(option);
    }
  }
  const drawn = data.drawn;
  const hand = orderedHand(data.hand, drawn);
  const canDiscard = discards.size > 0;
  const selectedIndex = discards.get(selected);
  const waits = selectedIndex ? options[selectedIndex - 1].waits : undefined;
  const hint = selected
    ? selectedIndex
      ? '再点一次' + (declare ? '立直并打出' : '打出') + tileName(selected)
      : '查看' + tileName(selected) + ' · 再点一次取消'
    : declare ? '选择立直的宣言牌'
      : canDiscard ? '选牌后再点一次打出' : data.message;

  function chooseTile(tile: number) {
    if (selected !== tile) {
      select(tile);
      return;
    }
    if (selectedIndex) send('choose', { index: selectedIndex });
    select(0);
  }

  return (
    <div className="mj-panel">
      {!!waits?.length && (
        <div className="mj-waits" role="status">
          <span className="mj-wait-title">打{tileName(selected)}<strong>听牌</strong></span>
          {waits.map((wait) => (
            <span key={wait.kind} className={'mj-wait' + (wait.remaining === 0 ? ' mj-exhausted' : '')}>
              <Tile tile={wait.kind * 4} />
              <span>剩余 <b>{wait.remaining}</b> 张</span>
              {!!wait.no_yaku && <span className="mj-tag mj-alert">无役</span>}
            </span>
          ))}
        </div>
      )}
      <div className="mj-decisions">
        <div className="mj-status">
          {!!data.furiten && <span className="mj-tag mj-alert" title="振听期间只能自摸">振听</span>}
          <span role="status" title={hint}>{hint}</span>
          {options.length > 0 && <Timer data={data} />}
        </div>
        <div className="mj-actions">
          {canDeclare && (
            <button
              type="button" className="mj-brass" aria-pressed={declare}
              onClick={() => { select(0); setDeclare(!declare); }}
            >
              {declare ? '取消立直' : '立直'}
            </button>
          )}
          {!declare && actions.map((option) => {
            const index = options.indexOf(option) + 1;
            const { type, tiles, called } = option;
            const win = type === 'tsumo' || type === 'ron';
            const meld = ['chi', 'pon', 'kan', 'ankan', 'kakan'].includes(type);
            const label = labels[type] + (called ? ' ' + tileName(called) : '');
            return (
              <button
                key={index} type="button" className={win ? 'mj-win' : type === 'pass' ? '' : 'mj-brass'}
                title={meld ? label + '，使用 ' + tiles.map(tileName).join('、') : label}
                onMouseEnter={() => meld && setPreview(tiles)}
                onMouseLeave={() => setPreview([])}
                onFocus={() => meld && setPreview(tiles)}
                onBlur={() => setPreview([])}
                onClick={() => send('choose', { index })}
              >
                {label}
                {meld && <span className="mj-row">{tiles.map((t) => <Tile key={t} tile={t} />)}</span>}
              </button>
            );
          })}
        </div>
      </div>
      <div className="mj-hand" aria-label="我的手牌">
        {hand.map((tile) => {
          const active = tile === selected || preview.includes(tile);
          const enabled = discards.has(tile);
          return (
            <button
              key={tile} type="button"
              aria-label={tileName(tile) + (tile === drawn ? '，刚摸入' : '') + (enabled ? '' : '，仅查看同牌')}
              aria-pressed={active}
              className={(tile === drawn ? 'mj-drawn ' : '') + (canDiscard && !enabled ? 'mj-locked ' : '')
                + (tile === selected ? 'mj-selected' : '')}
              onClick={() => chooseTile(tile)}
            >
              <Tile tile={tile} />
            </button>
          );
        })}
      </div>
      <div className="mj-assists">
        {assists.map(([key, title, desc]) => (
          <label key={key} title={desc}>
            <input
              type="checkbox" checked={!!data[key]}
              onChange={() => send('toggle', { key })}
            />
            {title}
          </label>
        ))}
      </div>
    </div>
  );
}
