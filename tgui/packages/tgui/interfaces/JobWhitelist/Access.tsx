// 自定义修改：职业限制和权限组共用同一份按部门分类的职业目录。
import { matchesPinyin } from '../../../../../modular_z121/pinyin'; // 自定义修改：为名称搜索接入离线拼音匹配
import { useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Input,
  Section,
  Stack,
} from 'tgui-core/components';

export type Job = {
  key: string;
  name: string;
  category: string;
  restricted: boolean;
};
export type Scope = 'round' | 'permanent';
export type Member = { account: string; scope: Scope };
export type Grant = { kind: 'job' | 'group'; key: string; scope: Scope };
export type Group = { id: string; name: string; jobs: string[] };
export type Data = {
  version: number;
  readonly: boolean;
  warning: string;
  initialAccount: string;
  serial: number;
  error: boolean;
  feedback: string;
  jobs: Job[];
  groups: Group[];
  grants: (Grant & Member)[];
  online: { account: string; name: string }[];
};
export type Target =
  | { tab: 'jobs' }
  | { tab: 'groups'; id: string }
  | { tab: 'players'; account: string };
export type Editor =
  | { tab: 'jobs'; jobs: string[] }
  | ({ tab: 'groups'; members: Member[] } & Group)
  | { tab: 'players'; account: string; grants: Grant[] };

export const matches = (query: string, ...fields: string[]) =>
  fields.join(' ').toLowerCase().includes(query.trim().toLowerCase());
export const scopeName = { round: '本局', permanent: '长期' };

// 自定义修改：每个职业下按账号去重，保留直接授权和每一个组各自的期限。
export function jobAccess(data: Data) {
  const groups = new Map(data.groups.map((group) => [group.id, group]));
  const byJob = new Map<string, Map<string, string[]>>();
  for (const { account, kind, key, scope } of data.grants) {
    const group = kind === 'group' ? groups.get(key) : null;
    const label = group ? `权限组「${group.name}」` : '单独授权';
    const source = `${label}（${scopeName[scope]}）`;
    for (const job of kind === 'job' ? [key] : group?.jobs || []) {
      const accounts = byJob.get(job) || new Map<string, string[]>();
      const sources = accounts.get(account) || [];
      sources.push(source);
      accounts.set(account, sources);
      byJob.set(job, accounts);
    }
  }
  return byJob;
}

export function JobPicker(props: {
  jobs: Job[];
  selected: string[];
  disabled: boolean;
  paused: boolean;
  change: (selected: string[]) => void;
  details?: {
    focus: string;
    inspect: (key: string) => void;
    counts: (key: string) => string;
  };
}) {
  const { jobs, selected, disabled, change, details } = props;
  const [query, setQuery] = useState('');
  const [category, setCategory] = useState('全部分类');
  const [selectedOnly, setSelectedOnly] = useState(false);
  const categories = [...new Set(jobs.map((job) => job.category))];
  const visible = jobs.filter(
    (job) =>
      (category === '全部分类' || category === job.category) &&
      (!selectedOnly || selected.includes(job.key)) &&
      (matches(query, job.name, job.category, job.key) ||
        matchesPinyin(job.name, query) || matchesPinyin(job.category, query)), // 自定义修改：仅职业名和分类名支持拼音
  );
  visible.sort(
    (a, b) => categories.indexOf(a.category) - categories.indexOf(b.category),
  );
  const filtered = new Set(visible.map((job) => job.key));
  const count = selected.filter((key) => filtered.has(key)).length;
  return (
    <Stack fill vertical>
      <Stack.Item>
        <Stack align="center">
          <Stack.Item grow minWidth={0}>
            <Input
              fluid
              value={query}
              onChange={setQuery}
              placeholder="搜索职业或分类"
            />
          </Stack.Item>
          <Stack.Item>
            <Dropdown
              width={10}
              selected={category}
              options={['全部分类', ...categories]}
              onSelected={setCategory}
            />
          </Stack.Item>
          <Stack.Item>
            <Button.Checkbox
              checked={selectedOnly}
              onClick={() => setSelectedOnly(!selectedOnly)}
            >
              {details ? '仅受限' : '仅已选'}
            </Button.Checkbox>
          </Stack.Item>
        </Stack>
      </Stack.Item>
      <Stack.Item>
        <Stack align="center">
          <Stack.Item grow color="label">
            筛选结果 {visible.length} 项，已选 {count} 项
          </Stack.Item>
          <Stack.Item>
            <Button
              icon="check-double"
              disabled={disabled || count === visible.length}
              onClick={() => change([...new Set([...selected, ...filtered])])}
            >
              {details ? '限制筛选结果' : '全选'}
            </Button>
            <Button
              disabled={disabled || !count}
              onClick={() =>
                change(selected.filter((key) => !filtered.has(key)))
              }
            >
              {details ? '开放筛选结果' : '取消全选'}
            </Button>
          </Stack.Item>
        </Stack>
      </Stack.Item>
      <Stack.Item grow minHeight={0}>
        <Section fill fitted scrollable>
          {!visible.length && <Box color="label">没有符合条件的职业。</Box>}
          {visible.map((job, index) => {
            const selectedJob = selected.includes(job.key);
            const active = details?.focus === job.key;
            return (
              <Box key={job.key}>
                {visible[index - 1]?.category !== job.category && (
                  <Box bold color="label" mt={0.75} mb={0.25}>
                    {job.category}
                  </Box>
                )}
                <Stack
                  align="center"
                  py={0.25}
                  backgroundColor={active ? 'rgba(86,167,202,0.18)' : undefined}
                >
                  {/* 自定义修改：状态列按内容占宽，避免 grow={false} 将复选框压至零宽。 */}
                  <Stack.Item
                    grow={details ? undefined : 1}
                    shrink={0}
                    minWidth={0}
                  >
                    <Button.Checkbox
                      fluid={!details}
                      ellipsis
                      tooltip={details ? undefined : job.name}
                      checked={selectedJob}
                      disabled={disabled}
                      onClick={() =>
                        change(
                          selectedJob
                            ? selected.filter((key) => key !== job.key)
                            : [...selected, job.key],
                        )
                      }
                    >
                      {!details
                        ? job.name
                        : props.paused
                          ? '暂停'
                          : selectedJob
                            ? '受限'
                            : '开放'}
                    </Button.Checkbox>
                  </Stack.Item>
                  {details ? (
                    <>
                      <Stack.Item grow minWidth={0}>
                        <Button
                          fluid
                          ellipsis
                          color="transparent"
                          bold={active}
                          tooltip={`查看${job.name}的授权来源`}
                          onClick={() => details.inspect(job.key)}
                        >
                          {job.name}
                        </Button>
                      </Stack.Item>
                      <Stack.Item shrink={0}>
                        <Button
                          color="transparent"
                          icon="chevron-right"
                          iconPosition="right"
                          onClick={() => details.inspect(job.key)}
                        >
                          {details.counts(job.key)}
                        </Button>
                      </Stack.Item>
                    </>
                  ) : (
                    <Stack.Item
                      shrink={0}
                      color={job.restricted ? 'average' : 'label'}
                    >
                      {props.paused ? '暂停' : job.restricted ? '受限' : '开放'}
                    </Stack.Item>
                  )}
                </Stack>
              </Box>
            );
          })}
        </Section>
      </Stack.Item>
    </Stack>
  );
}

