import { useState } from 'react';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend, useLocalState } from '../../tgui/packages/tgui/backend';
import { Window } from '../../tgui/packages/tgui/layouts';
import { QingyunDialogue } from './QingyunDialogue';
import './communion.scss';

type Sword = {
  edge: number;
  edgeMax: number;
  integrity: number;
  integrityMax: number;
  broken: number;
};
type Inheritance = {
  rank: number;
  pending: BooleanLike;
  trait?: string;
  description?: string;
  spells?: {
    id: string;
    name: string;
    description: string;
    cost: number;
    cooldown: number;
    learned: BooleanLike;
  }[];
};
type Data = {
  stage: number;
  stages: string[];
  sprites: Record<string, string>;
  sword: Sword | null;
  holding: number;
  scar: number;
  oneHand: number;
  twoHand: number;
  senior: BooleanLike;
  inheritance: Inheritance[];
  reduction: number;
  affinity: number;
  cultivation: { bonuses: string[]; points: number; next: string[] };
  dialogue: { session: { step: string } | null };
  materials: { name: string; given: number; need: number; source: string }[];
  material: { name: string; ref: string } | null;
  trial: {
    name: string;
    location?: string;
    bearing?: string;
    hint: string;
    action: string | null;
    lost?: number;
    near: number;
    ready: number;
    condition: string;
    progress: string | null;
  } | null;
  busy: number;
  arts: {
    id: string;
    name: string;
    description: string;
    rank: number;
    affinity: number;
    cooldown: number;
    remaining: number;
    casting: number;
    aiming: number;
    available: number;
    activeSeconds: number;
    orbiting: number;
    deployed: number;
    sealed: number;
  }[];
};

const bladeProtection = '破虚时完全修复剑身，此后常规使用不再损耗锋利与耐久。';

function SwordRecord() {
  const { data } = useBackend<Data>();
  const { sword, stage, stages, cultivation, senior, reduction } = data;
  const next = data.inheritance.find((lesson) => lesson.rank === stage + 1);
  let condition = data.holding ? '持剑在手' : '剑在别处';
  if (!sword) {
    condition = '剑身已散，可召剑重凝';
  } else if (sword.broken) {
    condition = '剑身已损';
  }
  return (
    <details className="qy-record">
      <summary>
        <span className="qy-identity">
          <img
            className="qy-blade"
            alt=""
            src={'data:image/png;base64,' + data.sprites.sword}
          />
          <strong>青云剑</strong>
          <span>
            {senior ? '青云宗大师兄' : '青云宗弟子'} · {stages[stage]} · {condition}
          </span>
        </span>
        <span className="qy-disclosure">剑契详情</span>
      </summary>
      <dl className="qy-stats">
        <div>
          <dt>本源破损</dt>
          <dd>{data.scar} / 100</dd>
        </div>
        <div>
          <dt>基础威力 · 单／双手</dt>
          <dd>
            {data.oneHand} / {data.twoHand}
          </dd>
        </div>
        <div>
          <dt>持剑六招冷却缩减</dt>
          <dd>{reduction}%</dd>
        </div>
        <div>
          <dt>剑灵好感</dt>
          <dd>
            {data.dialogue.session?.step === 'reply'
              ? '读完回应后揭晓'
              : data.affinity + ' / 100'}
          </dd>
        </div>
        <div>
          <dt>锋利</dt>
          <dd>{sword ? sword.edge + ' / ' + sword.edgeMax : '—'}</dd>
        </div>
        <div>
          <dt>耐久</dt>
          <dd>{sword ? sword.integrity + ' / ' + sword.integrityMax : '—'}</dd>
        </div>
      </dl>
      {stage >= 5 && <small className="qy-active">{bladeProtection}</small>}
      {!!senior && (
        <div className="qy-senior">
          <strong>首席真传 · 临战就绪、良师</strong>
          <small>
            力量、体质、意志各 +2，速度、感知、智力各 +1。首席加成单独计算。
          </small>
          <small>
            初始剑术 5、体能 4、识字 3，归宗时剑术升至 6。剑灵初始好感 20。
          </small>
          <small>
            持剑六招的冷却比同境界弟子再短 20%，召剑与宗门法术不享受此加成。
          </small>
        </div>
      )}
      <div className="qy-cultivation">
        <div>
          <h3>人剑共修 · {stages[stage]}</h3>
          <strong>已获修为 {cultivation.points} / 9</strong>
          <div className="qy-bonuses">
            {cultivation.bonuses.map((bonus) => (
              <span key={bonus}>{bonus}</span>
            ))}
          </div>
          {!stage && <small>剑灵沉寂，本源枯竭。</small>}
        </div>
        {stages[stage + 1] ? (
          <div>
            <h3>下一境界 · {stages[stage + 1]}</h3>
            <strong>剑主　{cultivation.next.join('、')}</strong>
            {next && (
              <small className="qy-active">
                {next.trait
                  ? '获得特性「' + next.trait + '」'
                  : (senior ? '自动习得　' : '选学一门　') +
                    next.spells?.map((spell) => spell.name).join('、')}
              </small>
            )}
            <small>青云剑　单手威力 +3、双手威力 +4</small>
            <small>锋利上限 +50、耐久上限 +50</small>
            <small>持剑六招冷却缩减升至 {reduction + (senior ? 4 : 5)}%</small>
            {stage === 4 && (
              <small className="qy-active">{bladeProtection}</small>
            )}
          </div>
        ) : (
          <h3>人剑合一，本源归复。</h3>
        )}
      </div>
    </details>
  );
}

