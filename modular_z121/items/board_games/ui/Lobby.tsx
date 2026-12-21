import { clocks, previewKomi, type TableProps } from './model';

const modes = { pvp: '双人对弈', ai: '人机对弈' };
const order = { random: '随机', first: '先手', second: '后手' };
const away = { pause: '暂停等待', bot: '电脑托管' };
const boards = { 9: '9 路', 13: '13 路', 19: '19 路' };

type SettingProps = {
  label: string;
  choices: Record<string, string>;
  current: number | string;
  disabled: boolean;
  onChange: (choice: string) => void;
};

function Setting({ label, choices, current, disabled, onChange }: SettingProps) {
  return (
    <div className="bg-setting" role="group" aria-label={label}>
      <span>{label}</span>
      <div className="bg-options">
        {Object.entries(choices).map(([key, text]) => (
          <button
            type="button"
            key={key}
            disabled={disabled}
            aria-pressed={String(current) === key}
            onClick={() => onChange(key)}
          >
            {text}
          </button>
        ))}
      </div>
    </div>
  );
}

function Komi({ data, send }: TableProps) {
  const setKomi = (value: number) => send('set', { key: 'komi', value });
  return (
    <div className="bg-setting" role="group" aria-label="黑方贴子">
      <span>黑方贴子</span>
      <div className="bg-options">
        <button
          type="button"
          disabled={!data.host || data.komi <= 0}
          aria-label="减少四分之一子"
          onClick={() => setKomi(data.komi - 0.25)}
        >
          −
        </button>
        <strong className="bg-komi" aria-live="polite">{previewKomi(data.komi)}</strong>
        <button
          type="button"
          disabled={!data.host || data.komi >= 10}
          aria-label="增加四分之一子"
          onClick={() => setKomi(data.komi + 0.25)}
        >
          ＋
        </button>
        <button type="button" disabled={!data.host || !data.komi} onClick={() => setKomi(0)}>
          不贴子
        </button>
        <button type="button" disabled={!data.host || data.komi === 3.75} onClick={() => setKomi(3.75)}>
          恢复默认
        </button>
      </div>
    </div>
  );
}

export function Lobby({ data, send }: TableProps) {
  const go = data.game === 'go';
  const ai = data.mode === 'ai';
  const ready = data.seats.filter((s) => s.status === 'human').length;
  const start = ready === (ai ? 1 : 2);
  const setting = (
    key: 'mode' | 'clock' | 'first' | 'size' | 'away',
    label: string,
    choices: Record<string, string>,
  ) => (
    <Setting
      label={label}
      choices={choices}
      current={data[key]}
      disabled={!data.host || (key === 'mode' && ready === 2)}
      onChange={(value) => send('set', { key, value: key === 'size' ? Number(value) : value })}
    />
  );
  return (
    <div className="bg-lobby">
      <div className="bg-hall">
        <div className="bg-seats">
          {data.seats.map((seat, i) => {
            const empty = seat.status === 'empty';
            const computer = seat.status === 'bot' || (ai && empty && ready === 1);
            const mine = data.self === i + 1;
            return (
              <div className={'bg-seat' + (mine ? ' bg-gold' : '')} key={i}>
                <span className="bg-stamp">{i === 0 ? '壹' : '贰'}</span>
                <div>
                  <strong title={seat.name}>
                    {computer ? '电脑棋手' : empty ? '空位' : seat.name}
                  </strong>
                  <span>
                    {computer ? '普通难度' : empty ? '等待棋手' :
                      (mine ? '我 · ' : '') + (seat.host ? '桌主' : '已入座')}
                  </span>
                </div>
              </div>
            );
          })}
        </div>
        <div className="bg-settings">
          {setting('mode', '对弈模式', modes)}
          {setting('first', go ? '桌主执子' : '桌主顺序', order)}
          {go && setting('size', '棋盘大小', boards)}
          {go && <Komi data={data} send={send} />}
          {setting('clock', '棋钟', clocks)}
          {!ai && setting('away', '一方离席', away)}
        </div>
        <div className="bg-caption">
          {go
            ? '黑棋先行。双方连续停一手后确认死子，按数子法结算。'
            : '红方先行。将死、困毙或单方长将判负，其他三次重复或连续 60 回合未吃子判和。'}
          <br />
          离开两格范围或失去视线视为离席，最后一名棋手离席立即清桌。
        </div>
        <div className="bg-ready">
          <span>
            {data.host
              ? !start ? '等待另一名棋手，或选择人机对弈' : '棋手已就位'
              : data.self ? '等待桌主开局' : data.canJoin ? '入座参与对弈' : '可在此旁观'}
          </span>
          <span className="bg-grow" />
          {!!data.self && <button type="button" onClick={() => send('leave')}>离席</button>}
          {!!data.canJoin && (
            <button type="button" className="bg-primary" onClick={() => send('join')}>
              入座
            </button>
          )}
          {!!data.host && (
            <button
              type="button"
              className="bg-primary"
              disabled={!start}
              onClick={() => send('start')}
            >
              开局
            </button>
          )}
        </div>
      </div>
    </div>
  );
}
