import { useMemo, useState } from 'react';
import {
  Button,
  Collapsible,
  Icon,
  Input,
  LabeledList,
  Stack,
} from 'tgui-core/components';
import { matchesName } from '../../../../modular_z121/pinyin'; // 自定义修改：为名称搜索接入离线拼音匹配
import { useBackend } from '../backend';
import { Window } from '../layouts';

// Keep these function outside to prevent re-render
const CraftingCategory = ({ crafties, key3, onlyCraftable, craftability, key, actfunc, searchText }) => {
    const visibleElements = useMemo(() => {
      return Object.entries(crafties).filter(([key2, item2]) => !onlyCraftable || 
      craftability.some(object => object[0] === (item2.craftability_key ?? item2.name) && object[1] === 1)) // 自定义修改：按原始配方键筛选可制作项目
      .sort(([, aVal], [, bVal]) => String(aVal.name).localeCompare(String(bVal.name)))
      .filter(([id, item]) => 
      { return matchesName(item.name, searchText); }); // 自定义修改：按制作名称匹配拼音并保留可制作条件
    }, [crafties, onlyCraftable, craftability, searchText]);
    return (visibleElements.length > 0 ? 
        <Collapsible title={key3}>
          {visibleElements.map(([key2, item2]) => (
            <CraftingRecipe recipe={item2} key={key2} craftability={craftability} actfunc={actfunc} />
          ))}
          
        </Collapsible> 
      : null);
  };

  const CraftingRecipe = ({ recipe, key, craftability, actfunc }) => {
    return(
      <Stack>
        <Stack.Item>
          <Button content="🛠" onClick={() => {
            actfunc('craft', {
              item : recipe.path,
            });
          }}
          />
        </Stack.Item>
        <Stack.Item basis="80%">
          <Collapsible title={recipe.name} style={{ backgroundColor: craftability.some(object => object[0] === (recipe.craftability_key ?? recipe.name) && object[1] === 1) ? "" : "grey" }}> {/* 自定义修改：按原始配方键显示可制作状态 */}
            <LabeledList >
              <LabeledList.Item label="材料" style={{ 'margin-left': '20px' }}>
                {recipe.req_text}
              </LabeledList.Item>
              <LabeledList.Item label="难度" style={{ 'margin-left': '20px' }}>
                {recipe.craftingdifficulty === "None" ? "无" : recipe.craftingdifficulty}
              </LabeledList.Item>
              { recipe.tool_text &&
                <LabeledList.Item label="工具" style={{ 'margin-left': '20px' }}>
                  {recipe.tool_text}
                </LabeledList.Item>
              }
              {recipe.catalyst_text && 
                  <LabeledList.Item label="催化剂" style={{ 'margin-left': '20px' }}>
                    {recipe.catalyst_text}
                  </LabeledList.Item>
              }
              <LabeledList.Item label="售价" style={{ 'margin-left': '20px' }}>
                {recipe.sellprice}
              </LabeledList.Item>
              <LabeledList.Item label="制作" style={{ 'margin-left': '20px', 'gap': '4px' }}>
                <Button content="1x" onClick={() => {
                  actfunc('craft', {
                    item : recipe.path,
                  });
                }}
                />
                <Button content="2x" onClick={() => {
                  actfunc('craft', {
                    item: recipe.path,
                    amount: 2,
                  });
                }}
                />
                <Button content="3x" onClick={() => {
                  actfunc('craft', {
                    item: recipe.path,
                    amount: 3,
                  });
                }}
                />
                <Button content="5x" onClick={() => {
                  actfunc('craft', {
                    item: recipe.path,
                    amount: 5,
                  });
                }}
                />
                <Button content="∞" onClick={() => {
                  actfunc('craft', {
                    item : recipe.path,
                    auto: true,
                  });
                }}
                />
              </LabeledList.Item>
            </LabeledList>
          </Collapsible>
        </Stack.Item>
      </Stack>
    );
  };

export const MiaCraft = (props, context) => {
  const { act, data } = useBackend();
  const busy = data.busy;
  const [category, setCategory] = useState();
  const [subcategory, setSubcategory] = useState();
  const craftability = Object.entries(data.craftability);
  const [crafting_recipes] = useState(data.crafting_recipes);
  let onlyCraftable = data.showonlycraftable;
  const [searchText, setSearchText] = useState("");

  function ToggleOnlyCraftable() {
    act('checkboxonlycraftable', { state : !onlyCraftable });
  }

  function SearchTextModify(val) {
    setSearchText(val);
  }

  const renderColumn = () => {
    return (
      <Stack vertical>
          <Stack.Item style={{ 'position': 'sticky' }}>
              <Stack>
                <Stack.Item grow>
                  <div style={{ position: 'relative' }}>
                    <Input placeholder="搜索..." autoFocus fluid style={{ paddingRight: '18px' }} value={searchText} onInput={(e) => SearchTextModify(e.target.value.toLowerCase())} />
                    {!!searchText && (
                      <Icon
                        name="times"
                        onClick={() => SearchTextModify("")}
                        style={{ position: 'absolute', top: '50%', right: '6px', transform: 'translateY(-50%)', cursor: 'pointer', opacity: 0.6 }}
                      />
                    )}
                  </div>
                </Stack.Item>
                <Stack.Item>
                  <label>仅显示可制作项目</label>
                  <input type="checkbox" checked={onlyCraftable} onClick={() => ToggleOnlyCraftable()} />
                </Stack.Item>
              </Stack>
          </Stack.Item>
          <Stack.Item>
            {
              Object.entries(crafting_recipes).sort(([a], [b]) => String(a).localeCompare(String(b))).map(([key, item]) => (
                <CraftingCategory crafties={item} key3={{ Transmutation: '转化', Rotational: '传动', Ranged: '远程', Explosives: '爆炸物', Clothes: '服装', Boots: '靴类', Misc: '杂项', Table: '台面', Smithing: '锻造' }[key] ?? key} onlyCraftable={onlyCraftable} craftability={craftability} key={key} actfunc={act} searchText={searchText} />
              ))
            }
          </Stack.Item>
      </Stack>
    );
  };
  
  return(
    <Window title='Crafting' display_title='制作' width={340} height={600} resizeable>
      <Window.Content scrollable>
        <Stack horizontal>
          {renderColumn()}
        </Stack>
      </Window.Content>
    </Window>
  );
  };
