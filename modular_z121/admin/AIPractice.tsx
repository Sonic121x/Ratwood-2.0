import { matchesPinyin } from '../pinyin';
import { type KeyboardEvent, useEffect, useState } from 'react';
import {
	Autofocus,
	Box,
	Button,
	Input,
	LabeledList,
	NumberInput,
	Section,
	Stack,
	Tabs,
} from 'tgui-core/components';
import { isEscape, KEY } from 'tgui-core/keys';
import { useBackend } from '../../tgui/packages/tgui/backend';
import { Window } from '../../tgui/packages/tgui/layouts';

type Catalog = Record<string, string>;
type Data = {
	target?: string;
	source?: string;
	self: boolean;
	active: boolean;
	remaining?: number;
	notice?: string;
	species: string;
	speciesList: Catalog;
	statNames: Catalog;
	stats: Record<string, number>;
	skillList: { id: string; name: string; group: string }[];
	skills: Record<string, number>;
	traitList: { id: string; name: string; symbol: string; desc: string }[];
	traits: string[];
	equipment: Catalog;
	slots: Catalog;
	labels: Catalog;
	search: { page: number; query: string; items: Catalog; more: boolean };
	recap?: string[];
};

function Level(props: { id: string; stat?: boolean }) {
	const { data, act } = useBackend<Data>();
	const { stat, id } = props;
	const value = stat ? data.stats[id] : data.skills[id] || 0;
	const min = stat ? 1 : 0;
	const max = stat ? 20 : 6;
	const change = (n: number) =>
		act(stat ? 'stat' : 'skill', { id, value: n });
	if (data.active) return <Box bold>{value}</Box>;
	return (
		<>
			<Button
				icon="minus"
				disabled={value <= min}
				onClick={() => change(value - 1)}
			/>
			<NumberInput
				width="4em"
				minValue={min}
				maxValue={max}
				step={1}
				value={value}
				onChange={change}
			/>
			<Button
				icon="plus"
				disabled={value >= max}
				onClick={() => change(value + 1)}
			/>
		</>
	);
}

type ChallengePrompt = {
	title: string;
	message: string;
	buttons: [string, string];
};

function ChallengeConfirm({ title, message, buttons }: ChallengePrompt) {
	const { act } = useBackend<ChallengePrompt>();
	const [selected, setSelected] = useState(0);
	const handleKeyDown = (event: KeyboardEvent<HTMLDivElement>) => {
		const { key } = event;
		if (isEscape(key)) {
			act('cancel');
		} else if (key === KEY.Enter || key === KEY.Space) {
			act('choose', { choice: buttons[selected] });
		} else if (key === KEY.Left || key === KEY.Right || key === KEY.Tab) {
			setSelected((index) => 1 - index);
		} else {
			return;
		}
		event.preventDefault();
	};

	return (
		<Window title={title} width={560} height={280} fitWorkArea>
			<Window.Content onKeyDown={handleKeyDown}>
				<Stack fill vertical>
					<Stack.Item grow minHeight={0}>
						<Section fill scrollable>
							<Box
								m={1}
								style={{
									whiteSpace: 'pre-wrap',
									overflowWrap: 'anywhere',
								}}
							>
								{message}
							</Box>
						</Section>
					</Stack.Item>
					<Stack.Item shrink={0}>
						<Autofocus />
						<Stack reverse>
							{buttons.map((choice, index) => (
								<Stack.Item grow key={choice}>
									<Button
										fluid
										py={1}
										textAlign="center"
										selected={selected === index}
										onClick={() =>
											act('choose', { choice })
										}
									>
										{choice}
									</Button>
								</Stack.Item>
							))}
						</Stack>
					</Stack.Item>
				</Stack>
			</Window.Content>
		</Window>
	);
}

