\echo 'Analyse des ecarts de temps entre les enregistrements'
SELECT horodatage,
       LAG(horodatage) OVER (ORDER BY horodatage) AS precedent,
       horodatage - LAG(horodatage) OVER (ORDER BY horodatage) AS ecart
FROM consommation
ORDER BY ecart DESC NULLS LAST
LIMIT 10;
-- on observe 3 fois des ecarts de 2h30 ce qui explique nos 12 lignes manquantes. Cela survient aux changements d'heure hiver/été'

\echo 'Analyse par heure et type de jour'
SELECT EXTRACT(HOUR FROM horodatage AT TIME ZONE 'Europe/Paris') AS heure,
       CASE WHEN EXTRACT(ISODOW FROM horodatage AT TIME ZONE 'Europe/Paris') IN (6,7) -- ISODOW -> donne un indice de 1 à 7 pour le day of the week
            THEN 'week-end' ELSE 'semaine' END AS type_jour,
       ROUND(AVG(consommation_mw)::numeric) AS conso_moyenne_mw
FROM consommation
GROUP BY 1, 2
ORDER BY 2, 1;

\echo 'Consommation moyenne globale : semaine vs week-end'
SELECT CASE WHEN EXTRACT(ISODOW FROM horodatage AT TIME ZONE 'Europe/Paris') IN (6,7)
            THEN 'week-end' ELSE 'semaine' END AS type_jour,
       ROUND(AVG(consommation_mw)::numeric) AS conso_moyenne_mw
FROM consommation
GROUP BY 1
ORDER BY 1;

\echo 'Moyenne par heures'
SELECT EXTRACT(HOUR FROM horodatage AT TIME ZONE 'Europe/Paris') AS heure,
       ROUND(AVG(consommation_mw)::numeric) AS conso_moyenne_mw
FROM consommation
GROUP BY 1
ORDER BY 1;

\echo 'Moyenne par jours de la semaine'
SELECT CASE EXTRACT(ISODOW FROM horodatage AT TIME ZONE 'Europe/Paris')
         WHEN 1 THEN 'lundi'
         WHEN 2 THEN 'mardi'
         WHEN 3 THEN 'mercredi'
         WHEN 4 THEN 'jeudi'
         WHEN 5 THEN 'vendredi'
         WHEN 6 THEN 'samedi'
         WHEN 7 THEN 'dimanche'
       END AS jour_semaine,
       ROUND(AVG(consommation_mw)::numeric) AS conso_moyenne_mw
FROM consommation
GROUP BY 1
ORDER BY MIN(EXTRACT(ISODOW FROM horodatage AT TIME ZONE 'Europe/Paris'));

\echo 'Calcul de la moyenne sur 7 jours'
WITH jour AS (
  SELECT (horodatage AT TIME ZONE 'Europe/Paris')::date AS jour,
         AVG(consommation_mw) AS conso_moy_journee
  FROM consommation
  GROUP BY 1
)
SELECT jour,
       ROUND(conso_moy_journee::numeric) AS conso_moy_journee_mw,
       ROUND(AVG(conso_moy_journee) OVER (ORDER BY jour ROWS BETWEEN 6 PRECEDING AND CURRENT ROW)::numeric) AS moyenne_7derniers_jours_mw
FROM jour
ORDER BY jour
LIMIT 30;

\echo "Calcul de l'erreur moyenne entre la consommation reelle et les previsions RTE"
SELECT ROUND(AVG(ABS(consommation_mw - prevision_rte_j1_mw))::numeric) AS erreur_moy_j1_mw,
       ROUND(AVG(ABS(consommation_mw - prevision_rte_j_mw))::numeric)  AS erreur_moy_j_mw
FROM consommation
WHERE prevision_rte_j1_mw IS NOT NULL AND prevision_rte_j_mw IS NOT NULL;

\echo "Poportion de fois où J est plus proche que J-1 de la consommation réelle"
SELECT ROUND(100.0 * SUM(CASE WHEN ABS(consommation_mw - prevision_rte_j_mw) < ABS(consommation_mw - prevision_rte_j1_mw) THEN 1 ELSE 0 END) / COUNT(*), 2) AS proportion_j_plus_proche
FROM consommation
WHERE prevision_rte_j1_mw IS NOT NULL AND prevision_rte_j_mw IS NOT NULL;

\echo ' erreur moyenne semaines vs week-end'
SELECT CASE WHEN EXTRACT(ISODOW FROM horodatage AT TIME ZONE 'Europe/Paris') IN (6,7)
            THEN 'week-end' ELSE 'semaine' END AS type_jour,
       ROUND(AVG(ABS(consommation_mw - prevision_rte_j1_mw))::numeric) AS erreur_moy_j1_mw,
       ROUND(AVG(ABS(consommation_mw - prevision_rte_j_mw))::numeric)  AS erreur_moy_j_mw
FROM consommation
WHERE prevision_rte_j1_mw IS NOT NULL AND prevision_rte_j_mw IS NOT NULL
GROUP BY 1
ORDER BY 1;


