/**
 * @file
 * @copyright 2020 Aleksej Komarov
 * @license MIT
 */

import { useAtomValue } from 'jotai';
import {
  Button,
  Collapsible,
  Divider,
  Input,
  Section,
  Stack,
} from 'tgui-core/components';

import {
  moveChatPage,
  removeChatPage,
  toggleAcceptedType,
  updateChatPage,
} from './actions';
import { currentPageAtom } from './atoms';
import { MESSAGE_TYPES } from './constants';

export function ChatPageSettings(props) {
  const page = useAtomValue(currentPageAtom);

  return (
    <Section>
      <Stack align="center">
        {!page.isMain && (
          <Stack.Item>
            <Button
              color="blue"
              icon="angles-left"
              tooltip="将标签页左移"
              onClick={() => moveChatPage(page.id, -1)}
            />
          </Stack.Item>
        )}
        <Stack.Item grow ml={0.5}>
          <Input
            fluid
            value={page.name}
            onBlur={(value) => updateChatPage(page.id, { name: value })}
          />
        </Stack.Item>
        {!page.isMain && (
          <Stack.Item ml={0.5}>
            <Button
              color="blue"
              icon="angles-right"
              tooltip="将标签页右移"
              onClick={() => moveChatPage(page.id, 1)}
            />
          </Stack.Item>
        )}
        <Stack.Item>
          <Button.Checkbox
            checked={page.hideUnreadCount}
            icon={page.hideUnreadCount ? 'bell-slash' : 'bell'}
            tooltip="关闭未读消息计数"
            onClick={() =>
              updateChatPage(page.id, {
                hideUnreadCount: !page.hideUnreadCount,
              })
            }
          >
            隐藏未读数
          </Button.Checkbox>
        </Stack.Item>
        {!page.isMain && (
          <Stack.Item>
            <Button
              color="red"
              icon="times"
              onClick={() => removeChatPage(page.id)}
            >
              移除
            </Button>
          </Stack.Item>
        )}
      </Stack>
      <Divider />
      <Section title="显示的消息类型">
        {MESSAGE_TYPES.filter(
          (typeDef) => !typeDef.important && !typeDef.admin,
        ).map((typeDef) => (
          <Button.Checkbox
            key={typeDef.type}
            checked={page.acceptedTypes[typeDef.type]}
            onClick={() => toggleAcceptedType(page.id, typeDef.type)}
          >
            {typeDef.name}
          </Button.Checkbox>
        ))}
        <Collapsible mt={1} color="transparent" title="管理相关">
          {MESSAGE_TYPES.filter(
            (typeDef) => !typeDef.important && typeDef.admin,
          ).map((typeDef) => (
            <Button.Checkbox
              key={typeDef.type}
              checked={page.acceptedTypes[typeDef.type]}
              onClick={() => toggleAcceptedType(page.id, typeDef.type)}
            >
              {typeDef.name}
            </Button.Checkbox>
          ))}
        </Collapsible>
      </Section>
    </Section>
  );
}
