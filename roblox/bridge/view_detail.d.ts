/** How finely things are drawn. In Roblox: src/show/view_detail.luau */
import type Phaser from 'phaser';
export const W = 640;
export const H = 360;
export const HAZED: boolean;
export const STAIN: number;
export const FIXED: number;
export const DETAIL: number;
export const PX: number;
/** @noSelf */
export function lite(): boolean;
/** @noSelf */
export function setDetail(game: Phaser.Game, v: number): void;
/** @noSelf */
export function useGrid(cam: Phaser.Cameras.Scene2D.Camera): void;
/** @noSelf */
export function snap(v: number): number;
