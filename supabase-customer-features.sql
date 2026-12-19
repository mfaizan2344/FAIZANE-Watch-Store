-- FAIZANÉ customer cancellation, returns, reviews and feedback
-- Run once in Supabase Dashboard > SQL Editor > New query.

alter table public.orders
  add column if not exists delivered_at timestamptz,
  add column if not exists return_requested_at timestamptz,
  add column if not exists cancellation_requested_at timestamptz;

create or replace function public.set_order_delivered_at()
returns trigger language plpgsql as $$
begin
  if new.order_status = 'delivered' and old.order_status is distinct from 'delivered' then
    new.delivered_at := coalesce(new.delivered_at, now());
  end if;
  return new;
end;
$$;

drop trigger if exists orders_set_delivered_at on public.orders;
create trigger orders_set_delivered_at
before update of order_status on public.orders
for each row execute function public.set_order_delivered_at();

create table if not exists public.product_reviews (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  customer_name text not null check (char_length(trim(customer_name)) between 2 and 80),
  rating integer not null check (rating between 1 and 5),
  review_text text not null check (char_length(trim(review_text)) between 5 and 1200),
  created_at timestamptz not null default now(),
  is_approved boolean not null default true
);
alter table public.product_reviews enable row level security;
drop policy if exists "Public can read approved product reviews" on public.product_reviews;
create policy "Public can read approved product reviews" on public.product_reviews
for select to anon, authenticated using (is_approved = true);
drop policy if exists "Customers can submit product reviews" on public.product_reviews;
create policy "Customers can submit product reviews" on public.product_reviews
for insert to anon, authenticated with check (
  is_approved = true
  and char_length(trim(customer_name)) between 2 and 80
  and rating between 1 and 5
  and char_length(trim(review_text)) between 5 and 1200
);

create table if not exists public.customer_feedback (
  id uuid primary key default gen_random_uuid(),
  customer_name text not null check (char_length(trim(customer_name)) between 2 and 80),
  rating integer not null check (rating between 1 and 5),
  feedback_text text not null check (char_length(trim(feedback_text)) between 5 and 1500),
  created_at timestamptz not null default now()
);
alter table public.customer_feedback enable row level security;
drop policy if exists "Customers can submit feedback" on public.customer_feedback;
create policy "Customers can submit feedback" on public.customer_feedback
for insert to anon, authenticated with check (
  char_length(trim(customer_name)) between 2 and 80
  and rating between 1 and 5
  and char_length(trim(feedback_text)) between 5 and 1500
);

create or replace function public.get_customer_order(p_order_id uuid, p_phone text)
returns jsonb language plpgsql security definer
set search_path = public, pg_temp as $$
declare v_order public.orders%rowtype;
begin
  select * into v_order from public.orders
  where id = p_order_id and regexp_replace(customer_phone, '[^0-9]', '', 'g') = regexp_replace(coalesce(p_phone,''), '[^0-9]', '', 'g');
  if not found then raise exception 'Order not found. Check your order reference and phone number.'; end if;
  return jsonb_build_object(
    'id',v_order.id,'order_status',v_order.order_status,'created_at',v_order.created_at,
    'delivered_at',v_order.delivered_at,'total',v_order.total,
    'can_cancel',(now() <= v_order.created_at + interval '12 hours' and v_order.order_status in ('received','processing')),
    'can_return',(v_order.order_status = 'delivered' and v_order.delivered_at is not null and now() <= v_order.delivered_at + interval '7 days')
  );
end;
$$;

create or replace function public.request_customer_order_action(p_order_id uuid, p_phone text, p_action text)
returns text language plpgsql security definer
set search_path = public, pg_temp as $$
declare v_order public.orders%rowtype;
begin
  if p_action not in ('cancel','return') then raise exception 'Invalid request.'; end if;
  select * into v_order from public.orders
  where id = p_order_id and regexp_replace(customer_phone, '[^0-9]', '', 'g') = regexp_replace(coalesce(p_phone,''), '[^0-9]', '', 'g')
  for update;
  if not found then raise exception 'Order not found. Check your order reference and phone number.'; end if;

  if p_action = 'cancel' then
    if now() > v_order.created_at + interval '12 hours' then
      raise exception 'The 12-hour cancellation window has expired.';
    end if;
    if v_order.order_status not in ('received','processing') then
      raise exception 'This order can no longer be cancelled online.';
    end if;
    update public.orders set order_status='cancelled', cancellation_requested_at=now()
    where id=p_order_id;
    return 'Your order has been cancelled successfully.';
  else
    if v_order.order_status <> 'delivered' or v_order.delivered_at is null then
      raise exception 'A return can only be requested after delivery.';
    end if;
    if now() > v_order.delivered_at + interval '7 days' then
      raise exception 'The 7-day return window has expired.';
    end if;
    if v_order.return_requested_at is not null or v_order.order_status='return_requested' then
      raise exception 'A return request has already been submitted.';
    end if;
    update public.orders set order_status='return_requested', return_requested_at=now()
    where id=p_order_id;
    return 'Your return request has been submitted. Our team will contact you.';
  end if;
end;
$$;

revoke all on function public.get_customer_order(uuid,text) from public;
revoke all on function public.request_customer_order_action(uuid,text,text) from public;
grant execute on function public.get_customer_order(uuid,text) to anon, authenticated;
grant execute on function public.request_customer_order_action(uuid,text,text) to anon, authenticated;
