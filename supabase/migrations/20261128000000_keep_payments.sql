-- Payments outlive the account. Dutch tax law requires keeping financial
-- records for 7 years, so deleting an account (the delete-account function
-- deletes the auth user) no longer deletes its payment rows by cascade: the
-- row stays (id, season, amount, currency, status, created_at, paid_at,
-- withdrawal_waived_at) and only the link to the person goes (user_id null).
--
-- Row level security needs no change: "Own payments: read" is
-- auth.uid() = user_id, which is never true for a null user_id, so such
-- rows are seen by nobody but the service role (which bypasses RLS).

alter table public.payments alter column user_id drop not null;

-- Drop the foreign key to auth.users whatever it is called (Postgres names
-- it payments_user_id_fkey), so no cascading one is left behind.
do $$
declare
  fk record;
begin
  for fk in
    select conname from pg_constraint
    where conrelid = 'public.payments'::regclass
      and contype = 'f'
      and confrelid = 'auth.users'::regclass
  loop
    execute format('alter table public.payments drop constraint %I', fk.conname);
  end loop;
end $$;

alter table public.payments
  add constraint payments_user_id_fkey
  foreign key (user_id) references auth.users (id) on delete set null;
