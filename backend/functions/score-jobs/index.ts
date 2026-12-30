// score-jobs — runs right after fetch-jobs (TRD §5.4, Backend Schema §5).
//
// Scores selected jobs for every profile and batches the match writes. The
// default mode only fills missing matches; callers may target new job IDs or
// explicitly request a full rescore after a profile change.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { scoreJob } from "../_shared/scoring.ts";
import { handlePostRequest, jsonResponse } from "../_shared/http.ts";
import {
  type JobMatchScoreRow,
  jobsToScore,
  makeScoreRow,
  type ScoringMode,
} from "./scoring.ts";

const PAGE_SIZE = 200;
const WRITE_BATCH_SIZE = 200;
const MAX_TARGETED_JOBS = 5000;
type ScoringJob = { id: string; [key: string]: unknown };

Deno.serve(async (req) => {
  const response = handlePostRequest(req);
  if (response) return response;

  try {
    const rawBody = await req.text();
    let body: Record<string, unknown> = {};
    if (rawBody.trim().length > 0) {
      let parsed: unknown;
      try {
        parsed = JSON.parse(rawBody);
      } catch {
        return jsonResponse({ error: "Request body must be valid JSON" }, 400);
      }
      if (
        typeof parsed !== "object" || parsed === null || Array.isArray(parsed)
      ) {
        return jsonResponse(
          { error: "Request body must be a JSON object" },
          400,
        );
      }
      body = parsed as Record<string, unknown>;
    }

    if (
      body.full_rescore !== undefined &&
      typeof body.full_rescore !== "boolean"
    ) {
      return jsonResponse({ error: "full_rescore must be a boolean" }, 400);
    }

    const hasJobIds = Object.prototype.hasOwnProperty.call(body, "job_ids");
    if (body.full_rescore === true && hasJobIds) {
      return jsonResponse({
        error: "full_rescore and job_ids cannot be used together",
      }, 400);
    }

    let requestedJobIds: string[] = [];
    if (hasJobIds) {
      if (
        !Array.isArray(body.job_ids) ||
        !body.job_ids.every((id) => typeof id === "string" && id.length > 0)
      ) {
        return jsonResponse(
          { error: "job_ids must be an array of strings" },
          400,
        );
      }
      requestedJobIds = [...new Set(body.job_ids as string[])];
      if (requestedJobIds.length > MAX_TARGETED_JOBS) {
        return jsonResponse({
          error:
            `job_ids cannot contain more than ${MAX_TARGETED_JOBS} entries`,
        }, 400);
      }
      if (requestedJobIds.length === 0) {
        return jsonResponse({ scored: 0 });
      }
    }

    const mode: ScoringMode = body.full_rescore === true
      ? "full"
      : hasJobIds
      ? "targeted"
      : "missing_only";

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    const now = new Date();
    let scored = 0;
    let pendingRows: JobMatchScoreRow[] = [];
    const requestedIds = new Set(requestedJobIds);

    const flushRows = async () => {
      if (pendingRows.length === 0) return;
      const { data, error } = await supabase.rpc("upsert_job_match_scores", {
        p_matches: pendingRows,
      });
      if (error) throw error;
      if (typeof data !== "number") {
        throw new Error(
          "upsert_job_match_scores returned an invalid row count",
        );
      }
      scored += data;
      pendingRows = [];
    };

    const scoreBatch = async (jobs: ScoringJob[], profile: {
      id: string;
      skills: string[] | null;
      target_roles: string[] | null;
      preferred_countries: string[] | null;
    }) => {
      let existingMatchJobIds = new Set<string>();
      if (mode === "missing_only" && jobs.length > 0) {
        const { data: existing, error: matchError } = await supabase
          .from("job_matches")
          .select("job_id")
          .eq("user_id", profile.id)
          .in("job_id", jobs.map((job) => job.id));
        if (matchError) throw matchError;
        existingMatchJobIds = new Set(
          (existing ?? []).map((match: { job_id: string }) => match.job_id),
        );
      }

      for (
        const job of jobsToScore(
          jobs,
          mode,
          existingMatchJobIds,
          requestedIds,
        )
      ) {
        const result = scoreJob(
          {
            title: String(job.title),
            description: String(job.description ?? ""),
            location_text: String(job.location_text ?? "Unspecified"),
            location_scope: job.location_scope as
              | "worldwide"
              | "region_restricted"
              | "country_restricted",
            published_at: String(job.published_at),
          },
          {
            skills: profile.skills ?? [],
            target_roles: profile.target_roles ?? [],
            preferred_countries: profile.preferred_countries ?? ["worldwide"],
          },
          now,
        );
        pendingRows.push(makeScoreRow(profile.id, job.id, result));
        if (pendingRows.length >= WRITE_BATCH_SIZE) await flushRows();
      }
    };

    for (let profileOffset = 0;; profileOffset += PAGE_SIZE) {
      const { data: profiles, error: profilesError } = await supabase
        .from("profiles")
        .select("id, skills, target_roles, preferred_countries")
        .order("id")
        .range(profileOffset, profileOffset + PAGE_SIZE - 1);
      if (profilesError) throw profilesError;

      for (const profile of profiles ?? []) {
        if (mode === "targeted") {
          for (
            let offset = 0;
            offset < requestedJobIds.length;
            offset += PAGE_SIZE
          ) {
            const ids = requestedJobIds.slice(offset, offset + PAGE_SIZE);
            const { data: jobs, error: jobsError } = await supabase
              .from("jobs")
              .select(
                "id, title, description, location_text, location_scope, published_at",
              )
              .eq("is_expired_reported", false)
              .in("id", ids);
            if (jobsError) throw jobsError;
            await scoreBatch(jobs ?? [], profile);
          }
          continue;
        }

        for (let offset = 0;; offset += PAGE_SIZE) {
          const { data: jobs, error: jobsError } = await supabase
            .from("jobs")
            .select(
              "id, title, description, location_text, location_scope, published_at",
            )
            .eq("is_expired_reported", false)
            .order("id")
            .range(offset, offset + PAGE_SIZE - 1);
          if (jobsError) throw jobsError;
          await scoreBatch(jobs ?? [], profile);
          if (!jobs || jobs.length < PAGE_SIZE) break;
        }
      }

      if (!profiles || profiles.length < PAGE_SIZE) break;
    }

    await flushRows();
    return jsonResponse({ scored });
  } catch (e) {
    return jsonResponse({ error: String(e) }, 500);
  }
});
