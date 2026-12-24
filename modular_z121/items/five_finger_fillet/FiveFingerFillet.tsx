import { type KeyboardEvent, type Ref, useEffect, useImperativeHandle, useRef } from 'react';
import { releaseHeldKeys } from 'tgui-core/hotkeys';
import { type ActFunctionType, useBackend } from '../../../tgui/packages/tgui/backend';
import { Window } from '../../../tgui/packages/tgui/layouts';
import { gaps, Hand, Knife, position } from './TableArt';
import { type TableData, type Turn, TURN_MS, useTurn } from './useTurn';
import './fillet.scss';

type TableProps = { data: TableData; send: ActFunctionType };
type PlayProps = { data: TableData; turn: Turn };

const formats = { 1: '一局定胜', 3: '三局两胜', 5: '五局三胜' };
const stages = { lobby: '大厅', ready: '准备', play: '挑战中', end: '结算' };

function Seat({ data, turn, side }: PlayProps & { side: number }) {
  const seat = data.seats[side - 1];
  const active = data.active === side;
  const playing = active && data.stage === 'play';
  const winner = data.winner === side;
  const showScore = !!seat.name && data.stage !== 'lobby';
  return (
    <div className={active || winner ? 'ff-seat ff-lit' : 'ff-seat'}>
      <div>
        <b>{side === 1 ? '桌主' : '客席'}{side === data.self && ' · 你'}</b>
        <strong title={seat.name}>{seat.name || '等待入座'}</strong>
        {winner && !data.solo ? <b>胜者</b> : active && (
          <b>{data.solo ? '执刀' : side === data.first ? '先手' : '后手'}</b>
        )}
      </div>
      {showScore && (
        <div>
          <span>命中 <b>{playing ? turn.score : seat.score}</b></span>
          <span>失误 {playing ? turn.misses : seat.misses}</span>
          {!data.solo && <span>胜局 {seat.wins}</span>}
        </div>
      )}
    </div>
  );
}

function Scoreboard({ data, turn }: PlayProps) {
  const remaining = Math.max(0, TURN_MS - Math.max(0, turn.elapsed));
  const seconds = (Math.ceil(remaining / 100) / 10).toFixed(1);
  const running = data.stage === 'play';
  return (
    <div className="ff-scoreboard">
      <Seat data={data} turn={turn} side={1} />
      <div className={running && remaining <= 3000 ? 'ff-clock ff-urgent' : 'ff-clock'}>
        <b>{running ? seconds : data.stage === 'end' ? '终局' : '12.0'}</b>
        {data.stage !== 'end' && <small> 秒</small>}
      </div>
      {data.solo ? (
        <div className="ff-record">
          <b>个人最佳 · {data.best} 次</b>
          <span>仅限本轮 · {data.mode === 'keyboard' ? '键盘' : '鼠标'}</span>
        </div>
      ) : (
        <Seat data={data} turn={turn} side={2} />
      )}
      <div className="ff-progress">
        <div style={{ transform: `scaleX(${remaining / TURN_MS})` }} />
      </div>
    </div>
  );
}

function Surface({ data, turn }: PlayProps) {
  const { own, target, last, lastMiss, elapsed, locked, press } = turn;
  const playing = data.stage === 'play';
  const keyboard = data.mode === 'keyboard';
  const listen = own && keyboard;
  const canClick = own && !keyboard && !!target && !locked;
  const board = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (listen) board.current?.focus({ preventScroll: true });
  }, [listen]);

  function onKey(event: KeyboardEvent<HTMLDivElement>) {
    if (!listen || document.activeElement !== board.current) return;
    const gap = gaps.findIndex(({ key }) => event.code === 'Key' + key);
    if (gap < 0) return;
    // Both edges must stop before tgui-core forwards them to the game map.
    event.preventDefault();
    event.stopPropagation();
    if (
      event.type === 'keydown' && !event.repeat && !event.nativeEvent.isComposing &&
      !event.ctrlKey && !event.metaKey && !event.altKey && !event.shiftKey
    ) press(gap + 1);
  }

  const serial = turn.score + turn.misses;
  const active = playing && elapsed >= 0 && elapsed < TURN_MS;
  const status = elapsed < 0 ? Math.ceil(-elapsed / 1000) :
    elapsed >= TURN_MS ? '收刀' :
    locked > 0 ? '失手 · 停 ' + (Math.ceil(locked / 100) / 10).toFixed(1) + ' 秒' :
    own && target ? (keyboard ? '按下 ' + gaps[target - 1].key : '点击 ' + target) :
    '命中 ' + turn.score + ' 次';
  return (
    <div
      ref={board}
      className={'ff-surface' + (listen ? ' ff-listen' : '') + (locked ? ' ff-miss' : '')}
      role="group"
      aria-label="快刀戳指缝桌面"
      tabIndex={listen ? 0 : undefined}
      onFocus={listen ? releaseHeldKeys : undefined}
      onKeyDown={onKey}
      onKeyUp={onKey}
    >
      <div className="ff-frame">
        <Hand />
        {gaps.map((gap, index) => {
          const number = index + 1;
          return (
            <button
              key={gap.key}
              type="button"
              tabIndex={-1}
              className="ff-gap"
              style={position(gap)}
              aria-label={'第 ' + number + ' 处' + (keyboard ? '，' + gap.key : '')}
              aria-current={target === number && !locked}
              disabled={!canClick}
              onClick={(event) => {
                if (event.detail > 0) press(number);
              }}
            >
              <span>{keyboard ? gap.key : number}</span>
              {playing && last === number && (
                <i key={serial} className={lastMiss ? 'ff-bad' : 'ff-good'} />
              )}
            </button>
          );
        })}
        <Knife last={playing ? last : 0} serial={serial} />
        {playing && (
          <div className="ff-signal">
            <b>{status}</b>
            {active && !!locked && <span>左手可能受轻伤 · 计时继续</span>}
            {listen && active && !locked && <span className="ff-refocus">点击桌面恢复键盘</span>}
          </div>
        )}
      </div>
    </div>
  );
}

