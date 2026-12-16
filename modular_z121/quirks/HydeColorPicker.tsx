import { hexToHsva, type HsvaColor, hsvaToHex } from 'common/colorpicker';
import { type KeyboardEvent, type PointerEvent, useRef, useState } from 'react';
import { clamp } from 'tgui-core/math';

type Props = {
  title: string;
  color: string;
  presets: string[];
  hairColor?: string;
  onPreview: (color: string) => void;
  onSave: (color: string) => void;
  onBack: () => void;
};

const extras = [
  '#14131b',
  '#575461',
  '#d5d3cf',
  '#fff9ee',
  '#821d26',
  '#cd754d',
  '#dbb66d',
  '#4a886a',
  '#4287bc',
  '#926ba7',
];
const validHex = /^#?[0-9a-f]{6}$/i;

export function HydeColorPicker(props: Props) {
  const { title, color, presets, hairColor, onPreview, onSave, onBack } = props;
  const [original] = useState(color);
  const [input, setInput] = useState(color.toUpperCase());
  const [hsv, setHsv] = useState(() => hexToHsva(color));
  const dragged = useRef<string | null>(null);
  const valid = validHex.test(input.trim());

  function choose(value: string) {
    setInput(value);
    const raw = value.trim();
    if (!validHex.test(raw)) return;
    const hex = '#' + raw.slice(-6).toLowerCase();
    const next = hexToHsva(hex);
    // 灰阶本身没有色相，保留刚才选择的色相以便继续调色。
    setHsv(next.s ? next : { ...next, h: hsv.h });
    onSave(hex);
  }

  function paint(next: HsvaColor, preview: boolean) {
    const hex = hsvaToHex(next);
    setHsv(next);
    setInput(hex.toUpperCase());
    if (preview) {
      dragged.current = hex;
      onPreview(hex);
    } else {
      onSave(hex);
    }
  }

  function drag(event: PointerEvent<HTMLDivElement>) {
    const target = event.currentTarget;
    if (!target.hasPointerCapture(event.pointerId)) return;
    const { left, top, width, height } = target.getBoundingClientRect();
    if (!width || !height) return;
    const x = clamp((event.clientX - left) / width, 0, 1);
    const y = clamp((event.clientY - top) / height, 0, 1);
    const next =
      target.id === 'hue'
        ? { ...hsv, h: y * 360 }
        : { ...hsv, s: x * 100, v: (1 - y) * 100 };
    paint(next, true);
  }

  // 指针离开色盘时仍能继续拖动，松开或失焦后只提交一次。
  function endDrag() {
    if (!dragged.current) return;
    const hex = dragged.current;
    dragged.current = null;
    onSave(hex);
  }

  function nudge(event: KeyboardEvent<HTMLDivElement>) {
    const { key } = event;
    const dx = key === 'ArrowRight' ? 1 : key === 'ArrowLeft' ? -1 : 0;
    const dy = key === 'ArrowDown' ? 1 : key === 'ArrowUp' ? -1 : 0;
    if (!dx && !dy) return;
    event.preventDefault();
    if (event.currentTarget.id === 'hue') {
      paint({ ...hsv, h: clamp(hsv.h + dx + dy, 0, 360) }, false);
    } else {
      paint(
        {
          ...hsv,
          s: clamp(hsv.s + dx, 0, 100),
          v: clamp(hsv.v - dy, 0, 100),
        },
        false,
      );
    }
  }

  const controls = {
    tabIndex: 0,
    onKeyDown: nudge,
    onPointerDown(event: PointerEvent<HTMLDivElement>) {
      if (event.button !== 0 || !event.isPrimary) return;
      event.preventDefault();
      event.currentTarget.focus();
      event.currentTarget.setPointerCapture(event.pointerId);
      drag(event);
    },
    onPointerMove: drag,
    onPointerUp: endDrag,
    onPointerCancel: endDrag,
    onLostPointerCapture: endDrag,
    onBlur: endDrag,
  };

  function swatches(id: string, palette: string[]) {
    return (
      <div id={id} className="swatches">
        {palette.map((hex) => (
          <button
            type="button"
            key={hex}
            title={hex.toUpperCase()}
            aria-label={`采用颜色 ${hex}`}
            style={{ backgroundColor: hex }}
            onClick={() => choose(hex.toUpperCase())}
          />
        ))}
      </div>
    );
  }

  return (
    <div id="picker" className="box">
      <div className="caption">
        <span id="colorTitle">{title}</span>
        <button type="button" id="back" onClick={onBack}>
          完成调色
        </button>
      </div>
      <div className="spectrum">
        <div
          id="sv"
          title="横向调整饱和度，纵向调整明度"
          role="slider"
          aria-label="饱和度与明度"
          aria-valuenow={Math.round(hsv.s)}
          aria-valuetext={`饱和度 ${Math.round(hsv.s)}%，明度 ${Math.round(hsv.v)}%`}
          style={{ backgroundColor: `hsl(${hsv.h}, 100%, 50%)` }}
          {...controls}
        >
          <i style={{ left: `${hsv.s}%`, top: `${100 - hsv.v}%` }} />
        </div>
        <div
          id="hue"
          title="调整色相"
          role="slider"
          aria-label="色相"
          aria-orientation="vertical"
          aria-valuemax={360}
          aria-valuenow={Math.round(hsv.h)}
          {...controls}
        >
          <i style={{ top: `${hsv.h / 3.6}%` }} />
        </div>
      </div>
      <div className="row">
        <div className="comparison grow">
          <small>打开时</small>
          <span
            className="compare"
            id="before"
            title={original.toUpperCase()}
            style={{ backgroundColor: original }}
          />
        </div>
        <div className="comparison grow">
          <small>当前颜色</small>
          <span
            className="compare"
            id="after"
            title={color.toUpperCase()}
            style={{ backgroundColor: color }}
          />
        </div>
        <div>
          <label htmlFor="hex">
            <small>颜色代码</small>
          </label>
          <br />
          <input
            id="hex"
            spellCheck={false}
            maxLength={16}
            placeholder="#D5D3CF"
            aria-invalid={!valid}
            aria-describedby="hexHint"
            value={input}
            onChange={(event) => choose(event.currentTarget.value)}
            onKeyDown={(event) => {
              if (
                event.key === 'Enter' &&
                valid &&
                !event.nativeEvent.isComposing
              ) {
                event.preventDefault();
                onBack();
              }
            }}
          />
        </div>
      </div>
      <div className="line">
        <button
          type="button"
          id="revert"
          onClick={() => choose(original.toUpperCase())}
        >
          恢复原色
        </button>
        {hairColor && (
          <button
            type="button"
            id="match"
            className="spaced"
            onClick={() => choose(hairColor.toUpperCase())}
          >
            采用发色
          </button>
        )}
      </div>
      <div className="line">
        <small id="presetName">
          {title.includes('瞳') ? '常用瞳色' : '常用发色'}
        </small>
      </div>
      {swatches('presets', presets ?? [])}
      <small>补充色板</small>
      {swatches('extras', extras)}
      <small id="hexHint" className={valid ? '' : 'warning'} aria-live="polite">
        {valid
          ? '可输入六位十六进制颜色，如 #821D26。'
          : '颜色代码需要六位十六进制数字，已保留上次有效颜色。'}
      </small>
    </div>
  );
}
