import { storage } from 'common/storage';
import { useEffect, useLayoutEffect, useRef, useState } from 'react';
import { useBackend } from '../../tgui/packages/tgui/backend';
import { Window } from '../../tgui/packages/tgui/layouts';
import './hyde_link.scss';

type Persona = 'owner' | 'guest';
type Message = {
  seq: number;
  name: string;
  speaker: Persona | null;
  time: string;
  text: string;
  system: boolean;
};
type Data = {
  panel: string;
  draftKey: string;
  generation: number;
  lastRequest: number;
  owner: string;
  guest: string;
  ownerOnline: boolean;
  guestOnline: boolean;
  self: Persona;
  controlling: Persona;
  shape: string;
  locked: boolean;
  canEdit: boolean;
  duration: number;
  remaining: number;
  minWait: number;
  exchanging: boolean;
  offer: null | {
    id: number;
    incoming: boolean;
    seconds: number;
    inline: boolean;
  };
  messages: Message[];
  history: Message[];
  firstSeq: number;
  ack: number;
  sentId: string | null;
  error: string | null;
};
type Request = (action: string, params?: object) => number;

function clock(seconds: number) {
  const minutes = Math.floor(seconds / 60);
  return (
    String(minutes).padStart(2, '0') +
    ':' +
    String(seconds % 60).padStart(2, '0')
  );
}

function Portrait({ role, data }: { role: Persona; data: Data }) {
  const owner = role === 'owner';
  const active = data.controlling === role;
  const online = owner ? data.ownerOnline : data.guestOnline;
  return (
    <div className={role + ' portrait' + (active ? ' active' : '')}>
      <svg aria-hidden="true" viewBox="0 0 48 48">
        <circle cx="24" cy="24" r="23" opacity=".1" />
        <circle
          cx="24"
          cy="24"
          r="22.5"
          fill="none"
          stroke="currentColor"
          opacity=".4"
        />
        {owner ? (
          <>
            <path d="M24 5l2.5 9 7-6-2.2 9 9-2-6.3 7 9 2-9 2.5 6 7-9-2.2 2 9-7-6.3-2 9-2.5-9-7 6 2.2-9-9 2 6.3-7-9-2 9-2.5-6-7 9 2.2-2-9 7 6.3Z" />
            <circle cx="24" cy="24" r="8" stroke="#614437" strokeWidth="2" />
          </>
        ) : (
          <path d="M23 9A15 15 0 1 0 39 29 14 14 0 0 1 23 9ZM33 9l1.5 5.5L40 16l-5.5 1.5L33 23l-1.5-5.5L26 16l5.5-1.5Z" />
        )}
      </svg>
      <div className="identity">
        <small>
          {owner ? '主人格' : '副人格'}
          {role === data.self && ' · 我'}
        </small>
        <strong title={data[role]}>{data[role]}</strong>
      </div>
      <div className="presence">
        <small className={online ? 'online' : ''}>
          {online ? '在线' : '离线'}
        </small>
        <span>{active ? '正在掌控' : '等待苏醒'}</span>
      </div>
    </div>
  );
}

function Conversation({ data, request }: { data: Data; request: Request }) {
  const log = useRef<HTMLDivElement>(null);
  const following = useRef(true);
  const last = useRef({ first: 0, latest: 0, height: 0 });
  const [unread, setUnread] = useState(0);
  const [items, setItems] = useState<Message[]>([]);

  // 只合并当次收到的两页，服务端淘汰的记录也从本地移除。
  useLayoutEffect(() => {
    setItems((prior) => {
      const bySequence = new Map<number, Message>();
      for (const batch of [prior, data.history, data.messages]) {
        for (const message of batch || []) {
          if (message.seq >= data.firstSeq)
            bySequence.set(message.seq, message);
        }
      }
      return Array.from(bySequence.values()).sort((a, b) => a.seq - b.seq);
    });
  }, [data.messages, data.history, data.firstSeq]);

  function jumpToEnd() {
    const node = log.current;
    if (node) node.scrollTop = node.scrollHeight;
    following.current = true;
    setUnread(0);
  }

  useLayoutEffect(() => {
    const node = log.current;
    if (!node || !items.length) return;
    const previous = last.current;
    const first = items[0].seq;
    const latest = items[items.length - 1];
    const added = latest.seq - previous.latest;
    if (first < previous.first) {
      node.scrollTop += node.scrollHeight - previous.height;
    } else if (
      following.current ||
      (added > 0 && latest.speaker === data.self)
    ) {
      jumpToEnd();
    } else if (added > 0) {
      setUnread((n) => n + added);
    }
    last.current = { first, latest: latest.seq, height: node.scrollHeight };
  }, [items, data.self, data.offer?.id]);

  return (
    <section className="conversation">
      <div className="heading">
        <strong>心灵交流</strong>
        {unread > 0 ? (
          <button className="latest" onClick={jumpToEnd}>
            {unread} 条新心声 ↓
          </button>
        ) : (
          <small>仅限双方</small>
        )}
      </div>
      <div
        className="messages"
        role="log"
        ref={log}
        onScroll={(event) => {
          const node = event.currentTarget;
          following.current =
            node.scrollHeight - node.scrollTop - node.clientHeight < 32;
          if (following.current) setUnread(0);
        }}
      >
        {!!items.length && items[0].seq > data.firstSeq && (
          <button
            className="earlier"
            onClick={() => request('history', { before: items[0].seq })}
          >
            查看更早的心声
          </button>
        )}
        {items.map((message) =>
          message.system ? (
            <div className="system" key={message.seq}>
              {message.text}
            </div>
          ) : (
            <article
              key={message.seq}
              className={
                message.speaker + (message.speaker === data.self ? ' mine' : '')
              }
            >
              <div>
                <b>{message.name}</b>
                <time>{message.time}</time>
              </div>
              <p>{message.text}</p>
            </article>
          ),
        )}
        {!items.length && <div className="empty">还没有人打破这份沉默。</div>}
      </div>
    </section>
  );
}

