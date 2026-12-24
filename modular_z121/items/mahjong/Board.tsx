import type { MahjongData, Meld, Player, TableProps } from './MahjongTable';
import { orderedHand, Tile, tileKind, wind } from './Tiles';

const meldNames = { chi: '吃', pon: '碰', kan: '明杠', ankan: '暗杠', kakan: '加杠' };

function Exposed({ meld, owner }: { meld: Meld; owner: number }) {
  const { type, tiles, from, called } = meld;
  if (type === 'ankan') {
    // The lowest serial in a quartet carries its red five, if present.
    const visible = tiles.filter(Boolean).sort((a, b) => a - b);
    return (
      <span className="mj-row" aria-label="暗杠">
        <Tile tile={0} /><Tile tile={visible[0]} /><Tile tile={visible[1]} /><Tile tile={0} />
      </span>
    );
  }
  const rest = tiles.filter((tile) => tile !== called);
  const added = type === 'kakan' ? rest.pop() : null;
  const source = (from - owner + 4) % 4;
  const position = source === 3 ? 0 : source === 2 ? 1 : rest.length;
  rest.splice(position, 0, called);
  return (
    <span className="mj-row" aria-label={meldNames[type]}>
      {rest.map((tile) =>
        tile === called && added ? (
          <span className="mj-stack" key={tile}>
            <Tile tile={added} side />
            <Tile tile={tile} side />
          </span>
        ) : <Tile key={tile} tile={tile} side={tile === called} />
      )}
    </span>
  );
}

export function Melds({ player }: { player: Player }) {
  return (
    <>
      {player.melds.map((meld, i) => <Exposed key={i} meld={meld} owner={player.id} />)}
    </>
  );
}

function River({ player, last, focus }: { player: Player; last: number; focus: number }) {
  const rows = [];
  for (let i = 0; i < player.river.length; i += 6) {
    rows.push(
      <div className="mj-row" key={i}>
        {player.river.slice(i, i + 6).map((entry) => (
          <span key={entry.tile} className={entry.side ? 'mj-slot mj-cross' : 'mj-slot'}>
            <Tile
              tile={entry.tile}
              taken={!!entry.taken}
              side={!!entry.side}
              last={entry.tile === last && !entry.taken}
              matched={focus >= 0 && tileKind(entry.tile) === focus}
            />
          </span>
        ))}
      </div>,
    );
  }
  return (
    <div className={'mj-river' + (focus >= 0 ? ' mj-filter' : '')} aria-label={wind(player.wind) + '家牌河'}>
      {rows}
    </div>
  );
}

function SeatHand({ player, reveal }: { player: Player; reveal: boolean }) {
  if (!reveal || !player.hand) {
    return (
      <span className="mj-backs" aria-label={player.count + ' 张手牌'} title={player.count + ' 张手牌'}>
        {Array.from({ length: player.count }, (_, i) => <span key={i} />)}
      </span>
    );
  }
  return (
    <span className="mj-open-hand" aria-label={wind(player.wind) + '家手牌'}>
      {orderedHand(player.hand, player.drawn).map((tile) => (
        <span key={tile} className={tile === player.drawn ? 'mj-drawn' : undefined}>
          <Tile tile={tile} />
        </span>
      ))}
    </span>
  );
}

function Seat({ player, data, send, focus }: TableProps & { player: Player; focus: number }) {
  const mine = !data.ghost && player.id === data.me;
  const voice = data.voices?.[player.voice - 1];
  const turn = player.id === data.turn && data.stage === 'play';
  const take = !data.ghost && !data.returnBlocked && !data.me && !data.reclaim
    && player.status === 'bot' && data.stage === 'play';
  const relative = (player.id - (data.me || data.reclaim || 1) + 4) % 4;
  const direction = ['bottom', 'right', 'top', 'left'][relative];
  return (
    <section className={'mj-seat mj-' + direction} aria-label={wind(player.wind) + '家'}>
      <div className="mj-details">
        {(!mine || player.melds.length > 0) && (
          <div className="mj-groups">
            {!mine && player.count > 0 && <SeatHand player={player} reveal={data.ghost} />}
            <Melds player={player} />
          </div>
        )}
        <div className={'mj-seat-info' + (turn ? ' mj-active' : '')}>
          <b className="mj-wind" title={player.id === data.dealer ? '庄家' : undefined}>
            {wind(player.wind)}
          </b>
          <span className="mj-name" title={voice ? player.name + ' · 语音 ' + voice : player.name}>
            {mine ? '我' : player.name}
          </span>
          {player.status === 'away' && <span className="mj-sub">托管</span>}
          <strong>{player.points.toLocaleString('en-US')}</strong>
          {player.riichi > 0 && <span className="mj-tag">{player.riichi === 2 ? '双立直' : '立直'}</span>}
          {take && (
            <button type="button" className="mj-take" onClick={() => send('take', { id: player.id })}>
              接管
            </button>
          )}
        </div>
      </div>
      <River player={player} last={data.last} focus={focus} />
    </section>
  );
}

export function Indicators({ tiles, ura = false }: { tiles: number[]; ura?: boolean }) {
  return (
    <div className="mj-indicators">
      <small>{ura ? '里宝牌指示' : '宝牌指示'}</small>
      <div className="mj-row">
        {Array.from({ length: 5 }, (_, i) => <Tile tile={tiles[i] || 0} key={i} indicator />)}
      </div>
    </div>
  );
}

function Centre({ data }: { data: MahjongData }) {
  return (
    <div className="mj-centre">
      <strong>{wind(data.round)}{'一二三四'[data.kyoku - 1]}局</strong>
      <div>余 <b>{data.remaining}</b> 张</div>
      <div className="mj-counters">
        <span title="本场数">本场 <b>{data.honba}</b></span>
        <span title="场上立直棒数量">供托 <b>{data.sticks}</b></span>
      </div>
      <Indicators tiles={data.indicators} />
    </div>
  );
}

export function Board({ data, send, selected }: TableProps & { selected: number }) {
  const maxRiver = Math.max(...data.players.map((p) => p.river.length));
  const focus = tileKind(selected);
  return (
    <div className="mj-felt">
      <div className={'mj-board' + (maxRiver > 18 ? ' mj-long' : '') + (data.ghost ? ' mj-ghost' : '')}>
        {data.players.map((p) => <Seat key={p.id} player={p} data={data} send={send} focus={focus} />)}
        <Centre data={data} />
      </div>
    </div>
  );
}
