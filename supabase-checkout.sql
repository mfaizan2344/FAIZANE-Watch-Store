-- FAIZANÉ secure COD checkout RPC
-- Run this once in Supabase SQL Editor. It creates orders only after checking active products and stock.
create or replace function public.place_store_order(
  p_customer jsonb,
  p_items jsonb,
  p_payment_method text default 'cod'
) returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_order_id uuid;
  v_subtotal numeric(12,2) := 0;
  v_shipping numeric(12,2) := 0;
  v_item jsonb;
  v_product public.products%rowtype;
  v_qty integer;
begin
  if p_payment_method <> 'cod' then
    raise exception 'Only Cash on Delivery is currently available';
  end if;
  if coalesce(length(trim(p_customer->>'name')),0) < 2
     or coalesce(length(trim(p_customer->>'phone')),0) < 8
     or coalesce(length(trim(p_customer->>'address')),0) < 8
     or coalesce(length(trim(p_customer->>'city')),0) < 2 then
    raise exception 'Please provide valid customer and delivery details';
  end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) < 1 or jsonb_array_length(p_items) > 20 then
    raise exception 'Invalid order items';
  end if;

  -- Lock each product row while validating stock and calculating the server-side total.
  for v_item in select value from jsonb_array_elements(p_items)
  loop
    v_qty := (v_item->>'quantity')::integer;
    if v_qty < 1 or v_qty > 10 then raise exception 'Invalid item quantity'; end if;
    select * into v_product from public.products
      where id = (v_item->>'product_id')::uuid and is_active = true
      for update;
    if not found then raise exception 'A selected product is unavailable'; end if;
    if v_product.stock_quantity < v_qty then raise exception 'Insufficient stock for %', v_product.name; end if;
    v_subtotal := v_subtotal + (v_product.price * v_qty);
  end loop;

  v_shipping := case when v_subtotal >= 20000 then 0 else 250 end;
  insert into public.orders(customer_name,customer_phone,customer_email,shipping_address,city,subtotal,shipping_fee,total,payment_method,payment_status,order_status)
  values(trim(p_customer->>'name'),trim(p_customer->>'phone'),nullif(trim(coalesce(p_customer->>'email','')),''),trim(p_customer->>'address'),trim(p_customer->>'city'),v_subtotal,v_shipping,v_subtotal+v_shipping,'cod','pending','received')
  returning id into v_order_id;

  for v_item in select value from jsonb_array_elements(p_items)
  loop
    v_qty := (v_item->>'quantity')::integer;
    select * into v_product from public.products where id=(v_item->>'product_id')::uuid for update;
    insert into public.order_items(order_id,product_id,product_name,unit_price,quantity)
    values(v_order_id,v_product.id,v_product.name,v_product.price,v_qty);
    update public.products set stock_quantity=stock_quantity-v_qty,updated_at=now() where id=v_product.id;
  end loop;
  return v_order_id;
end;
$$;

revoke all on function public.place_store_order(jsonb,jsonb,text) from public;
grant execute on function public.place_store_order(jsonb,jsonb,text) to anon, authenticated;
