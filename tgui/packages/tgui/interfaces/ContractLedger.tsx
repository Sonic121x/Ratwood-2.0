import { useState } from 'react';
import { Button, Dialog } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { getFilterLabel, getQuestTypeLabel } from '../../../../modular_z121/Translation/interface/contract_ledger_display';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import { InnkeeperRumorPanel } from './ContractLedgerInnkeeper';
import { StewardDefensePanel } from './ContractLedgerSteward';
import { TownerPostingPanel } from './ContractLedgerTowner';
import { getThreatRegionName, type ThreatRegionData } from './common/displayNames';
type Contract = {
  ref: string;
  title: string;
  type: string;
  difficulty: string;
  reward: number;
  deposit: number;
  area: string;
  region: string;
  objective: string;
  expected_count: number;
  threat_bands: number;
  levy_exempt: BooleanLike;
  guild_cut_exempt: BooleanLike;
  is_rumor: BooleanLike;
  is_defense: BooleanLike;
  is_towner: BooleanLike;
  is_standing: BooleanLike;
  required_fellowship_size: number;
  lapse_minutes: number;
};

type ActiveContract = {
  ref: string;
  title: string;
  type: string;
  difficulty: string;
  area: string;
  region: string;
  progress_current: number;
  progress_required: number;
  complete: BooleanLike;
};

type ContractLedgerData = ThreatRegionData & {
  is_handler: BooleanLike;
  balance: number;
  has_account: BooleanLike;
  active_count: number;
  active_max: number;
  active_max_base: number;
  active_fellowship_bonus: number;
  take_cooldown_remaining: number;
  townie_gate_remaining: number;
  townie_contract_gate_exempt_jobs: string[];
  user_fellowship_size: number;
  pool: Contract[];
  active: ActiveContract[];
  regions: string[];
  tax_rate: number;
  guild_cut_rate: number;
  can_proxy_turnin: BooleanLike;
  dynamic_role: string | null;
  dynamic_roles?: string[];
  rumor_points?: number;
  rumor_costs?: Record<string, number>;
  rumor_regions_by_type?: Record<string, string[]>;
  rumor_destinations?: string[];
};

const ALL_REGIONS = 'All';
const ALL_DIFFICULTIES = 'All';
const STANDING_FILTER = 'Standing';
const DIFFICULTIES = ['Easy', 'Medium', 'Hard', 'Hell']; // 自定义修改：增加地狱难度筛选按钮
const FILTER_BUTTONS = [ALL_DIFFICULTIES, STANDING_FILTER, ...DIFFICULTIES];

type LedgerMode = { kind: 'contracts' } | { kind: 'dynamic'; role: string };

const DYNAMIC_TAB_LABELS: Record<string, string> = {
  innkeeper: '流言',
  steward: '委任',
  towner: '告示',
};

const renderDynamicPanel = (role: string) => {
  switch (role) {
    case 'innkeeper':
      return <InnkeeperRumorPanel />;
    case 'steward':
      return <StewardDefensePanel />;
    case 'towner':
      return <TownerPostingPanel />;
    default:
      return null;
  }
};

const difficultyPinClass = (difficulty: string) => {
  switch (difficulty) {
    case 'Easy':
      return 'ContractLedger__Pin ContractLedger__Pin--easy';
    case 'Medium':
      return 'ContractLedger__Pin ContractLedger__Pin--medium';
    case 'Hard':
      return 'ContractLedger__Pin ContractLedger__Pin--hard';
    default:
      return 'ContractLedger__Pin';
  }
};