export function Jobs(props: {
  data: Data;
  selected: string[];
  change: (jobs: string[]) => void;
  open: (target: Target) => void;
  disabled: boolean;
}) {
  const { data, selected, change, open, disabled } = props;
  const [focus, setFocus] = useState('');
  const job = data.jobs.find((job) => job.key === focus) || data.jobs[0];
  const groupsFor = (key: string) =>
    data.groups.filter((group) => group.jobs.includes(key));
  const access = jobAccess(data);
  const accounts = Array.from(access.get(job?.key) || []);
  const groups = groupsFor(job?.key);
  return (
    <Stack fill>
      <Stack.Item grow basis={0} minWidth={0}>
        <Section
          fill
          title={
            data.readonly
              ? '职业分配已暂停'
              : `需要白名单  ${selected.length} / ${data.jobs.length}`
          }
        >
          <JobPicker
            jobs={data.jobs}
            selected={selected}
            change={change}
            disabled={disabled}
            paused={data.readonly}
            details={{
              focus: job?.key,
              inspect: setFocus,
              counts: (key) =>
                `${access.get(key)?.size || 0} 人 · ${groupsFor(key).length} 组`,
            }}
          />
        </Section>
      </Stack.Item>
      <Stack.Item basis="43%" minWidth={0}>
        <Section
          fill
          scrollable
          key={job?.key}
          title={job ? `${job.name} · 授权来源` : '授权来源'}
        >
          {job && (
            <>
              <Box mb={1} color="label">
                {data.readonly
                  ? '名单不可用，已暂停职业分配。'
                  : selected.includes(job.key)
                    ? '受限期间，玩家需要以下任一授权才能选择此职业。'
                    : '当前开放。下列授权会保留，启用限制后生效。'}
              </Box>
              <Box bold mb={0.5}>
                所属权限组（{groups.length}）
              </Box>
              {groups.map((group) => (
                <Button
                  key={group.id}
                  icon="users"
                  onClick={() => open({ tab: 'groups', id: group.id })}
                >
                  {group.name}
                </Button>
              ))}
              {!groups.length && <Box color="label">尚未加入任何组。</Box>}
              <Box bold mt={1.5} mb={0.5}>
                已授权玩家（{accounts.length}）
              </Box>
              {!accounts.length && <Box color="label">暂无授权。</Box>}
              {accounts.map(([account, sources]) => (
                <Box key={account} mb={1}>
                  <Button
                    icon="user"
                    onClick={() => open({ tab: 'players', account })}
                  >
                    {account}
                  </Button>
                  <Box color="label" style={{ overflowWrap: 'anywhere' }}>
                    {sources.join('、')}
                  </Box>
                </Box>
              ))}
            </>
          )}
        </Section>
      </Stack.Item>
    </Stack>
  );
}
