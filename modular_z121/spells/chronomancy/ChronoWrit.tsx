import { useBackend, useLocalState } from '../../../tgui/packages/tgui/backend';
import { Window } from '../../../tgui/packages/tgui/layouts';
import { parchment, divider, marginalia, marginaliaLine, marginaliaLabel, completionStamp } from '../../../tgui/packages/tgui/interfaces/QuestScroll/shared';

type Chapter = { title: string; target: string; cap_gain: number; intro: string; ending?: string };
type Contract = {
  id: string; title: string; target: string; rank: string;
  brief: string; ending: string; reward: string; closed: number;
  repeatable: number; kind: string; active?: number;
};
type Board = {
  entries: Contract[]; archive: Contract[]; revision: number; active: number;
  wait: string; refresh: string; bearing: string; near: number; fighting: number; revealing: number;
};
type Data = { wait: string; board: Board; invalid?: boolean; stage: number; pending: number; located: number; near: number; trigger: number; radius: number; revealing: number; fighting: number; bearing?: string; compass_direction?: string; z_hint?: string; hunt_location?: string; hunt_region?: string; chapters: Chapter[] };

const labelStyle = { fontSize: '12px', letterSpacing: '1px', opacity: 0.75, marginBottom: '4px' };
const buttonStyle = { cursor: 'pointer', fontFamily: 'inherit', fontSize: '14px', color: '#f6f0e2', background: '#742f24', border: '1px solid #742f24', borderRadius: '2px', padding: '6px 12px' };
const tabStyle = (selected: boolean) => ({ cursor: 'pointer', fontFamily: 'inherit', fontSize: '12px', color: selected ? 'var(--p-seal-red)' : 'var(--p-ink)', background: 'var(--p-card-bg)', border: `1px solid ${selected ? 'var(--p-seal-red)' : 'var(--p-ink)'}`, borderRadius: '2px', padding: '4px 8px' });
const sheetStyle = { ...parchment, minHeight: '100%', padding: '20px 22px 26px', boxSizing: 'border-box' as const, color: 'var(--p-ink)', fontFamily: 'Georgia, "Times New Roman", serif' };

const renderLines = (text: string | undefined, skipTitle?: string) => {
  if (!text) return null;
  const lines = text.split(/<br\s*\/?>/gi);
  if (skipTitle && lines.length > 0 && lines[0].includes(skipTitle)) lines.shift();
  return lines.map((line, index) => <span key={index}>{index > 0 ? <br /> : null}{line}</span>);
};

const statusOf = (data: Data, completed: boolean) => {
  if (completed) return '已结案';
  if (data.wait) return '等待监察院来信';
  if (data.pending === 1) return '已可领赏';
  if (data.revealing === 1) return '正在现身';
  if (data.fighting === 1) return '交战中';
  if (data.near === 1) return '已在近前';
  if (data.located === 1) return '已锁定地标';
  return '追缉中';
};

