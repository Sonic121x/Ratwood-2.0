/**
 * Various focus helpers.
 *
 * @file
 * @copyright 2020 Aleksej Komarov
 * @license MIT
 */

const isEditing = () =>
  document.activeElement?.matches('input, textarea, [contenteditable="true"]');

export const setupInputFocus = () => {
  window.addEventListener('focusin', () => {
    if (document.hasFocus() && isEditing()) {
      Byond.command('ReleaseHeldKeyboard'); // 自定义修改：进入编辑框时释放键盘持键，避免松键后持续移动。
    }
  });
};

export const focusMap = (closing = false) => {
  if (!document.hasFocus() || (!closing && isEditing())) {
    return;
  }
  Byond.winset('mapwindow.map', { focus: true }); // 自定义修改：仅在当前窗口持焦且允许离开编辑框时归还地图焦点。
};

/**
 * Moves focus to the browser window.
 */
export const focusWindow = () => {
  Byond.winset(Byond.windowId, {
    focus: true,
  });
};
