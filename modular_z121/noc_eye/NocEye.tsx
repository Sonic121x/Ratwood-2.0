import { matchesName } from '../pinyin';
import { useState } from 'react';
import { Icon } from 'tgui-core/components';

import { useBackend } from '../../tgui/packages/tgui/backend';
import { Window } from '../../tgui/packages/tgui/layouts';
import './noc_eye.scss';

type Recipe = {
  id: string;
  name: string;
  school: string;
  tier: number;
  count: number;
  cost: { material: string; name: string; need: number }[];
};

type Manuscript = {
  points: number;
  level: number;
  thresholds: number[];
  samples: {
    source: string;
    label: string;
    material: string;
    name: string;
    count: number;
    gain: number;
  }[];
  recipes: Recipe[];
  stock: Record<string, number>;
  ready: Record<string, number>;
  notes: string[];
  chants: {
    spell: string;
    title: string;
    original: string;
    custom: string | null;
  }[];
};

const chapters: Record<string, string> = {
  观测手记: 'book-open',
  附魔学: 'wand-magic-sparkles',
  咒文学: 'scroll',
  奇物学: 'gem',
  我的咒句: 'feather-pointed',
};
const phases = [
  '月相未显',
  '第一重月相',
  '第二重月相',
  '第三重月相',
  '第四重月相',
];
const numerals = ['Ⅰ', 'Ⅱ', 'Ⅲ', 'Ⅳ'];
const filters = ['全部', '已解锁', '可制作'] as const;

export function NocEye() {
  const { data } = useBackend<Manuscript>();
  const [chapter, select] = useState('观测手记');

  return (
    <Window width={840} height={620} fitWorkArea theme="parchment">
      <Window.Content fitted>
        <div className="NocEye">
          <MoonProgress />
          <nav aria-label="手稿章节">
            {Object.entries(chapters).map(([name, icon]) => {
              const locked = name === '我的咒句' && !data.level;
              return (
                <button
                  key={name}
                  aria-pressed={chapter === name}
                  disabled={locked}
                  title={locked ? '第一重月相解锁' : undefined}
                  onClick={() => select(name)}
                >
                  <Icon name={locked ? 'lock' : icon} />
                  {name}
                </button>
              );
            })}
          </nav>
          {chapter === '观测手记' ? (
            <Journal />
          ) : chapter === '我的咒句' ? (
            <Chants />
          ) : (
            <Catalog key={chapter} school={chapter} />
          )}
        </div>
      </Window.Content>
    </Window>
  );
}

function MoonProgress() {
  const { data } = useBackend<Manuscript>();
  const { points, thresholds, level } = data;
  const next = thresholds[level];
  const start = thresholds[level - 1] ?? 0;
  const fraction = next ? (points - start) / (next - start) : 0;

  return (
    <header>
      <div className="noc-emblem" aria-hidden="true" />
      <div className="noc-title">
        <h1>诺克之眼</h1>
        <div>{phases[level]}</div>
      </div>
      <div className="noc-research">
        <div className="noc-total">
          <span>
            三科研究点 <strong>{points}</strong>
            {next && ` / ${next}`}
          </span>
          <span>
            {next
              ? `距${phases[level + 1]}还差 ${next - points} 点`
              : '四重月相已圆满'}
          </span>
        </div>
        <div className="noc-track" aria-label="三科共同突破所需研究点">
          <div
            className="noc-progress"
            style={{
              width: `${((level + fraction) / thresholds.length) * 100}%`,
            }}
          />
          {[0, ...thresholds].map((value, i) => (
            <div
              key={value}
              className="noc-phase"
              data-phase={i}
              data-reached={i <= level}
            >
              <span className="noc-moon" />
              {value}
            </div>
          ))}
        </div>
      </div>
    </header>
  );
}

const sampleIcons: Record<string, string> = {
  infernal: 'fire',
  fae: 'leaf',
  elemental: 'gem',
  melded: 'atom',
};

