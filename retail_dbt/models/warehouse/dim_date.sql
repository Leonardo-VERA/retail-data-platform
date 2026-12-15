select to_char(d::date, 'YYYYMMDD')::integer as date_key,
       d::date as date_complete,
       extract(day from d)::integer as jour,
       extract(month from d)::integer as mois,
       extract(quarter from d)::integer as trimestre,
       extract(year from d)::integer as annee,
       extract(isodow from d)::integer as jour_semaine,
       extract(isodow from d) in (6, 7) as weekend,
       (jf.date_ferie is not null) as jour_ferie,
       jf.nom as nom_jour_ferie
from generate_series(date '2025-01-01', date '2026-12-31', interval '1 day') as t(d)
left join {{ ref('jours_feries_fr') }} jf on d::date = jf.date_ferie
