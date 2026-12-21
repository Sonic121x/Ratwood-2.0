import type { ActFunctionType } from '../../../../tgui/packages/tgui/backend';

export const clocks = {
  none: '无限时',
  blitz: '闪电战 3 分 + 2 秒',
  fast: '快速战 5 分 + 5 秒',
  standard: '标准战 15 分 + 10 秒',
  casual: '休闲战 30 分 + 15 秒',
};

type Flag = 0 | 1 | boolean;
export type Side = 1 | 2;

type Seat = {
  name: string;
  status: 'empty' | 'human' | 'away' | 'bot';
  seconds: number;
  host: Flag;
};

export type BoardData = {
  game: 'xiangqi' | 'go';
  stage: 'lobby' | 'play' | 'scoring' | 'end';
  paused: Flag;
  token: string;
  self: 0 | Side;
  host: Flag;
  canJoin: Flag;
  canReturn: Flag;
  mode: 'pvp' | 'ai';
  clock: keyof typeof clocks;
  away: 'pause' | 'bot';
  first: 'random' | 'first' | 'second';
  size: number;
  komi: number;
  seats: Seat[];
  turn: Side;
  observers: number;
  winner: 0 | Side | 3;
  reason: string;
  notice: string;
  history: { n: number; side: Side; text: string }[];
  origin: number;
  target: number;
  cells: number[];
  legal: Record<string, number[]>;
  dead: number[];
  suggested: number[];
  score?: {
    black: number;
    white: number;
    margin: number;
    deadBlack: number;
    deadWhite: number;
  } | null;
  confirmed: Flag[];
  offer: '' | 'undo' | 'draw';
  offeredBy: 0 | Side;
  undoCount: number;
  canUndo: Flag;
  canDraw: Flag;
};

export type TableProps = { data: BoardData; send: ActFunctionType };

export function sideLabel(data: BoardData, side: number) {
  if (data.game === 'go') {
    return side === 1 ? '黑棋' : '白棋';
  }
  return side === 1 ? '红方' : '黑方';
}

export function previewKomi(komi: number) {
  return komi ? '黑贴 ' + komi + ' 子' : '不贴子';
}

export function clockValue(seconds: number) {
  const time = Math.max(0, Math.ceil(seconds));
  return String(Math.floor(time / 60)).padStart(2, '0')
    + ':' + String(time % 60).padStart(2, '0');
}
