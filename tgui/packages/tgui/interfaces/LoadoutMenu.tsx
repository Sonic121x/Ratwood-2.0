import { matchesName } from '../../../../modular_z121/pinyin'; // 自定义修改：为名称搜索接入离线拼音匹配
import { Dispatch, SetStateAction, useState } from 'react';
import {
  Box,
  Button,
  Input,
  Stack,
} from 'tgui-core/components';
import { Section } from '../components/Localized';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type LoadoutItem = {
  name: string;
  desc: string;
  triumph_cost: string;
  nobility_check: boolean;
  donoritem: boolean;
  ref: string;
  icon: string;
};

type Data = {
  loadout_items: LoadoutItem[];
};

export const LoadoutMenu = (props) => {
  return (
    <Window width={800} height={600}>
      <Window.Content>
        <ItemDisplay />
      </Window.Content>
    </Window>
  );
};

export const SearchBar = (props: {
  search: string;
  setSearch: Dispatch<SetStateAction<string>>;
}) => {
  const { search, setSearch } = props;
  return <Input value={search} onChange={setSearch} fluid />;
};

export const ItemDisplay = (props) => {
  const [search, setSearch] = useState('');

  const { act, data } = useBackend<Data>();

  const { loadout_items } = data;

  const availableItems = loadout_items
    .filter((item) => {
      return item.nobility_check && item.donoritem;
    })
    .filter((item) => {
      if (search) {
        return matchesName(item.name, search); // 自定义修改：按装备名称和拼音筛选
      } else {
        return true;
      }
    });

  return (
    <Section
      title="Items" display_title="物品"
      fill
      scrollable
      buttons={<SearchBar search={search} setSearch={setSearch} />}
    >
      {availableItems.map((item) => (
        <Button
          key={item.ref}
          fluid
          onClick={() => act('choose_item', { ref: item.ref })}
        >
          <Stack align="center">
            <Stack.Item>
             <Box className={item.icon} mr={2} inline />
            </Stack.Item>
            <Stack.Item>
             {item.name} - {item.triumph_cost}
            </Stack.Item>
          </Stack>
          <Stack align="center">
            <Stack.Item>
             {item.desc}
            </Stack.Item>
          </Stack>
        </Button>
      ))}
    </Section>
  );
};
