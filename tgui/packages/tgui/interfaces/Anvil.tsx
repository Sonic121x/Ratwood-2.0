import { matchesName } from '../../../../modular_z121/pinyin'; // 自定义修改：为名称搜索接入离线拼音匹配
import { Dispatch, SetStateAction, useState } from 'react';
import {
  Box,
  Button,
  DmIcon,
  Input,
  Stack,
} from 'tgui-core/components';
import { Section } from '../components/Localized';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Recipe = {
  name: string;
  category: string;
  req_bar: string;
  req_blade: string;
  ref: string;
  icon: string;
};

type Data = {
  hingot_type?: string | null;
  recipes: Recipe[];
};

export const Anvil = (props) => {
  const { data } = useBackend<Data>();

  if (!data.hingot_type) {
    return (
      <Window width={400} height={400} display_title="铁砧">
        <Window.Content>
          <LonelyAnvil />
        </Window.Content>
      </Window>
    );
  }

  return (
    <Window width={600} height={400} display_title="铁砧">
      <Window.Content>
        <RecipeDisplay />
      </Window.Content>
    </Window>
  );
};

export const LonelyAnvil = (props) => {
  return (
    <Stack align="center" justify="center" fill>
      <Stack.Item>
        <Stack vertical align="center" justify="center">
          <Stack.Item fontSize={2}>这座铁砧正闲置着。</Stack.Item>
          <Stack.Item>
            <DmIcon
              icon="icons/roguetown/misc/forge.dmi"
              icon_state="anvil"
              width={16}
              height={16}
            />
          </Stack.Item>
        </Stack>
      </Stack.Item>
    </Stack>
  );
};

export const SearchBar = (props: {
  search: string;
  setSearch: Dispatch<SetStateAction<string>>;
}) => {
  const { search, setSearch } = props;
  return <Input value={search} onChange={setSearch} fluid />;
};

export const RecipeDisplay = (props) => {
  const [search, setSearch] = useState('');

  const { act, data } = useBackend<Data>();

  const { recipes, hingot_type } = data;

  const availableRecipes = recipes
    .filter((recipe) => {
      return recipe.req_bar === hingot_type || recipe.req_blade === hingot_type;
    })
    .filter((recipe) => {
      if (search) {
        return matchesName(recipe.name, search); // 自定义修改：按锻造配方名称和拼音筛选
      } else {
        return true;
      }
    })
    .sort(
      (a, b) =>
        a.category.localeCompare(b.category) || a.name.localeCompare(b.name),
    );

  return (
    <Section
      title="Recipes" display_title="锻造配方"
      fill
      scrollable
      buttons={<SearchBar search={search} setSearch={setSearch} />}
    >
      {availableRecipes.map((recipe) => (
        <Button
          key={recipe.ref}
          fluid
          onClick={() => act('choose_recipe', { ref: recipe.ref })}
        >
          <Stack align="center">
            <Stack.Item>
              <Box className={recipe.icon} mr={2} inline />
            </Stack.Item>
            <Stack.Item>
              {({ Weapons: '武器', Engineering: '工程', Tools: '工具', Ammo: '弹药', Valuables: '贵重物品' } as Record<string, string>)[recipe.category] ?? recipe.category} - {recipe.name}
            </Stack.Item>
          </Stack>
        </Button>
      ))}
    </Section>
  );
};
