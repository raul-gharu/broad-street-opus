/**
 * The whole script. One night, from Ellis's sister's wedding to last orders on Broad Street.
 *
 * House rules, all of them checked by tests/story.test.ts:
 *   - a line is never longer than 120 characters, and a meeting never longer than eight lines;
 *   - nothing stops play except the meeting before each boss, and every word of that can be skipped;
 *   - everything else slides in while he is walking, or is shouted in the middle of a fight.
 */
import type { StageDef } from './stages';
import type { BossKind } from '../sim/types';

export type Who = 'ellis' | 'grace' | 'noor' | 'haris' | 'unknown' | BossKind;
export interface Line {
  who: Who;
  say: string;
}
/** A message on his phone, or something he thinks, that slides in while play carries on. */
export interface Note extends Line {
  /** `start` of the stage, once zone N is clear, or as wave [zone, wave] begins */
  at: 'start' | number | readonly [zone: number, wave: number];
}
export interface Chapter {
  notes: Note[];
  /** face to face, before the fight */
  meet: Line[];
  /** shouted at each turn of the fight, one for each time the boss loses his temper */
  barks: string[];
  /** what the loser gives up, on the results card */
  last: Line;
  /** once the fight is over, before the results: the last stage only */
  after?: Line[];
}

export const PEOPLE: Record<Who, { name: string; colour: string }> = {
  ellis: { name: 'Ellis', colour: '#f6ecd2' },
  grace: { name: 'Grace', colour: '#ff9fb0' },
  noor: { name: 'Auntie Noor', colour: '#ffc640' },
  haris: { name: 'Haris', colour: '#f0c98a' },
  unknown: { name: 'Unknown number', colour: '#ff5a6a' },
  anvil: { name: 'Anvil', colour: '#ff8a3c' },
  magpie: { name: 'Magpie', colour: '#7fb8ff' },
  sable: { name: 'Sable', colour: '#ff5a6a' },
  gauntlet: { name: 'Gauntlet', colour: '#9fd8d0' },
  tempest: { name: 'Tempest', colour: '#4fe0a0' },
  alderman: { name: 'The Alderman', colour: '#ffcf5a' },
};

const n = (at: Note['at'], who: Who, say: string): Note => ({ at, who, say });
const l = (who: Who, say: string): Line => ({ who, say });

/** Before the first stage. Three lines on a black screen, and then he is walking. */
export const PROLOGUE: readonly string[] = ['Grace got married at noon.', 'At five, her husband went to fetch the car.', 'It is twenty to seven.'];
/** Over the last picture. */
export const EPILOGUE: readonly string[] = [
  'Two minutes to four. The band had gone. Somebody found a speaker.',
  'Grace saw the suit first. Then she saw who was behind it.',
  'They got their last song. Ellis stood in the doorway, and did not go in.',
];

