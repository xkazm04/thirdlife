// WP-09-02 (plan 09): what the functions moved out of foreman.ts may use of the Foreman, by name. The Foreman hands
// itself through this view (Foreman.host), so its private state (busyThisRun, starvedByPackage, the log) stays in it.
import type { Foreman } from "./foreman.js";

export interface ForemanHost {
  accepted: Foreman["accepted"];
  append: Foreman["append"];
  askedOwners: Foreman["askedOwners"];
  baselineFile: Foreman["baselineFile"];
  cap: Foreman["cap"];
  carriedBase: Foreman["carriedBase"];
  carriedBaseFile: Foreman["carriedBaseFile"];
  changeReady: Foreman["changeReady"];
  depNotesText: Foreman["depNotesText"];
  dir: Foreman["dir"];
  gate: Foreman["gate"];
  gateHost: Foreman["gateHost"];
  growHost: Foreman["growHost"];
  kitFile: Foreman["kitFile"];
  log: Foreman["log"];
  logGenerateCalls: Foreman["logGenerateCalls"];
  membersFile: Foreman["membersFile"];
  o: Foreman["o"];
  optionalFieldsText: Foreman["optionalFieldsText"];
  packCarried: Foreman["packCarried"];
  packContract: Foreman["packContract"];
  packageLines: Foreman["packageLines"];
  pkg: Foreman["pkg"];
  prepareReference: Foreman["prepareReference"];
  promotedIds: Foreman["promotedIds"];
  readClipped: Foreman["readClipped"];
  readText: Foreman["readText"];
  refDir: Foreman["refDir"];
  referenceText: Foreman["referenceText"];
  rel: Foreman["rel"];
  reopen: Foreman["reopen"];
  reportPath: Foreman["reportPath"];
  rootId: Foreman["rootId"];
  s: Foreman["s"];
  spec: Foreman["spec"];
  starvedByPackage: Foreman["starvedByPackage"];
  template: Foreman["template"];
  wsCarried: Foreman["wsCarried"];
  wsDir: Foreman["wsDir"];
  wsManifestText: Foreman["wsManifestText"];
}