export const ChronoWrit = () => {
  const { data, act } = useBackend<Data>();
  const [readChapter, setReadChapter] = useLocalState<number>('readChapter', -1);
  const [showBoard, setShowBoard] = useLocalState<boolean>('commission', false);
  const chapters = data?.chapters || [];

  if (data?.invalid || chapters.length === 0) {
    return (
      <Window title="零点圣域追缉卷轴" width={540} height={680} theme="parchment">
        <Window.Content scrollable>
          <div style={{ ...sheetStyle, padding: '28px 24px', textAlign: 'center' }}>
            <h2 style={{ margin: '0 0 18px', fontSize: '16px', letterSpacing: '2px' }}>零点圣域·时序监察院</h2>
            <div style={{ ...divider, margin: '14px auto', width: '86%' }} />
            <div style={{ ...marginalia, marginTop: '24px', fontSize: '15px' }}>此卷尚未启封，请持卷静候。</div>
          </div>
        </Window.Content>
      </Window>
    );
  }

  const stage = data.stage;
  const board = data.board;
  const side = showBoard && stage > 0;
  const allSettled = stage >= 3 || stage >= chapters.length;
  const currentIndex = Math.min(Math.max(stage, 0), chapters.length - 1);
  const chapterIndex = readChapter >= 0 && readChapter < chapters.length ? readChapter : currentIndex;
  const chapter = chapters[chapterIndex];
  const active = chapterIndex === currentIndex && !allSettled;
  const completed = allSettled || chapterIndex < stage;
  const unlocked = chapters.slice(0, Math.min(stage + 1, chapters.length));

  let action: { label: string; command: 'claim' | 'locate' } | null = null;
  let actionHint = '';
  if (active && data.pending === 1) {
    action = { label: '领取奖励', command: 'claim' };
  } else if (active && data.fighting === 1) {
    actionHint = data.revealing === 1 ? '目标正在凝聚，准备迎战。' : `留在地标同层 ${data.radius} 格内参战并存活。`;
  } else if (active && data.located !== 1) {
    action = { label: '重新定位', command: 'locate' };
  } else if (active) {
    actionHint = `进入地标同层 ${data.trigger} 格内并看见地标时，目标会自动现身。`;
  }

  const selectChapter = (index: number) =>
    setReadChapter(stage < chapters.length && index === stage ? -1 : index);
  const renderAction = (label: string, command: string) => (
    <button style={buttonStyle} onClick={() => act(command, { stage })}>{label}</button>
  );

  return (
    <Window title="零点圣域追缉卷轴" width={540} height={680} theme="parchment">
      <Window.Content scrollable>
        <div style={sheetStyle}>
          <div style={{ textAlign: 'center' }}>
            <h2 style={{ margin: 0, fontSize: '15px', letterSpacing: '2px', fontWeight: 'normal' }}>零点圣域·时序监察院</h2>
            <h1 style={{ margin: '6px 0 0', fontSize: '24px', letterSpacing: '3px' }}>{side ? '监察委托' : '昨日的来客'}</h1>
            {completed && !side ? <div style={{ display: 'flex', justifyContent: 'center', marginTop: '8px' }}><div style={completionStamp}>已结案</div></div> : null}
          </div>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: '6px', justifyContent: 'center', marginTop: '14px' }}>
            {unlocked.map((item, index) => (
              <button key={index} onClick={() => { setShowBoard(false); selectChapter(index); }} style={tabStyle(!side && chapterIndex === index)}>{item.title}</button>
            ))}
            {stage > 0 && (
              <button style={tabStyle(side)} onClick={() => setShowBoard(true)}>
                监察委托{board.active ? ' · ' + board.entries[0]?.title : ''}
              </button>
            )}
          </div>
          {data.wait && (
            <div style={{ ...marginalia, marginTop: '12px' }}>
              下一章「{chapters[currentIndex].title}」尚待 {data.wait}
            </div>
          )}
          {side ? (
            <div>
              <div style={{ ...divider, margin: '14px 0' }} />
              <div style={marginalia}>
                {board.active
                  ? '文书已署名，此案尚未了结；主线送达时仍会保留。'
                  : board.wait
                    ? `监察院正在抄录下一批文书，${board.wait}后可接取眼前这三项。`
                    : '眼前共有三项委托：两项日常与一项旧案；旧案均已封存时，以日常补足。第二章结案后，每批有概率以困难委托「逆世朝圣」替换一项日常。'}
              </div>
              <div style={{ ...marginalia, marginTop: '8px', fontSize: '13px' }}>
                {board.active
                  ? '完成或放弃前不会更换。'
                  : board.wait
                    ? '等待期间可先查看委托内容。'
                    : board.refresh
                      ? `未接取时，本批将在 ${board.refresh} 后更换。`
                      : null}
              </div>
              {board.entries.map((entry) => {
                const send = (command: string) =>
                  act(command, { stage, revision: board.revision, id: entry.id });
                return (
                  <div key={entry.id} style={{ ...marginalia, marginTop: '12px' }}>
                    <div style={{ ...labelStyle, color: 'var(--p-seal-red)' }}>
                      难度 {entry.rank} · {entry.repeatable ? (entry.rank === '困难' ? '可重复困难' : '可重复日常') : '仅一次剧情'} · {entry.target}{entry.closed ? ' · 已封存回看' : ''}
                    </div>
                    <div style={{ fontSize: '18px', marginBottom: '6px' }}>{entry.title}</div>
                    <div style={{ lineHeight: '1.6' }}>{entry.brief}</div>
                    <div style={{ margin: '9px 0' }}>酬劳 · {entry.reward}</div>
                    {entry.closed && !board.active ? (
                      <div>{entry.ending}</div>
                    ) : !board.active ? (
                      board.wait ? <div style={{ opacity: 0.75 }}>等待结束后可署名接取。</div> : (
                        <button style={buttonStyle} onClick={() => send('accept')}>署名接取</button>
                      )
                    ) : entry.ending ? (
                      <div>
                        <div style={{ marginBottom: '10px' }}>{entry.ending}</div>
                        <button style={buttonStyle} onClick={() => send('settle')}>结案领赏</button>
                      </div>
                    ) : (
                      <div>
                        <div style={{ marginBottom: '8px' }}>{board.bearing}</div>
                        {board.fighting ? (
                          <div>{board.revealing ? '目标正在凝聚。' : '请亲自参战，并留在地标同层 ' + data.radius + ' 格内。'}</div>
                        ) : (
                          <div style={{ display: 'flex', gap: '8px', alignItems: 'center' }}>
                            {!board.bearing ? (
                              <button style={buttonStyle} onClick={() => send('side_locate')}>重新定位</button>
                            ) : board.near ? (
                              <span>目标即将现身。</span>
                            ) : <span>进入地标同层 {data.trigger} 格内并看见地标时，目标会自动现身。</span>}
                            <button style={tabStyle(false)} onClick={() => send('abandon')}>放弃本案</button>
                          </div>
                        )}
                      </div>
                    )}
                  </div>
                );
              })}
              {board.archive && board.archive.length > 0 ? (
                <div>
                  <div style={{ ...divider, margin: '18px 0 12px' }} />
                  <div style={{ ...labelStyle, textAlign: 'center' }}>已封存档案 · 回看</div>
                  {board.archive.map((entry) => (
                    <div key={'archive-' + entry.id} style={{ ...marginalia, marginTop: '12px' }}>
                      <div style={{ ...labelStyle, color: 'var(--p-seal-red)' }}>
                        难度 {entry.rank} · 仅一次剧情 · {entry.target} · 已封存回看
                      </div>
                      <div style={{ fontSize: '17px', marginBottom: '6px' }}>{entry.title}</div>
                      <div style={{ lineHeight: '1.6' }}>{entry.brief}</div>
                      <div style={{ margin: '8px 0' }}>酬劳 · {entry.reward}</div>
                      <div>{entry.ending}</div>
                    </div>
                  ))}
                </div>
              ) : null}
            </div>
          ) : (
          <div>
          <div style={{ ...divider, margin: '14px 0' }} />
          <div style={{ ...marginalia, marginBottom: '12px' }}>
            <span style={marginaliaLabel}>军需附记</span>
            持宝石叩响赫尔墨斯即可寄存，近旁可用「查阅圣域配给册」取回。一枚托珀石可换刺绣或行军征衣。第一章结案后可领制式武装，第三章结案后开放归零者制服。
          </div>
          <div style={{ textAlign: 'center', marginBottom: '10px', fontSize: '18px', letterSpacing: '1px' }}>{chapter.title}</div>
          <div style={{ ...marginalia, marginBottom: '12px' }}>
            <div style={labelStyle}>当前目标</div>
            <div style={{ fontSize: '15px', fontWeight: 'bold' }}>{chapter.target}</div>
            <div style={{ ...labelStyle, marginTop: '8px' }}>进度</div>
            <div style={{ fontSize: '14px' }}>{statusOf(data, completed)}</div>
            <div style={{ fontSize: '14px', marginTop: '6px' }}>悖论上限 +{chapter.cap_gain}</div>
            {chapterIndex === 2 ? <div style={{ marginTop: '4px' }}>额外：自然恢复 +1/秒</div> : null}
          </div>
          {active && data.located === 1 && data.pending !== 1 ? (
            <div style={{ ...marginalia, marginBottom: '12px' }}>
              <div style={marginaliaLine}>
                <span style={marginaliaLabel}>卷轴低语</span>
                {data.compass_direction
                  ? `固定地标位于${data.compass_direction}${data.z_hint ? `，在${data.z_hint}` : ''}。`
                  : '尚无法感应追缉坐标。'}
              </div>
              {data.hunt_location ? (
                <div style={{ ...marginaliaLine, opacity: 0.85 }}>
                  追缉地标：{data.hunt_location}
                  {data.hunt_region ? `（${data.hunt_region}）` : ''}
                </div>
              ) : null}
            </div>
          ) : null}
          {active && !data.wait ? (
            <div style={{ marginBottom: '12px' }}>
              <div style={labelStyle}>行动</div>
              {action ? renderAction(action.label, action.command) : <div style={marginalia}>{actionHint}</div>}
            </div>
          ) : null}
          <div style={{ ...divider, margin: '14px 0' }} />
          <div style={marginalia}>{renderLines(chapter.intro, chapter.title)}</div>
          {chapter.ending ? (
            <div style={{ textAlign: 'center', marginTop: '12px' }}>
              <div style={labelStyle}>结语</div>
              <div style={{ fontSize: '13px', lineHeight: '1.7' }}>{renderLines(chapter.ending)}</div>
            </div>
          ) : null}
          </div>
          )}
        </div>
      </Window.Content>
    </Window>
  );
};