function Journal() {
  const { data, act } = useBackend<Manuscript>();
  const { samples, notes, thresholds, level } = data;
  const complete = level === thresholds.length;

  return (
    <div className="noc-pages">
      <section>
        <h2>
          <Icon name="flask" />
          手中样本
        </h2>
        <div className="noc-scroll">
          {samples.map(({ source, material, name, count, gain, label }) => {
            const kind = material.split('/').at(-2) ?? '';
            return (
              <div className="noc-row noc-sample" key={source + material}>
                <span className="noc-seal" data-kind={kind}>
                  <Icon name={sampleIcons[kind] || 'star'} />
                </span>
                <div className="noc-grow">
                  <strong>{name}</strong>{' '}
                  <span className="noc-count">×{count}</span>
                  <div className="noc-sub">{label}</div>
                </div>
                <span className="noc-gain">+{gain} 点</span>
                <button
                  className="noc-action"
                  onClick={() => act('study', { source, material })}
                >
                  投入一份
                </button>
              </div>
            );
          })}
          {!samples.length && (
            <div className="noc-empty">
              <Icon name={complete ? 'moon' : 'hand-sparkles'} />
              <strong>
                {complete ? '四重月相已圆满' : '手中没有可研读的样本'}
              </strong>
              {complete
                ? '三科配方已全部解锁，可翻阅各科手稿制作。'
                : '任一只手拿起样本，或拿起装有样本的容器。'}
            </div>
          )}
        </div>
        {!complete && (
          <table className="noc-yields">
            <caption>每份样本所得研究点</caption>
            <thead>
              <tr>
                <th>样本阶位</th>
                <th>一阶</th>
                <th>二阶</th>
                <th>三阶</th>
                <th>四阶</th>
              </tr>
            </thead>
            <tbody>
              <tr>
                <td>炼狱、仙灵、元素</td>
                <td>1</td>
                <td>2</td>
                <td>3</td>
                <td>4</td>
              </tr>
              <tr>
                <td>融合材料</td>
                <td>4</td>
                <td>8</td>
                <td>12</td>
                <td>16</td>
              </tr>
            </tbody>
          </table>
        )}
      </section>
      <section>
        <h2>
          <Icon name="feather-pointed" />
          阵上批注
        </h2>
        <div className="noc-scroll">
          {notes.length ? (
            <ol className="noc-notes">
              {notes.map((note, i) => (
                <li key={i}>{note}</li>
              ))}
            </ol>
          ) : (
            <div className="noc-empty">
              <Icon name="book-open" />
              <strong>眼纹初成，手稿尚空</strong>
              投入样本后，研读所得将记在这里。
              <br />
              三科随月相一同突破，第一重解锁咒句改写。
            </div>
          )}
        </div>
      </section>
    </div>
  );
}

function Search({
  placeholder,
  value,
  onChange,
}: {
  placeholder: string;
  value: string;
  onChange: (value: string) => void;
}) {
  return (
    <label className="noc-search">
      <Icon name="magnifying-glass" />
      <input
        type="search"
        aria-label={placeholder}
        placeholder={placeholder}
        value={value}
        onChange={(event) => onChange(event.currentTarget.value)}
      />
    </label>
  );
}

function Catalog({ school }: { school: string }) {
  const { data } = useBackend<Manuscript>();
  const [query, search] = useState('');
  const [filter, setFilter] = useState<(typeof filters)[number]>('全部');
  const [selected, select] = useState<string>();
  const term = query.trim().toLowerCase();
  const results = data.recipes.filter(
    (recipe) =>
      recipe.school === school &&
      (!term ||
        matchesName(recipe.name, term) ||
        recipe.cost.some((item) => matchesName(item.name, term))),
  );
  const groups = {
    全部: results,
    已解锁: results.filter((recipe) => recipe.tier <= data.level),
    可制作: results.filter((recipe) => data.ready[recipe.id]),
  };
  const recipes = groups[filter];
  const current = selected
    ? recipes.find((recipe) => recipe.id === selected)
    : recipes[0];

  return (
    <div className="noc-pages noc-catalog">
      <section>
        <Search
          placeholder="搜索配方或材料"
          value={query}
          onChange={(text) => {
            search(text);
            select(undefined);
          }}
        />
        <div className="noc-filters">
          {filters.map((name) => (
            <button
              key={name}
              aria-pressed={filter === name}
              onClick={() => {
                setFilter(name);
                select(undefined);
              }}
            >
              {name} {groups[name].length}
            </button>
          ))}
        </div>
        <div className="noc-scroll" key={filter + query}>
          {recipes.map((recipe) => (
            <button
              className="noc-row noc-recipe"
              key={recipe.id}
              aria-pressed={recipe === current}
              onClick={() => select(recipe.id)}
            >
              <span className="noc-tier">{numerals[recipe.tier - 1]}</span>
              <span className="noc-grow">{recipe.name}</span>
              {recipe.tier > data.level ? (
                <span className="noc-sub">
                  <Icon name="lock" /> 未解锁
                </span>
              ) : data.ready[recipe.id] ? (
                <span className="noc-good">可制作</span>
              ) : (
                <span className="noc-lack">缺材料</span>
              )}
            </button>
          ))}
          {!recipes.length && (
            <div className="noc-empty">
              {results.length ? '当前筛选下没有配方。' : '没有找到相符的配方。'}
              <button
                className="noc-action"
                onClick={() => {
                  search('');
                  setFilter('全部');
                  select(undefined);
                }}
              >
                查看全部配方
              </button>
            </div>
          )}
        </div>
      </section>
      <section>
        {current ? (
          <RecipeDetail
            key={current.id}
            recipe={current}
            onCraft={() => select(current.id)}
          />
        ) : (
          <div className="noc-empty">
            <Icon name={chapters[school]} />
            选择配方，查看阵心所需材料。
          </div>
        )}
      </section>
    </div>
  );
}

