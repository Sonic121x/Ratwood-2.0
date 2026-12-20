/**
 * @file
 * @copyright 2020 Aleksej Komarov
 * @license MIT
 */

import { useAtomValue } from 'jotai';
import { Button, Collapsible, Flex, Section } from 'tgui-core/components';

import { metaAtom, playingAtom } from './atoms';
import { stopMusic } from './handlers';

export const NowPlayingWidget = (props) => {
  const meta = useAtomValue(metaAtom),
    playing = useAtomValue(playingAtom),
    title = meta?.title,
    URL = meta?.link,
    Artist = meta?.artist || 'Unknown Artist',
    upload_date = meta?.upload_date || 'Unknown Date',
    album = meta?.album || 'Unknown Album',
    duration = meta?.duration,
    date = !isNaN(upload_date)
      ? upload_date?.substring(0, 4) +
        '-' +
        upload_date?.substring(4, 6) +
        '-' +
        upload_date?.substring(6, 8)
      : upload_date;

  return (
    <Flex align="center">
      {(playing && (
        <Flex.Item
          mx={0.5}
          grow={1}
          style={{
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {
            <Collapsible title={title || '未知曲目'} color={'blue'}>
              <Section>
                {URL !== 'Song Link Hidden' && (
                  <Flex.Item grow={1} color="label">
                    链接：{URL}
                  </Flex.Item>
                )}
                {duration !== 'Song Duration Hidden' && (
                  <Flex.Item grow={1} color="label">
                    时长：{duration}
                  </Flex.Item>
                )}
                {Artist !== 'Song Artist Hidden' &&
                  Artist !== 'Unknown Artist' && (
                    <Flex.Item grow={1} color="label">
                      艺术家：{Artist}
                    </Flex.Item>
                  )}
                {album !== 'Song Album Hidden' && album !== 'Unknown Album' && (
                  <Flex.Item grow={1} color="label">
                    专辑：{album}
                  </Flex.Item>
                )}
                {upload_date !== 'Song Upload Date Hidden' &&
                  upload_date !== 'Unknown Date' && (
                    <Flex.Item grow={1} color="label">
                      上传日期：{date}
                    </Flex.Item>
                  )}
              </Section>
            </Collapsible>
          }
        </Flex.Item>
      )) || (
        <Flex.Item grow={1} color="label">
          暂无播放内容。
        </Flex.Item>
      )}
      {playing && (
        <Flex.Item mx={0.5} fontSize="0.9em">
          <Button tooltip="停止" icon="stop" onClick={stopMusic} />
        </Flex.Item>
      )}
      <Flex.Item mx={0.5} fontSize="0.9em">
        <Button
          color="transparent"
          tooltip="音量"
          icon="sliders-h"
          onClick={() => Byond.sendMessage('audio/openSettings')}
        />
      </Flex.Item>
    </Flex>
  );
};
