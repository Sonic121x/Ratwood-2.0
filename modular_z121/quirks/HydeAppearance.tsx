import { matchesName } from '../pinyin';
import { hexToRgba } from 'common/colorpicker';
import { useEffect, useRef, useState } from 'react';
import { useBackend } from '../../tgui/packages/tgui/backend';
import { Window } from '../../tgui/packages/tgui/layouts';
import { HydeColorPicker } from './HydeColorPicker';
import './hyde_appearance.scss';

type Style = 'hair' | 'beard';
type Pitch = 'voicePitch' | 'vocalPitch';
type Action = 'save' | 'reset' | 'finish' | 'lock';
const colorNames = {
  hairColor: '发色',
  beardColor: '胡须颜色',
  eyeColor: '主瞳色',
  secondColor: '副瞳色',
};
type Color = keyof typeof colorNames;
type Draft = {
  hair: number;
  beard: number;
  voice: number;
  hairColor: string;
  beardColor: string;
  eyeColor: string;
  secondColor: string | null;
  voicePitch: number;
  vocalPitch: number;
};
type Catalog = {
  alias: string;
  hair: string[] | null;
  beard: string[] | null;
  eyes: number;
  voices: string[];
  voicePitch: [number, number];
  vocalPitch: [number, number];
  hairColors: string[];
  eyeColors: string[];
};
type Data = {
  editor: string;
  revision: number;
  catalog: Catalog;
  ack: number;
  remaining: number;
  draft: Draft;
  error: string | null;
  hairImage: string | null;
  beardImage: string | null;
};

function Countdown({ remaining }: { remaining: number }) {
  const [seconds, setSeconds] = useState(remaining);
  useEffect(() => {
    const deadline = Date.now() + remaining * 1000;
    setSeconds(remaining);
    const timer = window.setInterval(() => {
      setSeconds(Math.max(0, Math.ceil((deadline - Date.now()) / 1000)));
    }, 500);
    return () => window.clearInterval(timer);
  }, [remaining]);
  return (
    <span id="clock" className={seconds <= 30 ? 'soon' : ''}>
      {String(Math.floor(seconds / 60)).padStart(2, '0')}:
      {String(seconds % 60).padStart(2, '0')}
    </span>
  );
}

// 去掉图标的透明边缘并等比居中。每次调色都从原图取值，避免反复乘色使图样变暗。
function spritePixels(image: HTMLImageElement) {
  const canvas = document.createElement('canvas');
  const w = (canvas.width = image.width);
  const h = (canvas.height = image.height);
  const ctx = canvas.getContext('2d');
  if (!ctx || !w || !h) return null;
  ctx.drawImage(image, 0, 0);
  const pixels = ctx.getImageData(0, 0, w, h).data;
  let left = w,
    top = h,
    right = -1,
    bottom = -1;
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      if (!pixels[(y * w + x) * 4 + 3]) continue;
      left = Math.min(left, x);
      top = Math.min(top, y);
      right = Math.max(right, x);
      bottom = Math.max(bottom, y);
    }
  }
  if (right < 0) return null;
  const size = Math.max(right - left, bottom - top) + 5;
  canvas.width = canvas.height = size;
  ctx.drawImage(
    image,
    Math.floor((size - left - right) / 2),
    Math.floor((size - top - bottom) / 2),
  );
  return ctx.getImageData(0, 0, size, size);
}

function Sprite({
  png,
  color,
  empty,
}: {
  png?: string | null;
  color: string;
  empty: string;
}) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const [source, setSource] = useState<ImageData | null>();
  useEffect(() => {
    if (!png) return;
    const image = new Image();
    image.onerror = () => setSource(null);
    image.onload = () => setSource(spritePixels(image));
    image.src = 'data:image/png;base64,' + png;
    return () => {
      image.onload = null;
      image.onerror = null;
    };
  }, [png]);
  useEffect(() => {
    const ctx = canvas.current?.getContext('2d');
    if (!source || !ctx) return;
    const { r, g, b } = hexToRgba(color);
    const result = ctx.createImageData(source.width, source.height);
    for (let i = 0; i < source.data.length; i += 4) {
      result.data[i] = (source.data[i] * r) / 255;
      result.data[i + 1] = (source.data[i + 1] * g) / 255;
      result.data[i + 2] = (source.data[i + 2] * b) / 255;
      result.data[i + 3] = source.data[i + 3];
    }
    ctx.putImageData(result, 0, 0);
  }, [source, color]);
  if (png === '') return <small>{empty}</small>;
  if (png === null || source === null) return <small>暂无图样</small>;
  if (!source) return <small>读取图样中……</small>;
  return <canvas ref={canvas} width={source.width} height={source.height} />;
}

