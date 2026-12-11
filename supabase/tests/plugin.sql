-- Execute only in the disposable CI database AFTER supabase/schema.sql.
do $$
declare
  nk uuid;
  other uuid;
  v_license_id uuid;
  v_order_id uuid;
  v_user_id uuid;
  fulfilled uuid;
  again uuid;
  tmp uuid;
  tmp_release uuid;
  tmp_license uuid;
  paid uuid;
  paid_license uuid;
begin
  select id into nk from public.products where slug = 'neurokore';
  if nk is null then raise exception 'TEST FAILED: NEUROKORE product missing'; end if;
  if (select license_format from public.products where id = nk) <> 'v2' then
    raise exception 'TEST FAILED: NEUROKORE must keep the v2 licence format';
  end if;

  insert into public.plugin_licenses(product_id,email,key_hash,key_cipher,tier,max_devices,license_format)
  values (nk,'alpha@example.com','test-hash','test-cipher','alpha',2,'v2')
  returning id into v_license_id;

  perform public.plugin_activate('test-hash','v2:'||repeat('a',64),'neurokore');
  perform public.plugin_activate('test-hash','v2:'||repeat('a',64),'neurokore');
  if (select count(*) from public.plugin_devices where license_id=v_license_id) <> 1 then
    raise exception 'TEST FAILED: retry consumed a seat';
  end if;

  perform public.plugin_activate('test-hash','v2:'||repeat('b',64),'neurokore');
  begin
    perform public.plugin_activate('test-hash','v2:'||repeat('c',64),'neurokore');
    raise exception 'TEST FAILED: third device accepted';
  exception when others then
    if sqlerrm <> 'Device limit reached' then raise; end if;
  end;

  update public.plugin_licenses set revoked_at=now() where id=v_license_id;
  begin
    perform public.plugin_activate('test-hash','v2:'||repeat('a',64),'neurokore');
    raise exception 'TEST FAILED: revoked key accepted';
  exception when others then
    if sqlerrm <> 'License unavailable' then raise; end if;
  end;

  -- A key issued for one plugin must never activate another.
  insert into public.products(title,slug,kind,license_format)
  values ('NeuroMeter','neurometer','plugin','v3') returning id into other;
  begin
    perform public.plugin_activate('test-hash','v2:'||repeat('d',64),'neurometer');
    raise exception 'TEST FAILED: cross-product activation accepted';
  exception when others then
    if sqlerrm <> 'License unavailable' then raise; end if;
  end;

  insert into public.plugin_licenses(product_id,email,key_hash,key_cipher,tier,max_devices,license_format)
  values (other,'meter@example.com','meter-hash','test-cipher','full',2,'v3');
  perform public.plugin_activate('meter-hash','v2:'||repeat('e',64),'neurometer');

  v_user_id := gen_random_uuid();
  insert into auth.users(id) values (v_user_id);
  insert into public.plugin_orders(product_id,user_id,email,price_id,stripe_session)
  values (nk,v_user_id,'buyer@example.com','price_test','cs_test') returning id into v_order_id;
  fulfilled := public.plugin_fulfill(v_order_id,'cs_test','pi_test','paid-hash','cipher');
  again := public.plugin_fulfill(v_order_id,'cs_test','pi_test','other-hash','cipher');
  if fulfilled <> again then raise exception 'TEST FAILED: duplicate fulfillment'; end if;
  if (select count(*) from public.plugin_licenses where stripe_session='cs_test') <> 1 then
    raise exception 'TEST FAILED: duplicate key';
  end if;
  if (select license_format from public.plugin_licenses where stripe_session='cs_test') <> 'v2' then
    raise exception 'TEST FAILED: paid NEUROKORE licence must be v2';
  end if;

  if has_table_privilege('anon','public.plugin_licenses','SELECT') then
    raise exception 'TEST FAILED: anon can read keys';
  end if;
  if has_table_privilege('anon','public.plugin_product_secrets','SELECT') then
    raise exception 'TEST FAILED: anon can read product secrets';
  end if;
  if has_function_privilege('authenticated','public.plugin_activate(text,text,text)','EXECUTE') then
    raise exception 'TEST FAILED: public RPC access';
  end if;
  if has_function_privilege('anon','public.plugin_public_catalog()','EXECUTE') then
    raise exception 'TEST FAILED: privileged catalog must not be exposed to anonymous callers';
  end if;
  if has_function_privilege('authenticated','public.plugin_public_catalog()','EXECUTE') then
    raise exception 'TEST FAILED: privileged catalog must not be exposed to authenticated callers';
  end if;
  if not has_function_privilege('service_role','public.plugin_public_catalog()','EXECUTE') then
    raise exception 'TEST FAILED: service-role public website catalog unavailable';
  end if;
  -- Hidden product with an alpha licence, audit rows, release and abandoned
  -- checkout: commerce rows are deleted, but audit history MUST survive.
  insert into public.products(title,slug,kind,active)
  values ('Temp Plugin','temp-plugin','plugin',false) returning id into tmp;
  insert into public.plugin_releases(product_id,version,channel,status)
  values (tmp,'1.0.0','stable','draft') returning id into tmp_release;
  insert into public.plugin_release_artifacts(release_id,platform,architecture,package_type,filename,storage_key,filesize_bytes,sha256,validation_status)
  values (tmp_release,'windows-x64','x64','installer','temp.exe',
          'releases/temp-plugin/v1.0.0/windows-x64/temp.exe',1024,repeat('b',64),'validated');
  insert into public.plugin_download_events(product_id,release_id,platform,channel)
  values (tmp,tmp_release,'windows-x64','stable');
  insert into public.plugin_licenses(product_id,email,key_hash,key_cipher,tier,license_format)
  values (tmp,'temp@example.com','temp-hash','cipher','alpha','v3') returning id into tmp_license;
  insert into public.plugin_devices(license_id,device)
  values (tmp_license,'v2:'||repeat('c',64));
  insert into public.plugin_orders(product_id,user_id,email,price_id,stripe_session)
  values (tmp,v_user_id,'temp@example.com','price_temp','cs_temp');
  insert into public.plugin_admin_audit(product_id,action) values (tmp,'test.audit');

  perform public.plugin_delete_product(tmp);
  if exists (select 1 from public.products where id = tmp) then
    raise exception 'TEST FAILED: product not deleted';
  end if;
  if exists (select 1 from public.plugin_releases where id = tmp_release) then
    raise exception 'TEST FAILED: releases not deleted';
  end if;
  if exists (select 1 from public.plugin_licenses where id = tmp_license) then
    raise exception 'TEST FAILED: licences not deleted';
  end if;
  if exists (select 1 from public.plugin_orders where stripe_session = 'cs_temp') then
    raise exception 'TEST FAILED: abandoned order not deleted';
  end if;
  if exists (select 1 from public.plugin_admin_audit where product_id = tmp) then
    raise exception 'TEST FAILED: audit product FK was not detached after deletion';
  end if;
  if not exists (select 1 from public.plugin_admin_audit
      where action = 'test.audit' and product_id is null) then
    raise exception 'TEST FAILED: product deletion destroyed historical audit records';
  end if;
  if not exists (select 1 from public.plugin_admin_audit
      where action = 'row.products.delete' and target = tmp::text and product_id is null) then
    raise exception 'TEST FAILED: product deletion was not audited atomically';
  end if;

  -- A public product cannot be deleted.
  update public.products set active = true where id = other;
  begin
    perform public.plugin_delete_product(other);
    raise exception 'TEST FAILED: public product deleted';
  exception when others then
    if sqlerrm <> 'Hide the product before deleting it' then raise; end if;
  end;
  update public.products set active = false where id = other;

  -- A product with a paid (fulfilled) order cannot be deleted.
  insert into public.products(title,slug,kind,active)
  values ('Paid Plugin','paid-plugin','plugin',false) returning id into paid;
  insert into public.plugin_licenses(product_id,email,key_hash,key_cipher,tier,license_format)
  values (paid,'paid@example.com','paid-product-hash','cipher','full','v3') returning id into paid_license;
  insert into public.plugin_orders(product_id,user_id,email,price_id,stripe_session,license_id)
  values (paid,v_user_id,'paid@example.com','price_paid','cs_paid',paid_license);
  begin
    perform public.plugin_delete_product(paid);
    raise exception 'TEST FAILED: paid product deleted';
  exception when others then
    if sqlerrm <> 'Product has paid orders' then raise; end if;
  end;
