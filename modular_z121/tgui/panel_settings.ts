type SavedPanelSettings = {
  [key: string]: unknown;
  version?: number;
  statTabFontSize?: number;
};

/** 仅迁移第 2 版的默认标签字号，保留其他字号及新版中手动选择的 27 像素。 */
export function migrateTabFontSize(
  settings: SavedPanelSettings,
  defaultSize: number,
) {
  if (settings.version !== 2) {
    return settings;
  }
  const migrated = { ...settings, version: 3 };
  if (migrated.statTabFontSize === 27) {
    migrated.statTabFontSize = defaultSize;
  }
  return migrated;
}