type Draft = { text: string; messageId?: string };

function Composer({ data, request }: { data: Data; request: Request }) {
  const { config } = useBackend();
  const input = useRef<HTMLTextAreaElement>(null);
  const edited = useRef(false);
  const [draft, setDraft] = useState<Draft>({ text: '' });
  const [pending, setPending] = useState<{ id: number; generation: number }>();
  const [warning, setWarning] = useState('');
  const [storageFailed, setStorageFailed] = useState(false);
  const online = data.ownerOnline && data.guestOnline;
  const writable = !!online && !pending && !!draft.text.trim();
  const key = 'hyde-link-draft-' + (config.client?.ckey || data.draftKey);

  // 每个本地账号只留一份临时草稿，同一账号的新配对也必须匹配独立随机标识。
  useEffect(() => {
    let active = true;
    storage
      .get(key)
      .then((stored) => {
        // 存储可能要等待客户端初始化，不能覆盖等待期间已经输入的文字。
        if (!active || edited.current || !stored) return;
        if (stored.session !== data.draftKey || stored.expires < Date.now()) {
          storage.remove(key).catch(() => setStorageFailed(true));
        } else if (typeof stored.text === 'string') {
          setDraft({
            text: stored.text.slice(0, 1024),
            messageId: stored.messageId,
          });
        }
      })
      .catch(() => setStorageFailed(true));
    return () => {
      active = false;
    };
  }, [key, data.draftKey]);

  function save(next: Draft) {
    edited.current = true;
    setDraft(next);
    const write = next.text
      ? storage.set(key, {
          ...next,
          session: data.draftKey,
          expires: Date.now() + 30 * 60 * 1000,
        })
      : storage.remove(key);
    write.catch(() => setStorageFailed(true));
  }

  // 回执只清除对应的草稿。收到回执前输入的新内容始终保留。
  useEffect(() => {
    if (draft.messageId && data.sentId === draft.messageId) {
      save({ text: '' });
    }
  }, [data.sentId, draft.messageId]);

  useEffect(() => {
    if (!pending) return;
    if (data.ack === pending.id) {
      setWarning(data.error || '');
      setPending(undefined);
      return;
    }
    if (pending.generation !== data.generation) {
      setWarning('连接已改变，请核对记录后再发送。');
      setPending(undefined);
      return;
    }
    const timeout = window.setTimeout(() => {
      setWarning('暂未收到回执，请核对记录后再发送。');
      setPending(undefined);
    }, 15000);
    return () => window.clearTimeout(timeout);
  }, [data.ack, data.error, data.generation, pending]);

  function send() {
    if (!writable) return;
    const messageId =
      draft.messageId ||
      Date.now().toString(36) + Math.random().toString(36).slice(2);
    save({ text: draft.text, messageId });
    const id = request('send', { text: draft.text, messageId });
    setPending({ id, generation: data.generation });
    setWarning('');
    input.current?.focus();
  }

  return (
    <div className="composer">
      <div className="input">
        <textarea
          aria-label="心声"
          ref={input}
          rows={2}
          maxLength={1024}
          placeholder={
            online ? '写下你的心声……' : '对方暂时离线，可以先写下心声。'
          }
          value={draft.text}
          onChange={(event) => {
            setWarning('');
            save({ text: event.target.value });
          }}
          onKeyDown={(event) => {
            if (
              event.key === 'Enter' &&
              !event.shiftKey &&
              !event.nativeEvent.isComposing &&
              event.keyCode !== 229
            ) {
              event.preventDefault();
              send();
            }
          }}
        />
        <button className="primary" disabled={!writable} onClick={send}>
          {pending ? '发送中' : '发送'}
        </button>
      </div>
      <small role="status">
        <span className={warning || storageFailed ? 'warning' : ''}>
          {warning ||
            (storageFailed
              ? '草稿暂存失败，请在交接前自行保留。'
              : '回车发送 · Shift + 回车换行')}
        </span>
        {draft.text.length} / 1024
      </small>
    </div>
  );
}

