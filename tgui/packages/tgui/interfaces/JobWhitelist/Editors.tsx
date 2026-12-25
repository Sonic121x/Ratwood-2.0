// 自定义修改：管理员可在权限组或玩家视图分别编辑授权，并预览多种来源叠加的结果。
import { matchesPinyin } from '../../../../../modular_z121/pinyin'; // 自定义修改：为名称搜索接入离线拼音匹配
import { useState } from 'react';
import {
  Box,
  Button,
  Input,
  Section,
  Stack,
  Tabs,
} from 'tgui-core/components';
import {
  type Data,
  type Editor,
  type Grant,
  type Scope,
  type Target,
  JobPicker,
  jobAccess,
  matches,
  scopeName,
} from './Access';

type EditorProps<T extends Editor['tab']> = {
  data: Data;
  edit: Extract<Editor, { tab: T }>;
  change: (edit: Editor) => void;
  open: (target: Target) => void;
  disabled: boolean;
};

function accountKey(text: string) {
  if (/[^a-zA-Z0-9_. -]/.test(text)) return '';
  const account = text.toLowerCase().replace(/[^a-z0-9]/g, '');
  return account.length <= 32 ? account : '';
}

function AccountInput(props: {
  accept: (account: string) => void;
  disabled?: boolean;
  existing?: string[];
}) {
  const [value, setValue] = useState('');
  const account = accountKey(value);
  const exists = props.existing?.includes(account);
  function submit() {
    if (!account || exists || props.disabled) return;
    props.accept(account);
    setValue('');
  }
  return (
    <Box>
      <Stack align="center">
        <Stack.Item grow minWidth={0}>
          <Input
            fluid
            disabled={props.disabled}
            maxLength={64}
            value={value}
            placeholder="输入 BYOND 账号"
            onChange={setValue}
            onEnter={submit}
          />
        </Stack.Item>
        <Stack.Item>
          <Button
            icon={props.existing ? 'user-plus' : 'arrow-right'}
            disabled={props.disabled || !account || exists}
            tooltip={props.existing ? '添加后可将期限改为长期' : undefined}
            onClick={submit}
          >
            {props.existing ? '本局添加' : '编辑'}
          </Button>
        </Stack.Item>
      </Stack>
      {!!value && (
        <Box mt={0.5} color="label" style={{ overflowWrap: 'anywhere' }}>
          {account || '请输入有效账号'}
          {exists && ' 已是组员'}
        </Box>
      )}
    </Box>
  );
}

function GrantRow(props: {
  name: string;
  hint?: string;
  scope?: Scope;
  change: (scope?: Scope) => void;
  disabled: boolean;
}) {
  return (
    <Stack align="center" py={0.5}>
      <Stack.Item grow minWidth={0} style={{ overflowWrap: 'anywhere' }}>
        <Box bold={!!props.scope}>{props.name}</Box>
        {props.hint && (
          <Box color="label" fontSize="0.9em">
            {props.hint}
          </Box>
        )}
      </Stack.Item>
      <Stack.Item>
        {(['round', 'permanent'] as const).map((scope) => (
          <Button
            key={scope}
            selected={props.scope === scope}
            disabled={props.disabled}
            onClick={() => props.change(scope)}
          >
            {scopeName[scope]}
          </Button>
        ))}
        <Button
          icon="times"
          color="transparent"
          tooltip={`移除${props.name}的这项授权`}
          disabled={props.disabled || !props.scope}
          onClick={() => props.change()}
        />
      </Stack.Item>
    </Stack>
  );
}

