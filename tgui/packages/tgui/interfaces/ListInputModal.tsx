import { listItemLabel } from '../../../../modular_z121/Translation/interface/list_input_display';
import { matchesName, matchesPinyin } from '../../../../modular_z121/pinyin'; // 自定义修改：为名称搜索接入离线拼音匹配
import { useState } from 'react';
import { useBackend } from 'tgui/backend';
import { Window } from 'tgui/layouts';
import { Autofocus, Button, Divider, Input, Section, Stack } from 'tgui-core/components';
import { isAlphabetic, isNumeric, KEY } from 'tgui-core/keys';

import { InputButtons } from './common/InputButtons';
import { Loader } from './common/Loader';

type ListInputData = {
  enable_preview: boolean;
  init_value: string;
  items: string[];
  large_buttons: boolean;
  message: string;
  previewing: boolean;
  timeout: number;
  title: string;
};

export const ListInputModal = (props) => {
  const { act, data } = useBackend<ListInputData>();
  const {
    items = [],
    message = '',
    init_value,
    large_buttons,
    timeout,
    title,
    enable_preview,
    previewing,
  } = data;
  const [selected, setSelected] = useState(items.indexOf(init_value));
  const [searchBarVisible, setSearchBarVisible] = useState(items.length > 9);
  const [searchQuery, setSearchQuery] = useState('');
  // User presses up or down on keyboard
  // Simulates clicking an item

  const onArrowKey = (key: KEY) => {
    const len = filteredItems.length - 1;
    if (key === KEY.Down) {
      if (selected === null || selected === len) {
        setSelected(0);
        document!.getElementById('0')?.scrollIntoView();
      } else {
        setSelected(selected + 1);
        document!.getElementById((selected + 1).toString())?.scrollIntoView();
      }
    } else if (key === KEY.Up) {
      if (selected === null || selected === 0) {
        setSelected(len);
        document!.getElementById(len.toString())?.scrollIntoView();
      } else {
        setSelected(selected - 1);
        document!.getElementById((selected - 1).toString())?.scrollIntoView();
      }
    }
  };
  // User selects an item with mouse
  const onClick = (index: number) => {
    if (index === selected) {
      return;
    }
    setSelected(index);
  };
  // User presses a letter key and searchbar is visible
  const onFocusSearch = () => {
    setSearchBarVisible(false);
    setTimeout(() => {
      setSearchBarVisible(true);
    }, 1);
  };
  // User presses a letter key with no searchbar visible
  const onLetterSearch = (key: string) => {
    const foundItem = items.find((item) => {
      const label = listItemLabel(item);
      return item?.toLowerCase().startsWith(key?.toLowerCase()) ||
        label.toLowerCase().startsWith(key.toLowerCase()) ||
        matchesPinyin(label, key, true); // 自定义修改：保留原值定位并允许按中文显示名首字母跳转
    });
    if (foundItem) {
      const foundIndex = items.indexOf(foundItem);
      setSelected(foundIndex);
      document!.getElementById(foundIndex.toString())?.scrollIntoView();
    }
  };
  // User types into search bar
  const onSearch = (query: string) => {
    if (query === searchQuery) {
      return;
    }
    setSearchQuery(query);
    setSelected(0);
    document!.getElementById('0')?.scrollIntoView();
  };
  // User presses the search button
  const onSearchBarToggle = () => {
    setSearchBarVisible(!searchBarVisible);
    setSearchQuery('');
  };
  const filteredItems = items.filter((item) =>
    item?.toLowerCase().includes(searchQuery.toLowerCase()) ||
      matchesName(listItemLabel(item), searchQuery), // 自定义修改：按中文显示名检索，仍提交原始选项
  );
  // Dynamically changes the window height based on the message.
  const windowHeight =
    325 + Math.ceil(message.length / 3) + (large_buttons ? 5 : 0);
  // Grabs the cursor when no search bar is visible.
  if (!searchBarVisible) {
    setTimeout(() => document!.getElementById(selected.toString())?.focus(), 1);
  }

  function handleKeyDown<T>(event: React.KeyboardEvent<T>) {
    const key = event.key;
    if (key === KEY.Down || key === KEY.Up) {
      event.preventDefault();
      onArrowKey(key);
    }
    if (key === KEY.Enter) {
      event.preventDefault();
      act('submit', { entry: filteredItems[selected] });
    }
    if (!searchBarVisible && (isAlphabetic(key) || isNumeric(key))) {
      event.preventDefault();
      onLetterSearch(key);
    }
    if (key === KEY.Escape) {
      event.preventDefault();
      act('cancel');
    }
  }

  return (
    <Window title={title} display_title={({ XYLIX: '赛利克斯', PESTRA: '佩斯特拉', Graggar: '格拉加尔', 'Combat Music': '战斗音乐', 'Prayer of Foolish Repentance': '愚者悔罪祷文' } as Record<string, string>)[title] ?? title} width={325} height={windowHeight}>
      {timeout && <Loader value={timeout} />}
      <Window.Content
        onKeyDown={(event) => {
          handleKeyDown(event);
        }}
      >
        <Section
          buttons={
            <Button
              compact
              icon={searchBarVisible ? 'search' : 'font'}
              selected
              tooltip={
                searchBarVisible
                  ? '搜索模式：输入文本搜索，或使用方向键选择。'
                  : '快捷键模式：输入字母跳到首个匹配项，按回车选择。'
              }
              tooltipPosition="left"
              onClick={() => onSearchBarToggle()}
            />
          }
          className="ListInput__Section"
          fill
          title={message}
        >
          <Stack fill vertical>
            <Stack.Item grow>
              <ListDisplay
                filteredItems={filteredItems}
                onClick={onClick}
                onFocusSearch={onFocusSearch}
                searchBarVisible={searchBarVisible}
                selected={selected}
              />
            </Stack.Item>
            {searchBarVisible && (
              <Input
                autoFocus
                autoSelect
                fluid
                expensive
                onEnter={() => {
                  act('submit', { entry: filteredItems[selected] });
                }}
                onChange={onSearch}
                placeholder="搜索……"
                value={searchQuery}
              />
            )}
            {!searchBarVisible && <Divider />}
            <Stack.Item>
              <Stack align="center" fill justify="space-around">
                {!!enable_preview && (
                  <Stack.Item>
                    <Button
                      color="transparent"
                      className={previewing ? 'input-button__cancel' : 'input-button__submit'}
                      disabled={!filteredItems.length || selected === null || selected < 0}
                      m={0.5}
                      onClick={() =>
                        act('preview_toggle', { entry: filteredItems[selected] })
                      }
                      textAlign="center"
                    >
                      {previewing ? '停止' : '试听'}
                    </Button>
                  </Stack.Item>
                )}
                <Stack.Item>
                  <InputButtons input={filteredItems[selected]} />
                </Stack.Item>
              </Stack>
            </Stack.Item>
          </Stack>
        </Section>
      </Window.Content>
    </Window>
  );
};

/**
 * Displays the list of selectable items.
 * If a search query is provided, filters the items.
 */
const ListDisplay = (props) => {
  const { act } = useBackend<ListInputData>();
  const { filteredItems, onClick, onFocusSearch, searchBarVisible, selected } =
    props;

  function handleKeyDown(event: React.KeyboardEvent<HTMLDivElement>) {
    const key = event.key;
    if (searchBarVisible && (isAlphabetic(key) || isNumeric(key))) {
      event.preventDefault();
      onFocusSearch();
    }
  }

  return (
    <Section fill scrollable>
      <Autofocus />
      {filteredItems.map((item, index) => {
        return (
          <Button
            className="candystripe"
            color="transparent"
            fluid
            id={index}
            key={index}
            onClick={() => onClick(index)}
            onDoubleClick={(event) => {
              event.preventDefault();
              act('submit', { entry: filteredItems[selected] });
            }}
            onKeyDown={(event) => {
              handleKeyDown(event);
            }}
            selected={index === selected}
            style={{
              animation: 'none',
              transition: 'none',
            }}
          >
            {listItemLabel(item)}
          </Button>
        );
      })}
    </Section>
  );
};
