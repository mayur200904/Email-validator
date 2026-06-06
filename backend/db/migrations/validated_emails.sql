-- Migration: create validated_emails table

create table if not exists public.validated_emails (
  id bigserial primary key,
  email text not null,
  status text not null check (status in ('valid', 'invalid', 'risky', 'unknown')),
  score integer not null check (score >= 0 and score <= 100),
  reason text,
  is_disposable boolean not null default false,
  is_catch_all boolean not null default false,
  is_role_based boolean not null default false,
  is_gmail boolean not null default false,
  reputation text not null check (reputation in ('high', 'medium', 'low')),
  validated_at timestamptz not null default now(),
  last_revalidated_at timestamptz,
  is_reactivated boolean
);

-- Unique email (used by upsert)
create unique index if not exists validated_emails_email_key
  on public.validated_emails (email);

-- Helpful indexes for API queries
create index if not exists validated_emails_status_idx
  on public.validated_emails (status);

create index if not exists validated_emails_validated_at_idx
  on public.validated_emails (validated_at desc);

-- Enable email ILIKE search performance
create extension if not exists pg_trgm;
create index if not exists validated_emails_email_trgm_idx
  on public.validated_emails using gin (email gin_trgm_ops);

-- RLS policies (service role bypasses these)
alter table public.validated_emails enable row level security;

drop policy if exists "validated_emails_select_authenticated" on public.validated_emails;
drop policy if exists "validated_emails_insert_authenticated" on public.validated_emails;
drop policy if exists "validated_emails_update_authenticated" on public.validated_emails;

create policy "validated_emails_select_authenticated"
  on public.validated_emails
  for select
  using (auth.role() = 'authenticated');

create policy "validated_emails_insert_authenticated"
  on public.validated_emails
  for insert
  with check (auth.role() = 'authenticated');

create policy "validated_emails_update_authenticated"
  on public.validated_emails
  for update
  using (auth.role() = 'authenticated')
  with check (auth.role() = 'authenticated');
