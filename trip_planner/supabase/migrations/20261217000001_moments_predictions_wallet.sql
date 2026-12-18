-- Migration: Moments Prediction & Reward System + In-App Wallet
-- ADR: docs/04-architecture/architecture-decisions/ADR-0003-moments-prediction-reward-system.md

create table if not exists public.yatra_wallets (
  user_id uuid primary key references auth.users(id) on delete cascade,
  points_balance integer not null default 500 check (points_balance >= 0),
  withdrawable_inr numeric(12, 2) not null default 0 check (withdrawable_inr >= 0),
  total_earned_points integer not null default 0 check (total_earned_points >= 0),
  updated_at timestamptz not null default now()
);

alter table public.yatra_wallets enable row level security;

create policy "Users can view their own wallet"
  on public.yatra_wallets for select
  using (auth.uid() = user_id);

create table if not exists public.yatra_wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  tx_type text not null check (tx_type in ('entry_debit', 'reward_credit', 'conversion', 'withdrawal', 'bonus')),
  points_delta integer not null default 0,
  inr_delta numeric(12, 2) not null default 0,
  reference_id text,
  description text not null,
  created_at timestamptz not null default now()
);

alter table public.yatra_wallet_transactions enable row level security;

create policy "Users can view their own wallet transactions"
  on public.yatra_wallet_transactions for select
  using (auth.uid() = user_id);

create table if not exists public.moment_predictions (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references auth.users(id) on delete cascade,
  question text not null,
  media_url text,
  entry_amount integer not null default 100 check (entry_amount >= 0),
  max_participants integer,
  starts_at timestamptz not null default now(),
  closes_at timestamptz not null,
  result_at timestamptz,
  status text not null default 'active' check (status in ('active', 'locked', 'result_pending', 'result_declared', 'completed')),
  winning_option_id uuid,
  created_at timestamptz not null default now()
);

alter table public.moment_predictions enable row level security;

create policy "Anyone can view moment predictions"
  on public.moment_predictions for select
  using (true);

create policy "Authenticated users can create predictions"
  on public.moment_predictions for insert
  with check (auth.uid() = creator_id);

create table if not exists public.moment_prediction_options (
  id uuid primary key default gen_random_uuid(),
  prediction_id uuid not null references public.moment_predictions(id) on delete cascade,
  label text not null,
  option_text text not null,
  votes_count integer not null default 0 check (votes_count >= 0)
);

alter table public.moment_prediction_options enable row level security;

create policy "Anyone can view prediction options"
  on public.moment_prediction_options for select
  using (true);

create table if not exists public.moment_prediction_entries (
  id uuid primary key default gen_random_uuid(),
  prediction_id uuid not null references public.moment_predictions(id) on delete cascade,
  option_id uuid not null references public.moment_prediction_options(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  entry_amount integer not null check (entry_amount >= 0),
  rank_position integer,
  reward_points integer not null default 0,
  created_at timestamptz not null default now(),
  unique (prediction_id, user_id)
);

alter table public.moment_prediction_entries enable row level security;

create policy "Users can view their own prediction entries"
  on public.moment_prediction_entries for select
  using (auth.uid() = user_id);

create table if not exists public.yatra_withdrawal_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  amount_inr numeric(12, 2) not null check (amount_inr > 0),
  payout_method text not null,
  status text not null default 'pending' check (status in ('pending', 'completed', 'failed')),
  created_at timestamptz not null default now()
);

alter table public.yatra_withdrawal_requests enable row level security;

create policy "Users can view their own withdrawal requests"
  on public.yatra_withdrawal_requests for select
  using (auth.uid() = user_id);

-- Atomic participation RPC preventing duplicate entries & balance manipulation
create or replace function public.participate_in_prediction(
  p_prediction_id uuid,
  p_option_id uuid
) returns void
language plpgsql
security definer
as $$
declare
  v_user_id uuid := auth.uid();
  v_entry_amount integer;
  v_status text;
  v_closes_at timestamptz;
begin
  if v_user_id is null then
    raise exception 'Unauthorized';
  end if;

  select entry_amount, status, closes_at
  into v_entry_amount, v_status, v_closes_at
  from public.moment_predictions
  where id = p_prediction_id
  for update;

  if not found then
    raise exception 'Prediction not found';
  end if;

  if v_status <> 'active' or now() >= v_closes_at then
    raise exception 'Prediction is locked';
  end if;

  insert into public.yatra_wallets (user_id) values (v_user_id)
  on conflict (user_id) do nothing;

  update public.yatra_wallets
  set points_balance = points_balance - v_entry_amount,
      updated_at = now()
  where user_id = v_user_id and points_balance >= v_entry_amount;

  if not found then
    raise exception 'Insufficient points balance';
  end if;

  insert into public.moment_prediction_entries (prediction_id, option_id, user_id, entry_amount)
  values (p_prediction_id, p_option_id, v_user_id, v_entry_amount);

  update public.moment_prediction_options
  set votes_count = votes_count + 1
  where id = p_option_id and prediction_id = p_prediction_id;

  insert into public.yatra_wallet_transactions (user_id, tx_type, points_delta, reference_id, description)
  values (v_user_id, 'entry_debit', -v_entry_amount, p_prediction_id::text, 'Prediction participation entry');
end;
$$;