function Preview({ data, draft }: { data: Data; draft: Draft }) {
  const { catalog } = data;
  const style = (key: Style) => {
    const hair = key === 'hair';
    const name = catalog[key]?.[draft[key]];
    const png =
      data.draft[key] === draft[key]
        ? hair
          ? data.hairImage
          : data.beardImage
        : undefined;
    return (
      <div>
        <div className="frame">
          {name ? (
            <Sprite
              key={png}
              png={png}
              color={hair ? draft.hairColor : draft.beardColor}
              empty={hair ? '无头发' : '无胡须'}
            />
          ) : (
            <small>原身无此特征</small>
          )}
        </div>
        <div className="style-name" title={name}>
          {name || '不可调整'}
        </div>
        <small>{hair ? '发型' : '胡须'}</small>
      </div>
    );
  };
  const eye = (color: string, mirror: boolean) => (
    <div>
      <div className={mirror ? 'eye mirror' : 'eye'}>
        <div className="iris" style={{ backgroundColor: color }} />
      </div>
      <code>{color}</code>
    </div>
  );
  return (
    <div id="preview">
      <div className="box" id="portrait">
        <div className="caption">外观预览</div>
        {(catalog.hair || catalog.beard) && (
          <div className="row pair">
            {style('hair')}
            {style('beard')}
          </div>
        )}
        {!!catalog.eyes && (
          <div id="eyesPreview" className="row pair">
            {eye(draft.eyeColor, true)}
            {eye(draft.secondColor || draft.eyeColor, false)}
          </div>
        )}
        <div id="soundPreview">
          <div>
            嗓音
            <strong id="voiceName">{catalog.voices[draft.voice - 1]}</strong>
          </div>
          <small>
            表情音调 {draft.voicePitch.toFixed(2)}　说话音调{' '}
            {draft.vocalPitch.toFixed(2)}
          </small>
        </div>
      </div>
      <small id="hint">
        锁定前暂用默认外观。下次等待时可重新打开面板，继续编辑已保存的草稿。
      </small>
    </div>
  );
}

function StyleSelect({
  label,
  options,
  value,
  onChange,
}: {
  label: string;
  options: string[];
  value: number;
  onChange: (value: number) => void;
}) {
  const [search, setSearch] = useState('');
  const term = search.trim().toLowerCase();
  const matches = options
    .map((name, id) => ({ name, id }))
    .filter(({ name }) => matchesName(name, term));
  return (
    <div className="line">
      <label>{label}</label>
      <input
        className="search"
        aria-label={'搜索' + label}
        placeholder={'搜索' + label}
        maxLength={40}
        value={search}
        onChange={(e) => setSearch(e.currentTarget.value)}
      />
      <select
        className="grow"
        aria-label={label}
        value={value}
        onChange={(e) => onChange(Number(e.currentTarget.value))}
      >
        {!matches.some((item) => item.id === value) && (
          <option value={value}>当前 · {options[value]}</option>
        )}
        {!matches.length && <option disabled>未找到匹配样式</option>}
        {matches.map(({ name, id }) => (
          <option key={id} value={id}>
            {name}
          </option>
        ))}
      </select>
    </div>
  );
}

function PitchInput({
  label,
  value,
  range,
  onChange,
}: {
  label: string;
  value: number;
  range: [number, number];
  onChange: (value: number) => void;
}) {
  const [min, max] = range;
  const [input, setInput] = useState<string | null>(null);
  const valid =
    input === null ||
    (input !== '' && Number(input) >= min && Number(input) <= max);
  const props = { min, max, step: 0.01, title: '范围 ' + min + ' 至 ' + max };
  return (
    <>
      <div className="line">
        <label>{label}</label>
        <input
          className="grow"
          type="range"
          aria-label={label}
          {...props}
          value={value}
          onChange={(e) => onChange(e.currentTarget.valueAsNumber)}
        />
        <input
          aria-label={label + '数值'}
          type="number"
          {...props}
          value={input ?? value.toFixed(2)}
          onChange={(e) => {
            const { value, valueAsNumber } = e.currentTarget;
            setInput(value);
            if (valueAsNumber >= min && valueAsNumber <= max)
              onChange(Number(valueAsNumber.toFixed(2)));
          }}
          onBlur={() => setInput(null)}
          onKeyDown={(e) => {
            if (e.key === 'Enter') e.currentTarget.blur();
          }}
        />
      </div>
      {!valid && (
        <small className="warning">
          允许范围为 {min} 至 {max}，已保留上次有效值。
        </small>
      )}
    </>
  );
}

