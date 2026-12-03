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
  } | null;
  busy: number;
  arts: {
    id: string;
    name: string;
    description: string;
    rank: number;
    affinity: number;
    cooldown: number;
  }[];
};

function SwordRecord() {
  const { data } = useBackend<Data>();
  const { sword } = data;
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
            <div className="qy-trial">
              <h3>{trial.name}</h3>
              {trial.location && (
                <strong>
                  {trial.location} · {trial.bearing}
                </strong>
              )}
              <p>{trial.hint}</p>
              {trial.action && (
                <button
                  className="qy-primary"
                  disabled={!data.holding || !!data.busy}
                  onClick={() =>
                    act(trial.lost ? 'locate' : 'trial', { stage })
                  }
                >
                  {data.busy ? '共鸣中…' : trial.action}
                </button>
              )}
              {!!trial.action && !data.holding && (
                <small>持青云剑可感应试炼。</small>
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

function SwordArts() {
  const { data } = useBackend<Data>();
  return (
    <section>
      <ul className="qy-rows">
        {data.arts.map((art) => {
          const needsStage = art.rank > data.stage;
          const needsAffinity = art.affinity > data.affinity;
          const requirements = [
            needsStage && '修至「' + data.stages[art.rank] + '」',
            needsAffinity && '好感 ' + art.affinity,
          ]
            .filter(Boolean)
            .join(' · ');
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
              </div>
              <div className="qy-count">
                冷却 {art.cooldown} 秒
                <small>
                  {requirements || '已解锁'}
                  {needsStage && !needsAffinity ? ' · 已领悟' : ''}
                </small>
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