end $$;





-- Sender block contract: exact scope, idempotency, privacy and transactional audit.
do $$
declare
  v_actor uuid;
  v_case uuid;
  v_email_rule uuid;
  v_domain_rule uuid;
begin
  select id into v_actor from auth.users limit 1;
  if v_actor is null then raise exception 'TEST FAILED: actor fixture missing'; end if;
  insert into public.plugin_contact_requests(name,email,subject,message)
    values ('Fixture','Spam@Example.invalid','Fixture','Synthetic contact message') returning id into v_case;
  perform public.set_contact_sender_block(v_actor,'email',v_case,true);
  perform public.set_contact_sender_block(v_actor,'email',v_case,true);
  select id into v_email_rule from public.contact_sender_blocks where kind='email' and value='spam@example.invalid';
  if v_email_rule is null or (select count(*) from public.plugin_admin_audit where target=v_email_rule::text and action='contact.sender_block') <> 1 then
    raise exception 'TEST FAILED: email block normalization or idempotency';
  end if;
  perform public.set_contact_sender_block(v_actor,'domain',v_case,true);
  select id into v_domain_rule from public.contact_sender_blocks where kind='domain' and value='example.invalid';
  if v_domain_rule is null then raise exception 'TEST FAILED: domain block missing'; end if;
  if has_table_privilege('anon','public.contact_sender_blocks','SELECT')
    or has_table_privilege('authenticated','public.contact_sender_blocks','SELECT')
    or has_function_privilege('anon','public.set_contact_sender_block(uuid,text,uuid,boolean)','EXECUTE')
    or has_function_privilege('authenticated','public.set_contact_sender_block(uuid,text,uuid,boolean)','EXECUTE') then
    raise exception 'TEST FAILED: block rules exposed';
  end if;
  perform public.set_contact_sender_block(v_actor,'email',v_email_rule,false);
  perform public.set_contact_sender_block(v_actor,'email',v_email_rule,false);
  if exists (select 1 from public.contact_sender_blocks where id=v_email_rule)
    or not exists (select 1 from public.contact_sender_blocks where id=v_domain_rule)
    or not exists (select 1 from public.plugin_contact_requests where id=v_case) then
    raise exception 'TEST FAILED: unblock or historical preservation';
  end if;
  perform public.set_contact_sender_block(v_actor,'domain',v_domain_rule,false);
  delete from public.plugin_contact_requests where id=v_case;
