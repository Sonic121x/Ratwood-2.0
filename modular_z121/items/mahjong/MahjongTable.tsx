import { useState } from 'react';

import { type ActFunctionType, useBackend } from '../../../tgui/packages/tgui/backend';
import { Window } from '../../../tgui/packages/tgui/layouts';
import { Controls } from './Actions';
import { Board } from './Board';
import { Results } from './Results';
import { Tile } from './Tiles';
import './mahjong.scss';

const modes = { east: '东风战', south: '半庄战' };
const clocks = {
  standard: '标准 5+20',
  casual: '休闲 10+30',
  slow: '宽松 15+60',
  unlimited: '无限时间',
};

export type Choice = {
  type: 'discard' | 'riichi' | 'tsumo' | 'ron' | 'pass' | 'chi' | 'pon' | 'kan' | 'ankan' | 'kakan' | 'abort';
  tiles: number[];
  called?: number;
};

export type Meld = {
  type: 'chi' | 'pon' | 'kan' | 'ankan' | 'kakan';
  tiles: number[];
  from: number;
  called: number;
};

export type Player = {
  id: number;
  name: string;
  status: 'empty' | 'human' | 'bot' | 'away';
  wind: number;
  points: number;
  count: number;
  riichi: number;
  river: { tile: number; side: boolean; taken: boolean }[];
  melds: Meld[];
};

export type Result = {
  title: string;
  lines: string[];
  delta: number[];
  ura: number[];
  hands: {
    id: number;
    tiles: number[];
    win: number;
    yaku: string[];
    han: number;
    fu: number;
    limit: string;
  }[];
  ranking: number[];
  countdown: number;
};

export type MahjongData = {
  stage: 'lobby' | 'play' | 'result' | 'end';
  mode: keyof typeof modes;
  clock: keyof typeof clocks;
  host: boolean;
  me: number;
  reclaim: number;
  players: Player[];
  round: number;
  kyoku: number;
  dealer: number;
  turn: number;
  honba: number;
  sticks: number;
  remaining: number;
  indicators: number[];
  last: number;
  message: string;
  hand: number[];
  drawn: number;
  options: Choice[];
  token: string;
  seconds: number;
  bank: number;
  auto_win: boolean;
  auto_discard: boolean;
  no_calls: boolean;
  furiten: boolean;
  result?: Result | null;
};

export type TableProps = { data: MahjongData; send: ActFunctionType };

function Lobby({ data, send }: TableProps) {
  const occupied = data.players.filter((p) => p.status === 'human').length;
  return (
    <div className="mj-lobby">
      <div className="mj-hall">
        <div className="mj-emblem" aria-hidden="true">
          <Tile tile={125} />
          <Tile tile={133} />
          <Tile tile={129} />
        </div>
        <h1>四人立直麻将</h1>
        <div className="mj-sub">25,000 点起　·　三张赤五　·　食断有役</div>
        <div className="mj-places">
          {data.players.map((p) => (
            <div className={'mj-place' + (p.id === data.me ? ' mj-mine' : '')} key={p.id}>
              <span>第{'一二三四'[p.id - 1]}席</span>
              <strong title={p.name}>{p.status === 'empty' ? '空位' : p.name}</strong>
              <span>{p.status === 'empty' ? '开局时电脑补位'
                : p.id === data.me ? (data.host ? '我 · 桌主' : '我') : '已入座'}</span>
            </div>
          ))}
        </div>
        <div className="mj-settings">
          <div role="group" aria-label="场次">
            <strong>场次</strong>
            {Object.entries(modes).map(([key, label]) => (
              <button
                type="button" key={key}
                disabled={!data.host} aria-pressed={key === data.mode}
                onClick={() => send('mode', { value: key })}
              >
                {label}
              </button>
            ))}
          </div>
          <div role="group" aria-label="计时">
            <strong>计时</strong>
            {Object.entries(clocks).map(([key, label]) => (
              <button
                type="button" key={key}
                disabled={!data.host} aria-pressed={key === data.clock}
                onClick={() => send('clock', { value: key })}
              >
                {label}
              </button>
            ))}
          </div>
          <p className="mj-sub">每次操作的基础秒数 + 每局共用的长考秒数。吃、碰、杠也会消耗时间。</p>
        </div>
        {!!data.message && <div className="mj-notice">{data.message}</div>}
        {data.host ? (
          <button type="button" className="mj-brass mj-start" onClick={() => send('start')}>
            开局　{occupied} 人{occupied < 4 ? ' + ' + (4 - occupied) + ' 电脑' : ''}
          </button>
        ) : data.me ? (
          <div className="mj-standby">等待桌主开局</div>
        ) : occupied < 4 ? (
          <button type="button" className="mj-brass mj-start" onClick={() => send('join')}>入座</button>
        ) : <div className="mj-standby">已经满座，可留在此处观战</div>}
      </div>
    </div>
  );
}