export function AIPractice() {
	const { data, act } = useBackend<Data | ChallengePrompt>();
	const [tab, setTab] = useState('装备');
	if ('buttons' in data) {
		return <ChallengeConfirm {...data} />;
	}
	const busy = !!data.active;
	return (
		<Window title="AI对练" width={900} height={680} fitWorkArea>
			<Window.Content>
				<Stack fill vertical>
					<Stack.Item>
						<Section
							title={
								busy
									? data.remaining
										? '准备开战 · ' + data.remaining + ' 秒'
										: '对练中'
									: '挑战目标'
							}
							buttons={
								<>
									<Button
										icon="user"
										disabled={busy || !data.self}
										onClick={() => act('self')}
									>
										我自己
									</Button>
									<Button
										icon="crosshairs"
										disabled={busy}
										onClick={() => act('target')}
									>
										指定角色
									</Button>
									{busy ? (
										<Button
											color="bad"
											icon="stop"
											onClick={() => act('stop')}
										>
											停止并回收
										</Button>
									) : (
										<Button
											color="good"
											icon="play"
											disabled={!data.target}
											onClick={() => act('start')}
										>
											{data.recap
												? '再次挑战'
												: '生成并挑战'}
										</Button>
									)}
								</>
							}
						>
							<Box bold>
								{data.target ||
									'请指定一名清醒的玩家或人形 NPC'}
							</Box>
							<Box color="bad" mt={0.5}>
								实战会造成伤亡与装备损耗。三秒后开战，关闭面板不会停止对练。
							</Box>
							{!!data.notice && (
								<Box color="average" mt={0.5}>
									{data.notice}
								</Box>
							)}
						</Section>
					</Stack.Item>
					<Stack.Item grow>
						<Stack fill>
							<Stack.Item width="19em">
								<Section fill scrollable title="对练副本">
									<Button
										icon="copy"
										disabled={busy}
										onClick={() => act('copy')}
										tooltip="复制种族、属性、基础技能、常驻特性及各槽装备类型"
									>
										复制角色
									</Button>
									<Button.Confirm
										icon="undo"
										disabled={busy}
										confirmContent="确认重置？"
										onClick={() => act('reset')}
									>
										重置配置
									</Button.Confirm>
									<Box my={1} color="label">
										{data.source
											? '复制自 ' + data.source
											: '手动配置'}
									</Box>
									<Button
										fluid
										icon="users"
										selected={tab === '种族'}
										onClick={() => setTab('种族')}
									>
										{data.speciesList[data.species]}
									</Button>
									<Box mt={1.5} mb={0.5} bold>
										开场属性
									</Box>
									<LabeledList>
										{Object.entries(data.statNames).map(
											([id, name]) => (
												<LabeledList.Item
													key={id}
													label={name}
												>
													<Level id={id} stat />
												</LabeledList.Item>
											),
										)}
									</LabeledList>
									<Box my={1} color="label">
										属性为穿戴后的数值。技能按基础等级设置，种族和装备自带特性会自动生效。
									</Box>
									<Box bold mb={0.5}>
										双手配置
									</Box>
									{['-1', '-2'].map((id) => (
										<Box key={id} mb={0.5}>
											{data.slots[id]}　
											{data.labels[id] || '空手'}
										</Box>
									))}
									<Box color="label" mt={1}>
										额外特性 {data.traits.length} 项 · 装备{' '}
										{Object.keys(data.equipment).length} 件
									</Box>
								</Section>
							</Stack.Item>
							<Stack.Item grow>
								<Stack vertical fill>
									<Stack.Item>
										<Tabs>
											{[
												'装备',
												'技能',
												'特性',
												'种族',
												'对练复盘',
											].map((name) => (
												<Tabs.Tab
													key={name}
													selected={tab === name}
													onClick={() => setTab(name)}
												>
													{name}
												</Tabs.Tab>
											))}
										</Tabs>
									</Stack.Item>
									<Stack.Item grow>
										{tab === '装备' ? (
											<Equipment />
										) : tab === '对练复盘' ? (
											<Section
												fill
												scrollable
												title="最近一场 · 副本视角"
											>
												{data.recap?.map(
													(line, index) => (
														<Box
															key={index}
															mb={1}
															bold={!index}
														>
															{line}
														</Box>
													),
												) || '还没有已结束的对练。'}
											</Section>
										) : (
											<CatalogEditor
												key={tab}
												tab={tab}
											/>
										)}
									</Stack.Item>
								</Stack>
							</Stack.Item>
						</Stack>
					</Stack.Item>
				</Stack>
			</Window.Content>
		</Window>
	);
}