end $$;

-- Verify the audit contract on the disposable PostgreSQL fixture.
DO $atomic_audit$
BEGIN
  IF NOT public.plugin_durable_audit_ready() THEN
    RAISE EXCEPTION 'TEST FAILED: one or more durable plugin audit triggers are absent';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.plugin_admin_audit
                 WHERE action = 'row.plugin_licenses.insert') THEN
    RAISE EXCEPTION 'TEST FAILED: licence insertion did not write an audit row';
  END IF;
  IF EXISTS (SELECT 1 FROM public.plugin_admin_audit
             WHERE detail::text LIKE '%test-cipher%' OR detail::text LIKE '%meter-hash%') THEN
    RAISE EXCEPTION 'TEST FAILED: audit exposed secret licence values';
  END IF;
END
$atomic_audit$;

-- A failing journal insert must roll the parent mutation back in the SAME
-- transaction. This fixture lives only in the disposable CI database.
CREATE FUNCTION public.test_reject_durable_audit()
RETURNS trigger LANGUAGE plpgsql AS $reject$
BEGIN
  RAISE EXCEPTION 'forced audit storage failure';
END
$reject$;

CREATE TRIGGER test_reject_durable_audit
BEFORE INSERT ON public.plugin_admin_audit
FOR EACH ROW EXECUTE FUNCTION public.test_reject_durable_audit();

