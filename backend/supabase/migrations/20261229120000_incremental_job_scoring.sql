create or replace function public.upsert_job_match_scores(p_matches jsonb)
returns integer
language plpgsql
security invoker
set search_path = public, pg_temp
as $$
declare
  rows_written integer;
begin
  if jsonb_typeof(p_matches) is distinct from 'array' then
    raise exception 'p_matches must be a JSON array';
  end if;
  if jsonb_array_length(p_matches) > 250 then
    raise exception 'p_matches cannot contain more than 250 rows';
  end if;

  insert into public.job_matches (
    user_id, job_id, match_score, matched_skills, missing_skills, match_reason
  )
  select
    score.user_id,
    score.job_id,
    score.match_score,
    coalesce(score.matched_skills, '{}'),
    coalesce(score.missing_skills, '{}'),
    coalesce(score.match_reason, '')
  from jsonb_to_recordset(p_matches) as score(
    user_id uuid,
    job_id uuid,
    match_score integer,
    matched_skills text[],
    missing_skills text[],
    match_reason text
  )
  on conflict (user_id, job_id) do update set
    match_score = excluded.match_score,
    matched_skills = excluded.matched_skills,
    missing_skills = excluded.missing_skills,
    match_reason = excluded.match_reason;

  get diagnostics rows_written = row_count;
  return rows_written;
end;
$$;

revoke all on function public.upsert_job_match_scores(jsonb)
  from public, anon, authenticated;
grant execute on function public.upsert_job_match_scores(jsonb) to service_role;
