-- Purity localized catalog API contract.
-- Run after supabase_catalog.sql, supabase_soft_delete.sql,
-- supabase_multilingual_catalog.sql and supabase_reviews.sql.
--
-- The RPC returns a stable JSON response for web and mobile clients:
-- {"language":"ar","fallback_language":"en","data":{"categories":[],"services":[],"packages":[],"deals":[]}}
-- Each localized record exposes language_code so clients can see whether
-- the requested translation or the English fallback was selected.

create or replace function public.get_localized_catalog(p_language_code text default null)
returns jsonb
language plpgsql
stable
security invoker
set search_path = public
as $$
declare
  v_header_value text;
  v_requested_language text;
begin
  -- PostgREST exposes request headers through request.headers. The explicit
  -- RPC argument takes priority because it is reliable for every client.
  v_header_value := nullif(current_setting('request.headers', true), '');
  if v_header_value is not null then
    begin
      v_header_value := v_header_value::jsonb ->> 'accept-language';
    exception when others then
      v_header_value := null;
    end;
  end if;

  v_requested_language := lower(split_part(split_part(trim(coalesce(nullif(p_language_code, ''), v_header_value, 'en')), ',', 1), '-', 1));
  if v_requested_language !~ '^[a-z]{2,3}$' then
    v_requested_language := 'en';
  end if;

  return jsonb_build_object(
    'language', v_requested_language,
    'fallback_language', 'en',
    'data', jsonb_build_object(
      'categories', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', c.id,
          'slug', c.slug,
          'language_code', coalesce(t.language_code, 'en'),
          'name', coalesce(t.name, c.name),
          'description', coalesce(t.description, c.description)
        ) order by c.sort_order, c.name)
        from public.catalog_categories c
        left join lateral (
          select ct.language_code, ct.name, ct.description
          from public.catalog_category_translations ct
          where ct.category_id = c.id
            and ct.deleted_at is null
            and ct.language_code in (v_requested_language, 'en')
          order by case when ct.language_code = v_requested_language then 0 else 1 end
          limit 1
        ) t on true
        where c.is_active = true
          and c.deleted_at is null
      ), '[]'::jsonb),
      'services', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', i.id,
          'slug', i.slug,
          'item_type', i.item_type,
          'language_code', coalesce(t.language_code, 'en'),
          'name', coalesce(t.name, i.name),
          'short_description', coalesce(t.short_description, i.short_description),
          'description', coalesce(t.description, i.description, i.short_description),
          'category_id', i.category_id,
          'category_name', coalesce(tc.name, c.name),
          'base_price', i.base_price,
          'compare_at_price', i.compare_at_price,
          'currency', i.currency,
          'price_unit', i.price_unit,
          'rating', i.rating,
          'review_count', i.review_count,
          'total_bookings', i.total_bookings,
          'sort_order', i.sort_order,
          'image_url', coalesce((select m.url from public.catalog_item_media m where m.item_id = i.id order by m.is_primary desc, m.sort_order asc limit 1), i.metadata ->> 'image'),
          'metadata', coalesce(i.metadata, '{}'::jsonb) || coalesce(t.metadata, '{}'::jsonb)
        ) order by i.sort_order, i.name)
        from public.catalog_items i
        left join public.catalog_categories c on c.id = i.category_id
        left join lateral (
          select it.language_code, it.name, it.short_description, it.description, it.metadata
          from public.catalog_item_translations it
          where it.item_id = i.id
            and it.deleted_at is null
            and it.language_code in (v_requested_language, 'en')
          order by case when it.language_code = v_requested_language then 0 else 1 end
          limit 1
        ) t on true
        left join lateral (
          select ct.name
          from public.catalog_category_translations ct
          where ct.category_id = i.category_id
            and ct.deleted_at is null
            and ct.language_code in (v_requested_language, 'en')
          order by case when ct.language_code = v_requested_language then 0 else 1 end
          limit 1
        ) tc on true
        where i.item_type = 'service'
          and i.status = 'published'
          and i.deleted_at is null
      ), '[]'::jsonb),
      'packages', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', i.id,
          'slug', i.slug,
          'item_type', i.item_type,
          'language_code', coalesce(t.language_code, 'en'),
          'name', coalesce(t.name, i.name),
          'short_description', coalesce(t.short_description, i.short_description),
          'description', coalesce(t.description, i.description, i.short_description),
          'category_id', i.category_id,
          'category_name', coalesce(tc.name, c.name),
          'base_price', i.base_price,
          'compare_at_price', i.compare_at_price,
          'currency', i.currency,
          'price_unit', i.price_unit,
          'rating', i.rating,
          'review_count', i.review_count,
          'total_bookings', i.total_bookings,
          'sort_order', i.sort_order,
          'image_url', coalesce((select m.url from public.catalog_item_media m where m.item_id = i.id order by m.is_primary desc, m.sort_order asc limit 1), i.metadata ->> 'image'),
          'metadata', coalesce(i.metadata, '{}'::jsonb) || coalesce(t.metadata, '{}'::jsonb)
        ) order by i.sort_order, i.name)
        from public.catalog_items i
        left join public.catalog_categories c on c.id = i.category_id
        left join lateral (
          select it.language_code, it.name, it.short_description, it.description, it.metadata
          from public.catalog_item_translations it
          where it.item_id = i.id
            and it.deleted_at is null
            and it.language_code in (v_requested_language, 'en')
          order by case when it.language_code = v_requested_language then 0 else 1 end
          limit 1
        ) t on true
        left join lateral (
          select ct.name
          from public.catalog_category_translations ct
          where ct.category_id = i.category_id
            and ct.deleted_at is null
            and ct.language_code in (v_requested_language, 'en')
          order by case when ct.language_code = v_requested_language then 0 else 1 end
          limit 1
        ) tc on true
        where i.item_type = 'package'
          and i.status = 'published'
          and i.deleted_at is null
      ), '[]'::jsonb),
      'deals', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', d.id,
          'slug', d.slug,
          'language_code', coalesce(t.language_code, 'en'),
          'title', coalesce(t.title, d.title),
          'subtitle', coalesce(t.subtitle, d.subtitle),
          'description', coalesce(t.description, d.description),
          'terms', coalesce(t.terms, d.terms),
          'image_url', d.image_url,
          'price', d.price,
          'compare_at_price', d.compare_at_price,
          'currency', d.currency,
          'discount_type', d.discount_type,
          'discount_value', d.discount_value,
          'rating', d.rating,
          'review_count', d.review_count,
          'is_featured', d.is_featured,
          'sort_order', d.sort_order,
          'metadata', coalesce(d.metadata, '{}'::jsonb) || coalesce(t.metadata, '{}'::jsonb)
        ) order by d.sort_order, d.title)
        from public.deals d
        left join lateral (
          select dt.language_code, dt.title, dt.subtitle, dt.description, dt.terms, dt.metadata
          from public.deal_translations dt
          where dt.deal_id = d.id
            and dt.deleted_at is null
            and dt.language_code in (v_requested_language, 'en')
          order by case when dt.language_code = v_requested_language then 0 else 1 end
          limit 1
        ) t on true
        where d.status = 'published'
          and d.deleted_at is null
          and d.starts_at <= timezone('utc'::text, now())
          and (d.ends_at is null or d.ends_at > timezone('utc'::text, now()))
      ), '[]'::jsonb)
    )
  );
end;
$$;

grant execute on function public.get_localized_catalog(text) to anon, authenticated;
