-- Comparaison bidirectionnelle, doublons compris, des cinq autres vues.
select 'ventes_mensuelles' as vue
where exists (
    (select * from {{ ref('ventes_mensuelles') }} except all select * from {{ source('sql_serving', 'ventes_mensuelles') }})
    union all
    (select * from {{ source('sql_serving', 'ventes_mensuelles') }} except all select * from {{ ref('ventes_mensuelles') }})
)
union all
select 'ventes_par_region' as vue
where exists (
    (select * from {{ ref('ventes_par_region') }} except all select * from {{ source('sql_serving', 'ventes_par_region') }})
    union all
    (select * from {{ source('sql_serving', 'ventes_par_region') }} except all select * from {{ ref('ventes_par_region') }})
)
union all
select 'ventes_par_categorie' as vue
where exists (
    (select * from {{ ref('ventes_par_categorie') }} except all select * from {{ source('sql_serving', 'ventes_par_categorie') }})
    union all
    (select * from {{ source('sql_serving', 'ventes_par_categorie') }} except all select * from {{ ref('ventes_par_categorie') }})
)
union all
select 'top_produits' as vue
where exists (
    (select * from {{ ref('top_produits') }} except all select * from {{ source('sql_serving', 'top_produits') }})
    union all
    (select * from {{ source('sql_serving', 'top_produits') }} except all select * from {{ ref('top_produits') }})
)
union all
select 'performance_magasins' as vue
where exists (
    (select * from {{ ref('performance_magasins') }} except all select * from {{ source('sql_serving', 'performance_magasins') }})
    union all
    (select * from {{ source('sql_serving', 'performance_magasins') }} except all select * from {{ ref('performance_magasins') }})
)
