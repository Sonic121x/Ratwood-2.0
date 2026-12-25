import { matchesName } from '../../pinyin';
import { useEffect, useLayoutEffect, useRef, useState } from 'react';
import { Icon } from 'tgui-core/components';

import type { TableProps } from './MahjongTable';

const calls = [
  ['chi', '吃'], ['pon', '碰'], ['kan', '杠'],
  ['riichi', '立直'], ['ron', '荣和'], ['tsumo', '自摸'],
] as const;

type VoiceProps = { voices: string[]; current: number; send: TableProps['send'] };

function searchKey(name: string) {
  return name.normalize('NFKC').toLowerCase().replace(/[\s·・]/g, '');
}

export function VoicePicker({ voices, current, send }: VoiceProps) {
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState('');
  const [candidate, setCandidate] = useState(current);
  const [call, setCall] = useState<(typeof calls)[number][0]>('riichi');
  const [cooling, setCooling] = useState(false);
  const panel = useRef<HTMLElement>(null);
  const list = useRef<HTMLDivElement>(null);
  const selected = useRef<HTMLInputElement>(null);
  const term = searchKey(query);
  // Keep the server's one-based IDs when filtering the role list.
  const matches = open ? voices
    .map((name, index) => ({ name, id: index + 1 }))
    .filter(({ name }) => matchesName(searchKey(name), term)) : [];
  const preview = matches.find(({ id }) => id === candidate);
  const inUse = preview?.id === current;

  useLayoutEffect(() => {
    if (!open) return;
    selected.current?.scrollIntoView({ block: 'nearest' });
    panel.current?.scrollIntoView({ block: 'nearest' });
  }, [open]);

  useEffect(() => {
    if (!cooling) return;
    const timer = setTimeout(() => setCooling(false), 1000);
    return () => clearTimeout(timer);
  }, [cooling]);

  function listen() {
    if (!preview || cooling) return;
    setCooling(true);
    send('preview_voice', { id: preview.id, call });
  }

  return (
    <section className="mj-voice" ref={panel} aria-label="我的语音">
      <div className="mj-voice-head">
        <Icon name="volume-high" />
        <span>当前语音</span>
        <strong className="mj-name" title={voices[current - 1]}>
          {voices[current - 1] || '开局随机'}
        </strong>
        <button type="button" aria-expanded={open} onClick={() => setOpen(!open)}>
          {open ? '收起' : '选择与试听'} <Icon name={open ? 'angle-up' : 'angle-down'} />
        </button>
      </div>
      {open && (
        <div className="mj-voice-body">
          <label className="mj-voice-search">
            <Icon name="magnifying-glass" />
            <input
              type="search"
              placeholder="搜索角色名"
              aria-label="搜索角色名"
              autoComplete="off"
              maxLength={60}
              value={query}
              onChange={(event) => {
                setQuery(event.currentTarget.value);
                if (list.current) list.current.scrollTop = 0;
              }}
            />
            <span className="mj-sub">{matches.length} / {voices.length}</span>
          </label>
          <div className="mj-voice-list" ref={list} role="radiogroup" aria-label="预览角色">
            {matches.map(({ id, name }) => (
              <label key={id} title={name} className={id === candidate ? 'mj-preview' : undefined}>
                <input
                  type="radio"
                  name="mj-voice"
                  checked={id === candidate}
                  ref={id === candidate ? selected : undefined}
                  onChange={() => setCandidate(id)}
                />
                <span className="mj-name">{name}</span>
                {id === current && <Icon name="check" title="当前使用" />}
              </label>
            ))}
            {!matches.length && <p className="mj-sub">没有匹配的角色，换个名字试试。</p>}
          </div>
          <div className="mj-voice-calls" role="group" aria-label="试听的动作">
            {calls.map(([key, text]) => (
              <button type="button" key={key} aria-pressed={key === call} onClick={() => setCall(key)}>
                {text}
              </button>
            ))}
          </div>
          <div className="mj-voice-actions">
            <div className="mj-name">
              预览　<strong title={preview?.name}>{preview?.name || '请选择角色'}</strong>
            </div>
            <button type="button" disabled={!preview || cooling} onClick={listen}>
              {cooling ? '冷却 1 秒' : <><Icon name="play" /> 试听</>}
            </button>
            <button
              type="button"
              className="mj-brass"
              disabled={!preview || inUse}
              onClick={() => preview && !inUse && send('select_voice', { id: preview.id })}
            >
              {inUse ? '使用中' : '使用该语音'}
            </button>
          </div>
          <p className="mj-sub">试听仅自己可听，间隔 1 秒。确认使用后，本轮换桌、换角色或重连都会保留。</p>
        </div>
      )}
    </section>
  );
}
