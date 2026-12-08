-- NGIS FIX (replaces fix_term_scores_exam_70.sql and fix_term_scores_assignment_20.sql)
-- Run ONCE in Supabase > SQL Editor. Safe to run again. Does NOT change any saved score.
--
-- Fixes the error:  new row for relation "term_scores" violates check constraint
--                   "term_scores_assignment_manual_check"
-- (Year 7-9 now enters Project/Assignment out of 20, but the database only allowed 10.)
--
-- Score formats after this fix:
--   Lower Secondary (Year 7-9 / JSS1-3): Test 1 /20, Test 2 /20, Project/Assignment /20, Exam /40
--   Other junior classes:                Test 1 /20, Test 2 /20, Project /10, Assignment /10, Exam /40
--   Senior Secondary (Yr 10-12 / SS1-3): Test 1 /10, Test 2 /10, Assignment/Project /10, Exam /70
--
-- EXAM RULE (enforced by the database from now on):
--   Exam is out of 40 for EVERY class, EXCEPT Senior Secondary where it is out of 70.

-- 1) Remove every old limit on the score columns (their names differ between setups)
do $$
declare c record;
begin
  for c in
    select con.conname
    from pg_constraint con
    join pg_class rel on rel.oid = con.conrelid
    join pg_namespace n on n.oid = rel.relnamespace
    where n.nspname = 'public' and rel.relname = 'term_scores' and con.contype = 'c'
      and pg_get_constraintdef(con.oid) ~* '(exam|test1|test2|project|assignment)'
  loop
    execute format('alter table public.term_scores drop constraint %I', c.conname);
  end loop;
end $$;

-- 2) Column limits wide enough for every class format (the trigger below is stricter for Exam)
alter table public.term_scores add constraint term_scores_exam_check              check (exam is null or (exam >= 0 and exam <= 70));
alter table public.term_scores add constraint term_scores_test1_check             check (test1 is null or (test1 >= 0 and test1 <= 20));
alter table public.term_scores add constraint term_scores_test2_check             check (test2 is null or (test2 >= 0 and test2 <= 20));
alter table public.term_scores add constraint term_scores_project_check           check (project is null or (project >= 0 and project <= 10));
alter table public.term_scores add constraint term_scores_assignment_manual_check check (assignment_manual is null or (assignment_manual >= 0 and assignment_manual <= 20));

-- 3) Per-class Exam limit: /40 normally, /70 only for Senior Secondary.
--    Uses the same class-name rule as the app (SS1-3 / SSS / Senior / Year 10-12 / Grade 10-12).
create or replace function public.term_scores_exam_class_limit()
returns trigger
language plpgsql
as $$
declare
  n text;
  is_senior boolean;
  ex_max numeric;
begin
  if new.exam is null then
    return new;
  end if;
  -- only check when the Exam mark is new or changed, so old rows are never blocked
  if tg_op = 'UPDATE' and new.exam is not distinct from old.exam then
    return new;
  end if;

  select upper(regexp_replace(coalesce(c.name, ''), '[^A-Za-z0-9]', '', 'g'))
    into n
  from public.classes c
  where c.id::text = new.class_id::text
  limit 1;

  if n is null then
    return new; -- unknown class: fall back to the general column limit (70)
  end if;

  is_senior := n ~ '^(SSS|SS[123]|SENIOR|YEAR(10|11|12)([^0-9]|$)|GRADE(10|11|12)([^0-9]|$))';
  ex_max := case when is_senior then 70 else 40 end;

  if new.exam > ex_max then
    raise exception 'new row for relation "term_scores" violates check constraint "term_scores_exam_class_limit": Exam must be at most % for this class (Exam is out of 40; only Senior Secondary is out of 70)', ex_max
      using errcode = '23514';
  end if;

  return new;
end;
$$;

drop trigger if exists term_scores_exam_class_limit_trg on public.term_scores;
create trigger term_scores_exam_class_limit_trg
  before insert or update on public.term_scores
  for each row execute function public.term_scores_exam_class_limit();

notify pgrst, 'reload schema';

-- OPTIONAL CHECK: list any already-saved Exam marks above 40 in a non-Senior class (nothing is changed)
-- select s.id, c.name as class_name, s.exam
-- from public.term_scores s join public.classes c on c.id::text = s.class_id::text
-- where s.exam > 40
--   and upper(regexp_replace(c.name,'[^A-Za-z0-9]','','g')) !~ '^(SSS|SS[123]|SENIOR|YEAR(10|11|12)([^0-9]|$)|GRADE(10|11|12)([^0-9]|$))';
