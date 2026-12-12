import { resolveAsset } from '../../tgui/packages/tgui/assets';
import { useBackend, useLocalState } from '../../tgui/packages/tgui/backend';

type Session = {
  token: string;
  step: 'intro' | 'line' | 'choice' | 'reply' | 'result';
  title: string;
  speaker: string;
  text: string;
  face: string;
  stage: number;
  options?: { id: string; text: string }[];
};
type ArchiveEntry = {
  id: string;
  stage: number;
  title: string;
  choice: string;
};
type Review = {
  id: string;
  title: string;
  intro: string;
  line: string;
  face: string;
  choice: string;
  reply: string;
  replyFace: string;
};
type Chapter = {
  rank: number;
  title: string;
  page: number;
  total: number;
};
type Dialogue = {
  day: number;
  completed: number;
  readCounts: number[];
  session: Session | null;
  memories: { question: string; reply: string }[];
  archive: ArchiveEntry[];
  review: Review | null;
  chapters: (Chapter & { read: number })[];
  chapter: (Chapter & { speaker: string; text: string; face: string }) | null;
};
type Data = {
  stage: number;
  stages: string[];
  portraits: Record<string, string>;
  dialogue: Dialogue;
};

const moods: Record<string, string> = {
  calm: '平静',
  brow: '挑眉',
  smile: '忍笑',
  flustered: '羞恼',
  annoyed: '愠怒',
  downcast: '垂眸',
};

function Portrait({
  face,
  stage,
  title,
}: {
  face: string;
  stage: string;
  title: string;
}) {
  const { data } = useBackend<Data>();
  const image = data.portraits[face] || data.portraits.calm;
  return (
    <div className="qy-portrait">
      <div className="qy-moon" aria-hidden="true" />
      <div className="qy-scenetitle">
        <span>{stage}</span>
        <h2>{title}</h2>
      </div>
      <img
        alt={'青云 · ' + (moods[face] || '平静')}
        src={resolveAsset(image)}
      />
    </div>
  );
}

function DialogueBox({
  speaker,
  text,
  advance,
  label,
}: {
  speaker: string;
  text: string;
  advance?: () => void;
  label?: string;
}) {
  const line = (
    <>
      <span className="qy-speaker">{speaker}</span>
      <span className="qy-line" aria-live="polite" aria-atomic="true">
        {text}
      </span>
      {label && <span className="qy-continue">{label} ›</span>}
    </>
  );
  return advance ? (
    <button className="qy-script" onClick={advance}>
      {line}
    </button>
  ) : (
    <div className="qy-script">{line}</div>
  );
}

function LiveScene({ scene }: { scene: Session }) {
  const { act, data } = useBackend<Data>();
  const { step, token } = scene;
  const choosing = step === 'choice';
  const label =
    step === 'result' ? '结束这场交谈' : step === 'reply' ? '读完回应' : '继续';
  return (
    <>
      <Portrait
        face={scene.face}
        title={scene.title}
        stage={data.stages[scene.stage]}
      />
      <DialogueBox
        speaker={scene.speaker}
        text={scene.text}
        advance={
          choosing ? undefined : () => act('advance_scene', { token, step })
        }
        label={choosing ? undefined : label}
      />
      {choosing && (
        <div className="qy-answers" role="group" aria-label="剑主的回应">
          {scene.options?.map((option) => (
            <button
              key={option.id}
              onClick={() => act('answer_scene', { token, id: option.id })}
            >
              {option.text}
            </button>
          ))}
        </div>
      )}
    </>
  );
}

type BookPage =
  | { shelf: 'memories'; index?: number; page: number }
  | { shelf: 'archive'; id?: string; page: number }
  | { shelf: 'chapters'; page: number };

