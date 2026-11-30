-- Purity Arabic catalog translations.
-- Run after supabase_multilingual_catalog.sql and supabase_catalog_seed.sql.
-- Safe to re-run: rows are upserted by the parent ID and language code.
-- Prices, images, IDs and booking data remain shared with the base catalog.

begin;

-- Categories
with seed(slug, name, description) as (
  values
    ('home-cleaning', 'تنظيف المنازل', 'خدمات تنظيف للمنازل والشقق.'),
    ('furniture', 'الأثاث', 'تنظيف وتعقيم المراتب والأرائك.'),
    ('flooring', 'الأرضيات', 'تنظيف احترافي لمختلف أنواع الأرضيات.'),
    ('commercial', 'الخدمات التجارية', 'حلول تنظيف للمكاتب والمساحات التجارية.'),
    ('care', 'الرعاية والمساعدة', 'خدمات موثوقة لرعاية الأطفال والحيوانات الأليفة.'),
    ('laundry', 'الغسيل والكي', 'غسيل ومعالجة البقع والكي والطي.'),
    ('upholstery-cleaning', 'تنظيف المفروشات', 'تنظيف متخصص للستائر والمنسوجات المنزلية.'),
    ('event-services', 'خدمات الفعاليات', 'تنظيف قبل الفعاليات وبعدها.')
)
insert into public.catalog_category_translations (category_id, language_code, name, description)
select c.id, 'ar', s.name, s.description
from seed s
join public.catalog_categories c on c.slug = s.slug
on conflict (category_id, language_code) do update set
  name = excluded.name,
  description = excluded.description,
  deleted_at = null,
  updated_at = timezone('utc'::text, now());

-- Services and packages
with seed(slug, name, description, offer_tag) as (
  values
    ('deep-cleaning', 'التنظيف العميق', 'تنظيف شامل وعميق للمنازل والمكاتب والمساحات التجارية.', null),
    ('regular-cleaning', 'التنظيف الدوري', 'تنظيف موثوق للمنازل والمكاتب، يومياً أو أسبوعياً أو كل أسبوعين.', null),
    ('floor-cleaning', 'تنظيف الأرضيات', 'تنظيف احترافي للبلاط والرخام والجرانيت والفينيل واللامينيت والخشب والخرسانة.', null),
    ('carpet-cleaning', 'تنظيف السجاد', 'تعقيم عميق يزيل عث الغبار والمواد المسببة للحساسية والبكتيريا والروائح والبقع المتغلغلة.', null),
    ('mattress-cleaning', 'تنظيف المراتب', 'تنظيف صحي عميق مع إزالة مسببات الحساسية ومعالجة البقع وإزالة الروائح من المراتب.', null),
    ('sofa-cleaning', 'تنظيف الأرائك', 'تنظيف الأرائك المصنوعة من القماش أو الجلد أو الشامواه أو الألياف الدقيقة مع إزالة البقع والروائح.', null),
    ('curtain-cleaning', 'تنظيف الستائر', 'تنظيف احترافي للستائر يحافظ على الألياف ويزيل الغبار ومسببات الحساسية والبقع.', null),
    ('office-cleaning', 'تنظيف المكاتب', 'تنظيف منظم لمساحات العمل مع التعقيم والعناية بالأرضيات والمطبخ ودورات المياه.', null),
    ('housekeeping-part-time-maid', 'تنظيف منزلي ومساعدة بدوام جزئي', 'مساعدة منزلية مرنة تشمل التنظيف والغسيل وغسل الصحون والترتيب.', null),
    ('babysitting-at-home', 'رعاية الأطفال في المنزل', 'رعاية موثوقة للأطفال في المنزل مع المراقبة والأنشطة والوجبات وأوقات مرنة.', null),
    ('move-in-out-cleaning', 'تنظيف قبل أو بعد الانتقال', 'تنظيف شامل للمساكن الفارغة قبل الانتقال إليها أو بعد مغادرتها.', null),
    ('party-cleaning', 'تنظيف ما بعد الحفلات', 'تنظيف قبل الفعاليات وبعدها لإعادة المكان إلى حالته المثالية بسرعة.', null),
    ('wash-and-iron', 'الغسيل والكي', 'عناية احترافية بالملابس مع معالجة البقع والكي والطي وإمكانية التوصيل.', null),
    ('pet-sitting', 'رعاية الحيوانات الأليفة', 'رعاية موثوقة للحيوانات الأليفة تشمل الطعام واللعب والرفقة وأوقاتاً مرنة.', null)
)
insert into public.catalog_item_translations (item_id, language_code, name, short_description, description, metadata)
select i.id, 'ar', s.name, s.description, s.description,
  case when s.offer_tag is null then '{}'::jsonb else jsonb_build_object('offer_tag', s.offer_tag) end
from seed s
join public.catalog_items i on i.slug = s.slug
on conflict (item_id, language_code) do update set
  name = excluded.name,
  short_description = excluded.short_description,
  description = excluded.description,
  metadata = excluded.metadata,
  deleted_at = null,
  updated_at = timezone('utc'::text, now());

-- Offers
with seed(slug, title, description, category, offer_tag) as (
  values
    ('offer-welcome', 'عرض ترحيبي للعملاء الجدد', 'جرب خدماتنا بلا مخاطرة. تنظيف عميق واحترافي لشقتك أو الاستوديو الخاص بك.', 'التنظيف العميق', 'هدية شائعة'),
    ('offer-timesaving', 'العرض المثالي لتوفير الوقت', 'قيمة استثنائية للعائلات المشغولة. استمتع بمنزل أنظف وأكثر راحة دون التزام طويل الأمد.', 'الباقة الاقتصادية', 'الأكثر مبيعاً'),
    ('offer-freshness', 'انتعاش منزلي شامل', 'نظافة بمستوى أعلى. تخلص من البكتيريا والجراثيم واستعد راحة منزلك.', 'التعقيم', 'الأعلى تقييماً'),
    ('pkg-essential', 'الباقة الأساسية لإنعاش المنزل', 'مثالية للشقق المكونة من غرفة نوم واحدة. راحة وتحكم كاملان مع تعقيم بمعايير الفنادق.', 'باقة', 'حصري'),
    ('pkg-family', 'باقة الراحة العائلية الفاخرة', 'راحة عائلية مع نظافة مثالية، مصممة خصيصاً للمنازل التي تضم أطفالاً وحيوانات أليفة.', 'باقة', 'شائع'),
    ('pkg-villa', 'استعادة فيلا السكينة بالتنظيف العميق', 'استعادة كاملة للفيلا. نعالج كل زاوية وكل سطح بدقة وعناية.', 'باقة الفلل', 'خاص بالفلل'),
    ('offer-villa-complete', 'تنظيف الفيلا بالكامل من الداخل والخارج', 'تجديد كامل لفيلاك بواسطة فريقين متخصصين يعملان في الوقت نفسه.', 'باقة الفلل الفاخرة', 'عرض VIP')
)
insert into public.deal_translations (deal_id, language_code, title, description, metadata)
select d.id, 'ar', s.title, s.description,
  jsonb_build_object('category', s.category, 'offer_tag', s.offer_tag)
from seed s
join public.deals d on d.slug = s.slug
on conflict (deal_id, language_code) do update set
  title = excluded.title,
  description = excluded.description,
  metadata = excluded.metadata,
  deleted_at = null,
  updated_at = timezone('utc'::text, now());

notify pgrst, 'reload schema';
commit;