function Lobby({ data, send }: TableProps) {
  function choice(key: 'solo' | 'mode' | 'bestOf', value: number | string, label: string) {
    return (
      <button
        key={value}
        type="button"
        disabled={!data.host || (key === 'solo' && value === 1 && !!data.seats[1].name)}
        aria-pressed={data[key] === value}
        onClick={() => send('set', { key, value })}
      >
        {label}
      </button>
    );
  }
  return (
    <>
      <div className="ff-settings">
        <div>{choice('solo', 1, '单人挑战')}{choice('solo', 0, '双人对战')}</div>
        <div>{choice('mode', 'keyboard', '键盘')}{choice('mode', 'mouse', '鼠标')}</div>
        {!data.solo && (
          <div>
            {([1, 3, 5] as const).map((n) => choice('bestOf', n, formats[n]))}
          </div>
        )}
      </div>
      <div className="ff-row">
        <div>
          <strong>每人 12 秒，{data.solo ? '挑战个人最高纪录' : '轮流挑战，命中次数多者胜'}。</strong>
          <div className="ff-warning">失误后停手 2 秒，计时继续，左手可能受轻伤。</div>
          {data.notice && <span>{data.notice}</span>}
        </div>
        {data.host ? (
          <button type="button" className="ff-action" disabled={!data.canStart} onClick={() => send('start')}>
            {data.canStart ? '开始挑战' : '等待对手'}
          </button>
        ) : data.canJoin ? (
          <button type="button" className="ff-action" onClick={() => send('join')}>
            {data.seats[0].name ? '入座应战' : '入座开桌'}
          </button>
        ) : <b>{data.self ? '等待桌主开局' : '正在旁观'}</b>}
      </div>
    </>
  );
}

function Match({ data, send }: TableProps) {
  const own = !!data.self && data.active === data.self;
  const end = data.stage === 'end';
  const instruction = data.mode === 'keyboard'
    ? '按下亮起的字母键，每次按一下。'
    : '用鼠标点击亮起的指缝。';
  const winner = data.seats[data.winner - 1]?.name;
  const active = data.seats[data.active - 1]?.name;
  return (
    <div className="ff-row">
      <div>
        <strong>
          {end ? (data.solo ? winner + ' 的单人成绩' : winner + ' 赢得整场对战') :
            own ? instruction : active + (data.stage === 'ready' ? ' 正在准备' : ' 正在挑战')}
        </strong>
        {data.notice && <div>{data.notice}</div>}
        {!end && (
          <div className="ff-warning">
            {own ? '失误后停手 2 秒，左手可能受轻伤。' : '旁观时无法落刀。'}关窗不会暂停。
          </div>
        )}
      </div>
      {data.stage === 'ready' && own && (
        <button type="button" className="ff-action" onClick={() => send('ready')}>准备好 · 倒计时 2 秒</button>
      )}
      {end && !!data.self && (
        <button type="button" className="ff-action" onClick={() => send('lobby')}>回到大厅</button>
      )}
    </div>
  );
}

type SessionProps = { data: TableData; act: ActFunctionType; close: Ref<() => void> };

function Table({ data, act, close }: SessionProps) {
  const turn = useTurn(data, act);
  useImperativeHandle(close, () => turn.flush, [turn.flush]);
  const send: ActFunctionType = (name, params) => act(name, { ...params, token: data.token });
  const lobby = data.stage === 'lobby';
  return (
    <div className="FiveFingerFillet">
      <header>
        <h1>快刀戳指缝</h1>
        <span>{stages[data.stage]}</span>
        {!lobby && (
          <span>{data.solo ? '单人' : formats[data.bestOf] + ' · 第 ' + data.round + ' 局'}
            {' · '}{data.mode === 'keyboard' ? '键盘' : '鼠标'}
          </span>
        )}
        {data.self ? (
          <button type="button" className="ff-leave" onClick={() => send('leave')}>离席</button>
        ) : <b>旁观</b>}
      </header>
      <Scoreboard data={data} turn={turn} />
      <Surface data={data} turn={turn} />
      <footer>
        {lobby ? <Lobby data={data} send={send} /> : <Match data={data} send={send} />}
      </footer>
    </div>
  );
}

export function FiveFingerFillet() {
  const { data, act } = useBackend<TableData>();
  const close = useRef<() => void>(null);
  return (
    <Window title="快刀戳指缝" width={740} height={670} fitWorkArea onBeforeClose={() => close.current?.()}>
      <Window.Content fitted scrollable className="FilletWindow">
        {data.seats?.length === 2 && <Table key={data.token} data={data} act={act} close={close} />}
      </Window.Content>
    </Window>
  );
}
