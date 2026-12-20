alter table public.caleris_team_development_jobs alter column requested_by drop not null;
comment on column public.caleris_team_development_jobs.requested_by is
'Human member who requested the job; NULL is reserved for service-executed AI Team jobs and their originating AI simulation decision.';
