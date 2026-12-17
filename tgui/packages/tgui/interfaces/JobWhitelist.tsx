// 自定义修改：职业白名单管理使用本地草稿，保存时附带开始编辑时的版本。
import { useEffect, useState } from 'react';
import {
  Box,
  Button,
  Modal,
  NoticeBox,
  Stack,
  Tabs,
} from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  type Data,
  type Editor,
  type Target,
  Jobs,
} from './JobWhitelist/Access';
import { Groups, Players } from './JobWhitelist/Editors';

function readEditor(data: Data, target: Target): Editor {
  if (target.tab === 'players') {
    return {
      ...target,
      grants: data.grants
        .filter((grant) => grant.account === target.account)
        .map(({ kind, key, scope }) => ({ kind, key, scope })),
    };
  }
  if (target.tab === 'groups') {
    const group = data.groups.find((g) => g.id === target.id);
    return {
      tab: 'groups',
      id: group?.id || '',
      name: group?.name || '',
      jobs: group?.jobs || [],
      members: data.grants
        .filter((grant) => grant.kind === 'group' && grant.key === group?.id)
        .map(({ account, scope }) => ({ account, scope })),
    };
  }
  return {
    tab: 'jobs',
    jobs: data.jobs.filter((job) => job.restricted).map((job) => job.key),
  };
}

// 自定义修改：授权和职业的排列顺序不影响权限，取消再勾选不应产生未保存提示。
function signature(edit: Editor) {
  if (edit.tab === 'players') {
    return JSON.stringify(edit.grants.map((g) => JSON.stringify(g)).sort());
  }
  const jobs = [...edit.jobs].sort();
  return JSON.stringify(
    edit.tab === 'groups'
      ? [edit.name, jobs, edit.members.map((m) => JSON.stringify(m)).sort()]
      : jobs,
  );
}

type Request = {
  serial: number;
  action:
    | 'save_jobs'
    | 'save_group'
    | 'delete_group'
    | 'save_player'
    | 'refresh';
};

