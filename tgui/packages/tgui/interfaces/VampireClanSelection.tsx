import { useState } from 'react';
import {
  Box,
  Button,
  Collapsible,
  Input,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Power = {
  name: string;
  level: number;
  desc: string;
  vitaeCost: number;
};

type Coven = {
  id: string;
  name: string;
  desc: string;
  powers: Power[];
};

type Trait = {
  name: string;
  desc: string;
};

type LordForm = {
  name: string;
  desc: string;
};

type Clan = {
  id: string;
  name: string;
  desc: string;
  curse: string;
  downside: string;
  bloodPreference: string;
  isCustom: BooleanLike;
  covensToSelect: number;
  covenIds: string[];
  clanTraits: Trait[];
  lordTitle: string;
  lordForms: LordForm[];
  lordTraits: Trait[];
  vitaeBonus: number;
};

type Data = {
  clans: Clan[];
  covens: Coven[];
  defaultClanId: string;
  defaultClanName: string;
  maxNameLength: number;
};

const capFirst = (text: string) =>
  text ? text.charAt(0).toUpperCase() + text.slice(1) : '';

const isCoven = (coven: Coven | undefined): coven is Coven => !!coven;

const TraitList = (props: { traits: Trait[] }) => (
  <LabeledList>
    {props.traits.map((trait) => (
      <LabeledList.Item key={trait.name} label={trait.name}>
        {trait.desc}
      </LabeledList.Item>
    ))}
  </LabeledList>
);

const CovenEntry = (props: { coven: Coven }) => {
  const { coven } = props;
  return (
    <Collapsible title={coven.name}>
      <Box italic color="label" mb={1}>
        {capFirst(coven.desc)}
      </Box>
      {coven.powers.length > 0 ? (
        <LabeledList>
          {coven.powers.map((power) => (
            <LabeledList.Item
              key={`${power.level}-${power.name}`}
              label={`${power.level}. ${power.name}`}
            >
              <Box style={{ whiteSpace: 'pre-line' }}>
                {capFirst(power.desc)}
              </Box>
              <Box color="label">{power.vitaeCost} 点命髓</Box>
            </LabeledList.Item>
          ))}
        </LabeledList>
      ) : (
        <Box color="label">暂无能力。</Box>
      )}
    </Collapsible>
  );
};

const ClanDetails = (props: {
  clan: Clan;
  covens: Coven[];
  customName: string;
  maxNameLength: number;
  onCustomNameChange: (value: string) => void;
}) => {
  const { clan, covens, customName, maxNameLength, onCustomNameChange } = props;
  const clanCovens = clan.covenIds
    .map((covenId) => covens.find((coven) => coven.id === covenId))
    .filter(isCoven);
  const vitaeText =
    clan.vitaeBonus > 0 ? `额外命髓：${clan.vitaeBonus} 点。` : '';

  return (
    <>
      {!!clan.isCustom && (
        <Section title="氏族名称">
          <Input
            fluid
            value={customName}
            onChange={onCustomNameChange}
            placeholder="氏族名称"
            maxLength={maxNameLength}
          />
          <Box mt={0.5} italic color="label">
            留空则使用“自定义氏族”。
          </Box>
        </Section>
      )}
      <Section title="氏族">
        <LabeledList>
          <LabeledList.Item label="简介">
            {capFirst(clan.desc)}
          </LabeledList.Item>
          <LabeledList.Item label="诅咒">
            {capFirst(clan.curse)}
          </LabeledList.Item>
          <LabeledList.Item label="弱点">
            {capFirst(clan.downside)}
          </LabeledList.Item>
          <LabeledList.Item label="血液偏好">
            {capFirst(clan.bloodPreference)}
          </LabeledList.Item>
        </LabeledList>
      </Section>
      <Section title="领袖">
        <Box mb={1}>{`头衔：${clan.lordTitle}。${vitaeText}`}</Box>
        {clan.lordForms.length > 0 && <TraitList traits={clan.lordForms} />}
        {clan.lordTraits.length > 0 && (
          <Box mt={1}>
            <Box color="label" mb={0.5}>
              领袖特质
            </Box>
            <TraitList traits={clan.lordTraits} />
          </Box>
        )}
      </Section>
      {clan.clanTraits.length > 0 && (
        <Section title="氏族特质">
          <TraitList traits={clan.clanTraits} />
        </Section>
      )}
      <Section title="盟会">
        {clanCovens.length > 0 ? (
          clanCovens.map((coven) => <CovenEntry key={coven.id} coven={coven} />)
        ) : (
          <Box italic color="label">
            {clan.isCustom
              ? `稍后可选择 ${clan.covensToSelect} 个盟会。`
              : '无。'}
          </Box>
        )}
      </Section>
    </>
  );
};

export const VampireClanSelection = () => {
  const { act, data } = useBackend<Data>();
  const {
    clans = [],
    covens = [],
    defaultClanId,
    defaultClanName,
    maxNameLength,
  } = data;
  const [selectedId, setSelectedId] = useState(defaultClanId);
  const [customName, setCustomName] = useState('');

  const selected = clans.find((clan) => clan.id === selectedId) || clans[0];
  const fallbackText = `直接关闭此窗口将加入${defaultClanName}。`;

  return (
    <Window title="选择氏族" width={900} height={680}>
      <Window.Content>
        <Stack fill vertical>
          <Stack.Item grow>
            <Stack fill>
              <Stack.Item width="260px">
                <Section title="氏族列表" fill scrollable>
                  {clans.map((clan) => (
                    <Button
                      key={clan.id}
                      fluid
                      icon={clan.isCustom ? 'question' : 'tint'}
                      selected={clan.id === selected?.id}
                      onClick={() => setSelectedId(clan.id)}
                    >
                      {clan.name}
                    </Button>
                  ))}
                </Section>
              </Stack.Item>
              <Stack.Item grow>
                <Section title={selected?.name} fill scrollable>
                  {!!selected && (
                    <ClanDetails
                      clan={selected}
                      covens={covens}
                      customName={customName}
                      maxNameLength={maxNameLength}
                      onCustomNameChange={setCustomName}
                    />
                  )}
                </Section>
              </Stack.Item>
            </Stack>
          </Stack.Item>
          <Stack.Item>
            <NoticeBox info>
              <Stack align="center">
                <Stack.Item grow>{fallbackText}</Stack.Item>
                <Stack.Item>
                  <Button
                    icon="check"
                    color="good"
                    disabled={!selected}
                    onClick={() =>
                      act('accept_clan', {
                        clan_id: selected?.id,
                        custom_name: customName,
                      })
                    }
                  >
                    确认加入
                  </Button>
                </Stack.Item>
                <Stack.Item>
                  <Button icon="times" onClick={() => act('close')}>
                    关闭
                  </Button>
                </Stack.Item>
              </Stack>
            </NoticeBox>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
