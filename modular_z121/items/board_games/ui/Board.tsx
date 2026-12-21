import { type KeyboardEvent, memo, useState } from 'react';
import type { TableProps } from './model';

const goFiles = 'ABCDEFGHJKLMNOPQRST';
const red = ' 帥仕相馬車炮兵';
const black = ' 將士象馬車砲卒';
const ink = '#523219';

function Wood({ width, height }: { width: number; height: number }) {
  return (
    <>
      <defs>
        <radialGradient id="bg-white" cx="34%" cy="22%" r="82%">
          <stop stopColor="#fffffc" />
          <stop offset="0.65" stopColor="#f3f0e6" />
          <stop offset="1" stopColor="#bbb4a7" />
        </radialGradient>
        <radialGradient id="bg-black" cx="34%" cy="22%" r="82%">
          <stop stopColor="#585451" />
          <stop offset="0.65" stopColor="#252221" />
          <stop offset="1" stopColor="#100e0c" />
        </radialGradient>
        <radialGradient id="bg-disc" cx="34%" cy="22%" r="82%">
          <stop stopColor="#fff1cf" />
          <stop offset="0.65" stopColor="#ecca8f" />
          <stop offset="1" stopColor="#bc864b" />
        </radialGradient>
        <pattern id="bg-grain" width="66" height="55" patternUnits="userSpaceOnUse">
          <path
            d="M6 0Q2 23 6 55M20 0Q20 18 19 27T20 55M42 0Q39 23 42 55M50 0Q56 28 50 55M54 0Q60 22 54 55"
            fill="none"
            stroke="#865121"
            opacity=".12"
          />
        </pattern>
      </defs>
      <rect width={width} height={height} rx="6" fill="#724528" />
      <rect x="4" y="4" width={width - 8} height={height - 8} rx="3" fill="#e7bb79" stroke="#b48349" strokeWidth="3" />
      <rect x="6" y="6" width={width - 12} height={height - 12} fill="url(#bg-grain)" stroke="#88562e" />
    </>
  );
}

function GoGrid({ size, step }: { size: number; step: number }) {
  const max = (size - 1) * step;
  const edge = size === 9 ? 2 : 3;
  const mid = (size - 1) / 2;
  const stars = [edge, mid, size - 1 - edge];
  return (
    <g fill={ink}>
      {Array.from({ length: size }, (_, i) => (
        <g key={i}>
          <path stroke={ink} strokeWidth="1" d={`M0 ${i * step}h${max}M${i * step} 0v${max}`} />
          <text x={i * step} y={max + 24} fontSize="13">{goFiles[i]}</text>
          <text x={-23} y={i * step} fontSize="13">{size - i}</text>
        </g>
      ))}
      <rect width={max} height={max} stroke={ink} fill="none" strokeWidth="2" />
      {stars.map((x) => stars.map((y) =>
        size === 9 && (x === mid) !== (y === mid) ? null : (
          <circle key={x + '-' + y} cx={x * step} cy={y * step} r="4" />
        )
      ))}
    </g>
  );
}

function XiangqiGrid({ step }: { step: number }) {
  const width = 8 * step;
  return (
    <g fill={ink}>
      <g stroke={ink} fill="none" strokeWidth="1.5">
        {Array.from({ length: 10 }, (_, i) => (
          <path key={i} d={`M0 ${i * step}h${width}`} />
        ))}
        {Array.from({ length: 9 }, (_, i) => (
          <path key={i} d={`M${i * step} 0v${4 * step}m0 ${step}v${4 * step}`} />
        ))}
        <rect width={width} height={9 * step} strokeWidth="2.3" />
        {[0, 7].map((y) => (
          <path
            key={y}
            d={`M${3 * step} ${y * step}l${2 * step} ${2 * step}m0 ${-2 * step}l${-2 * step} ${2 * step}`}
          />
        ))}
        {[2, 3, 6, 7].map((y) =>
          (y === 2 || y === 7 ? [1, 7] : [0, 2, 4, 6, 8]).map((x) => (
            <g key={y + '-' + x} transform={`translate(${x * step} ${y * step})`}>
              {x > 0 && <path d="M-13 -5H-5V-13M-13 5H-5V13" />}
              {x < 8 && <path d="M13 -5H5V-13M13 5H5V13" />}
            </g>
          )),
        )}
      </g>
      <text x={step * 2} y={4.5 * step} fontSize="32">楚 河</text>
      <text x={step * 6} y={4.5 * step} fontSize="32">漢 界</text>
    </g>
  );
}

