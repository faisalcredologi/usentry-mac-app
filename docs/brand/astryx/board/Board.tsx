import '@astryxdesign/core/reset.css';
import '@astryxdesign/core/astryx.css';
import { createRoot } from 'react-dom/client';
import { Theme } from '@astryxdesign/core/theme';
import { Layout, LayoutContent } from '@astryxdesign/core/Layout';
import { VStack } from '@astryxdesign/core/VStack';
import { HStack } from '@astryxdesign/core/HStack';
import { Grid } from '@astryxdesign/core/Grid';
import { Card } from '@astryxdesign/core/Card';
import { Text } from '@astryxdesign/core/Text';
import { Heading } from '@astryxdesign/core/Heading';
import { themes, defaultThemeSlug } from './astryx-themes';
import mark1 from './marks/astryx-1-watch-ring.svg';
import mark2 from './marks/astryx-2-sentry-eye.svg';
import mark3 from './marks/astryx-3-trace-s.svg';
import mark4 from './marks/astryx-4-node-web.svg';
import mark5 from './marks/astryx-5-sentry-chevrons.svg';

const options = [
  { file: mark1, name: '1 · Watch Ring', idea: 'Teal scanning ring with a signal bead in its open gap: the sentry always listening.', score: '4 / 5' },
  { file: mark2, name: '2 · Sentry Eye', idea: 'Almond eye with a teal iris and signal-orange pupil: watching, not touching.', score: '4.5 / 5' },
  { file: mark3, name: '3 · Trace S', idea: 'A bold S drawn as one signal trace, teal at the top and orange at the bottom.', score: '3 / 5' },
  { file: mark4, name: '4 · Node Web', idea: 'Three watched nodes connected around an orange hub: the network at a glance.', score: '4 / 5' },
  { file: mark5, name: '5 · Sentry Chevrons', idea: 'Three stacked rank chevrons, the top one signal orange: a guard on watch.', score: '4 / 5' },
];

function Board() {
  const dark = location.hash === '#dark';
  return (
    <Theme theme={themes[defaultThemeSlug]} mode={dark ? 'dark' : 'light'}>
      <Layout height="auto" padding={6} content={
        <LayoutContent isScrollable={false}>
          <VStack gap={6} maxWidth={1180} width="100%" style={{ marginInline: 'auto' }}>
            <VStack gap={2}>
              <HStack hAlign="between" vAlign="center">
                <Heading level={1}>uSentry logo options</Heading>
                <Text type="supporting">Astryx palette · ink · watch · signal</Text>
              </HStack>
              <Text>Five 1024px marks coloured from the Astryx-generated uSentry palette (ink #12234c / watch #43c2b4 / signal #fe8546). Hand-built vectors; vision-checked with DeepSeek V4.1 Flash 1214.</Text>
            </VStack>
            <Grid columns={{ minWidth: 260, max: 3 }} gap={4}>
              {options.map(o => (
                <Card key={o.name} padding={4}>
                  <VStack gap={3}>
                    <HStack hAlign="center">
                      <img src={o.file} alt={o.name} width={200} height={200} />
                    </HStack>
                    <VStack gap={1}>
                      <Text type="large" weight="semibold">{o.name}</Text>
                      <Text type="supporting">{o.idea}</Text>
                    </VStack>
                    <Text type="supporting">Vision score: {o.score}</Text>
                  </VStack>
                </Card>
              ))}
            </Grid>
          </VStack>
        </LayoutContent>
      } />
    </Theme>
  );
}

createRoot(document.getElementById('board')!).render(<Board />);