function CatalogEditor({ tab }: { tab: string }) {
	const { data, act } = useBackend<Data>();
	const [query, setQuery] = useState('');
	const [onlySelected, setOnlySelected] = useState(false);
	const matches = (...terms: string[]) =>
		terms.join(' ').toLowerCase().includes(query.trim().toLowerCase()) ||
		matchesPinyin(terms[1], query);
	const owned = new Set(data.traits);
	return (
		<Stack vertical fill>
			<Stack.Item>
				<Stack>
					<Stack.Item grow>
						<Input
							fluid
							placeholder={'搜索' + tab + '名称或标识'}
							value={query}
							onChange={setQuery}
						/>
					</Stack.Item>
					{tab !== '种族' && (
						<Stack.Item>
							<Button.Checkbox
								checked={onlySelected}
								onClick={() => setOnlySelected(!onlySelected)}
							>
								只看已配置
							</Button.Checkbox>
						</Stack.Item>
					)}
				</Stack>
			</Stack.Item>
			<Stack.Item grow>
				<Section fill scrollable>
					{tab === '技能' && (
						<LabeledList>
							{data.skillList
								.filter(
									({ id, name, group }) =>
										(!onlySelected || !!data.skills[id]) &&
										(matches(id, name, group) || matchesPinyin(group, query)),
								)
								.map(({ id, name, group }) => (
									<LabeledList.Item
										key={id}
										label={group + ' · ' + name}
									>
										<Level id={id} />
									</LabeledList.Item>
								))}
						</LabeledList>
					)}
					{tab === '特性' &&
						data.traitList
							.filter(
								({ id, name, symbol, desc }) =>
									(!onlySelected || owned.has(id)) &&
									matches(id, name, symbol, desc),
							)
							.map(({ id, name, symbol, desc }) => (
								<Box key={id} mb={0.5}>
									<Button
										fluid
										selected={owned.has(id)}
										disabled={!!data.active}
										icon={owned.has(id) ? 'check' : 'plus'}
										tooltip={desc || id}
										onClick={() => act('trait', { id })}
									>
										{name}　{symbol !== name && symbol}
									</Button>
								</Box>
							))}
					{tab === '种族' &&
						Object.entries(data.speciesList)
							.filter(([id, name]) => matches(id, name))
							.map(([id, name]) => (
								<Box key={id} mb={0.5}>
									<Button
										fluid
										disabled={!!data.active}
										selected={id === data.species}
										onClick={() => act('species', { id })}
									>
										{name}　{id}
									</Button>
								</Box>
							))}
				</Section>
			</Stack.Item>
		</Stack>
	);
}

function Equipment() {
	const { data, act } = useBackend<Data>();
	const [slot, setSlot] = useState('-1');
	const [query, setQuery] = useState(data.search.query);
	const [page, setPage] = useState(data.search.page);
	const term = query.trim();
	const waiting = term !== data.search.query || page !== data.search.page;
	useEffect(() => {
		if (!waiting) return;
		const timer = setTimeout(
			() => act('items', { query: term, page }),
			240,
		);
		return () => clearTimeout(timer);
	}, [act, term, page, waiting]);
	const slots = [
		'-1',
		'-2',
		...Object.keys(data.slots).filter((id) => Number(id) > 0),
	];
	return (
		<Stack fill>
			<Stack.Item width="16em">
				<Section fill scrollable title="装备槽位">
					{slots.map((id) => (
						<Box key={id} mb={0.5}>
							<Button
								fluid
								selected={slot === id}
								tooltip={data.equipment[id] || '空'}
								onClick={() => setSlot(id)}
							>
								{data.slots[id]}　{data.labels[id] || '—'}
							</Button>
						</Box>
					))}
				</Section>
			</Stack.Item>
			<Stack.Item grow>
				<Section
					title={data.slots[slot]}
					fill
					buttons={
						<Button
							disabled={!!data.active || !data.equipment[slot]}
							onClick={() =>
								act('equip', { id: slot, value: null })
							}
						>
							清空此槽
						</Button>
					}
				>
					<Stack vertical fill>
						<Stack.Item>
							<Input
								fluid
								value={query}
								placeholder="搜索物品名称或类型路径"
								onChange={(text) => {
									setQuery(text.slice(0, 256));
									setPage(0);
								}}
							/>
						</Stack.Item>
						<Stack.Item grow overflowY="auto">
							{waiting
								? '正在搜索…'
								: Object.keys(data.search.items).length === 0
									? '没有匹配的物品。'
									: Object.entries(data.search.items).map(
											([id, name]) => (
												<Box key={id} mb={0.75}>
													<Button
														fluid
														selected={
															data.equipment[
																slot
															] === id
														}
														disabled={!!data.active}
														onClick={() =>
															act('equip', {
																id: slot,
																value: id,
															})
														}
													>
														{name}
													</Button>
													<Box
														color="label"
														fontSize="0.9em"
														style={{
															overflowWrap:
																'anywhere',
														}}
													>
														{id}
													</Box>
												</Box>
											),
										)}
						</Stack.Item>
						<Stack.Item>
							<Button
								disabled={!page || waiting}
								onClick={() => setPage(page - 1)}
							>
								上一页
							</Button>
							{' 第 ' + (page + 1) + ' 页 '}
							<Button
								disabled={!data.search.more || waiting}
								onClick={() => setPage(page + 1)}
							>
								下一页
							</Button>
						</Stack.Item>
					</Stack>
				</Section>
			</Stack.Item>
		</Stack>
	);
}
