import { useState } from 'react';
import { type BoardData, clockValue, sideLabel, type TableProps } from './model';

function Players({ data }: { data: BoardData }) {
  const seats = data.self === 1 ? [2, 1] : [1, 2];
  return (
    <div>
      {seats.map((id) => {
        const seat = data.seats[id - 1];
        const color = data.game === 'go'
          ? id === 1 ? 'black' : 'white'
          : id === 1 ? 'red' : 'black';
        const active = data.stage === 'play' && !data.paused && data.turn === id;
        const away = seat.status === 'away';
        return (
          <div className={'bg-player' + (active ? ' bg-gold' : '')} key={id}>
            <div>
              <strong>
                <i className={'bg-stone bg-' + color} />
                {data.self === id && '我 · '}{sideLabel(data, id)}
                {away && (data.paused || data.stage === 'end' ? ' · 离席' : ' · 托管')}
              </strong>
              <div className="bg-name" title={seat.name}>{seat.name}</div>
            </div>
            {data.clock === 'none' ? (
              <span className="bg-caption">无限时</span>
            ) : (
              <time className={active && seat.seconds <= 30 ? 'bg-rush' : ''}>
                {clockValue(seat.seconds)}
              </time>
            )}
          </div>
        );
      })}
    </div>
  );
}

function turnLabel(data: BoardData) {
  if (data.paused) {
    return '对局暂停';
  }
  if (data.stage === 'end') {
    return data.winner === 3 ? '和棋' : sideLabel(data, data.winner) + '获胜';
  }
  if (data.stage === 'scoring') {
    return '确认死子 · 棋钟暂停';
  }
  if (data.turn === data.self) {
    return '轮到你走';
  }
  const side = sideLabel(data, data.turn);
  return data.seats[data.turn - 1].status === 'human' ? '轮到' + side + '走' : side + '电脑思考中';
}

function History({ data }: { data: BoardData }) {
  return (
    <div className="bg-record" aria-label="最近着法">
      <span className="bg-caption">最近着法</span>
      {data.history.length ? data.history.slice(-6).map((item) => (
        <div className="bg-row" key={item.n}>
          <span>{item.n}</span>
          <span>{sideLabel(data, item.side)}</span>
          <span>{item.text}</span>
        </div>
      )) : (
        <div className="bg-caption">等待第一手</div>
      )}
    </div>
  );
}

function Score({ data }: { data: BoardData }) {
  const score = data.score;
  if (!score) {
    return null;
  }
  const margin = score.margin;
  return (
    <div className="bg-score">
      <div className="bg-row"><span>黑棋</span><span>{score.black} 子</span><span>死子 {score.deadBlack}</span></div>
      <div className="bg-row"><span>白棋</span><span>{score.white} 子</span><span>死子 {score.deadWhite}</span></div>
      <div className="bg-row">
        <span>{data.stage === 'end' ? '结算' : '预计'}</span>
        <strong>
          {margin === 0 ? '和棋' : (margin > 0 ? '黑胜 ' : '白胜 ') + Math.abs(margin) + ' 子'}
        </strong>
      </div>
      {data.stage === 'scoring' && (
        <div className="bg-confirmed">
          {data.seats.map((seat, i) => (
            <span key={i}>
              {sideLabel(data, i + 1)}
              {data.confirmed[i] ? '已确认' : seat.status === 'human' ? '待确认' : '待结算'}
            </span>
          ))}
        </div>
      )}
    </div>
  );
}

function Offer({ data, send }: TableProps) {
  const mine = data.self === data.offeredBy;
  const action = data.offer === 'undo' ? '撤回 ' + data.undoCount + ' 手' : '和棋';
  return (
    <div className="bg-prompt">
      <div>{mine ? '已请求' : '对方请求'}{action}</div>
      <div className="bg-actions">
        {!mine && (
          <button type="button" className="bg-primary" onClick={() => send('reply', { accept: 1 })}>
            同意
          </button>
        )}
        <button type="button" onClick={() => send('reply', { accept: 0 })}>
          {mine ? '撤销请求' : '拒绝'}
        </button>
      </div>
    </div>
  );
}

