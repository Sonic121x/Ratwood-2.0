import { createContext, memo, type ReactNode, useContext, useMemo } from 'react';

const digits = '〇一二三四五六七八九';
const honors = ['东', '南', '西', '北', '白', '发', '中'];
const red = '#b22621';
const jade = '#08664a';
const ink = '#17304b';

export function wind(kind: number) {
  return honors[kind - 28] ?? '';
}

function isRed(tile: number) {
  return tile === 17 || tile === 53 || tile === 89;
}

// Zero-based for rendering. A red five shares the kind of its three plain copies.
export function tileKind(tile: number) {
  return Math.floor((tile - 1) / 4);
}

function doraKind(indicator: number) {
  const kind = tileKind(indicator);
  if (kind < 27 && kind % 9 === 8) return kind - 8;
  if (kind === 30) return 27; // North to East
  if (kind === 33) return 31; // Red to White
  return kind + 1;
}

const DoraKinds = createContext<ReadonlySet<number> | null>(null);

// Only revealed indicators participate. At settlement a riichi winner can add
// the revealed ura indicators locally without applying them to the other seats.
export function DoraLights({ indicators, children }: {
  indicators: number[];
  children: ReactNode;
}) {
  const outer = useContext(DoraKinds);
  const [a, b, c, d, e] = indicators;
  const kinds = useMemo(() => {
    const result = new Set<number>(outer ?? []);
    for (const indicator of [a, b, c, d, e]) {
      if (indicator) result.add(doraKind(indicator));
    }
    return result;
  }, [outer, a, b, c, d, e]);
  return <DoraKinds.Provider value={kinds}>{children}</DoraKinds.Provider>;
}

export function orderedHand(hand: number[], drawn?: number) {
  return drawn && hand.includes(drawn)
    ? [...hand.filter((tile) => tile !== drawn), drawn]
    : hand;
}

export function tileName(tile: number) {
  if (!tile) return '牌背';
  const kind = tileKind(tile);
  if (kind >= 27) return honors[kind - 27];
  return (isRed(tile) ? '赤' : '') + digits[kind % 9 + 1] + '万筒索'[Math.floor(kind / 9)];
}

// Coordinates in the 30 × 42 face, shared by circles and bamboo.
const points: [number, number][][] = [
  [],
  [[15, 21]],
  [[15, 12], [15, 30]],
  [[7, 9], [15, 21], [23, 33]],
  [[8, 11], [22, 11], [8, 31], [22, 31]],
  [[8, 8], [22, 8], [15, 21], [8, 34], [22, 34]],
  [[8, 8], [22, 8], [8, 21], [22, 21], [8, 34], [22, 34]],
  [[15, 6], [8, 16], [22, 16], [8, 26], [22, 26], [8, 36], [22, 36]],
  [[8, 6], [22, 6], [8, 16], [22, 16], [8, 26], [22, 26], [8, 36], [22, 36]],
  [[6, 9], [15, 9], [24, 9], [6, 21], [15, 21], [24, 21], [6, 33], [15, 33], [24, 33]],
];

function Circles({ rank, aka }: { rank: number; aka: boolean }) {
  if (rank === 1) {
    return (
      <g fill="none" stroke={ink} strokeWidth="1.8">
        <circle cx="15" cy="21" r="12" />
        <circle cx="15" cy="21" r="9" stroke={jade} strokeDasharray="2 1.5" />
        <circle cx="15" cy="21" r="6" />
        <circle cx="15" cy="21" r="3.5" fill={red} stroke="none" />
      </g>
    );
  }
  const radius = rank <= 5 ? 5.25 : rank === 6 ? 4.7 : 3.65;
  return (
    <>
      {points[rank].map(([x, y], i) => {
        const color =
          aka || (rank === 5 && i === 2) || (rank === 6 && i > 1) ||
          (rank === 7 && i === 0) || (rank === 9 && i >= 6)
            ? red
            : (rank === 2 && i === 0) || (rank === 3 && i === 2) ||
                (rank === 9 && i < 3)
              ? jade : ink;
        return (
          <g key={i} fill={color}>
            <circle cx={x} cy={y} r={radius} />
            <circle cx={x} cy={y} r={radius * 0.49} fill="none" stroke="#fff8e7" strokeWidth="1" />
          </g>
        );
      })}
    </>
  );
}

