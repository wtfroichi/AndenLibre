create table if not exists public.user_ticket_deletions (
  user_id uuid not null references auth.users(id) on delete cascade,
  local_ticket_id text not null,
  deleted_at timestamptz not null default now(),
  primary key (user_id, local_ticket_id)
);

alter table public.user_ticket_deletions enable row level security;

create policy "Users can select their own ticket deletions"
  on public.user_ticket_deletions for select to authenticated
  using (auth.uid() = user_id);

create policy "Users can insert their own ticket deletions"
  on public.user_ticket_deletions for insert to authenticated
  with check (auth.uid() = user_id);

create policy "Users can update their own ticket deletions"
  on public.user_ticket_deletions for update to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "Users can delete their own ticket deletions"
  on public.user_ticket_deletions for delete to authenticated
  using (auth.uid() = user_id);

grant select, insert, update, delete on public.user_ticket_deletions to authenticated;
