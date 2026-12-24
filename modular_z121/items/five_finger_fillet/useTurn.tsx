import { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react';
import type { ActFunctionType } from '../../../tgui/packages/tgui/backend';

export type TableData = {
  stage: 'lobby' | 'ready' | 'play' | 'end';
  self: number;
  host: number;
  canJoin: number;
  canStart: number;
  solo: number;
  mode: 'keyboard' | 'mouse';
  bestOf: 1 | 3 | 5;
  round: number;
  active: number;
  first: number;
  winner: number;
  seats: { name: string; wins: number; score: number; misses: number }[];
  best: number;
  notice: string;
  token: string;
  elapsed: number;
  lockedUntil: number;
  sequence: string;
  ack: number;
  last: number;
  lastMiss: number;
  lastMs: number;
};

export const TURN_MS = 12000;
const LOCK_MS = 2000;
const INTERVAL_MS = 40;
const BATCH_SIZE = 48;
type Strike = [ms: number, gap: number];

// The server count includes misses. Replay only the unacknowledged part of
// this player's turn so a delayed scoreboard update never rewinds the blade.
function preview(data: TableData, pending: Strike[]) {
  let { last, lastMiss, lastMs, lockedUntil } = data;
  let { score = 0, misses = 0 } = data.seats[data.active - 1] ?? {};
  for (const [ms, gap] of pending) {
    last = gap;
    lastMs = ms;
    lastMiss = Number(gap !== Number(data.sequence[score]));
    if (lastMiss) {
      misses++;
      lockedUntil = ms + LOCK_MS;
    } else {
      score++;
    }
  }
  return { last, lastMiss, lastMs, lockedUntil, score, misses };
}

// The parent remounts this hook on a new turn token or a change of seat.
export function useTurn(data: TableData, act: ActFunctionType) {
  const { token, stage, mode, ack } = data;
  const playing = stage === 'play';
  const own = playing && !!data.self && data.self === data.active && !!data.sequence;
  const origin = useRef(performance.now() - data.elapsed);
  const [elapsed, setElapsed] = useState(data.elapsed);
  const queue = useRef({ offset: ack, events: [] as Strike[], final: false });

  useLayoutEffect(() => {
    const batch = queue.current;
    if (ack > batch.offset) {
      batch.events.splice(0, ack - batch.offset);
      batch.offset = ack;
    }
  }, [ack]);

  const flush = useCallback((final = false) => {
    const batch = queue.current;
    if (!own || batch.final || (!final && !batch.events.length)) return;
    batch.final = final;
    // Retain events until acknowledged. Even a final batch can contain no
    // strikes, or overlap one already in transit.
    for (let i = 0; i === 0 || i < batch.events.length; i += BATCH_SIZE) {
      const events = batch.events.slice(i, i + BATCH_SIZE);
      act('input', {
        token,
        mode,
        offset: batch.offset + i,
        events,
        final: Number(final && i + events.length === batch.events.length),
      });
    }
  }, [act, mode, own, token]);

  useEffect(() => {
    if (!playing) return;
    let nextBatch = 1000;
    const timer = setInterval(() => {
      const ms = Math.floor(performance.now() - origin.current);
      setElapsed(ms);
      if (ms < TURN_MS && ms >= nextBatch) {
        nextBatch = ms + 1000;
        flush();
      }
    }, 33);
    // The server's 300 ms grace is for transit only. Don't wait for the
    // next display tick to send the last batch.
    const deadline = setTimeout(() => {
      clearInterval(timer);
      setElapsed(TURN_MS);
      flush(true);
    }, Math.max(0, Math.ceil(origin.current + TURN_MS - performance.now())));
    return () => {
      clearInterval(timer);
      clearTimeout(deadline);
    };
  }, [playing, flush]);

  const { offset, events } = queue.current;
  const state = preview(data, events.slice(Math.max(0, ack - offset)));
  const target = own && elapsed >= 0 && elapsed < TURN_MS
    ? Number(data.sequence[state.score]) || 0
    : 0;

  function press(gap: number) {
    if (!own || queue.current.final) return;
    const ms = Math.floor(performance.now() - origin.current);
    const current = preview(data, queue.current.events);
    const expected = Number(data.sequence[current.score]);
    if (
      !expected || ms < 0 || ms >= TURN_MS ||
      ms < current.lockedUntil || ms - current.lastMs < INTERVAL_MS
    ) return;

    queue.current.events.push([ms, gap]);
    setElapsed(ms);
    if (gap !== expected) flush();
  }

  return {
    ...state,
    elapsed,
    own,
    target,
    locked: playing && elapsed >= 0 && elapsed < TURN_MS
      ? Math.max(0, state.lockedUntil - elapsed)
      : 0,
    press,
    flush,
  };
}

export type Turn = ReturnType<typeof useTurn>;
