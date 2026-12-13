-- Indexes for the app's frequent queries, to cut Disk IO.
-- Run once in the Supabase dashboard SQL editor. Safe to re-run.
-- Tables are small, so each build should take well under a second.

-- Loading a chat thread (app + widget), the chat list's latest-message
-- preview, and the customer-email cron all look up messages by chat.
create index if not exists messages_chat_id_created_at_idx
  on public.messages (chat_id, created_at);

-- Chat list: open chats, newest first.
create index if not exists chats_status_last_message_at_idx
  on public.chats (status, last_message_at desc);

-- Widget: find a returning customer's open chat.
create index if not exists chats_customer_id_idx
  on public.chats (customer_id);

-- Customer-email cron (every minute): mechanic messages still to be emailed.
-- Partial, so it only holds the handful of pending rows.
create index if not exists messages_pending_email_idx
  on public.messages (chat_id)
  where pending_email_send;
