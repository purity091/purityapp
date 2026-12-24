-- Booking archive and restore support.
-- Run after supabase_soft_delete.sql on existing databases.

begin;

alter table public.bookings
  add column if not exists archived_from_status text;

create index if not exists bookings_archived_created_at_idx
  on public.bookings(created_at desc, id desc)
  where deleted_at is not null;

-- Keep archive/restore actions visible in the existing admin audit trail.
alter table public.admin_booking_audit_log
  drop constraint if exists admin_booking_audit_log_action_check;
alter table public.admin_booking_audit_log
  add constraint admin_booking_audit_log_action_check
  check (action in ('status_changed', 'deleted', 'restored'));

create or replace function public.archive_booking(p_booking_id uuid)
returns public.bookings
language plpgsql
security definer
set search_path = public
as $$
declare
  archived_booking public.bookings;
begin
  if not public.is_admin() then
    raise exception 'Admin access required';
  end if;

  update public.bookings
  set archived_from_status = status,
      deleted_at = coalesce(deleted_at, timezone('utc'::text, now())),
      status = 'cancelled'
  where id = p_booking_id and deleted_at is null
  returning * into archived_booking;

  if not found then
    raise exception 'Booking was not found or is already archived';
  end if;

  return archived_booking;
end;
$$;

create or replace function public.restore_booking(p_booking_id uuid)
returns public.bookings
language plpgsql
security definer
set search_path = public
as $$
declare
  restored_booking public.bookings;
begin
  if not public.is_admin() then
    raise exception 'Admin access required';
  end if;

  update public.bookings
  set status = coalesce(archived_from_status, status),
      archived_from_status = null,
      deleted_at = null
  where id = p_booking_id and deleted_at is not null
  returning * into restored_booking;

  if not found then
    raise exception 'Booking was not found or is already active';
  end if;

  return restored_booking;
end;
$$;

-- Preserve the old RPC for clients that may still call it, while routing it
-- through the new archive behavior.
create or replace function public.soft_delete_booking(p_booking_id uuid)
returns public.bookings
language plpgsql
security definer
set search_path = public
as $$
begin
  return public.archive_booking(p_booking_id);
end;
$$;

revoke all on function public.archive_booking(uuid) from public;
revoke all on function public.restore_booking(uuid) from public;
revoke all on function public.soft_delete_booking(uuid) from public;
grant execute on function public.archive_booking(uuid) to authenticated;
grant execute on function public.restore_booking(uuid) to authenticated;
grant execute on function public.soft_delete_booking(uuid) to authenticated;

-- Replace the previous five-column result with an active total and an archive
-- total. Dropping first is required because PostgreSQL cannot change a
-- function's table return type with CREATE OR REPLACE FUNCTION.
drop function if exists public.get_booking_stats();
create function public.get_booking_stats()
returns table (
  total bigint,
  pending bigint,
  confirmed bigint,
  completed bigint,
  cancelled bigint,
  archived bigint
)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'Admin access required';
  end if;

  return query
  select
    count(*) filter (where deleted_at is null)::bigint,
    count(*) filter (where deleted_at is null and status = 'pending')::bigint,
    count(*) filter (where deleted_at is null and status = 'confirmed')::bigint,
    count(*) filter (where deleted_at is null and status = 'completed')::bigint,
    count(*) filter (where deleted_at is null and status = 'cancelled')::bigint,
    count(*) filter (where deleted_at is not null)::bigint
  from public.bookings;
end;
$$;

revoke all on function public.get_booking_stats() from public;
grant execute on function public.get_booking_stats() to authenticated;

create or replace function public.audit_booking_change()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    return new;
  end if;

  if tg_op = 'DELETE' then
    insert into public.admin_booking_audit_log (booking_id, admin_user_id, customer_name, service_name, action, from_status)
    values (old.id, auth.uid(), old.customer_name, old.service_name, 'deleted', old.status);
    return old;
  end if;

  if old.deleted_at is null and new.deleted_at is not null then
    insert into public.admin_booking_audit_log (booking_id, admin_user_id, customer_name, service_name, action, from_status)
    values (new.id, auth.uid(), new.customer_name, new.service_name, 'deleted', old.status);
  elsif old.deleted_at is not null and new.deleted_at is null then
    insert into public.admin_booking_audit_log (booking_id, admin_user_id, customer_name, service_name, action, from_status, to_status)
    values (new.id, auth.uid(), new.customer_name, new.service_name, 'restored', old.status, new.status);
  elsif old.status is distinct from new.status then
    insert into public.admin_booking_audit_log (booking_id, admin_user_id, customer_name, service_name, action, from_status, to_status)
    values (new.id, auth.uid(), new.customer_name, new.service_name, 'status_changed', old.status, new.status);
  end if;
  return new;
end;
$$;

drop trigger if exists bookings_admin_audit on public.bookings;
create trigger bookings_admin_audit
  after update of status, deleted_at, archived_from_status or delete on public.bookings
  for each row execute function public.audit_booking_change();

notify pgrst, 'reload schema';

commit;