function Panel({ data }: { data: Data }) {
  const { act } = useBackend();
  const sequence = useRef(data.lastRequest || 0);
  const { generation, offer, panel, self } = data;
  const controlling = data.controlling === self;
  const online = !!data.ownerOnline && !!data.guestOnline;
  const [elapsed, setElapsed] = useState(0);
  const remaining = Math.max(0, data.remaining - elapsed);
  const minWait = Math.max(0, data.minWait - elapsed);
  const offerLeft = Math.max(0, (offer?.seconds || 0) - elapsed);
  const partner = self === 'owner' ? data.guest : data.owner;

  const request: Request = (action, params) => {
    const request = ++sequence.current;
    act(action, { ...params, panel, generation, request });
    return request;
  };
  useEffect(() => {
    request('sync');
  }, []);

  // 使用服务端快照校准。倒计时只更新本地显示，交接由服务端决定。
  useEffect(() => {
    setElapsed(0);
    if (!online) return;
    const start = Date.now();
    const timer = window.setInterval(() => {
      setElapsed(Math.floor((Date.now() - start) / 1000));
    }, 500);
    return () => window.clearInterval(timer);
  }, [generation, online, data.remaining, offer?.id, offer?.seconds]);

  return (
    <div className="HydeLink">
      <header>
        <div className="personas">
          <Portrait role="owner" data={data} />
          <Portrait role="guest" data={data} />
        </div>
        <div className="turn">
          <span className="shape" title={data.shape}>
            {data.shape}
          </span>
          <small>副人格外观{data.locked ? '已锁定' : '未锁定'}</small>
          <span className="spacer" />
          {online ? (
            <>
              <small>
                {remaining <= 1
                  ? '即将交接'
                  : minWait
                    ? clock(minWait) + ' 后可协商'
                    : '可以协商交接'}
              </small>
              <span
                className={'countdown' + (remaining <= 30 ? ' warning' : '')}
              >
                轮换 <b>{clock(remaining)}</b>
              </span>
            </>
          ) : (
            <span className="warning">搭档离线 · 轮换已暂停</span>
          )}
        </div>
        <div className={'progress ' + data.controlling}>
          <div
            style={{
              width: (online ? (100 * remaining) / data.duration : 0) + '%',
            }}
          />
        </div>
      </header>
      {offer && offerLeft > 0 && (
        <div className="offer" role="status">
          <span>
            {offer.incoming
              ? partner + (controlling ? ' 希望接管身体' : ' 希望把身体交给我')
              : '已提出交接请求，等待对方回应'}
          </span>
          <time>{offerLeft} 秒</time>
          {!!offer.incoming && !!offer.inline && (
            <>
              <button onClick={() => request('decline', { id: offer.id })}>
                拒绝
              </button>
              <button
                className="primary"
                onClick={() => request('accept', { id: offer.id })}
              >
                同意交接
              </button>
            </>
          )}
        </div>
      )}
      <Conversation data={data} request={request} />
      <Composer data={data} request={request} />
      <footer>
        <button
          disabled={
            !online ||
            !!data.exchanging ||
            remaining <= 1 ||
            minWait > 0 ||
            offerLeft > 0
          }
          onClick={() => request('handoff')}
        >
          {data.exchanging
            ? '正在交接…'
            : controlling
              ? '请求交出控制权'
              : '请求接管身体'}
        </button>
        {!!data.canEdit && remaining > 1 && !data.exchanging && (
          <button onClick={() => request('appearance')}>塑造另一个我</button>
        )}
        <span className="spacer" />
        <button className="leave" onClick={() => request('leave')}>
          结束共生
        </button>
      </footer>
    </div>
  );
}

export function HydeLink() {
  const { data } = useBackend<Data>();
  return (
    <Window
      width={680}
      height={560}
      fitWorkArea
      theme="azure_purple"
      title="化身博士 · 共生意识"
    >
      <Window.Content fitted>
        {!!data.panel && <Panel key={data.panel} data={data} />}
      </Window.Content>
    </Window>
  );
}