function ScoringActions({ data, send }: TableProps) {
  const suggested = new Set(data.suggested);
  const changed = data.dead.length !== suggested.size || data.dead.some((id) => !suggested.has(id));
  const substitute = data.seats.some((seat) => seat.status === 'away');
  const confirmed = data.confirmed[data.self - 1];
  return (
    <>
      <div className="bg-caption">
        红叉表示死子。点击整串棋子调整标记，修改后需重新确认。
        {substitute && '托管的电脑只接受原建议。'}
        {data.mode === 'ai' && '你确认后直接结算。'}
      </div>
      <button
        type="button"
        className="bg-primary bg-wide"
        disabled={!!confirmed || (substitute && changed)}
        onClick={() => send('confirm')}
      >
        {confirmed ? '等待对方确认' : '确认死子并计分'}
      </button>
      <button type="button" disabled={!changed} onClick={() => send('suggest')}>恢复建议</button>
      <button type="button" onClick={() => send('resume')}>继续对弈</button>
    </>
  );
}

function Actions({ data, send }: TableProps) {
  const [pending, setPending] = useState<'resign' | 'leave' | null>(null);
  const ended = data.stage === 'end';
  if (!data.self) {
    return <div className="bg-caption">{data.canReturn ? '你的席位已保留' : '旁观中，仅可查看棋局'}</div>;
  }
  if (pending) {
    const last = data.seats.filter((seat) => seat.status === 'human').length === 1;
    const leave = last ? '你是最后一名棋手，离席将立即清桌。'
      : data.away === 'bot' ? '离席后由电脑代下。' : '离席后棋局暂停。';
    const warning = pending === 'resign' ? '认输后对方获胜，无法撤销。' : leave;
    return (
      <div className="bg-actions">
        <span className="bg-wide">{warning}</span>
        <button type="button" onClick={() => setPending(null)}>取消</button>
        <button
          type="button"
          className="bg-danger"
          onClick={() => {
            setPending(null);
            send(pending);
          }}
        >
          {pending === 'resign' ? '确认认输' : '确认离席'}
        </button>
      </div>
    );
  }
  return (
    <div className="bg-actions">
      {ended ? (
        <button type="button" className="bg-primary" onClick={() => send('lobby')}>返回等候室</button>
      ) : !data.paused && (
        <>
          {data.stage === 'scoring' ? (
            <ScoringActions data={data} send={send} />
          ) : (
            <>
              {data.game === 'go' ? (
                <button
                  type="button"
                  className="bg-primary"
                  disabled={data.turn !== data.self}
                  onClick={() => send('move', { origin: 0, target: 0 })}
                >
                  停一手
                </button>
              ) : data.mode === 'pvp' && (
                <button
                  type="button"
                  className="bg-primary"
                  disabled={!data.canDraw || !!data.offer}
                  onClick={() => send('draw')}
                >
                  提和
                </button>
              )}
              <button
                type="button"
                className={data.mode === 'ai' && data.game === 'xiangqi' ? 'bg-wide' : ''}
                disabled={!data.canUndo || !!data.offer}
                onClick={() => send('undo')}
              >
                悔棋
              </button>
            </>
          )}
          <button type="button" onClick={() => setPending('resign')}>认输</button>
        </>
      )}
      <button
        type="button"
        className={data.paused ? 'bg-wide' : ''}
        onClick={() => ended ? send('leave') : setPending('leave')}
      >
        离席
      </button>
    </div>
  );
}

export function Sidebar({ data, send }: TableProps) {
  const done = data.stage === 'end';
  const text = done ? data.reason : data.notice;
  return (
    <aside className="bg-tools">
      <Players data={data} />
      <div aria-live="polite">
        <strong className="bg-turn">{turnLabel(data)}</strong>
        {!!text && <div className="bg-caption">{text}</div>}
      </div>
      {data.score ? <Score data={data} /> : <History data={data} />}
      {!!data.offer && !!data.self && <Offer data={data} send={send} />}
      <Actions key={data.stage + '-' + data.paused} data={data} send={send} />
    </aside>
  );
}
