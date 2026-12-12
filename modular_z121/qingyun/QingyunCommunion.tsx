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
type Data = {
  stage: number;
  stages: string[];
  sprites: Record<string, string>;
  sword: Sword | null;
  holding: number;
  scar: number;
  oneHand: number;
  twoHand: number;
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

function SwordRecord() {
  const { data } = useBackend<Data>();
  const { sword, stage, stages, cultivation } = data;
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
            {data.stages[data.stage]} · {condition}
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
          <dt>剑招冷却缩减</dt>
          <dd>{data.reduction}%</dd>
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
            <small>青云剑　单手威力 +3、双手威力 +4</small>
            <small>锋利上限 +50、耐久上限 +50</small>
            <small>剑招冷却缩减再增 5 个百分点</small>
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

const tabs = ['剑灵交流', '修复与试炼', '剑招谱'] as const;

export function QingyunCommunion() {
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
            </button>
          ))}
        </nav>
        {tab === '剑灵交流' ? (
          <QingyunDialogue />
        ) : tab === '修复与试炼' ? (
          <Restoration />
        ) : (
          <SwordArts />
        )}
      </Window.Content>
    </Window>
  );
}
