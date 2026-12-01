-- Password-reset links created by an admin to send by hand (owner request, Dec 2026), for
-- when no email service is set up. Like invite links, each is recorded here and the link
-- itself is never stored. The link only lets someone choose a new password: sign-in still
-- needs their authenticator.
create function public.record_reset_link(p_staff_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'Only an admin can create a reset link.' using errcode = '42501';
  end if;

  if p_staff_id = auth.uid() then
    raise exception 'Use Forgot password, or ask another admin, to reset your own password.'
      using errcode = 'RX007';
  end if;

  if not exists (select 1 from public.staff s where s.id = p_staff_id and s.is_active) then
    raise exception 'That staff member wasn''t found.' using errcode = 'RX007';
  end if;

  insert into public.audit_log (actor, actor_label, table_name, row_pk, action, new_row)
  values (
    auth.uid(),
    'reset:link',
    'staff',
    p_staff_id::text,
    'UPDATE',
    jsonb_build_object('event', 'reset_link_created')
  );
end;
$$;

revoke all on function public.record_reset_link(uuid) from public, anon;
grant execute on function public.record_reset_link(uuid) to authenticated;
