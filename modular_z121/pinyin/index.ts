// The game loads the same cached script for TGUI, the stat panel and browse() windows.
type PinyinMatcher = {
  (label: string, query: string, prefixOnly?: boolean): boolean;
  prepare(labels: string[]): () => void;
};

declare global {
  interface Window {
    z121Pinyin?: PinyinMatcher;
  }
}

export function matchesPinyin(
  label: string | undefined | null,
  query: string,
  prefixOnly = false,
) {
  return typeof label === 'string' && !!window.z121Pinyin?.(label, query, prefixOnly);
}

export function matchesName(label: string | undefined | null, query: string) {
  return typeof label === 'string' && (
    label.toLowerCase().includes(query.toLowerCase()) || matchesPinyin(label, query)
  );
}
