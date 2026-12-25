import { matchesName, matchesPinyin } from '../../../../modular_z121/pinyin'; // 自定义修改：为名称搜索接入离线拼音匹配
import { memo, useMemo, useState } from 'react';
import { Box, Section, Stack } from 'tgui-core/components';
import { useBackend } from '../backend';
import { IncrementalList } from './common/IncrementalList';
import {
  INK_SOFT,
  inkButtonStyle,
  inkInputStyle,
  tocLinkStyle,
} from './common/parchment';

export type SidebarEntry = {
  name: string;
  key: string;
  category: string;
  /** Lowercase ingredient names joined by "|", so a search finds what an ingredient goes into. */
  terms?: string | null;
};

type Props = {
  entries: SidebarEntry[];
  /** In display order. */
  categories: string[];
  /** The category shown, or null for every category. */
  category: string | null;
  selectedEntry: string | null;
  onCategoryChange: (category: string | null) => void;
  onSelectEntry: (key: string) => void;
  onBack: () => void;
};

const footerItemStyle = {
  flexShrink: 0,
  marginTop: '6px',
  marginBottom: '6px',
};

/** A sidebar link: an entry or a category. */
const SidebarLink = memo(
  (props: { label: string; active: boolean; onSelect: () => void }) => (
    <button
      type="button"
      className="toc-link"
      style={tocLinkStyle(props.active)}
      onClick={props.onSelect}
    >
      {props.label}
    </button>
  ),
);

const BackButton = (props: { label: string; onBack: () => void }) => (
  <button
    type="button"
    style={{
      ...inkButtonStyle(),
      width: '100%',
      textAlign: 'center',
    }}
    onClick={props.onBack}
  >
    &larr; {props.label}
  </button>
);

export const EncyclopediaSidebar = memo((props: Props) => {
  const {
    entries,
    categories,
    category,
    selectedEntry,
    onCategoryChange,
    onSelectEntry,
    onBack,
  } = props;

  const [search, setSearch] = useState('');
  const { data } = useBackend<{ category_labels: Record<string, string> }>();
  const filtered = useMemo(() => {
    const query = search.toLowerCase();
    const seen = new Set<string>();
    return entries.filter((entry) => {
      const matchCategory = !category || entry.category === category;
      const matchSearch =
        !query ||
        matchesName(entry.name, query) ||
        !!entry.terms?.includes(query) ||
        !!entry.terms?.split('|').some((name) => matchesPinyin(name, query)); // 自定义修改：逐项匹配标题、材料名和别名的拼音
      if (!matchCategory || !matchSearch) return false;
      // An entry listed under two categories appears once when every category is shown.
      if (seen.has(entry.key)) return false;
      seen.add(entry.key);
      return true;
    });
  }, [entries, search, category]);

  const hasCategories = categories.length > 1;

  return (
    <Stack fill>
      {hasCategories && (
        <Stack.Item style={{ overflow: 'auto', minWidth: '140px' }}>
          <Stack vertical fill>
            <Stack.Item grow basis={0} style={{ overflow: 'auto' }}>
              <Section fill scrollable title="分类筛选">
                <SidebarLink
                  label="全部"
                  active={!category}
                  onSelect={() => onCategoryChange(null)}
                />
                {categories.map((cat) => (
                  <SidebarLink
                    key={cat}
                    label={data.category_labels?.[cat] || cat}
                    active={category === cat}
                    onSelect={() => onCategoryChange(cat)}
                  />
                ))}
              </Section>
            </Stack.Item>
            <Stack.Item style={footerItemStyle}>
              <BackButton label="总目录" onBack={onBack} />
            </Stack.Item>
          </Stack>
        </Stack.Item>
      )}
      <Stack.Item grow basis={0}>
        <Stack vertical fill>
          <Stack.Item grow basis={0} style={{ overflow: 'auto' }}>
            <Section fill scrollable title="条目">
              {filtered.length === 0 ? (
                <Box textAlign="center" style={{ color: INK_SOFT }}>
                  未找到匹配的条目。
                </Box>
              ) : (
                <IncrementalList key={`${category}|${search}`}>
                  {filtered.map((entry) => (
                    <SidebarLink
                      key={entry.key}
                      label={entry.name}
                      active={selectedEntry === entry.key}
                      onSelect={() => onSelectEntry(entry.key)}
                    />
                  ))}
                </IncrementalList>
              )}
            </Section>
          </Stack.Item>
          <Stack.Item style={footerItemStyle}>
            <input
              type="text"
              placeholder="搜索名称或材料…"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              style={{
                ...inkInputStyle,
                width: '100%',
                boxSizing: 'border-box',
                padding: '6px 8px',
              }}
            />
          </Stack.Item>
          {!hasCategories && (
            <Stack.Item style={footerItemStyle}>
              <BackButton label="返回总目录" onBack={onBack} />
            </Stack.Item>
          )}
        </Stack>
      </Stack.Item>
    </Stack>
  );
});
