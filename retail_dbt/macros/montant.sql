{% macro montant(quantite, prix_unitaire) -%}
    (({{ quantite }}) * ({{ prix_unitaire }})::numeric)
{%- endmacro %}