export const ContractLedger = () => {
  const { data } = useBackend<ContractLedgerData>();
  const [mode, setMode] = useState<LedgerMode>({ kind: 'contracts' });
  const [activeRegion, setActiveRegion] = useState<string>(ALL_REGIONS);
  const [activeDifficulty, setActiveDifficulty] =
    useState<string>(ALL_DIFFICULTIES);

  const dynamicRoles =
    data.dynamic_roles && data.dynamic_roles.length > 0
      ? data.dynamic_roles
      : data.dynamic_role
        ? [data.dynamic_role]
        : [];
  const showingDynamic = mode.kind === 'dynamic';
  const activeDynamicRole = mode.kind === 'dynamic' ? mode.role : null;

  const matchesRegion = (c: Contract) =>
    activeRegion === ALL_REGIONS || c.region === activeRegion;
  const matchesDifficulty = (c: Contract) => {
    if (activeDifficulty === ALL_DIFFICULTIES) return true;
    if (activeDifficulty === STANDING_FILTER) return !!c.is_standing;
    return c.difficulty === activeDifficulty;
  };

  const filtered = data.pool
    .filter((c) => matchesRegion(c) && matchesDifficulty(c))
    .sort((a, b) => {
      const sa = a.is_standing ? 0 : 1;
      const sb = b.is_standing ? 0 : 1;
      return sa - sb;
    });

  const regionTabs = [ALL_REGIONS, ...(data.regions || [])];

  return (
    <Window
      title="大契约台账"
      width={1000}
      height={760}
      theme="grimoire"
    >
      <Window.Content fitted>
        <div className="ContractLedger">
          <div className="ContractLedger__Header">
            {dynamicRoles.length > 0 ? (
              <>
                <span
                  className={
                    'ContractLedger__HeaderMode' +
                    (!showingDynamic
                      ? ' ContractLedger__HeaderMode--active'
                      : '')
                  }
                  onClick={() => setMode({ kind: 'contracts' })}
                >
                  大契约台账
                </span>
                {dynamicRoles.map((role) => (
                  <span key={role}>
                    <span className="ContractLedger__HeaderSep">|</span>
                    <span
                      className={
                        'ContractLedger__HeaderMode' +
                        (activeDynamicRole === role
                          ? ' ContractLedger__HeaderMode--active'
                          : '')
                      }
                      onClick={() => setMode({ kind: 'dynamic', role })}
                    >
                      {DYNAMIC_TAB_LABELS[role] || role}
                    </span>
                  </span>
                ))}
              </>
            ) : (
              <span className="ContractLedger__HeaderStatic">
                大契约台账
              </span>
            )}
          </div>

          {!showingDynamic && (
            <div className="ContractLedger__TabBar">
              {regionTabs.map((region) => {
                const count = data.pool.filter(
                  (c) => region === ALL_REGIONS || c.region === region,
                ).length;
                const isActive = region === activeRegion;
                return (
                  <div
                    key={region}
                    className={
                      'ContractLedger__Tab' +
                      (isActive ? ' ContractLedger__Tab--active' : '')
                    }
                    onClick={() => setActiveRegion(region)}
                  >
                    {region === ALL_REGIONS ? getFilterLabel(region) : getThreatRegionName(data, region)} ({count})
                  </div>
                );
              })}
            </div>
          )}

          {!showingDynamic && (
            <div className="ContractLedger__FilterBar">
              {FILTER_BUTTONS.map((diff) => {
                const isActive = diff === activeDifficulty;
                const count = data.pool.filter((c) => {
                  if (!matchesRegion(c)) return false;
                  if (diff === ALL_DIFFICULTIES) return true;
                  if (diff === STANDING_FILTER) return !!c.is_standing;
                  return c.difficulty === diff;
                }).length;
                return (
                  <Button
                    key={diff}
                    selected={isActive}
                    onClick={() => setActiveDifficulty(diff)}
                  >
                    {getFilterLabel(diff)} ({count})
                  </Button>
                );
              })}
            </div>
          )}

          <div className="ContractLedger__Board">
            {showingDynamic && activeDynamicRole ? (
              renderDynamicPanel(activeDynamicRole)
            ) : filtered.length === 0 ? (
              <div className="ContractLedger__Empty">
                没有符合筛选条件的契约。请放宽条件，
                或稍后再来。
              </div>
            ) : (
              <div className="ContractLedger__Grid">
                {filtered.map((c) => (
                  <ContractCard key={c.ref} contract={c} />
                ))}
              </div>
            )}
          </div>

          <ActiveStrip
            active={data.active}
            activeMax={data.active_max}
            balance={data.balance}
          />
        </div>
      </Window.Content>
    </Window>
  );
};

