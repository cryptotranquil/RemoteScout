import { jobsToScore, makeScoreRow } from "./scoring.ts";
import type { MatchResult } from "../_shared/scoring.ts";

Deno.test("missing-only scoring skips existing matches", () => {
  const jobs = [{ id: "one" }, { id: "two" }];
  const selected = jobsToScore(
    jobs,
    "missing_only",
    new Set(["one"]),
  );
  if (selected.length !== 1 || selected[0].id !== "two") {
    throw new Error("Only jobs without a profile match should be selected");
  }
});

Deno.test("targeted scoring selects only requested jobs", () => {
  const jobs = [{ id: "one" }, { id: "two" }];
  const selected = jobsToScore(
    jobs,
    "targeted",
    new Set(["one"]),
    new Set(["two"]),
  );
  if (selected.length !== 1 || selected[0].id !== "two") {
    throw new Error("Targeted scoring should select only requested jobs");
  }
});

Deno.test("full rescoring includes existing matches", () => {
  const jobs = [{ id: "one" }, { id: "two" }];
  if (jobsToScore(jobs, "full", new Set(["one"])).length !== jobs.length) {
    throw new Error("Full rescoring should include every active job");
  }
});

Deno.test("score upserts omit user-controlled match flags", () => {
  const result: MatchResult = {
    score: 80,
    matchedSkills: ["Python"],
    missingSkills: [],
    matchReason: "Matches Python",
    breakdown: {
      skill: 40,
      title: 20,
      location: 15,
      experience: 5,
      freshness: 0,
    },
    reasons: ["✓ Matches Python"],
  };
  const row = makeScoreRow("user-1", "job-1", result);
  const keys = Object.keys(row).sort().join(",");
  if (
    keys !==
      "job_id,match_reason,match_score,matched_skills,missing_skills,user_id"
  ) {
    throw new Error("Score upserts must not overwrite user-controlled flags");
  }
});