export function Groups(props: EditorProps<'groups'> & { remove: () => void }) {
  const { data, edit, change, open, disabled } = props;
  const [query, setQuery] = useState('');
  const [filter, setFilter] = useState('');
  const groups = data.groups.filter((group) => matches(query, group.name) || matchesPinyin(group.name, query)); // 自定义修改：按组名匹配拼音
  const members = edit.members.filter((m) => matches(filter, m.account));
  return (
    <Stack fill>
      <Stack.Item basis="20%" minWidth={0}>
        <Section fill title="权限组">
          <Stack fill vertical>
            <Stack.Item>
              <Button
                fluid
                icon="plus"
                disabled={disabled}
                onClick={() => open({ tab: 'groups', id: '' })}
              >
                新建权限组
              </Button>
            </Stack.Item>
            <Stack.Item>
              <Input
                fluid
                value={query}
                placeholder="搜索权限组"
                onChange={setQuery}
              />
            </Stack.Item>
            <Stack.Item grow minHeight={0}>
              <Section fitted fill scrollable>
                {!groups.length && <Box color="label">没有匹配的权限组。</Box>}
                {groups.map((group) => (
                  <Button
                    fluid
                    ellipsis
                    key={group.id}
                    selected={group.id === edit.id}
                    tooltip={`${group.name} · ${group.jobs.length} 个职业`}
                    onClick={() => open({ tab: 'groups', id: group.id })}
                  >
                    {group.name}
                  </Button>
                ))}
              </Section>
            </Stack.Item>
          </Stack>
        </Section>
      </Stack.Item>
      <Stack.Item grow minWidth={0}>
        <Stack fill vertical>
          <Stack.Item>
            <Section>
              <Stack align="center">
                <Stack.Item bold>{edit.id ? '组名' : '新建权限组'}</Stack.Item>
                <Stack.Item grow minWidth={0}>
                  <Input
                    fluid
                    key={edit.id}
                    value={edit.name}
                    disabled={disabled}
                    maxLength={32}
                    placeholder="输入不重复的组名，最长 32 个字符"
                    onChange={(name) => change({ ...edit, name })}
                  />
                </Stack.Item>
                {edit.id && (
                  <Stack.Item>
                    <Button
                      icon="trash"
                      color="bad"
                      disabled={disabled}
                      onClick={props.remove}
                    >
                      删除权限组
                    </Button>
                  </Stack.Item>
                )}
              </Stack>
            </Section>
          </Stack.Item>
          <Stack.Item grow minHeight={0}>
            <Stack fill key={edit.id}>
              <Stack.Item grow minWidth={0}>
                <Section fill title={`组内职业（${edit.jobs.length}）`}>
                  <JobPicker
                    jobs={data.jobs}
                    selected={edit.jobs}
                    change={(jobs) => change({ ...edit, jobs })}
                    disabled={disabled}
                    paused={data.readonly}
                  />
                </Section>
              </Stack.Item>
              <Stack.Item basis="41%" minWidth={0}>
                <Section fill title={`成员（${edit.members.length}）`}>
                  <Stack fill vertical>
                    <Stack.Item>
                      <AccountInput
                        disabled={disabled}
                        existing={edit.members.map((m) => m.account)}
                        accept={(account) => {
                          setFilter('');
                          change({
                            ...edit,
                            members: [
                              { account, scope: 'round' },
                              ...edit.members,
                            ],
                          });
                        }}
                      />
                    </Stack.Item>
                    <Stack.Item>
                      <Input
                        fluid
                        value={filter}
                        placeholder="搜索已有成员"
                        onChange={setFilter}
                      />
                    </Stack.Item>
                    <Stack.Item grow minHeight={0}>
                      <Section fill scrollable fitted>
                        {!members.length && (
                          <Box color="label">没有匹配的成员。</Box>
                        )}
                        {members.map((member) => (
                          <GrantRow
                            name={member.account}
                            key={member.account}
                            disabled={disabled}
                            scope={member.scope}
                            change={(scope) =>
                              change({
                                ...edit,
                                members: scope
                                  ? edit.members.map((m) =>
                                      m === member ? { ...m, scope } : m,
                                    )
                                  : edit.members.filter((m) => m !== member),
                              })
                            }
                          />
                        ))}
                      </Section>
                    </Stack.Item>
                  </Stack>
                </Section>
              </Stack.Item>
            </Stack>
          </Stack.Item>
        </Stack>
      </Stack.Item>
    </Stack>
  );
}