export const STORY: Record<StageDef['id'], Chapter> = {
  // ---------------------------------------------------------------- 18:40
  park: {
    notes: [
      n('start', 'grace', 'Haris went to fetch the car at five. His phone is off. Ellis, where is he?'),
      n(0, 'unknown', 'He is alive. Keep walking. Ask for Anvil at the bandstand.'),
    ],
    meet: [
      l('anvil', 'Nice suit. Somebody die?'),
      l('ellis', 'Wedding. My sister\u2019s. You took the groom.'),
      l('anvil', 'I moved a van. I don\u2019t ask what\u2019s in the back.'),
      l('ellis', 'Where did it go?'),
      l('anvil', 'You used to do this for a living. You know I can\u2019t just tell you.'),
    ],
    barks: ['Stay down, collector.'],
    last: l('anvil', 'Bullring. Magpie signs for everything.'),
  },
  // ---------------------------------------------------------------- 19:50
  bullring: {
    notes: [
      n('start', 'unknown', 'The Bullring. She keeps the keys. Do not let her talk.'),
      n(1, 'grace', 'Two hundred people, and I\u2019m telling them he\u2019s stuck in traffic.'),
    ],
    meet: [
      l('magpie', 'One for sorrow. You always did turn up alone.'),
      l('ellis', 'Where\u2019s Haris?'),
      l('magpie', 'Signed for and moved on. I only steal what somebody has already ordered.'),
      l('ellis', 'Who ordered him?'),
      l('magpie', 'Ask who\u2019s been texting you.'),
    ],
    barks: ['Two for joy.'],
    last: l('magpie', 'Digbeth. Sable has the van.'),
  },
  // ---------------------------------------------------------------- five past midnight
  digbeth: {
    notes: [
      n('start', 'unknown', 'Custard Factory. Sable was paid to make him disappear. He has not done it yet.'),
      n(1, 'grace', 'They\u2019ve cut the cake without him. I couldn\u2019t stop them.'),
    ],
    meet: [
      l('sable', 'I taught you to knock, Ellis. You never learned to wait for an answer.'),
      l('ellis', 'You said if I got out, my family were left alone.'),
      l('sable', 'I said that. I don\u2019t run things any more.'),
      l('ellis', 'Then who does?'),
      l('sable', 'Somebody who is very pleased with you tonight.'),
    ],
    barks: ['You\u2019re slower than you were.'],
    last: l('sable', 'North. Erdington. Ask for the one with the glove.'),
  },
  // ---------------------------------------------------------------- 01:20
  erdington: {
    notes: [
      n('start', 'unknown', 'St Barnabas churchyard. Bring your hands.'),
      n(0, 'ellis', 'They\u2019re not his soldiers. They\u2019re his customers.'),
      n(2, 'grace', 'The band has gone home. I\u2019m still in the dress.'),
    ],
    meet: [
      l('gauntlet', 'Two hundred years ago a man threw down his glove in court. Nobody would pick it up, so the law let him walk.'),
      l('ellis', 'I\u2019m not here for a history lesson.'),
      l('gauntlet', 'You\u2019re here for judgement. How many doors did you kick in for us?'),
      l('ellis', 'Enough to know where to hit.'),
      l('gauntlet', 'Then pick it up.'),
    ],
    barks: ['Guilty.'],
    last: l('gauntlet', 'Ladypool Road. Ask the boy the wind left behind.'),
  },
  // ---------------------------------------------------------------- 02:40
  ladypool: {
    notes: [
      n('start', 'unknown', 'Ladypool Road. His own family\u2019s street. Tempest is waiting by the school.'),
      n(0, 'noor', 'Beta, it\u2019s Noor. I can see them from my window. Mind yourself.'),
      n([3, 1], 'noor', 'There\u2019s food on the step. Eat, then finish it.'),
    ],
    meet: [
      l('tempest', 'July 2005. I was eight. The wind took that tower, and half our roof.'),
      l('tempest', 'We waited for somebody to come. Nobody comes.'),
      l('ellis', 'Haris\u2019s aunt fed this street for a month. You ate at her table.'),
      l('tempest', 'And the Syndicate fed me for twenty years.'),
      l('ellis', 'Tonight you took one of your own.'),
      l('tempest', 'I had no choice. Neither do you.'),
    ],
    barks: ['Nobody comes!'],
    last: l('tempest', 'Broad Street. He was always going to be there. He\u2019s on the guest list.'),
  },
  // ---------------------------------------------------------------- 03:30
  broad: {
    notes: [
      n('start', 'unknown', 'Nearly there. You have been magnificent.'),
      n(1, 'grace', 'They\u2019re stacking the chairs. I told them the last song\u2019s at four.'),
      n(4, 'ellis', 'Every door I ever kicked in was his. Last one.'),
    ],
    meet: [
      l('alderman', 'There he is. Every one of my lieutenants, in a single night.'),
      l('ellis', 'You sent the messages.'),
      l('alderman', 'They wanted my chair. I needed them gone, and I needed it to be nobody\u2019s fault.'),
      l('ellis', 'So you took my sister\u2019s husband.'),
      l('alderman', 'I gave you a reason. You were always my best collector.'),
      l('ellis', 'Where is he?'),
      l('alderman', 'Upstairs, watching. Collect one last debt for me and you may have him.'),
      l('ellis', 'I\u2019ve come to close the account.'),
    ],
    barks: ['Turn the lights out.', 'Enough. I\u2019ll do it myself.'],
    last: l('haris', 'Ten minutes. What do I even say to her?'),
    after: [
      l('alderman', 'You\u2019ll be me in ten years.'),
      l('ellis', 'I\u2019ll be at a wedding in ten minutes.'),
      l('haris', 'Is she still there?'),
      l('ellis', 'It\u2019s ten to four. Can you walk?'),
    ],
  },
};
