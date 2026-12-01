
create table public.japan_tsmc_ledger (
 id uuid primary key default gen_random_uuid(),
 entry_type text not null check(entry_type in ('expense','transfer')),
 title text not null check(length(trim(title)) between 1 and 160),
 currency text not null default 'TWD' check(currency in ('TWD','JPY')),
 amount bigint not null check(amount between 1 and 10000000000),
 payer text not null check(payer in ('Sam','家賢','沛霖','子穎')),
 recipient text check(recipient in ('Sam','家賢','沛霖','子穎')),
 shares jsonb not null default '{}'::jsonb,
 split_mode text not null default 'equal' check(split_mode in ('equal','custom')),
 spent_on date not null default current_date,
 note text not null default '' check(length(note)<=2000),
 edited_by text not null check(edited_by in ('Sam','家賢','沛霖','子穎')),
 revision integer not null default 1 check(revision>0),
 archived boolean not null default false,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 check((entry_type='expense' and recipient is null) or (entry_type='transfer' and recipient is not null and payer<>recipient and shares='{}'::jsonb))
);
create function public.japan_ledger_validate() returns trigger language plpgsql security invoker set search_path='' as $$
declare p text; v jsonb; total bigint:=0; n integer:=0;
begin
 if jsonb_typeof(NEW.shares)<>'object' then raise exception 'Invalid shares'; end if;
 if NEW.entry_type='expense' then
 for p,v in select * from jsonb_each(NEW.shares) loop
 if p not in ('Sam','家賢','沛霖','子穎') or jsonb_typeof(v)<>'number' or v::text !~ '^[0-9]+$' then raise exception 'Invalid share'; end if;
 if (v::text)::numeric>10000000000 then raise exception 'Share too large'; end if;
 total:=total+(v::text)::bigint; n:=n+1;
 end loop;
 if n=0 or total<>NEW.amount then raise exception 'Shares must add up to total'; end if;
 end if;
 if TG_OP='UPDATE' then NEW.revision:=OLD.revision+1; NEW.updated_at:=now(); end if;
 return NEW;
end; $$;
revoke all on function public.japan_ledger_validate() from public,anon,authenticated;
create trigger japan_ledger_validate before insert or update on public.japan_tsmc_ledger for each row execute function public.japan_ledger_validate();
alter table public.japan_tsmc_ledger enable row level security;
revoke all on public.japan_tsmc_ledger from anon,authenticated;
grant select,insert,update on public.japan_tsmc_ledger to anon;
create policy japan_ledger_read on public.japan_tsmc_ledger for select to anon using(true);
create policy japan_ledger_insert on public.japan_tsmc_ledger for insert to anon with check(true);
create policy japan_ledger_update on public.japan_tsmc_ledger for update to anon using(true) with check(true);

