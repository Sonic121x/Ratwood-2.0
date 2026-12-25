import { matchesName } from '../../../../modular_z121/pinyin'; // 自定义修改：为名称搜索接入离线拼音匹配
import { memo, useState } from 'react';
import {
  Box,
  Button,
  Input,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Amulet = {
  ref: string;
  name: string;
  area: string;
  uses: number;
};

type Data = { zoneLabels?: Record<string, string> } & {
  zones: string[];
  vitaeCost: number;
  portalDuration: number;
  amulets: Amulet[];
  hasVitae: BooleanLike;
  riftZone: string | null;
  riftSecondsLeft: number;
};

type ActFn = (action: string, params?: Record<string, unknown>) => void;

const formatDuration = (seconds: number) => {
  const total = Math.max(Math.round(seconds || 0), 0);
  const minutes = Math.floor(total / 60);
  const rest = `${total % 60}`.padStart(2, '0');
  return `${minutes}:${rest}`;
};

const matchesZone = (label: string, name: string, query: string) =>
  matchesName(label, query) || matchesName(name, query); // 自定义修改：区域原名与显示名均支持拼音

const ZoneList = memo(
  (props: {
    zones: string[] | Record<string, string>;
    query: string;
    canOpen: boolean;
    blockedReason: string | null;
    act: ActFn;
  }) => {
    const { zones, query, canOpen, blockedReason, act } = props;
    const raw = (label: string) => Array.isArray(zones) ? label : zones[label] ?? label;
    const labels = Array.isArray(zones) ? zones : Object.keys(zones);
    const shown = labels.filter((zone) => matchesZone(zone, raw(zone), query));

    if (!shown.length) {
      return <NoticeBox>没有匹配的区域。</NoticeBox>;
    }

    return (
      <>
        {shown.map((zone) => (
          <Button
            key={zone}
            fluid
            icon="eye"
            disabled={!canOpen}
            tooltip={blockedReason}
            onClick={() => act('open_zone', { zone: raw(zone) })}
          >
            {zone}
          </Button>
        ))}
      </>
    );
  },
);

export const VampireRiftGate = () => {
  const { act, data } = useBackend<Data>();
  const {
    zones = [],
    vitaeCost = 0,
    portalDuration = 0,
    amulets = [],
    riftZone,
    riftSecondsLeft = 0,
  } = data;
  const [search, setSearch] = useState('');
  const hasVitae = !!data.hasVitae;
  const riftOpen = !!riftZone;
  const canOpen = hasVitae && !riftOpen;

  let blockedReason: string | null = null;
  if (riftOpen) {
    blockedReason = '已经有一道裂隙开启了';
  } else if (!hasVitae) {
    blockedReason = '命髓不足';
  }

  return (
    <Window width={520} height={680}>
      <Window.Content>
        <Stack fill vertical>
          <Stack.Item>
            <Section title="裂隙">
              <LabeledList>
                <LabeledList.Item label="消耗">
                  {vitaeCost} 点命髓
                </LabeledList.Item>
                <LabeledList.Item label="持续时间">
                  {formatDuration(portalDuration)}
                </LabeledList.Item>
                <LabeledList.Item label="返回方式">
                  戴上传送门护符，每次返回消耗一次充能，
                  还可背负一人同行。
                </LabeledList.Item>
                <LabeledList.Item
                  label="状态"
                  color={riftOpen ? 'bad' : 'good'}
                >
                  {riftOpen
                    ? `通往${riftZone}，距关闭还有 ${formatDuration(riftSecondsLeft)}`
                    : '已关闭'}
                </LabeledList.Item>
              </LabeledList>
              <Button
                fluid
                mt={1}
                icon="times"
                color="bad"
                textAlign="center"
                disabled={!riftOpen}
                onClick={() => act('close_rift')}
              >
                关闭裂隙
              </Button>
              <Box mt={1} italic color="label">
                开启裂隙前，你可以先查看目的地，
                再选定具体的地格。
              </Box>
            </Section>
          </Stack.Item>
          <Stack.Item>
            <NoticeBox
              danger
              style={{ visibility: hasVitae ? 'hidden' : 'visible' }}
            >
              命髓不足，无法开启裂隙。
            </NoticeBox>
          </Stack.Item>
          {amulets.length > 0 && (
            <Stack.Item>
              <Section title="传送门护符">
                {amulets.map((amulet) => (
                  <Stack key={amulet.ref} align="center" mb={1}>
                    <Stack.Item grow>
                      <Box bold>{amulet.name}</Box>
                      <Box color="label">
                        {`${amulet.area}，剩余充能次数：${amulet.uses}`}
                      </Box>
                    </Stack.Item>
                    <Stack.Item>
                      <Button
                        icon="eye"
                        disabled={!canOpen}
                        tooltip={
                          blockedReason || '在这枚护符附近开启裂隙'
                        }
                        onClick={() =>
                          act('open_amulet', { amulet: amulet.ref })
                        }
                      >
                        在此开启
                      </Button>
                    </Stack.Item>
                  </Stack>
                ))}
              </Section>
            </Stack.Item>
          )}
          <Stack.Item grow>
            <Section
              title="区域"
              fill
              scrollable
              buttons={
                <Input
                  placeholder="搜索区域……"
                  value={search}
                  onChange={setSearch}
                />
              }
            >
              <ZoneList
                zones={data.zoneLabels || zones}
                query={search.trim().toLowerCase()}
                canOpen={canOpen}
                blockedReason={blockedReason}
                act={act}
              />
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