function Header({ data, send }: TableProps) {
  const [confirm, setConfirm] = useState(false);
  const lonePlayer = !data.players.some((p) => p.id !== data.me && p.status === 'human');
  return (
    <div className="mj-bar">
      <strong>{data.stage === 'lobby' ? '等候开局' : modes[data.mode]}</strong>
      <span className="mj-sub">{clocks[data.clock]}</span>
      {!data.me && <span className="mj-tag">旁观</span>}
      <div className="mj-grow" />
      {!!data.reclaim && (
        <button type="button" className="mj-brass" onClick={() => send('take', { id: data.reclaim })}>
          回到原座位
        </button>
      )}
      {!!data.me && (
        confirm && lonePlayer && data.stage !== 'lobby' ? (
          <>
            <span>离席将结束本场</span>
            <button type="button" onClick={() => setConfirm(false)}>取消</button>
            <button type="button" onClick={() => send('leave')}>确认离席</button>
          </>
        ) : (
          <button
            type="button"
            onClick={() => data.stage !== 'lobby' && lonePlayer ? setConfirm(true) : send('leave')}
          >
            离席
          </button>
        )
      )}
    </div>
  );
}

function Match({ data, send }: TableProps) {
  const [review, setReview] = useState(false);
  const result = data.result;
  const showResult = !!result && (data.stage === 'result' || data.stage === 'end');
  return (
    <>
      {showResult && !review ? (
        <Results data={data} result={result} />
      ) : (
        <Board data={data} send={send} />
      )}
      {showResult ? (
        <div className="mj-bar">
          <button type="button" onClick={() => setReview(!review)}>
            {review ? '查看结算' : '回看牌桌'}
          </button>
          <span className="mj-grow" />
          {data.stage === 'result' ? (
            <strong>{Math.ceil(result.countdown)} 秒后开始下一局</strong>
          ) : data.me ? (
            <button type="button" className="mj-brass" onClick={() => send('lobby')}>返回等候室</button>
          ) : <span>等待牌手返回等候室</span>}
        </div>
      ) : data.me ? (
        <Controls key={data.token} data={data} send={send} />
      ) : (
        <div className="mj-bar">
          <span className="mj-grow">{data.message}</span>
          <span className="mj-sub">{data.reclaim ? '原座位由电脑托管' : '旁观时仅可查看公开信息'}</span>
        </div>
      )}
    </>
  );
}

export function MahjongTable() {
  const { data, act } = useBackend<MahjongData>();
  const send: ActFunctionType = (action, params) => act(action, { ...params, token: data.token });
  return (
    <Window title="立直麻将" width={960} height={820} fitWorkArea>
      <Window.Content fitted scrollable className="MahjongWindow">
        {data.players?.length === 4 && (
          <div className="MahjongTable">
            <Header key={data.me} data={data} send={send} />
            {data.stage === 'lobby' ? (
              <Lobby data={data} send={send} />
            ) : <Match key={data.stage} data={data} send={send} />}
          </div>
        )}
      </Window.Content>
    </Window>
  );
}
