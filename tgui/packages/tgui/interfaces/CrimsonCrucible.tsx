import type { ReactNode } from 'react';
import {
  Box,
  Button,
  Icon,
  LabeledList,
  NoticeBox,
  ProgressBar,
  Section,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Contributor = {
  name: string;
  amount: number;
};

type ProjectInfo = {
  type: string;
  name: string;
  description: string;
  category: string;
  cost: number;
};

type ActiveProject = {
  type: string;
  paid: number;
  fromCup: number;
  maxContribution: number;
  lockedReason: string | null;
  waitsForSummon: BooleanLike;
  contributors: Contributor[];
};

type AvailableProject = {
  type: string;
  lockedReason: string | null;
  waitsForSummon: BooleanLike;
};

type Data = {
  projects: ProjectInfo[];
  vitaeReserve: number;
  capacityPerAscension: number;
  minDonation: number;
  donationVitae: number;
  donationBlood: number;
  bloodNormal: number;
  isVampire: BooleanLike;
  blood: number;
  maxGive: number;
  isLord: BooleanLike;
  vitae: number;
  maxVitae: number;
  cup: number;
  cupCapacity: number;
  maxPour: number;
  summoning: string | null;
  ascensions: number;
  sunStolen: BooleanLike;
  sunRiteDone: BooleanLike;
  activeProjects: ActiveProject[];
  availableProjects: AvailableProject[];
};

type ActFn = (action: string, params?: Record<string, unknown>) => void;

const LOCKED_OPACITY = 0.5;

const formatVitae = (value: number) =>
  Math.round(value || 0).toLocaleString('en-US');

const findProject = (projects: ProjectInfo[], type: string): ProjectInfo =>
  projects.find((info) => info.type === type) || {
    type,
    name: type,
    description: '',
    category: '',
    cost: 0,
  };

const inCategory = <T extends { type: string }>(
  entries: T[],
  projects: ProjectInfo[],
  category: string,
): T[] =>
  entries.filter(
    (entry) => findProject(projects, entry.type).category === category,
  );

const getPourTooltip = (
  maxPour: number,
  cup: number,
  cupCapacity: number,
  vitaeReserve: number,
) => {
  if (maxPour > 0) {
    return `最多注入 ${formatVitae(maxPour)} 点命髓`;
  }
  if (cup >= cupCapacity) {
    return '血杯已满';
  }
  return `你必须保留 ${formatVitae(vitaeReserve)} 点命髓`;
};

const getContributeTooltip = (
  project: ActiveProject,
  drawsFromCup: boolean,
) => {
  if (project.lockedReason) {
    return project.lockedReason;
  }
  if (project.maxContribution <= 0) {
    return '命髓不足';
  }
  const source = drawsFromCup ? '，优先使用杯中的命髓' : '';
  return `最多献出 ${formatVitae(project.maxContribution)} 点命髓${source}`;
};

const getGiveTooltip = (data: Data) => {
  const {
    maxGive = 0,
    cup = 0,
    cupCapacity = 0,
    minDonation = 0,
    donationVitae = 0,
    donationBlood = 0,
  } = data;
  if (maxGive > 0) {
    const bloodCost =
      donationVitae > 0
        ? Math.ceil((maxGive * donationBlood) / donationVitae)
        : 0;
    return `最多献出 ${formatVitae(maxGive)} 点命髓，消耗 ${formatVitae(bloodCost)} 点血液`;
  }
  if (cup >= cupCapacity) {
    return '血杯已满';
  }
  return `血量不足，至少要献出 ${formatVitae(minDonation)} 点命髓`;
};

const ActiveProjectSection = (props: {
  project: ActiveProject;
  info: ProjectInfo;
  isLord: boolean;
  drawsFromCup: boolean;
  act: ActFn;
}) => {
  const { project, info, isLord, drawsFromCup, act } = props;
  const remaining = Math.max(info.cost - project.paid, 0);
  const canContribute = !project.lockedReason && project.maxContribution > 0;
  const progress = `${formatVitae(project.paid)} / ${formatVitae(info.cost)} 点命髓`;
  const contributors = project.contributors.length
    ? project.contributors
        .map((entry) => `${entry.name} (${formatVitae(entry.amount)})`)
        .join('、')
    : '暂无';

  return (
    <Section
      title={info.name}
      opacity={project.lockedReason ? LOCKED_OPACITY : undefined}
      buttons={
        <>
          <Button
            icon="tint"
            disabled={!canContribute}
            tooltip={getContributeTooltip(project, drawsFromCup)}
            onClick={() => act('contribute', { type: project.type })}
          >
            献出命髓
          </Button>
          {isLord && (
            <Button
              icon="times"
              color="bad"
              onClick={() => act('cancel_project', { type: project.type })}
            >
              取消
            </Button>
          )}
        </>
      }
    >
      <Box italic color="label" mb={1}>
        {info.description}
      </Box>
      <ProgressBar
        value={project.paid}
        maxValue={Math.max(info.cost, 1)}
        color="bad"
      >
        {progress}
      </ProgressBar>
      <LabeledList>
        <LabeledList.Item label="尚需">
          {formatVitae(remaining)} 点命髓
        </LabeledList.Item>
        {project.fromCup > 0 && (
          <LabeledList.Item label="来自血杯">
            {formatVitae(project.fromCup)} 点命髓
          </LabeledList.Item>
        )}
        <LabeledList.Item label="献祭者">{contributors}</LabeledList.Item>
        {!!project.lockedReason && !project.waitsForSummon && (
          <LabeledList.Item label="等待中" color="average">
            {project.lockedReason}
          </LabeledList.Item>
        )}
      </LabeledList>
    </Section>
  );
};

const AvailableProjectSection = (props: {
  project: AvailableProject;
  info: ProjectInfo;
  act: ActFn;
}) => {
  const { project, info, act } = props;
  const locked = !!project.lockedReason;

  return (
    <Section
      title={info.name}
      opacity={locked ? LOCKED_OPACITY : undefined}
      buttons={
        <Button
          icon="play"
          disabled={locked}
          tooltip={project.lockedReason}
          onClick={() => act('start_project', { type: project.type })}
        >
          启动
        </Button>
      }
    >
      <Box italic color="label">
        {info.description}
      </Box>
      <LabeledList>
        <LabeledList.Item label="消耗">
          {formatVitae(info.cost)} 点命髓
        </LabeledList.Item>
        {locked && !project.waitsForSummon && (
          <LabeledList.Item label="尚未解锁" color="bad">
            {project.lockedReason}
          </LabeledList.Item>
        )}
      </LabeledList>
    </Section>
  );
};

const ProjectColumn = (props: {
  title: string;
  titleStatus?: ReactNode;
  header?: ReactNode;
  emptyText?: string;
  active: ActiveProject[];
  available: AvailableProject[];
  projects: ProjectInfo[];
  isLord: boolean;
  drawsFromCup: boolean;
  act: ActFn;
}) => {
  const {
    title,
    titleStatus,
    header,
    emptyText,
    active,
    available,
    projects,
    isLord,
    drawsFromCup,
    act,
  } = props;
  const isEmpty = !active.length && !available.length;

  return (
    <Section title={title} buttons={titleStatus} fill scrollable>
      {header}
      {active.map((project) => (
        <ActiveProjectSection
          key={project.type}
          project={project}
          info={findProject(projects, project.type)}
          isLord={isLord}
          drawsFromCup={drawsFromCup}
          act={act}
        />
      ))}
      {available.map((project) => (
        <AvailableProjectSection
          key={project.type}
          project={project}
          info={findProject(projects, project.type)}
          act={act}
        />
      ))}
      {isEmpty && !!emptyText && <NoticeBox>{emptyText}</NoticeBox>}
    </Section>
  );
};

const MortalCrucible = () => {
  const { act, data } = useBackend<Data>();
  const {
    blood = 0,
    bloodNormal = 0,
    vitae = 0,
    maxVitae = 0,
    cup = 0,
    cupCapacity = 0,
    maxGive = 0,
    donationVitae = 0,
    donationBlood = 0,
  } = data;

  return (
    <Window width={480} height={260}>
      <Window.Content>
        <Section title="血杯">
          <LabeledList>
            <LabeledList.Item label="我的血量">
              <ProgressBar
                value={blood}
                maxValue={Math.max(bloodNormal, 1)}
                color="bad"
              >
                {`${formatVitae(blood)} / ${formatVitae(bloodNormal)}`}
              </ProgressBar>
            </LabeledList.Item>
            <LabeledList.Item label="我的命髓">
              <ProgressBar
                value={vitae}
                maxValue={Math.max(maxVitae, 1)}
                color="bad"
              >
                {`${formatVitae(vitae)} / ${formatVitae(maxVitae)}`}
              </ProgressBar>
            </LabeledList.Item>
            <LabeledList.Item
              label="血杯"
              buttons={
                <Button
                  icon="hand-holding-heart"
                  disabled={maxGive <= 0}
                  tooltip={getGiveTooltip(data)}
                  onClick={() => act('give_blood')}
                >
                  献血
                </Button>
              }
            >
              <ProgressBar
                value={cup}
                maxValue={Math.max(cupCapacity, 1)}
                color="bad"
              >
                {`${formatVitae(cup)} / ${formatVitae(cupCapacity)}`}
              </ProgressBar>
            </LabeledList.Item>
          </LabeledList>
          <Box mt={1} italic color="label">
            {`每献出 ${formatVitae(donationVitae)} 点命髓，需消耗 ${formatVitae(donationBlood)} 点血液。只有氏族领主可以动用杯中的命髓。`}
          </Box>
        </Section>
      </Window.Content>
    </Window>
  );
};

const KindredCrucible = () => {
  const { act, data } = useBackend<Data>();
  const {
    projects = [],
    vitaeReserve = 0,
    capacityPerAscension = 0,
    vitae = 0,
    maxVitae = 0,
    cup = 0,
    cupCapacity = 0,
    maxPour = 0,
    summoning,
    ascensions = 0,
    activeProjects = [],
    availableProjects = [],
  } = data;
  const isLord = !!data.isLord;
  const drawsFromCup = isLord && cup > 0;
  const ascensionTotal = projects.filter(
    (info) => info.category === 'ascension',
  ).length;
  const lordIsWhole = ascensionTotal > 0 && ascensions >= ascensionTotal;

  const columnProps = (category: string) => ({
    active: inCategory(activeProjects, projects, category),
    available: inCategory(availableProjects, projects, category),
    projects,
    isLord,
    drawsFromCup,
    act,
  });

  let sunHeader: ReactNode = null;
  if (data.sunStolen) {
    sunHeader = (
      <NoticeBox danger>
        太阳已被窃走。窃取太阳的吸血鬼死后，太阳才会归来。
      </NoticeBox>
    );
  } else if (data.sunRiteDone) {
    sunHeader = (
      <NoticeBox>
        太阳已经归来。每回合只能窃取一次太阳。
      </NoticeBox>
    );
  }

  let ascensionEmpty = '当前没有进行中的飞升仪式。';
  if (lordIsWhole) {
    ascensionEmpty = '所有飞升仪式均已完成。';
  } else if (isLord) {
    ascensionEmpty = '当前没有可启动的飞升仪式。';
  }

  return (
    <Window width={1100} height={720}>
      <Window.Content>
        <Stack fill vertical>
          <Stack.Item>
            <Section title="命髓">
              <LabeledList>
                <LabeledList.Item label="我的命髓">
                  <ProgressBar
                    value={vitae}
                    maxValue={Math.max(maxVitae, 1)}
                    color="bad"
                  >
                    {`${formatVitae(vitae)} / ${formatVitae(maxVitae)}`}
                  </ProgressBar>
                </LabeledList.Item>
                <LabeledList.Item
                  label="血杯"
                  buttons={
                    <Button
                      icon="fill-drip"
                      disabled={maxPour <= 0}
                      tooltip={getPourTooltip(
                        maxPour,
                        cup,
                        cupCapacity,
                        vitaeReserve,
                      )}
                      onClick={() => act('pour_vitae')}
                    >
                      注入
                    </Button>
                  }
                >
                  <ProgressBar
                    value={cup}
                    maxValue={Math.max(cupCapacity, 1)}
                    color="bad"
                  >
                    {`${formatVitae(cup)} / ${formatVitae(cupCapacity)}`}
                  </ProgressBar>
                </LabeledList.Item>
              </LabeledList>
              <Box mt={1} italic color="label">
                {isLord
                  ? '你可以启动或取消仪式。献祭时会优先动用杯中的命髓。'
                  : '只有领主能启动仪式。你可以向血杯注入命髓，也可以为进行中的仪式献出命髓。'}
              </Box>
            </Section>
          </Stack.Item>
          <Stack.Item grow>
            <Stack fill>
              <Stack.Item grow basis={0}>
                <ProjectColumn
                  title="召唤仪式"
                  titleStatus={
                    !!summoning && (
                      <Box inline nowrap color="average">
                        <Icon name="hourglass-half" mr={0.5} />
                        {`正在召唤${summoning}……`}
                      </Box>
                    )
                  }
                  emptyText={
                    isLord
                      ? '当前没有可召唤的目标。'
                      : '当前没有进行中的召唤仪式。'
                  }
                  {...columnProps('summoning')}
                />
              </Stack.Item>
              <Stack.Item grow basis={0}>
                <ProjectColumn
                  title="飞升仪式"
                  header={
                    <Box mb={1}>
                      <ProgressBar
                        value={ascensions}
                        maxValue={Math.max(ascensionTotal, 1)}
                        color="bad"
                      >
                        {`已完成仪式：${ascensions} / ${ascensionTotal}`}
                      </ProgressBar>
                      <Box mt={0.5} italic color="label">
                        {`每完成一次仪式，血杯的容量就会增加 ${formatVitae(capacityPerAscension)} 点。`}
                      </Box>
                    </Box>
                  }
                  emptyText={ascensionEmpty}
                  {...columnProps('ascension')}
                />
              </Stack.Item>
              <Stack.Item grow basis={0}>
                <ProjectColumn
                  title="太阳"
                  header={sunHeader}
                  emptyText={sunHeader ? '' : '当前没有进行中的仪式。'}
                  {...columnProps('sun')}
                />
              </Stack.Item>
            </Stack>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

export const CrimsonCrucible = () => {
  const { data } = useBackend<Data>();
  return data.isVampire ? <KindredCrucible /> : <MortalCrucible />;
};
