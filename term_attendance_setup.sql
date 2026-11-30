-- NGIS: Manual termly attendance (run ONCE in Supabase > SQL Editor. Safe to re-run.)

-- 1) Total days the school opened this term (entered by the administrator, same for every pupil)
create table if not exists public.term_school_days(
  term_id text not null,
  session_id text not null,
  days_opened numeric,
  updated_by text,
  updated_at timestamptz default now(),
  primary key (term_id, session_id)
);

-- 2) Total days each pupil was present this term (typed in by the class teacher or administrator)
create table if not exists public.term_attendance_totals(
  student_id text not null,
  term_id text not null,
  session_id text not null,
  class_id text,
  days_present numeric,
  updated_by text,
  updated_at timestamptz default now(),
  primary key (student_id, term_id, session_id)
);

alter table public.term_school_days enable row level security;
alter table public.term_attendance_totals enable row level security;
drop policy if exists "tsd_all" on public.term_school_days;
create policy "tsd_all" on public.term_school_days for all using (true) with check (true);
drop policy if exists "tat_all" on public.term_attendance_totals;
create policy "tat_all" on public.term_attendance_totals for all using (true) with check (true);

notify pgrst, 'reload schema';