export function Players(props: EditorProps<'players'>) {
  const { data, edit, open, change, disabled } = props;
  const [query, setQuery] = useState('');
  const [onlineOnly, setOnlineOnly] = useState(false);
  const [kind, setKind] = useState<Grant['kind']>('group');
  const [filter, setFilter] = useState('');
  const [onlyGranted, setOnlyGranted] = useState(false);
  const online = new Map(data.online.map((p) => [p.account, p.name]));
  const accounts = new Set(online.keys());
  if (!onlineOnly) {
    for (const { account } of data.grants) accounts.add(account);
    if (edit.account) accounts.add(edit.account);
  }
  const visible = Array.from(accounts).filter((account) =>
    matches(query, account, online.get(account) || '') ||
      matchesPinyin(online.get(account), query), // 自定义修改：仅在线角色名支持拼音，账号匹配不变
  );
  const choose = (account: string) => open({ tab: 'players', account });
  const assigned = new Map(
    edit.grants.filter((g) => g.kind === kind).map((g) => [g.key, g.scope]),
  );
  const options =
    kind === 'group'
      ? data.groups.map((group) => ({
          key: group.id,
          name: group.name,
          hint: `${group.jobs.length} 个职业`,
        }))
      : data.jobs.map((job) => ({
          key: job.key,
          name: job.name,
          hint: data.readonly
            ? job.category
            : `${job.category} · ${job.restricted ? '受限' : '开放'}`,
        }));
  const rows = options.filter(
    (item) =>
      (!onlyGranted || assigned.has(item.key)) &&
      (matches(filter, item.name, item.hint, item.key) || matchesPinyin(item.name, filter) ||
        (kind !== 'group' && matchesPinyin(item.hint.split(' · ')[0], filter))), // 自定义修改：按职业、组名和分类匹配拼音，排除状态提示
  );
  const access = jobAccess({
    ...data,
    grants: edit.grants.map((grant) => ({ ...grant, account: edit.account })),
  });
  return (
    <Stack fill>
      <Stack.Item basis="25%" minWidth={0}>
        <Section fill title="选择玩家">
          <Stack vertical fill>
            <Stack.Item>
              <AccountInput accept={choose} />
            </Stack.Item>
            <Stack.Item color="label">可直接输入离线账号。</Stack.Item>
            <Stack.Divider />
            <Stack.Item>
              <Input
                fluid
                value={query}
                placeholder="搜索在线或已授权账号"
                onChange={setQuery}
              />
            </Stack.Item>
            <Stack.Item>
              <Button.Checkbox
                checked={onlineOnly}
                onClick={() => setOnlineOnly(!onlineOnly)}
              >
                仅在线（{online.size}）
              </Button.Checkbox>
            </Stack.Item>
            <Stack.Item grow minHeight={0}>
              <Section fill fitted scrollable>
                {!visible.length && <Box color="label">未找到玩家。</Box>}
                {visible.map((account) => {
                  const name = online.get(account);
                  const label =
                    name && name !== account ? `${account} · ${name}` : account;
                  return (
                    <Button
                      key={account}
                      fluid
                      ellipsis
                      tooltip={label}
                      selected={account === edit.account}
                      icon={online.has(account) ? 'user' : 'user-clock'}
                      onClick={() => choose(account)}
                    >
                      {label}
                    </Button>
                  );
                })}
              </Section>
            </Stack.Item>
          </Stack>
        </Section>
      </Stack.Item>
      {!edit.account ? (
        <Stack.Item grow>
          <Section fill title="玩家授权">
            <Box color="label">从左侧选择玩家，或输入 BYOND 账号。</Box>
          </Section>
        </Stack.Item>
      ) : (
        <>
          <Stack.Item grow minWidth={0}>
            <Section fill title={`${edit.account} · 编辑授权`}>
              <Stack vertical fill>
                <Stack.Item>
                  <Tabs>
                    {(['group', 'job'] as const).map((type) => (
                      <Tabs.Tab
                        key={type}
                        selected={type === kind}
                        onClick={() => {
                          setKind(type);
                          setFilter('');
                        }}
                      >
                        {type === 'group' ? '权限组' : '单独职业'}（
                        {edit.grants.filter((g) => g.kind === type).length}）
                      </Tabs.Tab>
                    ))}
                  </Tabs>
                </Stack.Item>
                <Stack.Item>
                  <Stack align="center">
                    <Stack.Item grow minWidth={0}>
                      <Input
                        fluid
                        value={filter}
                        placeholder={kind === 'group' ? '搜索组名' : '搜索职业'}
                        onChange={setFilter}
                      />
                    </Stack.Item>
                    <Stack.Item>
                      <Button.Checkbox
                        checked={onlyGranted}
                        onClick={() => setOnlyGranted(!onlyGranted)}
                      >
                        仅已授权
                      </Button.Checkbox>
                    </Stack.Item>
                  </Stack>
                </Stack.Item>
                <Stack.Item grow minHeight={0}>
                  <Section fill fitted scrollable key={kind + edit.account}>
                    {!rows.length && (
                      <Box color="label">
                        {kind === 'group' && !data.groups.length
                          ? '尚未创建权限组，可直接授予单独职业。'
                          : '没有符合条件的授权项。'}
                      </Box>
                    )}
                    {rows.map(({ key, name, hint }) => (
                      <GrantRow
                        key={key}
                        name={name}
                        hint={hint}
                        disabled={disabled}
                        scope={assigned.get(key)}
                        change={(scope) => {
                          const grants = edit.grants.filter(
                            (g) => g.kind !== kind || g.key !== key,
                          );
                          if (scope) grants.push({ kind, key, scope });
                          change({ ...edit, grants });
                        }}
                      />
                    ))}
                  </Section>
                </Stack.Item>
              </Stack>
            </Section>
          </Stack.Item>
          <Stack.Item basis="32%" minWidth={0}>
            <Section fill scrollable title={`有效授权预览（${access.size}）`}>
              <Box color="label" mb={1}>
                任一来源即可授权。开放职业的授权会保留，其他入职要求仍须满足。
              </Box>
              {!access.size && <Box>该账号暂无职业授权。</Box>}
              {data.jobs.map((job) => {
                const sources = access.get(job.key)?.get(edit.account);
                return (
                  sources && (
                    <Box key={job.key} mb={1}>
                      <Box bold>
                        {job.name}
                        {!job.restricted && '（开放）'}
                      </Box>
                      <Box color="label" style={{ overflowWrap: 'anywhere' }}>
                        {sources.join('、')}
                      </Box>
                    </Box>
                  )
                );
              })}
            </Section>
          </Stack.Item>
        </>
      )}
    </Stack>
  );
}