function ChapterBook({
  setBook,
}: {
  setBook: (book: BookPage | null) => void;
}) {
  const { act, data } = useBackend<Data>();
  const { chapters, chapter } = data.dialogue;
  if (chapter) {
    const { rank, page, total } = chapter;
    const last = page === total;
    return (
      <>
        <Portrait
          face={chapter.face}
          title={chapter.title}
          stage={'剑心旧事 · ' + data.stages[rank]}
        />
        <DialogueBox
          speaker={chapter.speaker}
          text={chapter.text}
          label={last ? '读完本篇' : '继续'}
          advance={() => {
            if (last) {
              setBook({ shelf: 'chapters', page: 0 });
            }
            act('turn_chapter', { rank, page });
          }}
        />
        <div className="qy-library-actions">
          <small>
            第 {page} / {total} 幕
          </small>
          <button
            onClick={() => {
              setBook({ shelf: 'chapters', page: 0 });
              act('close_chapter');
            }}
          >
            返回目录
          </button>
          <button
            onClick={() => {
              setBook(null);
              act('close_chapter');
            }}
          >
            回到交流
          </button>
        </div>
      </>
    );
  }
  return (
    <section className="qy-library">
      <div className="qy-library-head">
        <h2>剑心旧事</h2>
        <button onClick={() => setBook(null)}>回到交流</button>
      </div>
      <p className="qy-note">
        每次突破解锁一篇。可随时续读或重温，不占今日交谈次数。
      </p>
      <ol className="qy-shelf qy-chapters">
        {chapters.map(({ rank, title, page, read, total }) => (
          <li key={rank}>
            <button onClick={() => act('open_chapter', { rank })}>
              <span>{data.stages[rank]}</span>
              <strong>{title}</strong>
              <small className={read ? '' : 'qy-unread'}>
                {page > 0
                  ? '续读 ' + page + ' / ' + total
                  : read
                    ? '重温'
                    : '未读'}
              </small>
            </button>
          </li>
        ))}
      </ol>
      {data.stage < data.stages.length - 1 && (
        <p className="qy-note">
          修至「{data.stages[data.stage + 1]}」可读下一篇。
        </p>
      )}
    </section>
  );
}

function ReadingRoom({
  book,
  setBook,
}: {
  book: BookPage;
  setBook: (book: BookPage | null) => void;
}) {
  const { data, act } = useBackend<Data>();
  const { memories, archive, review } = data.dialogue;
  const [filter, setFilter] = useLocalState('qingyunArchiveStage', -1);
  const memory =
    book.shelf === 'memories' && book.index !== undefined
      ? memories[book.index]
      : null;
  const opened =
    book.shelf === 'archive' && book.id !== undefined
      ? archive.find((entry) => entry.id === book.id)
      : null;
  const record = opened && review?.id === opened.id ? review : null;
  const pages = memory
    ? [
        { speaker: '剑主', text: memory.question, face: 'calm' },
        {
          speaker:
            book.shelf === 'memories' && book.index === 0 ? '旁白' : '青云',
          text: memory.reply,
          face:
            book.shelf === 'memories' && book.index === 1 ? 'downcast' : 'calm',
        },
      ]
    : record
      ? [
          { speaker: '旁白', text: record.intro, face: record.face },
          { speaker: '青云', text: record.line, face: record.face },
          { speaker: '剑主', text: record.choice, face: record.face },
          { speaker: '青云', text: record.reply, face: record.replyFace },
        ]
      : [];
  const page = pages[book.page];
  const title = book.shelf === 'memories' ? '山门回忆' : '日常回看';
  const returnToShelf = () => setBook({ shelf: book.shelf, page: 0 });
  if (page) {
    const last = book.page === pages.length - 1;
    return (
      <>
        <Portrait
          face={page.face}
          title={memory?.question || record!.title}
          stage={
            title +
            ' · ' +
            data.stages[book.shelf === 'memories' ? book.index! : opened!.stage]
          }
        />
        <DialogueBox
          speaker={page.speaker}
          text={page.text}
          label={last ? '回到目录' : '继续'}
          advance={() =>
            last ? returnToShelf() : setBook({ ...book, page: book.page + 1 })
          }
        />
        <div className="qy-library-actions">
          <button onClick={returnToShelf}>返回{title}</button>
          <button onClick={() => setBook(null)}>回到交流</button>
        </div>
      </>
    );
  }
  const filtered = archive.filter(
    (entry) => filter < 0 || entry.stage === filter,
  );
  return (
    <section className="qy-library">
      <div className="qy-library-head">
        <h2>{title}</h2>
        <button onClick={() => setBook(null)}>回到交流</button>
      </div>
      <p className="qy-note">回看不占今日交谈次数。</p>
      {book.shelf === 'memories' ? (
        <ul className="qy-shelf">
          {memories.map((m, i) => (
            <li key={m.question}>
              <button
                onClick={() =>
                  setBook({ shelf: 'memories', index: i, page: 0 })
                }
              >
                <span>{data.stages[i]}</span>
                {m.question}
              </button>
            </li>
          ))}
        </ul>
      ) : (
        <>
          <label className="qy-select">
            修复阶段
            <select
              value={filter}
              onChange={(e) => setFilter(Number(e.target.value))}
            >
              <option value={-1}>全部阶段</option>
              {data.stages.slice(0, data.stage + 1).map((name, i) => (
                <option key={name} value={i}>
                  {name}
                </option>
              ))}
            </select>
          </label>
          {opened && !record && (
            <p role="status">正在翻阅「{opened.title}」…</p>
          )}
          {filtered.length ? (
            <ul className="qy-shelf">
              {filtered.map((entry) => (
                <li key={entry.id}>
                  <button
                    onClick={() => {
                      setBook({ shelf: 'archive', id: entry.id, page: 0 });
                      act('review_scene', { id: entry.id });
                    }}
                  >
                    <span>{data.stages[entry.stage]}</span>
                    <strong>{entry.title}</strong>
                    <small>{entry.choice}</small>
                  </button>
                </li>
              ))}
            </ul>
          ) : (
            <p className="qy-note">这里还没有读过的日常。</p>
          )}
        </>
      )}
    </section>
  );
}

