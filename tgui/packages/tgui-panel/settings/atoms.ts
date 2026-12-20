/**
 * @file
 * @copyright 2020 Aleksej Komarov
 * @license MIT
 */

import { atom } from 'jotai';

import { FONTS, SETTINGS_TABS } from './constants';
import { createDefaultHighlightSetting } from './model';

export type HighlightSetting = ReturnType<typeof createDefaultHighlightSetting>;

export const defaultHighlightSetting = createDefaultHighlightSetting();

export const defaultSettings = {
  version: 3, // 自定义修改：为分类标签默认字号的迁移标记版本。
  fontSize: 19,
  fontFamily: FONTS[0],
  lineHeight: 1.2,
  adminMusicVolume: 0.5,
  // Keep these two state vars for compatibility with other servers
  highlightText: '',
  highlightColor: '#ffdd44',
  // END compatibility state vars
  highlightSettings: [defaultHighlightSetting.id],
  highlightSettingById: {
    [defaultHighlightSetting.id]: defaultHighlightSetting,
  } as Record<string, HighlightSetting>,
  view: {
    visible: false,
    activeTab: SETTINGS_TABS[0].id,
  },
  initialized: false,
  statLinked: false,
  statFontSize: 16,
  statTabFontSize: 16, // 自定义修改：旧版分类标签的 12 磅对应 16 像素。
  statVerbFontSize: 16,
  statTabsStyle: 'default',
  settingsSeen: false,
  statTabSeen: false,
};

export type SettingsState = typeof defaultSettings;

export const settingsAtom = atom(defaultSettings);
