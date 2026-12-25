import { matchesName } from '../../../../../modular_z121/pinyin'; // 自定义修改：为名称搜索接入离线拼音匹配
import { type Dispatch, useEffect, useState } from 'react';
import { Button, Stack, Table } from 'tgui-core/components'; import { Section } from '../../components/Localized';
import { getSubsystemName } from '../../../../../modular_z121/Translation/interface/controller_overview_display';
import { useBackend } from '../../backend';
import { SORTING_TYPES } from './contants';
import type { FilterState } from './filters';
import { SubsystemRow } from './SubsystemRow';
import type { ControllerData, SubsystemData } from './types';

type Props = {
  filterOpts: FilterState;
  setSelected: Dispatch<SubsystemData | undefined>;
};

export function SubsystemViews(props: Props) {
  const { data } = useBackend<ControllerData>();
  const { subsystems } = data;

  const { filterOpts, setSelected } = props;
  const { ascending, inactive, query, smallValues, sortType } = filterOpts;
  const { propName, inDeciseconds } = SORTING_TYPES[sortType];

  const [bars, setBars] = useState(inDeciseconds);

  const sorted = subsystems
    .filter((subsystem) => {
      // Matches search
      const nameMatchesQuery = [subsystem.name, getSubsystemName(subsystem.name)].some(
        (name) => matchesName(name, query), // 自定义修改：支持按子系统名称拼音查找
      ); // 自定义修改：允许用子系统原名或中文显示名搜索

      // Filters out based on inactive
      if (inactive && (!!subsystem.doesnt_fire || !subsystem.can_fire)) {
        return false;
      }

      // Filters out based on small values
      if (smallValues && subsystem[propName] < 1) {
        return false;
      }

      return nameMatchesQuery;
    })
    .sort((a, b) => {
      if (ascending) {
        return a[propName] > b[propName] ? 1 : -1;
      } else {
        return b[propName] > a[propName] ? 1 : -1;
      }
    });

  // Gets our totals for bar display
  const totals: number[] = [];
  let currentMax = 0;
  if (inDeciseconds) {
    for (let i = 0; i < sorted.length; i++) {
      const value = sorted[i][propName];
      if (typeof value !== 'number') {
        continue;
      }

      totals.push(value);
    }

    currentMax = Math.max(...totals);
  }

  // Toggles default bar view for valid cases
  useEffect(() => {
    if (inDeciseconds && !bars) {
      setBars(true);
    } else if (!inDeciseconds && bars) {
      setBars(false);
    }
  }, [inDeciseconds]);

  return (
    <Section
      fill
      scrollable
      title="Subsystem Overview" display_title="子系统总览"
      buttons={
        <Stack align="center">
          <Stack.Item color="label">
            ({sorted.length} / {subsystems.length})
          </Stack.Item>
          <Stack.Item>
            <Button
              disabled={!inDeciseconds}
              icon="bars"
              onClick={() => setBars(!bars)}
              selected={bars}
            >
              条形图
            </Button>
          </Stack.Item>
        </Stack>
      }
    >
      <Table>
        {sorted.map((subsystem) => (
          <SubsystemRow
            key={subsystem.ref}
            max={currentMax}
            setSelected={setSelected}
            showBars={bars && inDeciseconds}
            sortType={sortType}
            subsystem={subsystem}
          />
        ))}
      </Table>
    </Section>
  );
}