function Restoration() {
  const { act, data } = useBackend<Data>();
  const { stage, material, trial, materials } = data;
  return (
    <section>
      <ol className="qy-stages" aria-label="修复阶段">
        {data.stages.map((name, i) => (
          <li
            key={name}
            aria-current={i === stage ? 'step' : undefined}
            className={i <= stage ? 'qy-reached' : ''}
          >
            {name}
          </li>
        ))}
      </ol>
      {stage >= 4 && <p className="qy-active">{bladeProtection}</p>}
      {stage === data.stages.length - 1 ? (
        <>
          <h2>六阶修复已成</h2>
          <p>剑身裂纹尽合，青云剑本源已复。</p>
        </>
      ) : (
        <>
          <h2>修至「{data.stages[stage + 1]}」</h2>
          <ul className="qy-rows">
            {materials.map((m) => (
              <li key={m.name}>
                <div>
                  <strong>{m.name}</strong>
                  <small>{m.source}</small>
                </div>
                <div className="qy-count">
                  {m.given} / {m.need}
                  <small>
                    {m.given >= m.need ? '已齐' : '还缺 ' + (m.need - m.given)}
                  </small>
                </div>
              </li>
            ))}
          </ul>
          {trial ? (
            <div className={'qy-trial' + (trial.near ? ' qy-near' : '')}>
              <div className="qy-lobby-head">
                <h3>{trial.name}</h3>
                {trial.progress && <span>{trial.progress}</span>}
              </div>
              {(trial.location || trial.bearing) && (
                <strong className="qy-bearing">
                  {[trial.location, trial.bearing].filter(Boolean).join(' · ')}
                </strong>
              )}
              <p>{trial.hint}</p>
              {trial.condition && <small>{trial.condition}</small>}
              {trial.action && (
                <button
                  className="qy-primary"
                  disabled={!trial.ready || !!data.busy}
                  onClick={() =>
                    act(trial.lost ? 'locate' : 'trial', { stage })
                  }
                >
                  {data.busy ? '感应中…' : trial.action}
                </button>
              )}
            </div>
          ) : (
            <>
              <p className="qy-note">
                一手持青云剑，另一手持所需材料，每次提交一份。集齐后开启突破试炼。
              </p>
              <button
                className="qy-primary"
                disabled={!material}
                onClick={() =>
                  material && act('offer', { stage, ref: material.ref })
                }
              >
                {material ? '提交' + material.name + ' ×1' : '提交手中材料'}
              </button>
            </>
          )}
        </>
      )}
    </section>
  );
}

function artState(art: Data['arts'][number], data: Data) {
  if (art.casting) {
    return art.id === 'flying'
      ? '飞剑在途'
      : art.id === 'pierce'
        ? '蓄势中'
        : '施展中';
  }
  const gap = art.affinity - data.affinity;
  const needsStage = art.rank > data.stage;
  if (needsStage || gap > 0) {
    const gapText =
      data.dialogue.session?.step === 'reply' ? '' : '（还差 ' + gap + '）';
    return [
      !!art.sealed && '封招',
      needsStage && '修至「' + data.stages[art.rank] + '」',
      gap > 0 ? '好感 ' + art.affinity + gapText : '已领悟',
    ]
      .filter(Boolean)
      .join(' · ');
  }
  if (art.id === 'recall' && data.holding) {
    return '剑已在手';
  }
  if (art.rank && !data.holding) {
    return '未持青云剑';
  }
  if (art.aiming) {
    return '中键选定目标';
  }
  if (art.remaining > 0) {
    return '调息中';
  }
  return art.available ? '可施展' : '暂不可施展';
}

function SwordArts() {
  const { data } = useBackend<Data>();
  return (
    <section>
      <ul className="qy-rows qy-arts">
        {data.arts.map((art) => {
          const stateClass = art.sealed
            ? 'qy-sealed'
            : art.casting || art.aiming || art.available
              ? 'qy-active'
              : '';
          return (
            <li key={art.id}>
              <img
                className="qy-art"
                alt=""
                src={'data:image/png;base64,' + data.sprites[art.id]}
              />
              <div className="qy-detail">
                <strong>{art.name}</strong>
                <small>{art.description}</small>
                {art.activeSeconds > 0 && (
                  <small className="qy-active">
                    {art.id === 'formation'
                      ? `剑阵余 ${art.activeSeconds} 秒 · 环绕 ${art.orbiting} 道 · 出击 ${art.deployed} 道`
                      : `剑罡护体余 ${art.activeSeconds} 秒`}
                  </small>
                )}
              </div>
              <div className="qy-count">
                {art.remaining > 0
                  ? `冷却余 ${art.remaining} 秒 · 下次 ${art.cooldown} 秒`
                  : `冷却 ${art.cooldown} 秒`}
                <small className={stateClass}>{artState(art, data)}</small>
              </div>
            </li>
          );
        })}
      </ul>
    </section>
  );
}

