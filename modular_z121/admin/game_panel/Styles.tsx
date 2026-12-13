export const panelStyles = `
  .GamePanel {
    display: flex;
    flex-direction: column;
    gap: 6px;
    height: 100%;
    color: #ebf3f7;
  }
  .GamePanel__line, .GamePanel__axis, .GamePanel__preview,
  .GamePanel__tooltip, .GamePanel__empty, .GamePanel__chips {
    display: flex;
    align-items: center;
    gap: 6px;
  }
  .GamePanel__line { flex-wrap: wrap; }
  .GamePanel__line, .GamePanel__card { flex-shrink: 0; }
  .GamePanel__line + .GamePanel__line { margin-top: 6px; }
  .GamePanel .Button, .GamePanel .Dropdown { margin: 0; }
  .GamePanel__tools .Button { flex: auto; text-align: center; }
  .GamePanel__card, .GamePanel__results {
    border: 1px solid #415364;
    border-radius: 4px;
    background: #17232ede;
  }
  .GamePanel__card { padding: 7px 9px; }
  .GamePanel__card strong { color: #c2e7ff; }
  .GamePanel__muted { color: #adbfce; }
  .GamePanel__grow { flex: 1 1 78px; min-width: 0; }
  .GamePanel__grow .Dropdown__control { width: 100% !important; }
  .GamePanel__axis { flex: 1 1 74px; color: #adbfce; }
  .GamePanel__axis .GamePanel__grow { flex-basis: 0; }
  .GamePanel__action {
    padding-top: 6px;
    border-top: 1px solid #324454;
  }
  .GamePanel__action .GamePanel__grow { flex-basis: 145px; }
  .GamePanel__create {
    flex: 1 1 110px;
    line-height: 28px;
    text-align: center;
    font-size: 14px;
    font-weight: bold;
  }
  .GamePanel__create:not(.Button--disabled) { --color: #147ca6; }
  .GamePanel__active {
    position: sticky;
    top: 0;
    z-index: 2;
    background: #52401e;
    color: #ffe6aa;
    border-left: 3px solid #f6bb50;
    padding: 5px 8px;
  }
  .GamePanel__notice, .GamePanel__warning {
    overflow-wrap: anywhere;
    color: #ffda9b;
    max-height: 4em;
    overflow-y: auto;
    flex-shrink: 0;
  }
  .GamePanel__notice { padding: 3px 8px; background: #152432; }
  .GamePanel__warning { margin-top: 6px; }
  .GamePanel__chips { min-width: 0; flex: 1; }
  .GamePanel__chips button, .GamePanel__row {
    cursor: var(--cursor-pointer);
    font: inherit;
    color: inherit;
    border: none;
    text-align: left;
  }
  .GamePanel__chips button {
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
    padding: 2px 6px;
    background: #234b63;
    border-radius: 3px;
  }
  .GamePanel__chips button:enabled:hover { background: #894646; }
  .GamePanel__preview, .GamePanel__tooltip {
    overflow-wrap: anywhere;
    gap: 10px;
    line-height: 1.4;
  }
  .GamePanel__tooltip { max-width: min(320px, 75vw); white-space: normal; }
  .GamePanel__preview {
    height: 70px;
    padding-top: 6px;
    margin-top: 5px;
    border-top: 1px solid #324454;
    justify-content: center;
  }
  .GamePanel__detail { height: 100%; flex: 1; overflow-y: auto; }
  .GamePanel__sprite {
    display: grid;
    place-items: center;
    width: 56px;
    height: 56px;
    flex-shrink: 0;
    background: #0f1b26;
    border: 1px solid #354d62;
    border-radius: 3px;
  }
  .GamePanel__path {
    font-family: Consolas, monospace;
    color: #9fbacd;
    font-size: 12px;
    user-select: text;
  }
  .GamePanel__results {
    flex: 1 0 96px;
    overflow-y: auto;
    overflow-x: hidden;
    scrollbar-gutter: stable;
  }
  .GamePanel__truncate {
    flex: 1;
    min-width: 0;
    text-overflow: ellipsis;
    overflow: hidden;
    white-space: nowrap;
  }
  .GamePanel__row {
    display: flex;
    width: 100%;
    align-items: center;
    gap: 10px;
    padding: 0 9px;
    height: 42px;
    line-height: 17px;
    background: transparent;
    border-left: 3px solid transparent;
  }
  .GamePanel__row .GamePanel__path { user-select: none; }
  .GamePanel__row > .Icon { color: #496074; }
  .GamePanel__row:nth-child(even) { background: #20313f; }
  .GamePanel__row:enabled:hover { background: #314c60; }
  .GamePanel__row[aria-pressed=true] {
    background: #194862;
    border-left-color: #62d0ff;
  }
  .GamePanel__row[aria-pressed=true] > .Icon { color: #82ddff; }
  .GamePanel__row:disabled { opacity: .55; cursor: default; }
  .GamePanel__empty {
    flex: 1;
    padding: 18px 0;
    justify-content: center;
    color: #adbfce;
  }
`;
