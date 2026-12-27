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
      Byond.command(
        '.winset "z121_ime_target.is-visible=true ? command=Z121ImeInput"',
      );
    }
  });
}; // 自定义修改：仅在原生输入法兼容开启时通知游戏释放编辑前按住的键。

export const focusMap = (closing = false) => {
  if (!document.hasFocus() || (!closing && isEditing())) {
    return;
  }
  Byond.command(
    '.winset "z121_ime_target.is-visible=true ? z121_ime_target.focus=true : mapwindow.map.focus=true"',
  );
}; // 自定义修改：按当前兼容状态归还焦点，延迟回调不能打断其他窗口输入。

/**
 * Moves focus to the browser window.
 */
export const focusWindow = () => {
  Byond.winset(Byond.windowId, {
    focus: true,
  });
};
