// Checker registry: rules in devx/arch.rules.json name one of these. A checker is (io, rule) -> {findings, notes?}.
// finding = {file, line?, key, message}; `key` is what the baseline grandfathers.
import { moduleWalls, classPrefixes } from "./walls.mjs";
import { uidOrphans, sizeRatchet, scopeClaims } from "./hygiene.mjs";
import { verbsContract, schemaVersions } from "./contracts.mjs";
import { apiIndexFresh } from "./apiindex.mjs";
import { apiContract } from "./apicontract.mjs";
import { contextMapCover, ownershipFresh } from "./contextmap.mjs";
import { reportsIndexFresh } from "./reportsindex.mjs";
import { testsReachable } from "./tests.mjs";
import { determinismSources, caseWall } from "./determinism.mjs";

export const CHECKERS = { moduleWalls, classPrefixes, uidOrphans, sizeRatchet, scopeClaims, verbsContract, schemaVersions, apiIndexFresh, apiContract,
  contextMapCover, ownershipFresh, reportsIndexFresh, testsReachable, determinismSources, caseWall };
