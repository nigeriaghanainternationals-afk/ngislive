-- NGIS FIX: teachers cannot save scores ("violates check constraint term_scores_exam_check").
-- Senior Secondary exam is marked out of 70, but the database only allowed up to 40.
-- Run ONCE in Supabase > SQL Editor. Safe to run again. Does not touch any saved scores.

do $$
declare c record;
begin
  -- remove every old limit on the score columns (names differ between setups)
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

-- put back limits that fit ALL formats (lower secondary: /20 /20 /20 /40, other junior: /20 /20 /10 /10 /40, senior: /10 /10 /10 /70)
alter table public.term_scores add constraint term_scores_exam_check        check (exam is null or (exam >= 0 and exam <= 70));
alter table public.term_scores add constraint term_scores_test1_check       check (test1 is null or (test1 >= 0 and test1 <= 20));
alter table public.term_scores add constraint term_scores_test2_check       check (test2 is null or (test2 >= 0 and test2 <= 20));
alter table public.term_scores add constraint term_scores_project_check     check (project is null or (project >= 0 and project <= 10));
alter table public.term_scores add constraint term_scores_assignment_manual_check check (assignment_manual is null or (assignment_manual >= 0 and assignment_manual <= 20));

notify pgrst, 'reload schema';
