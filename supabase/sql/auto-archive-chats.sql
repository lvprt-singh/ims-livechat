-- Auto-archive chats with no messages for 30 days.
-- Run once in the Supabase dashboard SQL editor. Safe to re-run.
--
-- "Archived" uses the existing 'closed' status: the app's chat list only
-- shows 'open' chats, and receive-email already reopens 'closed' ones.

-- 1. Any new message reopens its chat, whoever sends it: a customer coming
--    back through the widget or by email, a quote form, or a mechanic.
create or replace function public.reopen_chat_on_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.chats
     set status = 'open'
   where id = new.chat_id
     and status = 'closed';
  return new;
end;
$$;

drop trigger if exists reopen_chat_on_message on public.messages;
create trigger reopen_chat_on_message
  after insert on public.messages
  for each row execute function public.reopen_chat_on_message();

-- 2. Daily at 16:00 UTC (2–3am Melbourne), close chats inactive for 30 days.
--    Scheduling under an existing name replaces that job.
select cron.schedule(
  'archive-inactive-chats',
  '0 16 * * *',
  $$
  update public.chats
     set status = 'closed'
   where status = 'open'
     and coalesce(last_message_at, created_at) < now() - interval '30 days'
  $$
);

-- 3. Archive the existing backlog now rather than waiting for the first run.
update public.chats
   set status = 'closed'
 where status = 'open'
   and coalesce(last_message_at, created_at) < now() - interval '30 days';
