-- NGIS FIX: "new row for relation term_scores violates check constraint term_scores_assignment_manual_check"
-- Lower Secondary (Year 7-9 / JSS1-3) now enters Project/Assignment out of 20, but the database only allowed up to 10.
-- Run ONCE in Supabase > SQL Editor. Safe to run again. Does not touch any saved scores.
--
-- Score limits after this fix:
--   Lower Secondary (Year 7-9): Test 1 /20, Test 2 /20, Project/Assignment /20, Exam /40
--   Senior Secondary (Yr 10-12): Test 1 /10, Test 2 /10, Assignment/Project /10, Exam /70
--   Other junior classes:        Test 1 /20, Test 2 /20, Project /10, Assignment /10, Exam /40
-- The app itself enforces the exact limit for each class; the database allows the widest limit that any class uses.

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

alter table public.term_scores add constraint term_scores_exam_check              check (exam is null or (exam >= 0 and exam <= 70));
alter table public.term_scores add constraint term_scores_test1_check             check (test1 is null or (test1 >= 0 and test1 <= 20));
alter table public.term_scores add constraint term_scores_test2_check             check (test2 is null or (test2 >= 0 and test2 <= 20));
alter table public.term_scores add constraint term_scores_project_check           check (project is null or (project >= 0 and project <= 10));
alter table public.term_scores add constraint term_scores_assignment_manual_check check (assignment_manual is null or (assignment_manual >= 0 and assignment_manual <= 20));

notify pgrst, 'reload schema';
