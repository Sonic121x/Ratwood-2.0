import { Indicators, Melds } from './Board';
import type { MahjongData, Result } from './MahjongTable';
import { DoraLights, Tile, wind } from './Tiles';

function signed(value: number, places = 0) {
  return (value > 0 ? '+' : '') + value.toLocaleString('en-US', { minimumFractionDigits: places });
}

function change(value: number) {
  return value > 0 ? 'mj-gain' : value < 0 ? 'mj-loss' : '';
}

export function Results({ data, result }: { data: MahjongData; result: Result }) {
  const final = data.stage === 'end';
  const players = final
    ? result.ranking.map((id) => data.players[id - 1])
    : data.players;
  return (
    <div className="mj-results">
      <header className="mj-result-title">
        <h1>{result.title}</h1>
        <Indicators tiles={data.indicators} />
        {result.ura.length > 0 && <Indicators tiles={result.ura} ura />}
      </header>
      <table className="mj-score">
        <thead>
          <tr>
            <th>{final ? '顺位' : '座风'}</th>
            <th>牌手</th>
            <th>本局收支</th>
            <th>持点</th>
            {final && <th>顺位马</th>}
            {final && <th>最终成绩</th>}
          </tr>
        </thead>
        <tbody>
          {players.map((player, rank) => {
            const delta = result.delta[player.id - 1] ?? 0;
            const bonus = [15, 5, -5, -15][rank];
            const score = (player.points - 25000) / 1000 + bonus;
            return (
              <tr key={player.id} className={player.id === data.me ? 'mj-mine' : ''}>
                <td>{final ? rank + 1 : wind(player.wind)}</td>
                <td title={player.name}>
                  {player.id === data.me ? '我 · ' : ''}{player.name}
                </td>
                <td className={change(delta)}>{signed(delta)}</td>
                <td>{player.points.toLocaleString('en-US')}</td>
                {final && <td>{signed(bonus)}</td>}
                {final && <td className={change(score)}>{signed(score, 1)}</td>}
              </tr>
            );
          })}
        </tbody>
      </table>
      {result.lines.map((line, i) => <p key={i}>{line}</p>)}
      {result.hands.map((hand) => {
        const player = data.players[hand.id - 1];
        return (
          <section className="mj-result-hand" key={hand.id}>
            <header>
              <b className="mj-wind">{wind(player.wind)}</b>
              <strong className="mj-name">{player.name}</strong>
              {hand.han > 0 && <span>{hand.han} 番</span>}
              {hand.fu > 0 && <span>{hand.fu} 符</span>}
              {hand.limit && <strong>{hand.limit}</strong>}
            </header>
            <DoraLights indicators={hand.win && player.riichi ? result.ura : []}>
              <div className="mj-reveal">
                <div className="mj-row">
                  {hand.tiles.map((tile) => <Tile tile={tile} key={tile} />)}
                </div>
                {!!hand.win && <Tile tile={hand.win} last />}
                <Melds player={player} />
              </div>
            </DoraLights>
            <div className="mj-yaku">
              {hand.yaku.map((yaku, index) => <span key={index}>{yaku}</span>)}
            </div>
          </section>
        );
      })}
    </div>
  );
}
