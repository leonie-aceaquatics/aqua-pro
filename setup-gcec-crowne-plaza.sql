-- AquaPro — GCEC (Crowne Plaza Geelong) indoor heated lap pool, monthly service.
-- From Service Agreement ACE-2026-GCEC-SA-001: one visit a month from Thursday 26 Nov 2026,
-- 12 months, $200 + GST a visit.
--
-- Run once. Safe to re-run: it finds the site by name and won't add anything twice.
--
-- The site sits under Ace Aquatics, like AAMI Park. When the tech finishes the visit in the app
-- (Finish shift), the site visit report goes to the office inbox: every checklist item done or
-- not done, the water test with LSI, chemicals added, photos, faults and recommendations. Forward
-- it to the client contact once Plenary confirm who that is.
--
-- The tech sees the standard all-sites list (testing, LSI, baskets, filter, vacuum, controller
-- calibration and so on) plus the GCEC items below, which cover the rest of Section 2 of the
-- agreement. Volume is not in the agreement: add it once measured, or the dose calculator has
-- nothing to work from.

-- ── 1. The site ──────────────────────────────────────────────────────────────
-- Takes the next free AQ number, so it can't clash with a site added in the app.
do $$
declare next_code text;
begin
  if not exists (select 1 from pools where name = 'GCEC Crowne Plaza Geelong – Lap Pool') then
    select 'AQ-' || lpad((coalesce(max(substring(site_code from 'AQ-(\d{3})')::int), 0) + 1)::text, 3, '0') || '-A'
      into next_code from pools where site_code ~ '^AQ-\d{3}';
    insert into pools (org_id, site_code, name, address, suburb, state, postcode,
                       pool_type, sanitiser_type, volume_litres, is_commercial,
                       owner_name, notes)
    select o.id, next_code, 'GCEC Crowne Plaza Geelong – Lap Pool', '33 Smythe Street', 'Geelong', 'VIC', '3220',
           'indoor', 'uv_chlorine', null, true,
           'Plenary Conventions (GCEC) Hotel Operations Pty Ltd',
           'Indoor heated lap pool. Monthly service under ACE-2026-GCEC-SA-001 from 26 Nov 2026 ($200 + GST a visit). '
           || 'ProMinent UV. Microbiology $300 + GST a sample, call outs $200 business hours / $400 out of hours: charge extra. '
           || 'Site staff do the daily testing; Ace does the monthly service. Volume TBC. Client contact TBC.'
    from organisations o where o.slug = 'ace-aquatics';
  end if;
end $$;

-- ── 2. The GCEC checklist, on top of the standard list ───────────────────────
-- Sort orders slot each item in beside the standard task it belongs with.
insert into site_tasks (org_id, pool_id, label, category, sort_order, photos_required)
select p.org_id, p.id, v.label, v.category, v.ord, v.photos
from pools p
cross join (values
  ('Monthly service: take a photo of the pool on arrival',                                      'Arrival',         12, 1),
  ('LSI balanced: between -0.3 and +0.3, adjust calcium, alkalinity or pH if not',              'Water quality',  122, 0),
  ('Record filter pressure before and after backwash',                                         'Filtration',     202, 0),
  ('Inspect ProMinent UV system: running, lamp status and hours, no alarms',                    'Equipment',      212, 0),
  ('Inspect dosing pumps, heating and plant room equipment, report any faults or leaks',       'Equipment',      214, 0),
  ('Check chemical stock levels and arrange a delivery if needed',                             'Chemical dosing', 152, 0),
  ('Record results and actions in the GCEC site log book',                                     'Compliance',     312, 0),
  ('Write any corrective actions or recommended works in AquaPro (Recommendations)',           'Compliance',     335, 0),
  ('Take a photo of the pool on departure',                                                    'Departure',      345, 1),
  ('Finish shift in AquaPro so the service report is sent',                                    'Departure',      370, 0)
) as v(label, category, ord, photos)
where p.name = 'GCEC Crowne Plaza Geelong – Lap Pool'
  and not exists (select 1 from site_tasks t where t.label = v.label and t.pool_id = p.id and t.is_active);

notify pgrst, 'reload schema';

-- Check: the site and its own checklist items (the standard list shows as well).
select p.site_code, p.name, t.sort_order, t.category, t.label, t.photos_required
from pools p left join site_tasks t on t.pool_id = p.id and t.is_active
where p.name = 'GCEC Crowne Plaza Geelong – Lap Pool'
order by t.sort_order;