const ContractCard = (props: { contract: Contract }) => {
  const { act, data } = useBackend<ContractLedgerData>();
  const c = props.contract;
  const noAccount = !data.has_account;
  const gateRemaining = data.townie_gate_remaining || 0;
  const takeCooldown = data.take_cooldown_remaining || 0;
  const atCap = data.active_count >= data.active_max;
  const cantAfford = data.balance < c.deposit;
  const fellowshipShort =
    c.required_fellowship_size > 0 &&
    (data.user_fellowship_size || 0) < c.required_fellowship_size;
  const disabled =
    noAccount ||
    gateRemaining > 0 ||
    takeCooldown > 0 ||
    atCap ||
    cantAfford ||
    fellowshipShort;
  const title = noAccount
    ? '你还没有银行账户。请先在神经锁上开户。'
    : gateRemaining > 0
      ? `契约暂时只对佣兵等职业开放。镇民还需等待 ${Math.ceil(gateRemaining / 60)} 分钟才能签署。`
      : takeCooldown > 0
        ? `行会规定，需再等 ${takeCooldown} 秒才能签署下一份契约。`
        : atCap
          ? `你已持有 ${data.active_max} 份契约。`
          : cantAfford
            ? `你的账户中至少要有 ${c.deposit} 枚玛门币。`
            : fellowshipShort
              ? `需要一支至少 ${c.required_fellowship_size} 人的冒险团，你的冒险团目前有 ${data.user_fellowship_size || 0} 人。`
              : undefined;
  const stamps: { label: string; modifier: string }[] = [];
  if (c.is_rumor) stamps.push({ label: '流言！', modifier: 'rumor' });
  if (c.is_defense) {
    stamps.push({ label: '已受命', modifier: 'commissioned' });
  }
  if (c.levy_exempt) stamps.push({ label: '免征契约税', modifier: 'exempt' });
  const contentTopPad = stamps.length > 0 ? 8 + stamps.length * 16 : 0;
  return (
    <div className="ContractLedger__Card">
      <div className={difficultyPinClass(c.difficulty)} />
      {stamps.map((s, i) => (
        <div
          key={s.modifier}
          className={`ContractLedger__Stamp ContractLedger__Stamp--${s.modifier}`}
          style={{ top: `${6 + i * 16}px` }}
        >
          {s.label}
        </div>
      ))}
      <div
        className="ContractLedger__CardTitle"
        style={{ marginTop: `${contentTopPad}px` }}
      >
        {c.title}
      </div>
      <div className="ContractLedger__CardRow">
        <span className="ContractLedger__CardLabel">地点</span>
        <span className="ContractLedger__CardValue">
          {getThreatRegionName(data, c.area || c.region) || '未知'}
        </span>
      </div>
      <div className="ContractLedger__CardRow">
        <span className="ContractLedger__CardLabel">类型</span>
        <span className="ContractLedger__CardValue">{getQuestTypeLabel(c.type)}</span>
      </div>
      <div className="ContractLedger__CardRow">
        <span className="ContractLedger__CardLabel">难度</span>
        <span className="ContractLedger__CardValue">{getFilterLabel(c.difficulty)}</span>
      </div>
      {c.required_fellowship_size > 0 && (
        <div className="ContractLedger__CardRow">
          <span className="ContractLedger__CardLabel">冒险团</span>
          <span
            className="ContractLedger__CardValue"
            style={{
              color: fellowshipShort ? '#c44' : '#8b1a1a',
              fontWeight: 'bold',
            }}
          >
            {data.user_fellowship_size || 0} / {c.required_fellowship_size}
            {fellowshipShort ? ' (不足)' : ''}
          </span>
        </div>
      )}
      <div className="ContractLedger__CardRow">
        <span className="ContractLedger__CardLabel">奖赏</span>
        <span className="ContractLedger__CardValue">{c.reward}</span>
      </div>
      {(() => {
        const levyRate = c.levy_exempt ? 0 : data.tax_rate;
        const guildRate =
          c.is_defense || c.guild_cut_exempt ? 0 : data.guild_cut_rate || 0;
        const levy = Math.round(c.reward * levyRate);
        const guild = Math.round(c.reward * guildRate);
        const purse = c.reward - levy - guild;
        return (
          <>
            {!c.levy_exempt && data.tax_rate > 0 && (
              <div className="ContractLedger__CardRow">
                <span className="ContractLedger__CardLabel">
                  王室契约税 ({Math.round(data.tax_rate * 100)}%)
                </span>
                <span
                  className="ContractLedger__CardValue"
                  style={{ color: '#c44' }}
                >
                  -{levy}
                </span>
              </div>
            )}
            {guildRate > 0 && (
              <div className="ContractLedger__CardRow">
                <span className="ContractLedger__CardLabel">
                  行会抽成 ({Math.round(guildRate * 100)}%)
                </span>
                <span
                  className="ContractLedger__CardValue"
                  style={{ color: '#c44' }}
                >
                  -{guild}
                </span>
              </div>
            )}
            {(levy > 0 || guild > 0) && (
              <div className="ContractLedger__CardRow">
                <span className="ContractLedger__CardLabel">实得</span>
                <span
                  className="ContractLedger__CardValue"
                  style={{ fontWeight: 'bold' }}
                >
                  {purse}
                </span>
              </div>
            )}
          </>
        );
      })()}
      <div className="ContractLedger__CardRow">
        <span className="ContractLedger__CardLabel">押金</span>
        <span className="ContractLedger__CardValue">{c.deposit}</span>
      </div>
      <div className="ContractLedger__CardRow">
        <span className="ContractLedger__CardLabel">距失效</span>
        <span className="ContractLedger__CardValue">
          {c.lapse_minutes > 0 ? `约 ${c.lapse_minutes} 分钟` : '不足 1 分钟'}
        </span>
      </div>
      {c.threat_bands > 0 && (
        <div className="ContractLedger__CardRow">
          <span className="ContractLedger__CardLabel">清除</span>
          <span className="ContractLedger__CardValue">
            {c.threat_bands} 股威胁
          </span>
        </div>
      )}
      {c.objective && (
        <div className="ContractLedger__CardObjective">{c.objective}</div>
      )}
      {c.type === 'Notorious Bounty' && (
        <div
          style={{
            color: '#8b1a1a',
            fontWeight: 'bold',
            lineHeight: 1.35,
            textAlign: 'center',
          }}
        >
          【PvP 警告】
          <br />
          头目可能由其他玩家操控，请做好与其他玩家交战的准备后再接取！
        </div>
      )}
      {/* 自定义修改：在签署恶名悬赏前提示头目可能由玩家操控。 */}
      <div className="ContractLedger__CardFooter">
        <button
          type="button"
          className="ContractLedger__SignButton"
          disabled={disabled}
          title={title}
          onClick={() => act('sign', { ref: c.ref })}
        >
          签署
        </button>
      </div>
    </div>
  );
};