function InheritanceStep({ lesson }: { lesson: Inheritance }) {
  const { act, data } = useBackend<Data>();
  const { rank, trait, spells } = lesson;
  const unlocked = data.stage >= rank;
  const canChoose = unlocked && !data.senior && !!lesson.pending;
  const [choice, setChoice] = useState<string | null>(null);
  const selected = spells?.find(
    (spell) => spell.id === choice && !spell.learned,
  );
  const status = !unlocked
    ? '尚未突破'
    : trait
      ? '已获得'
      : canChoose
        ? '待选 · 二选一'
        : data.senior
          ? '首席真传'
          : '已选定';
  return (
    <li className={canChoose ? 'qy-pending' : undefined}>
      <div className="qy-lesson-head">
        <h3>
          {data.stages[rank]} · {trait || '宗门法术'}
        </h3>
        <span className={unlocked ? 'qy-active' : 'qy-note'}>{status}</span>
      </div>
      {trait && <small>{lesson.description}</small>}
      {rank === 5 && <small className="qy-active">{bladeProtection}</small>}
      {spells && (
        <div className="qy-spells">
          {spells.map((spell) => {
            const marked = canChoose && selected?.id === spell.id;
            const sprite = data.sprites['spell_' + spell.id];
            return (
              <button
                key={spell.id}
                disabled={!canChoose || !!spell.learned}
                aria-pressed={canChoose ? marked : undefined}
                className={spell.learned ? 'qy-learned' : undefined}
                onClick={() => setChoice(spell.id)}
              >
                <img
                  className="qy-art"
                  alt=""
                  src={'data:image/png;base64,' + sprite}
                />
                <strong>{spell.name}</strong>
                {spell.learned ? (
                  <span>已习得</span>
                ) : marked ? (
                  <span>已选中</span>
                ) : null}
                <small>{spell.description}</small>
                <small>
                  基础体力消耗 {spell.cost} · 基础冷却 {spell.cooldown} 秒
                </small>
              </button>
            );
          })}
        </div>
      )}
      {canChoose && selected && (
        <div className="qy-start qy-confirm">
          <small aria-live="polite">
            习得「{selected.name}」后，本局不可改选。
          </small>
          <button onClick={() => setChoice(null)}>稍后再选</button>
          <button
            className="qy-primary"
            onClick={() => act('learn', { rank, id: selected.id })}
          >
            确认习得
          </button>
        </div>
      )}
    </li>
  );
}

function SectInheritance() {
  const { data } = useBackend<Data>();
  return (
    <section>
      <h2>宗门传承</h2>
      <small>
        {data.senior
          ? '首席真传，醒灵、分光、归宗时自动习得当阶两门法术。'
          : '醒灵、分光、归宗各可选一门法术，继续修剑不会失去选学机会。'}
        习得后可离剑施法，不受剑灵好感影响。
      </small>
      <ol className="qy-lessons">
        {data.inheritance.map((lesson) => (
          <InheritanceStep key={lesson.rank} lesson={lesson} />
        ))}
      </ol>
    </section>
  );
}

const tabs = ['剑灵交流', '修复与试炼', '剑招谱', '宗门传承'] as const;

export function QingyunCommunion() {
  const { data } = useBackend<Data>();
  const pending = data.inheritance.filter((lesson) => lesson.pending).length;
  const [tab, setTab] = useLocalState<(typeof tabs)[number]>(
    'qingyunTab',
    tabs[0],
  );
  return (
    <Window width={810} height={700} title="与青云剑交流" fitWorkArea>
      <Window.Content fitted scrollable className="QingyunCommunion">
        <SwordRecord />
        <nav aria-label="剑契">
          {tabs.map((name) => (
            <button
              key={name}
              aria-pressed={tab === name}
              onClick={() => setTab(name)}
            >
              {name}
              {name === '宗门传承' && pending > 0 && (
                <span className="qy-unread"> · {pending} 待选</span>
              )}
            </button>
          ))}
        </nav>
        {tab === '剑灵交流' ? (
          <QingyunDialogue />
        ) : tab === '修复与试炼' ? (
          <Restoration />
        ) : tab === '剑招谱' ? (
          <SwordArts />
        ) : (
          <SectInheritance />
        )}
      </Window.Content>
    </Window>
  );
}
