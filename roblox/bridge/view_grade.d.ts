/** Each street's colours. In Roblox: src/show/view_grade.luau, which colours the pictures themselves and lays the rest over the top */
import type Phaser from 'phaser';
import type { StageDef } from '../data/stages';
export interface Look { readonly name: string }
export const LOOKS: Record<StageDef['id'] | 'title', Look>;
export interface GradeController { look: Look; focus: number; time: number; low: number; grey: number; dark: number; flash: [number, number, number, number] }
/** @noSelf */
export function addGrade(scene: Phaser.Scene, look: Look): GradeController | null;