function Editor({ data }: { data: Data }) {
  const { act } = useBackend<Data>();
  const { catalog } = data;
  const [draft, setDraft] = useState(data.draft);
  const [editing, setEditing] = useState<Color | null>(null);
  const [previewColor, setPreviewColor] = useState<string | null>(null);
  const [question, setQuestion] = useState<'lock' | 'reset' | null>(null);
  const [pending, setPending] = useState<Action | null>(null);
  const [failed, setFailed] = useState(false);
  const sequence = useRef(data.ack);
  const timer = useRef<number | undefined>(undefined);
  const timeout = useRef<number | undefined>(undefined);
  const busy = pending && pending !== 'save';

  useEffect(
    () => () => {
      window.clearTimeout(timer.current);
      window.clearTimeout(timeout.current);
    },
    [],
  );

  useEffect(() => {
    if (data.ack !== sequence.current) return;
    window.clearTimeout(timeout.current);
    setPending(null);
    setFailed(false);
    if (data.error || pending === 'reset') {
      setDraft(data.draft);
      setPreviewColor(null);
      setQuestion(null);
      setEditing(null);
    }
  }, [data.ack]);

  // 选色、音调在本地预览。连续编辑只发最后的完整快照，旧回执不覆盖尚未提交的输入。
  function submit(action: Action, snapshot = draft) {
    const request = ++sequence.current;
    window.clearTimeout(timer.current);
    window.clearTimeout(timeout.current);
    setFailed(false);
    setPending(action);
    const send = () => {
      act(action, {
        ...snapshot,
        secondColor: snapshot.secondColor ?? 'off',
        editor: data.editor,
        revision: data.revision,
        request,
      });
      timeout.current = window.setTimeout(() => {
        setFailed(true);
        if (action === 'save') setPending(null);
      }, 8000);
    };
    if (action === 'save') timer.current = window.setTimeout(send, 180);
    else send();
  }
  function change(patch: Partial<Draft>) {
    const next = { ...draft, ...patch };
    setPreviewColor(null);
    setDraft(next);
    submit('save', next);
  }
  function closePicker() {
    setPreviewColor(null);
    setEditing(null);
  }
  function colorButton(field: Color) {
    const color = draft[field] || draft.eyeColor;
    return (
      <button
        className="color grow"
        disabled={!draft[field]}
        aria-label={'调整' + colorNames[field]}
        onClick={() => setEditing(field)}
      >
        <i className="sample" style={{ backgroundColor: color }} />
        <code>{color.toUpperCase()}</code>
      </button>
    );
  }
  function styleRows(style: Style, field: Color) {
    const options = catalog[style];
    if (!options) return null;
    return (
      <div>
        <StyleSelect
          options={options}
          label={style === 'hair' ? '发型' : '胡须'}
          value={draft[style]}
          onChange={(id) => change({ [style]: id })}
        />
        <div className="line">
          <label>{colorNames[field]}</label>
          {colorButton(field)}
        </div>
      </div>
    );
  }
  function pitch(field: Pitch, label: string) {
    return (
      <PitchInput
        label={label}
        value={draft[field]}
        range={catalog[field]}
        onChange={(value) => change({ [field]: value })}
      />
    );
  }
  const locking = question === 'lock';

  return (
    <div
      className="HydeAppearance"
      onKeyDown={(event) => {
        if (event.key !== 'Escape') return;
        if (question) setQuestion(null);
        else if (editing) closePicker();
        else return;
        event.preventDefault();
        event.stopPropagation();
      }}
    >
      <header>
        <div className="moon" aria-hidden="true" />
        <div className="grow">
          <strong id="identity" title={catalog.alias}>
            {catalog.alias}
          </strong>
          <small>副人格　·　外观尚未锁定</small>
        </div>
        <div className="right">
          <div>
            <small>剩余编辑时间</small>
            <Countdown remaining={data.remaining} />
          </div>
          <small role="status">
            {previewColor
              ? '正在预览颜色'
              : failed
                ? '保存未确认'
                : pending
                  ? '正在保存……'
                  : data.error
                    ? '已恢复上次草稿'
                    : '草稿已保存'}
          </small>
        </div>
      </header>
      <div id="workspace" inert={!!question || !!busy}>
        <Preview
          data={data}
          draft={
            editing && previewColor
              ? { ...draft, [editing]: previewColor }
              : draft
          }
        />
        <div id="editor">
          {editing ? (
            <HydeColorPicker
              key={editing}
              title={'调整' + colorNames[editing]}
              color={previewColor || draft[editing] || draft.eyeColor}
              presets={
                editing === 'eyeColor' || editing === 'secondColor'
                  ? catalog.eyeColors
                  : catalog.hairColors
              }
              hairColor={
                editing === 'beardColor' && catalog.hair
                  ? draft.hairColor
                  : undefined
              }
              onPreview={setPreviewColor}
              onSave={(color) => change({ [editing]: color })}
              onBack={closePicker}
            />
          ) : (
            <div id="settings">
              {(catalog.hair || catalog.beard) && (
                <div className="box">
                  <div className="caption">发型与胡须</div>
                  {styleRows('hair', 'hairColor')}
                  {styleRows('beard', 'beardColor')}
                </div>
              )}
              {!!catalog.eyes && (
                <div className="box">
                  <div className="caption">
                    双眼
                    <label className="toggle row">
                      <input
                        type="checkbox"
                        checked={!!draft.secondColor}
                        onChange={(event) =>
                          change({
                            secondColor: event.currentTarget.checked
                              ? draft.eyeColor
                              : null,
                          })
                        }
                      />
                      启用异色瞳
                    </label>
                  </div>
                  <div className="line pair">
                    <div>
                      <small>主瞳色</small>
                      {colorButton('eyeColor')}
                    </div>
                    <div>
                      <small>
                        {draft.secondColor ? '副瞳色' : '副瞳色 · 同主瞳色'}
                      </small>
                      {colorButton('secondColor')}
                    </div>
                  </div>
                </div>
              )}
              <div className="box">
                <div className="caption">声音</div>
                <div className="line">
                  <label htmlFor="voice">嗓音描述</label>
                  <select
                    className="grow"
                    id="voice"
                    value={draft.voice}
                    onChange={(event) =>
                      change({ voice: Number(event.currentTarget.value) })
                    }
                  >
                    {catalog.voices.map((name, index) => (
                      <option key={index} value={index + 1}>
                        {name}
                      </option>
                    ))}
                  </select>
                </div>
                {pitch('voicePitch', '表情音调')}
                {pitch('vocalPitch', '说话音调')}
              </div>
            </div>
          )}
          {data.error && !pending && (
            <div id="feedback" className="warning" role="alert">
              {data.error}
            </div>
          )}
          {failed && !busy && (
            <button onClick={() => submit('save')}>
              未收到回执，点击重新保存草稿
            </button>
          )}
        </div>
      </div>
      <footer inert={!!question || !!busy}>
        <button className="quiet" onClick={() => setQuestion('reset')}>
          恢复默认
        </button>
        <div className="grow" />
        <button onClick={() => submit('finish')}>暂存并关闭</button>
        <button className="primary spaced" onClick={() => setQuestion('lock')}>
          确认并锁定外观
        </button>
      </footer>
      {question && (
        <div className="veil">
          <div
            className="box"
            id="question"
            role="dialog"
            aria-modal="true"
            aria-labelledby="questionTitle"
          >
            <strong id="questionTitle">
              {locking ? '确定要锁定这副模样吗？' : '恢复默认外观吗？'}
            </strong>
            <p>
              {locking
                ? '下次掌控人形时生效。本回合与同一原主再次配对时会沿用这副外观，锁定后无法修改。'
                : '当前草稿中的发型、颜色、双眼和声音设置都会恢复默认。化名保持不变。'}
            </p>
            <div className="right">
              <button autoFocus onClick={() => setQuestion(null)}>
                取消
              </button>
              <button
                className="primary spaced"
                onClick={() => {
                  setQuestion(null);
                  submit(question);
                }}
              >
                {locking ? '确认锁定' : '恢复默认'}
              </button>
            </div>
          </div>
        </div>
      )}
      {busy && (
        <div className="veil">
          {failed
            ? '未收到回执，请关闭窗口并重新打开「塑造另一个我」核对外观。'
            : '正在保存外观……'}
        </div>
      )}
    </div>
  );
}

export function HydeAppearance() {
  const { data } = useBackend<Data>();
  return (
    <Window
      width={820}
      height={620}
      fitWorkArea
      theme="azure_purple"
      title="化身博士 · 塑造另一个我"
    >
      <Window.Content fitted>
        {data.catalog && data.draft && <Editor key={data.editor} data={data} />}
      </Window.Content>
    </Window>
  );
}