function Bamboo({ rank, aka }: { rank: number; aka: boolean }) {
  if (rank === 1) {
    return (
      <g>
        <path d="M20 10 Q19 3 15 5 L12 2 L13 6 Q8 11 17 14 Q6 13 4 24 Q15 25 18 20 Q23 16 17 10Z" fill={jade} />
        <path d="M18 7 L26 10 L19 11Z M17 18 Q28 21 21 35 Q20 26 14 24Z" fill={red} />
        <path d="M6 22 Q10 16 17 16 L11 22Z M13 21 L7 38 L14 31 L15 36 L18 24Z" fill={ink} />
        <circle cx="15" cy="8" r="1.25" fill="#fff8e7" />
        <path d="M10 24 L6 30 M17 24 L12 35" stroke="#e5b754" strokeWidth="1.4" />
      </g>
    );
  }
  const scale = rank < 5 ? 1.25 : rank < 7 ? 1 : 0.8;
  return (
    <>
      {points[rank].map(([x, y], i) => {
        const hot = aka || (rank === 5 && i === 2) || (rank === 7 && i === 0) || (rank === 9 && i % 3 === 1);
        const angle = rank === 8 ? [1, -1, -1, 1][i % 4] * 30 : 0;
        return (
          <g key={i} transform={`translate(${x} ${y}) rotate(${angle}) scale(${scale})`} fill={hot ? red : jade}>
            <rect x="-2.65" y="-5.6" width="5.3" height="11.2" rx="1.4" />
            <path d="M-3.5 -4 H3.5 M-3.5 0 H3.5 M-3.5 4 H3.5" stroke={hot ? red : jade} strokeWidth="1.5" />
            <path d="M-0.6 -3.4 V-0.7 M-0.6 0.7 V3.4" stroke="#fff6ce" strokeWidth="1" />
          </g>
        );
      })}
    </>
  );
}

function TileFace({ tile }: { tile: number }) {
  const kind = tileKind(tile);
  const rank = kind % 9 + 1;
  const aka = isRed(tile);
  if (kind < 9) {
    return (
      <>
        <text x="15" y="19" fontSize="20" fill={aka ? red : ink}>{digits[rank]}</text>
        <text x="15" y="37" fontSize="19" fill={red}>萬</text>
      </>
    );
  }
  if (kind < 18) return <Circles rank={rank} aka={aka} />;
  if (kind < 27) return <Bamboo rank={rank} aka={aka} />;
  if (kind === 31) {
    return (
      <g fill="none" stroke={ink}>
        <rect x="5" y="6" width="20" height="30" rx="1" strokeWidth="2.5" />
        <rect x="8" y="9" width="14" height="24" strokeWidth="1" />
      </g>
    );
  }
  return (
    <text x="15" y="30" fill={kind === 33 ? red : kind === 32 ? jade : ink} fontSize="27">
      {kind === 32 ? '發' : honors[kind - 27]}
    </text>
  );
}

export const Tile = memo(function Tile(props: {
  tile: number;
  side?: boolean;
  last?: boolean;
  taken?: boolean;
  indicator?: boolean;
  matched?: boolean;
}) {
  const { tile, side, last, taken, indicator, matched } = props;
  const kinds = useContext(DoraKinds);
  const dora = !!tile && !indicator && kinds && (isRed(tile) || kinds.has(tileKind(tile)));
  const label = tileName(tile) + (dora ? '（宝牌）' : '') + (matched ? '（同牌）' : '')
    + (taken ? '（已被鸣走）' : '') + (last ? '（最新弃牌）' : '');
  return (
    <span
      className={'mj-tile' + (side ? ' mj-side' : '') + (last ? ' mj-last' : '')
        + (taken ? ' mj-taken' : '') + (dora ? ' mj-dora' : '') + (matched ? ' mj-match' : '')}
      role="img"
      title={label}
      aria-label={label}
    >
      <span className={tile ? 'mj-face' : 'mj-face mj-back'}>
        {!!tile && (
          <svg viewBox="0 0 30 42" textAnchor="middle" aria-hidden="true">
            <TileFace tile={tile} />
            {isRed(tile) && <path d="M0 0 H8 L0 8Z" fill={red} />}
          </svg>
        )}
      </span>
    </span>
  );
});
