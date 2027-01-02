/** Sound, as far as the drawing code is concerned. In Roblox: src/show/audio_engine.luau */
interface PlayOptions { gain?: number; rate?: number; pan?: number; vary?: number; delay?: number }
export const audio: {
  play(name: string, o?: PlayOptions): void;
  music(track: string | null, boss?: boolean): void;
  muffle(on: boolean): void;
};