function RecipeDetail({
  recipe,
  onCraft,
}: {
  recipe: Recipe;
  onCraft: () => void;
}) {
  const { data, act } = useBackend<Manuscript>();
  const { id, name, tier, cost, count } = recipe;
  const ready = data.ready[id];
  const locked = tier > data.level;

  return (
    <>
      <div className="noc-scroll">
        <div className="noc-product" data-compact={cost.length > 4}>
          <Icon name={chapters[recipe.school]} />
          <h2>{name}</h2>
          {phases[tier]} · 每次产出 ×{count}
        </div>
        <div className="noc-row noc-sub">
          <span className="noc-grow">阵心材料</span>
          已有 / 所需
        </div>
        {cost.map((item) => {
          const have = data.stock[item.material] ?? 0;
          const missing = have < item.need;
          return (
            <div className="noc-row noc-material" key={item.material}>
              <span className="noc-grow">{item.name}</span>
              <span className={missing ? 'noc-lack' : 'noc-good'}>
                <Icon name={missing ? 'circle-minus' : 'circle-check'} /> {have}{' '}
                / {item.need}
              </span>
            </div>
          );
        })}
      </div>
      <div className="noc-hint">
        将所需材料作为散件放在阵心。
        {cost.some((item) => item.material === '/obj/item/paper/scroll') &&
          '卷轴须空白，且未盖章、未封缄。'}
      </div>
      <button
        className="noc-action"
        disabled={!ready}
        onClick={() => {
          // Keep the target pinned if crafting removes it from the ready list.
          onCraft();
          act('craft', { id });
        }}
      >
        <Icon name={locked ? 'lock' : 'wand-sparkles'} />
        {locked
          ? `${phases[tier]}解锁`
          : ready
            ? `制作 ×${count}`
            : '阵心材料不足'}
      </button>
    </>
  );
}

function Chants() {
  const { data, act } = useBackend<Manuscript>();
  const [query, search] = useState('');
  const term = query.trim().toLowerCase();
  const lines = data.chants.filter(({ title, original, custom }) =>
    matchesName(title, term) || [original, custom].some((text) =>
      text?.toLowerCase().includes(term),
    ),
  );

  return (
    <section className="noc-chants">
      <div className="noc-row">
        <Search placeholder="搜索法术或咒句" value={query} onChange={search} />
        <span className="noc-sub">每句最多四十字，仅影响自己的吟唱。</span>
      </div>
      <div className="noc-scroll" key={query}>
        {lines.map(({ spell, title, original, custom }) => (
          <div className="noc-row noc-verse" key={spell + original}>
            <div className="noc-grow">
              <h3>{title}</h3>
              <div>
                <span className="noc-sub">原句　</span>
                {original}
              </div>
              {custom && (
                <div>
                  <span className="noc-good">亲笔　</span>
                  {custom}
                </div>
              )}
            </div>
            <button
              className="noc-action"
              onClick={() => act('chant', { spell, original })}
            >
              <Icon name="pen-nib" />
              改写
            </button>
            <button
              className="noc-restore"
              disabled={!custom}
              onClick={() => act('restore', { spell, original })}
            >
              恢复原句
            </button>
          </div>
        ))}
        {!lines.length && (
          <div className="noc-empty">
            <Icon name="feather-pointed" />
            {data.chants.length
              ? '没有找到相符的咒句。'
              : '你已学的奥术中尚无可改写的口头咒句。'}
          </div>
        )}
      </div>
    </section>
  );
}
