import { useBackend } from '../../../tgui/packages/tgui/backend';
import { Window } from '../../../tgui/packages/tgui/layouts';
import { Board } from './ui/Board';
import { Lobby } from './ui/Lobby';
import { type BoardData, clocks, previewKomi, sideLabel, type TableProps } from './ui/model';
import { Sidebar } from './ui/Sidebar';
import './ui/board.scss';

function Match({ data, send }: TableProps) {
  const last = data.history[data.history.length - 1];
  return (
    <>
      <div className="bg-play">
        <Board data={data} send={send} />
        <Sidebar data={data} send={send} />
      </div>
      <footer>
        <span>
          {last ? '第 ' + last.n + ' 手　' + sideLabel(data, last.side) + ' ' + last.text : '尚未落子'}
        </span>
        <span className="bg-grow" />
        {data.game === 'go' && <span>{previewKomi(data.komi)}</span>}
        <span>旁观 {data.observers} 人</span>
      </footer>
    </>
  );
}

export function BoardGameTable() {
  const { data, act } = useBackend<BoardData>();
  const send: TableProps['send'] = (name, params) => act(name, { ...params, token: data.token });
  const title = data.game === 'go' ? '围棋' : '中国象棋';
  const lobby = data.stage === 'lobby';
  return (
    <Window title={title} width={920} height={770} fitWorkArea>
      <Window.Content fitted scrollable className="BoardGameWindow">
        {data.seats?.length === 2 && (
          <div className="BoardGameTable">
            <header>
              <h1>{title}</h1>
              {data.game === 'go' && <span>{data.size} 路</span>}
              <span>{data.mode === 'ai' ? '人机对弈' : '双人对弈'}</span>
              <span className="bg-grow" />
              <span>{clocks[data.clock]}</span>
              {!data.self && <strong>旁观</strong>}
              {!!data.canReturn && (
                <button type="button" className="bg-primary" onClick={() => send('return')}>
                  回到原座
                </button>
              )}
            </header>
            {lobby ? (
              <Lobby data={data} send={send} />
            ) : (
              <Match key={data.game + '-' + data.self} data={data} send={send} />
            )}
          </div>
        )}
      </Window.Content>
    </Window>
  );
}
