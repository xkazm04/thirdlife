// WP-09-02 (plan 09): the seam awaited in finish() right after promotionErrors, so promotion-time checks stay out of
// foreman.ts. WP-09-13: the screen is read (screenfacts.ts): a note for a person, never a refusal.
import type { GateHost } from "./p10gate.js";
import { readScreen, type ScreenContext } from "./screenfacts.js";

/** What is done with the pictures of the nth promotion: the screen read. */
export async function afterPromotionPictures(h: GateHost, nth: number, shots: string[], c?: ScreenContext): Promise<void> {
  if (c !== undefined) await readScreen(h, nth, shots, c);
}