export function JobWhitelist() {
  const { data, act } = useBackend<Data>();
  const [target, setTarget] = useState<Target>(() =>
    data.initialAccount
      ? { tab: 'players', account: data.initialAccount }
      : { tab: 'jobs' },
  );
  const [draft, setDraft] = useState<{ base: Data; edit: Editor }>();
  const [destination, setDestination] = useState<Target>();
  const [pending, setPending] = useState<Request>();
  const base = draft?.base || data;
  const edit = draft?.edit || readEditor(data, target);
  const stale = base.version !== data.version;
  const disabled = !!data.readonly || !!pending || stale;
  const groupId = data.groups[0]?.id || '';
  const accounts = new Set(data.grants.map((grant) => grant.account));
  const common = {
    data: { ...base, online: data.online },
    disabled,
    change,
    open,
  };

  function change(updated: Editor) {
    if (disabled) return;
    setDraft(
      signature(updated) === signature(readEditor(base, target))
        ? undefined
        : { base, edit: updated },
    );
  }

  function open(next: Target) {
    if (pending) return;
    if (draft) {
      setDestination(next);
    } else {
      setTarget(next);
    }
  }

  function submit(action: Request['action'], payload?: object) {
    if (pending || (disabled && action !== 'refresh')) return;
    setPending({ serial: data.serial, action });
    act(action, payload && { ...payload, version: base.version });
  }

  function save() {
    if (edit.tab === 'groups') {
      const { id, name, jobs, members } = edit;
      submit('save_group', { id, name: name.trim(), jobs, members });
    } else if (edit.tab === 'players') {
      submit('save_player', { account: edit.account, grants: edit.grants });
    } else {
      submit('save_jobs', { jobs: edit.jobs });
    }
  }

  // 自定义修改：后台推送及刷新只更新实时信息，保存失败或取消确认时保留原稿。
  useEffect(() => {
    if (!pending || pending.serial === data.serial) return;
    setPending(undefined);
    if (data.error || pending.action === 'refresh') return;
    if (pending.action === 'delete_group') {
      setTarget({ tab: 'groups', id: groupId });
    } else if (
      pending.action === 'save_group' &&
      draft?.edit.tab === 'groups'
    ) {
      const name = draft.edit.name.trim();
      const created = data.groups.find((group) => group.name === name);
      setTarget({ tab: 'groups', id: draft.edit.id || created?.id || '' });
    }
    setDraft(undefined);
  }, [pending, data, draft, groupId]);

  return (
    <Window title="职业白名单管理" width={1040} height={720} fitWorkArea>
      <Window.Content>
        <Stack fill vertical>
          <Stack.Item>
            <Stack align="center">
              <Stack.Item grow>
                <Tabs>
                  <Tabs.Tab
                    icon="briefcase"
                    selected={edit.tab === 'jobs'}
                    onClick={() => edit.tab !== 'jobs' && open({ tab: 'jobs' })}
                  >
                    职业限制
                  </Tabs.Tab>
                  <Tabs.Tab
                    icon="users"
                    selected={edit.tab === 'groups'}
                    onClick={() =>
                      edit.tab !== 'groups' &&
                      open({ tab: 'groups', id: groupId })
                    }
                  >
                    权限组（{data.groups.length}）
                  </Tabs.Tab>
                  <Tabs.Tab
                    icon="user-check"
                    selected={edit.tab === 'players'}
                    onClick={() =>
                      edit.tab !== 'players' &&
                      open({ tab: 'players', account: '' })
                    }
                  >
                    玩家授权（{accounts.size}）
                  </Tabs.Tab>
                </Tabs>
              </Stack.Item>
              <Stack.Item color="label">版本 {data.version}</Stack.Item>
              <Stack.Item>
                <Button
                  icon="sync"
                  iconSpin={pending?.action === 'refresh'}
                  disabled={!!pending}
                  onClick={() => submit('refresh')}
                >
                  刷新
                </Button>
              </Stack.Item>
            </Stack>
          </Stack.Item>
          {!!(data.warning || data.readonly) && (
            <Stack.Item>
              <NoticeBox danger={!!data.readonly}>
                {data.readonly ? '只读模式。' : ''}
                {data.warning}
              </NoticeBox>
            </Stack.Item>
          )}
          {stale && (
            <Stack.Item>
              <NoticeBox>
                名单已更新。当前保留的是版本 {base.version} 的草稿，请重新载入后编辑。
              </NoticeBox>
            </Stack.Item>
          )}
          <Stack.Item grow minHeight={0}>
            {edit.tab === 'jobs' && (
              <Jobs
                {...common}
                selected={edit.jobs}
                change={(jobs) => change({ tab: 'jobs', jobs })}
              />
            )}
            {edit.tab === 'groups' && (
              <Groups
                {...common}
                edit={edit}
                remove={() => submit('delete_group', { id: edit.id })}
              />
            )}
            {edit.tab === 'players' && <Players {...common} edit={edit} />}
          </Stack.Item>
          <Stack.Item>
            <Stack align="center">
              <Stack.Item grow minWidth={0}>
                {pending ? (
                  <Box color="label">等待服务器处理，请留意确认提示。</Box>
                ) : (
                  <Box color={data.error ? 'bad' : 'label'}>
                    {data.feedback || '保存后生效。职业白名单与服务器准入名单独立。'}
                  </Box>
                )}
              </Stack.Item>
              {!!draft && <Stack.Item color="average">未保存</Stack.Item>}
              <Stack.Item>
                <Button
                  icon="undo"
                  disabled={!draft || !!pending}
                  onClick={() => open(target)}
                >
                  {stale ? '重新载入' : '取消修改'}
                </Button>
                <Button
                  icon="save"
                  color="good"
                  disabled={
                    disabled ||
                    !draft ||
                    (edit.tab === 'groups' && !edit.name.trim())
                  }
                  onClick={save}
                >
                  保存修改
                </Button>
              </Stack.Item>
            </Stack>
          </Stack.Item>
        </Stack>
      </Window.Content>
      {destination && (
        <Modal width="340px" onEscape={() => setDestination(undefined)}>
          <Box bold mb={1}>
            放弃未保存的修改？
          </Box>
          <Box mb={1.5}>
            当前草稿将被清除。如需保留，请返回并先保存修改。
          </Box>
          <Button onClick={() => setDestination(undefined)}>返回草稿</Button>
          <Button
            color="bad"
            onClick={() => {
              setDraft(undefined);
              setDestination(undefined);
              setTarget(destination);
            }}
          >
            放弃修改
          </Button>
        </Modal>
      )}
    </Window>
  );
}