const ActiveStrip = (props: {
  active: ActiveContract[];
  activeMax: number;
  balance: number;
}) => {
  const { act, data } = useBackend<ContractLedgerData>();
  const [showFellowshipHelp, setShowFellowshipHelp] = useState(false);
  const [showSigningHelp, setShowSigningHelp] = useState(false);
  const gateRemaining = data.townie_gate_remaining || 0;
  const takeCooldown = data.take_cooldown_remaining || 0;
  const blockReason = !data.has_account
    ? '你还没有银行账户。签署契约前，请先在神经锁上开户。'
    : gateRemaining > 0
      ? `接下来的 ${Math.ceil(gateRemaining / 60)} 分钟内，只有部分职业可以签署契约。`
      : takeCooldown > 0
        ? `行会规定，需再等 ${takeCooldown} 秒才能签署下一份契约。`
        : null;
  const fellowshipBonus = data.active_fellowship_bonus || 0;
  const fellowshipNote =
    fellowshipBonus > 0
      ? `领导冒险团，契约名额 +${fellowshipBonus}`
      : '组建冒险团可获得更多契约名额。';
  return (
    <div className="ContractLedger__ActiveStrip">
      <div className="ContractLedger__ActiveStripHeader">
        <span>
          你的契约 ({props.active.length} / {props.activeMax})
          <span
            style={{
              marginLeft: '10px',
              fontSize: '0.85em',
              color: fellowshipBonus > 0 ? '#2a6b2a' : '#7a6a4a',
              fontWeight: 'normal',
            }}
          >
            {fellowshipNote}
          </span>
          <Button
            compact
            ml={0.5}
            icon="question-circle"
            selected={showFellowshipHelp}
            tooltip="冒险团福利"
            onClick={() => setShowFellowshipHelp(true)}
          />
        </span>
        <span>神经锁余额：{props.balance} 枚玛门币</span>
      </div>
      {!!data.can_proxy_turnin && (
        <div
          style={{
            fontSize: '0.85em',
            fontStyle: 'italic',
            color: '#7a6a4a',
            marginBottom: '4px',
          }}
        >
          你可以在此代持有人交付任何已完成的契约。
          奖赏将存入持有人的账户，你不参与分成。
        </div>
      )}
      {showFellowshipHelp && (
        <Dialog
          title="组建冒险团以获得更多福利"
          width="420px"
          onClose={() => setShowFellowshipHelp(false)}
        >
          <div style={{ padding: '10px 14px', fontSize: '0.95em' }}>
            <div style={{ marginBottom: '6px' }}>
              打开 IC 标签页即可组建冒险团，邀请附近的人加入。
            </div>
            <div style={{ marginBottom: '6px' }}>
              冒险团团长可获得更多契约名额。全团共 2 人时增加 1 个名额，
              达到 3 人时增加 2 个名额。
            </div>
            <div>
              冒险团成员可以代同伴交付契约。
              奖赏归实际交付者所有，
              是否免税也取决于交付者的资格。
            </div>
          </div>
        </Dialog>
      )}
      {showSigningHelp && gateRemaining > 0 && (
        <Dialog
          title="哪些职业可以签署契约？"
          width="420px"
          onClose={() => setShowSigningHelp(false)}
        >
          <div style={{ padding: '10px 14px', fontSize: '0.95em' }}>
            目前可签署契约的职业包括
            {(data.townie_contract_gate_exempt_jobs || []).join('、')}。
            其他人还需等待 {Math.ceil(gateRemaining / 60)} 分钟。
          </div>
        </Dialog>
      )}
      {blockReason && (
        <div
          className="ContractLedger__ActiveRow"
          style={{ color: '#c44', fontWeight: 'bold' }}
        >
          {blockReason}
          {!!data.has_account && gateRemaining > 0 && (
            <Button
              compact
              ml={0.5}
              icon="question-circle"
              selected={showSigningHelp}
              tooltip="哪些职业可以签署契约？"
              onClick={() => setShowSigningHelp(true)}
            />
          )}
        </div>
      )}
      {props.active.length === 0 ? (
        <div className="ContractLedger__ActiveRow">
          <span className="ContractLedger__ActiveRow__Meta">
            你目前没有生效中的契约。
          </span>
        </div>
      ) : (
        props.active.map((a) => (
          <div key={a.ref} className="ContractLedger__ActiveRow">
            <span className="ContractLedger__ActiveRow__Title">{a.title}</span>
            <span className="ContractLedger__ActiveRow__Meta">
              {getQuestTypeLabel(a.type)} &middot; {getFilterLabel(a.difficulty)} &middot;{' '}
              {getThreatRegionName(data, a.region || a.area) || '未知'}
              {a.progress_required > 1 &&
                ` - ${a.progress_current}/${a.progress_required}`}
              {!!a.complete && ' - 可以交付'}
            </span>
            {!a.complete && (
              <Button
                icon="times"
                color="bad"
                tooltip="放弃后，契约作废，押金将被没收。"
                onClick={() => act('abandon', { ref: a.ref })}
              >
                放弃
              </Button>
            )}
          </div>
        ))
      )}
    </div>
  );
};
