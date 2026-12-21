import { useState } from 'react';
import {
  Box,
  Button,
  Icon,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type RewardOption = {
  path: string;
  name: string;
};

type QuestChoice = {
  id: string;
  name: string;
  summary: string;
  target_name: string;
  target_description: string;
  rewards: RewardOption[];
  bonus_reward_name: string;
};

type Data = {
  choices: QuestChoice[];
};

export const VisionQuestSelection = () => {
  const { act, data } = useBackend<Data>();
  const [selectedQuestId, setSelectedQuestId] = useState<string | null>(null);
  const [selectedReward, setSelectedReward] = useState<string | null>(null);

  const { choices = [] } = data;
  const selectedQuest = choices.find((q) => q.id === selectedQuestId);

  const handleSelectQuest = (questId: string) => {
    setSelectedQuestId(questId);
    setSelectedReward(null);
  };

  const handleSelectReward = (path: string) => {
    setSelectedReward(path);
  };

  const handleConfirm = () => {
    if (selectedQuest && selectedReward) {
      act('confirm_quest', {
        quest_id: selectedQuest.id,
        reward_path: selectedReward,
      });
    }
  };

  return (
    <Window width={850} height={600} title="选择异象任务">
      <Window.Content scrollable>
        <Section title="可选异象">
          <Stack>
            <Stack.Item grow={1}>
              <NoticeBox info>
                <Icon name="eye" /> 选择你想追寻的异象。
              </NoticeBox>
              {choices.length === 0 && (
                <NoticeBox>暂无可选异象。</NoticeBox>
              )}
              {choices.map((quest) => (
                <Box
                  key={quest.id}
                  mb={1}
                  p={1}
                  style={{
                    border: `1px solid ${selectedQuestId === quest.id ? '#ffffff' : 'rgba(255,255,255,0.1)'}`,
                    borderRadius: '4px',
                    cursor: 'pointer',
                  }}
                  onClick={() => handleSelectQuest(quest.id)}
                >
                  <Box bold>{quest.name}</Box>
                  <Box color="label" fontSize="0.9em">
                    目标：{quest.target_description}
                  </Box>
                  <Box color="gray" fontSize="0.9em" italic>
                    {quest.summary}
                  </Box>
                </Box>
              ))}
            </Stack.Item>

            <Stack.Item grow={1.5}>
              {selectedQuest ? (
                <Box>
                  <Section title="异象详情">
                    <Box bold>{selectedQuest.name}</Box>
                    <Box color="label" fontSize="0.9em">
                      目标：{selectedQuest.target_name}（
                      {selectedQuest.target_description}）
                    </Box>
                  </Section>

                  <Section title="自选奖励（3 份）">
                    <Stack wrap>
                      {selectedQuest.rewards.map((reward) => (
                        <Stack.Item key={reward.path}>
                          <Button
                            selected={selectedReward === reward.path}
                            onClick={() => handleSelectReward(reward.path)}
                          >
                            {reward.name}
                          </Button>
                        </Stack.Item>
                      ))}
                    </Stack>
                  </Section>

                  <Section title="固定额外奖励">
                    <NoticeBox info>
                      <Icon name="gift" /> 命定的赠礼（2 份）：{' '}
                      <b>{selectedQuest.bonus_reward_name}</b>
                    </NoticeBox>
                  </Section>

                  <Button
                    fluid
                    mt={1}
                    color="good"
                    disabled={!selectedReward}
                    onClick={handleConfirm}
                  >
                    接受异象
                  </Button>
                </Box>
              ) : (
                <NoticeBox info>请从左侧选择一个异象。</NoticeBox>
              )}
            </Stack.Item>
          </Stack>
        </Section>
      </Window.Content>
    </Window>
  );
};