export function QingyunDialogue() {
  const { act, data } = useBackend<Data>();
  const { session, day, completed, readCounts, chapters, chapter } =
    data.dialogue;
  const unread = chapters.filter((entry) => !entry.read).length;
  const [book, setBook] = useLocalState<BookPage | null>('qingyunBook', null);
  const [chosenStage, setChosenStage] = useLocalState('qingyunStoryStage', -1);
  const stage =
    chosenStage < 0 || chosenStage > data.stage ? data.stage : chosenStage;
  const openShelf = (shelf: BookPage['shelf']) => setBook({ shelf, page: 0 });
  if (chapter || book?.shelf === 'chapters') {
    return <ChapterBook setBook={setBook} />;
  }
  if (book) {
    return <ReadingRoom book={book} setBook={setBook} />;
  }
  return (
    <div className="qy-dialogue">
      {session ? (
        <LiveScene scene={session} />
      ) : (
        <>
          <Portrait
            face="calm"
            title="青云"
            stage={data.stages[data.stage] + ' · 剑灵'}
          />
          <div className="qy-lobby">
            <div className="qy-lobby-head">
              <h3>日常交谈</h3>
              <span>今日 {completed} / 3 场</span>
            </div>
            <p className="qy-note">
              {completed >= 3
                ? '今日已聊过三场，下个黎明再来。'
                : completed === 0
                  ? '今日首次交谈会影响好感。'
                  : '今日好感已结算，还可交谈 ' + (3 - completed) + ' 场。'}
            </p>
            <div className="qy-start">
              <label className="qy-select">
                话题
                <select
                  value={
                    chosenStage < 0 || chosenStage >= data.stage ? -1 : stage
                  }
                  onChange={(e) => setChosenStage(Number(e.target.value))}
                >
                  <option value={-1}>
                    {data.stages[data.stage]} · 当前阶段
                  </option>
                  {data.stages.slice(0, data.stage).map((name, i) => (
                    <option key={name} value={i}>
                      {name} · 补读旧事
                    </option>
                  ))}
                </select>
              </label>
              <small>本阶已读 {readCounts[stage] || 0} / 14</small>
              <button
                className="qy-primary"
                disabled={completed >= 3}
                onClick={() => act('begin_scene', { stage, day })}
              >
                {stage === data.stage ? '与青云闲谈' : '聊聊旧事'}
              </button>
            </div>
          </div>
        </>
      )}
      <div className="qy-library-actions">
        <button onClick={() => openShelf('chapters')}>
          剑心旧事
          {unread > 0 && <span className="qy-unread">{unread} 篇未读</span>}
        </button>
        <button onClick={() => openShelf('memories')}>山门回忆</button>
        <button onClick={() => openShelf('archive')}>日常回看</button>
      </div>
    </div>
  );
}
