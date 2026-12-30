import type { MatchResult } from "../_shared/scoring.ts";

export interface JobMatchScoreRow {
  user_id: string;
  job_id: string;
  match_score: number;
  matched_skills: string[];
  missing_skills: string[];
  match_reason: string;
}

export type ScoringMode = "missing_only" | "targeted" | "full";

export function jobsToScore<T extends { id: string }>(
  jobs: T[],
  mode: ScoringMode,
  existingMatchJobIds: ReadonlySet<string> = new Set(),
  requestedJobIds: ReadonlySet<string> = new Set(),
): T[] {
  switch (mode) {
    case "full":
      return jobs;
    case "targeted":
      return jobs.filter((job) => requestedJobIds.has(job.id));
    case "missing_only":
      return jobs.filter((job) => !existingMatchJobIds.has(job.id));
  }
}

export function makeScoreRow(
  userId: string,
  jobId: string,
  result: MatchResult,
): JobMatchScoreRow {
  return {
    user_id: userId,
    job_id: jobId,
    match_score: result.score,
    matched_skills: result.matchedSkills,
    missing_skills: result.missingSkills,
    match_reason: [result.matchReason, "", ...result.reasons].join("\n"),
  };
}