DO $rollback_test$
BEGIN
  BEGIN
    INSERT INTO public.products(title,slug,kind,active)
    VALUES ('Audit rollback test', 'test-audit-must-rollback', 'plugin', false);
    RAISE EXCEPTION 'TEST FAILED: product insert succeeded with a broken audit journal';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'forced audit storage failure' THEN RAISE; END IF;
  END;
  IF EXISTS (SELECT 1 FROM public.products WHERE slug = 'test-audit-must-rollback') THEN
    RAISE EXCEPTION 'TEST FAILED: write committed despite failed audit storage';
  END IF;
END
$rollback_test$;

DROP TRIGGER test_reject_durable_audit ON public.plugin_admin_audit;
DROP FUNCTION public.test_reject_durable_audit();

-- Exercise real authenticated CMS authorization and trusted service actor forwarding.
-- These synthetic identities exist only within a rolled-back disposable fixture.
BEGIN;
CREATE OR REPLACE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE
AS $$ SELECT NULLIF(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
GRANT USAGE ON SCHEMA auth TO authenticated, service_role;
INSERT INTO auth.users(id) VALUES
  ('11111111-1111-4111-8111-111111111111'),
  ('22222222-2222-4222-8222-222222222222');
INSERT INTO public.profiles(id,role) VALUES ('11111111-1111-4111-8111-111111111111','admin')
  ON CONFLICT (id) DO UPDATE SET role = 'admin';
SELECT set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
SELECT set_config('request.headers','{"x-neuroklast-audit-actor":"22222222-2222-4222-8222-222222222222"}',true);
SET LOCAL ROLE authenticated;
UPDATE public.products SET title = 'Authenticated CMS audit fixture' WHERE slug = 'neurometer';
RESET ROLE;
DO $authenticated_audit$
BEGIN
  IF has_table_privilege('authenticated','public.plugin_admin_audit','INSERT')
    OR has_schema_privilege('authenticated','plugin_audit_private','USAGE')
    OR has_function_privilege('authenticated','plugin_audit_private.plugin_durable_audit_row()','EXECUTE')
    OR has_function_privilege('anon','plugin_audit_private.plugin_durable_audit_row()','EXECUTE') THEN
    RAISE EXCEPTION 'TEST FAILED: audit write privileges exposed';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.plugin_admin_audit a JOIN public.products p ON a.product_id=p.id
    WHERE p.slug='neurometer' AND p.title='Authenticated CMS audit fixture'
      AND a.action='row.products.update' AND a.actor='11111111-1111-4111-8111-111111111111') THEN
    RAISE EXCEPTION 'TEST FAILED: authenticated admin update missing verified actor';
  END IF;
  IF EXISTS (SELECT 1 FROM public.plugin_admin_audit WHERE action='row.products.update'
      AND actor='22222222-2222-4222-8222-222222222222') THEN
    RAISE EXCEPTION 'TEST FAILED: authenticated caller spoofed actor header';
  END IF;
END
$authenticated_audit$;
SET LOCAL ROLE service_role;
UPDATE public.products SET title = 'Trusted service audit fixture' WHERE slug = 'neurometer';
RESET ROLE;
DO $trusted_service_audit$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.plugin_admin_audit a JOIN public.products p ON a.product_id=p.id
    WHERE p.slug='neurometer' AND p.title='Trusted service audit fixture'
      AND a.action='row.products.update' AND a.actor='22222222-2222-4222-8222-222222222222') THEN
    RAISE EXCEPTION 'TEST FAILED: trusted service actor forwarding missing';
  END IF;
END
$trusted_service_audit$;
ALTER TABLE public.products ENABLE REPLICA TRIGGER plugin_durable_audit;
DO $readiness$
BEGIN
  IF public.plugin_durable_audit_ready() THEN
    RAISE EXCEPTION 'TEST FAILED: replica-only trigger accepted as ready';
  END IF;
END
$readiness$;
ROLLBACK;
