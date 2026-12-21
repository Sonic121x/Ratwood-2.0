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

type IngredientLine = {
  name: string;
  required: number;
};

type RitualChoice = {
  id: string;
  name: string;
  desc: string;
  channel_time: number;
  has_materials: boolean;
  ingredients: IngredientLine[];
};

type Data = {
  rituals: RitualChoice[];
};

export const VortexRitualSelection = () => {
  const { act, data } = useBackend<Data>();
  const [selectedRitualId, setSelectedRitualId] = useState<string | null>(null);

  const { rituals = [] } = data;
  const selectedRitual = rituals.find((r) => r.id === selectedRitualId);

  const handleSelectRitual = (ritualId: string) => {
    setSelectedRitualId(ritualId);
  };

  const handleConfirm = () => {
    if (selectedRitual) {
      act('execute_ritual', {
        ritual_id: selectedRitual.id,
      });
    }
  };

  return (
    <Window width={850} height={600} title="漩涡仪式厅">
      <Window.Content scrollable>
        <Section title="可选仪式">
          <Stack>
            <Stack.Item grow={1}>
              <NoticeBox info>
                <Icon name="eye" /> 选择要举行的深渊仪式。
              </NoticeBox>
              {rituals.length === 0 && (
                <NoticeBox>暂无可选仪式。</NoticeBox>
              )}
              {rituals.map((ritual) => (
                <Box
                  key={ritual.id}
                  mb={1}
                  p={1}
                  style={{
                    border: `1px solid ${selectedRitualId === ritual.id ? '#ffffff' : 'rgba(255,255,255,0.1)'}`,
                    borderRadius: '4px',
                    cursor: 'pointer',
                  }}
                  onClick={() => handleSelectRitual(ritual.id)}
                >
                  <Box bold>{ritual.name}</Box>
                  <Box color="label" fontSize="0.9em">
                    状态：{' '}
                    {ritual.has_materials ? '已就绪' : '材料不足'}
                  </Box>
                  <Box color="gray" fontSize="0.9em" italic>
                    {ritual.desc}
                  </Box>
                </Box>
              ))}
            </Stack.Item>

            <Stack.Item grow={1.5}>
              {selectedRitual ? (
                <Box>
                  <Section title="仪式详情">
                    <Box bold>{selectedRitual.name}</Box>
                    <Box color="label" fontSize="0.9em">
                      引导时间：{selectedRitual.channel_time} 秒
                    </Box>
                  </Section>

                  <Section title="所需材料">
                    {selectedRitual.ingredients.length === 0 && (
                      <NoticeBox info>
                        无需额外供品。
                      </NoticeBox>
                    )}
                    {selectedRitual.ingredients.map((ing) => (
                      <Box key={ing.name} fontSize="0.9em">
                        {ing.name} × {ing.required}
                      </Box>
                    ))}
                  </Section>

                  <Section title="准备情况">
                    {selectedRitual.has_materials ? (
                      <NoticeBox info>
                        <Icon name="gift" /> 所有材料均已摆放在
                        梦泉边缘。
                      </NoticeBox>
                    ) : (
                      <NoticeBox>
                        <Icon name="gift" /> 材料不足或
                        摆放位置有误。
                      </NoticeBox>
                    )}
                  </Section>

                  <Button
                    fluid
                    mt={1}
                    color="good"
                    disabled={!selectedRitual.has_materials}
                    onClick={handleConfirm}
                  >
                    开始仪式
                  </Button>
                </Box>
              ) : (
                <NoticeBox info>请从左侧选择一项仪式。</NoticeBox>
              )}
            </Stack.Item>
          </Stack>
        </Section>
      </Window.Content>
    </Window>
  );
};
