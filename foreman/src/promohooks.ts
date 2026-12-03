// WP-09-02 (plan 09): a seam, no behaviour. Later packages (WP-09-13, the screen read at every promotion) add what a
// promotion's pictures are checked for here, so they stay out of foreman.ts. Awaited in finish() right after
// promotionErrors.
import type { GateHost } from "./p10gate.js";

/** What is done with the pictures of the nth promotion (none yet). */
export async function afterPromotionPictures(_h: GateHost, _nth: number, _shots: string[]): Promise<void> {}