function XiangqiPiece({ piece }: { piece: number }) {
  const color = piece > 0 ? '#9f291e' : '#27231b';
  return (
    <>
      <circle cx="1" cy="3" r="24" fill="#4f2d1b94" />
      <circle r="24" fill="url(#bg-disc)" stroke="#88552d" strokeWidth="1.6" />
      <circle r="20.5" fill="none" stroke={color} strokeWidth="1.4" />
      <text y="-1" fill={color} fontSize="31">
        {piece > 0 ? red[piece] : black[-piece]}
      </text>
    </>
  );
}

function GoStone({ piece, last, dead }: { piece: number; last: boolean; dead: boolean }) {
  return (
    <>
      <circle cx="1" cy="2" r="15" fill="#50361f88" />
      <circle r="15" fill={piece > 0 ? 'url(#bg-black)' : 'url(#bg-white)'} opacity={dead ? 0.55 : 1} />
      {dead ? (
        <path d="M-8 -8L8 8M-8 8L8 -8" stroke="#cc3423" strokeWidth="4" />
      ) : last && (
        <circle r="7" fill="none" stroke={piece > 0 ? '#fff5d9' : '#ac3823'} strokeWidth="2" />
      )}
    </>
  );
}

function GameBoard({ data, send }: TableProps) {
  const [selection, select] = useState({ index: 0, token: '' });
  const selected = selection.token === data.token ? selection.index : 0;
  const go = data.game === 'go';
  const files = go ? data.size : 9;
  const ranks = go ? data.size : 10;
  const step = go ? 32 : 58;
  const pad = go ? 40 : 37;
  const width = 2 * pad + (files - 1) * step;
  const height = 2 * pad + (ranks - 1) * step;
  const flipped = !go && data.self === 2;
  const moving = !data.paused && data.stage === 'play' && data.self === data.turn;
  const marking = !data.paused && data.stage === 'scoring' && !!data.self;
  const legal = data.legal?.[selected] || [];
  const dead = new Set(data.dead);
  const [cursor, setCursor] = useState(Math.floor(ranks / 2) * files + Math.floor(files / 2));
  const indexAt = (pos: number) => flipped ? files * ranks - pos : pos + 1;

  function click(index: number) {
    const piece = data.cells[index - 1];
    if (marking && piece) {
      send('mark', { target: index });
    } else if (moving) {
      if (go) {
        if (!piece) {
          send('move', { origin: 0, target: index });
        }
      } else if (selected && legal.includes(index)) {
        send('move', { origin: selected, target: index });
        select({ index: 0, token: '' });
      } else {
        select({
          index: selected !== index && data.legal?.[index]?.length ? index : 0,
          token: data.token,
        });
      }
    }
  }

  function navigate(event: KeyboardEvent<SVGSVGElement>) {
    if (!moving && !marking) {
      return;
    }
    const file = cursor % files;
    const row = Math.floor(cursor / files);
    switch (event.key) {
      case 'ArrowLeft': if (file > 0) setCursor(cursor - 1); break;
      case 'ArrowRight': if (file < files - 1) setCursor(cursor + 1); break;
      case 'ArrowUp': if (row > 0) setCursor(cursor - files); break;
      case 'ArrowDown': if (row < ranks - 1) setCursor(cursor + files); break;
      case 'Enter':
      case ' ': if (!event.repeat) click(indexAt(cursor)); break;
      default: return;
    }
    event.preventDefault();
    event.stopPropagation();
  }

  function point(x: number, y: number) {
    const pos = y * files + x;
    const index = indexAt(pos);
    const piece = data.cells[index - 1];
    const last = data.target === index;
    const active = selected === index;
    const target = legal.includes(index);
    const crossed = dead.has(index);
    const enabled = marking ? !!piece :
      moving && (go ? !piece : target || !!data.legal?.[index]?.length);
    const coordinate = go ? goFiles[x] + (ranks - y) : '第' + (x + 1) + '列第' + (y + 1) + '行';
    const name = !piece ? '空位' : go ? (piece > 0 ? '黑子' : '白子')
      : piece > 0 ? '红' + red[piece] : '黑' + black[-piece];
    return (
      <g
        id={'bg-point-' + pos}
        key={pos}
        transform={`translate(${x * step} ${y * step})`}
        role="gridcell"
        aria-label={coordinate + ' ' + name + (crossed ? ' 死子' : '') + (target ? ' 可走' : '')}
        aria-selected={active || crossed}
        className={enabled ? 'bg-point' : ''}
        onClick={() => click(index)}
      >
        {!!piece && (go
          ? <GoStone piece={piece} last={last} dead={crossed} />
          : <XiangqiPiece piece={piece} />)}
        {!go && index === data.origin && (
          <circle r="20" fill="none" stroke="#8e5229" strokeWidth="2" strokeDasharray="5 4" />
        )}
        {!go && (active || last) && (
          <circle r="26" fill="none" stroke={active ? '#077055' : '#6a4f2e'} strokeWidth="3.5" />
        )}
        {target && (piece ? (
          <circle r="26" fill="none" stroke="#00654d" strokeWidth="4" strokeDasharray="12 4" />
        ) : (
          <circle r="9" fill="#11664f" stroke="#efdeae" strokeWidth="1.5" />
        ))}
        {enabled && (go && !marking ? (
          <circle className="bg-hover" r="14" fill={data.self === 1 ? '#151514' : '#fff'} fillOpacity=".6" />
        ) : (
          <circle className="bg-hover" r={go ? 14 : 26} fill="none" stroke="#0f795b" strokeWidth="3" />
        ))}
        {pos === cursor && (
          <rect
            className="bg-cursor"
            x={1 - step / 2} y={1 - step / 2}
            width={step - 2} height={step - 2}
            fill="none" stroke="#1751ad" strokeWidth="2"
          />
        )}
        <rect x={-step / 2} y={-step / 2} width={step} height={step} fill="transparent" />
      </g>
    );
  }

  return (
    <div className="bg-field">
      <svg
        viewBox={`0 0 ${width} ${height}`}
        role="grid"
        aria-label={go ? '围棋棋盘' : '象棋棋盘'}
        aria-readonly={!moving && !marking}
        aria-activedescendant={'bg-point-' + cursor}
        tabIndex={moving || marking ? 0 : -1}
        onKeyDown={navigate}
      >
        <g aria-hidden="true">
          <Wood width={width} height={height} />
          <g transform={`translate(${pad} ${pad})`}>
            {go ? <GoGrid size={files} step={step} /> : <XiangqiGrid step={step} />}
          </g>
        </g>
        <g role="rowgroup" transform={`translate(${pad} ${pad})`}>
          {Array.from({ length: ranks }, (_, y) => (
            <g key={y} role="row">
              {Array.from({ length: files }, (_, x) => point(x, y))}
            </g>
          ))}
        </g>
      </svg>
    </div>
  );
}

// Clock-only updates share the same position token. Keep the current selection
// until a move, seat change or an edit of the scoring marks invalidates it.
export const Board = memo(
  GameBoard,
  (a, b) => a.data.token === b.data.token && a.data.self === b.data.self,
);
