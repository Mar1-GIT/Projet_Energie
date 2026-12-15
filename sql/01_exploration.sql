\echo 'Analyse des ecarts de temps entre les enregistrements'
SELECT horodatage,
       LAG(horodatage) OVER (ORDER BY horodatage) AS precedent,
       horodatage - LAG(horodatage) OVER (ORDER BY horodatage) AS ecart
FROM consommation
ORDER BY ecart DESC NULLS LAST
LIMIT 10;
-- on observe 3 fois des ecarts de 2h30 ce qui explique nos 12 lignes manquantes. Cela survient aux changements d'heure hiver/été

\echo 'Analyse par heure et semaine/week-end'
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
-- moins de consomation le week-end


\echo 'Moyenne par heures'
SELECT EXTRACT(HOUR FROM horodatage AT TIME ZONE 'Europe/Paris') AS heure,
       ROUND(AVG(consommation_mw)::numeric) AS conso_moyenne_mw
FROM consommation
GROUP BY 1
ORDER BY 1;
-- on consomme + à partir de 8 heure avec un pic à 13h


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
-- on retrouve une consomation plus basse le week-end et un pic le mercredi, tandis que le dimanche est le plus bas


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
-- Permet de voir l'évolution sur un glissement de 7 jours en comptant le jour en cours.

\echo "Calcul de l'erreur moyenne entre la consommation reelle et les previsions RTE"
SELECT ROUND(AVG(ABS(consommation_mw - prevision_rte_j1_mw))::numeric) AS erreur_moy_j1_mw,
       ROUND(AVG(ABS(consommation_mw - prevision_rte_j_mw))::numeric)  AS erreur_moy_j_mw
FROM consommation
WHERE prevision_rte_j1_mw IS NOT NULL AND prevision_rte_j_mw IS NOT NULL;
-- les prévisions du jour j sont plus précises (logique car on a probablement des infos + fiables), cependant écart peu important entre les deux 


\echo "Poportion de fois où J est plus proche que J-1 de la consommation réelle"
SELECT ROUND(100.0 * SUM(CASE WHEN ABS(consommation_mw - prevision_rte_j_mw) < ABS(consommation_mw - prevision_rte_j1_mw) THEN 1 ELSE 0 END) / COUNT(*), 2) AS proportion_j_plus_proche
FROM consommation
WHERE prevision_rte_j1_mw IS NOT NULL AND prevision_rte_j_mw IS NOT NULL;
-- on observe que j est plus proche du réel que j-1 52.49% du temps

\echo ' erreur moyenne semaines vs week-end'
SELECT CASE WHEN EXTRACT(ISODOW FROM horodatage AT TIME ZONE 'Europe/Paris') IN (6,7)
            THEN 'week-end' ELSE 'semaine' END AS type_jour,
       ROUND(AVG(ABS(consommation_mw - prevision_rte_j1_mw))::numeric) AS erreur_moy_j1_mw,
       ROUND(AVG(ABS(consommation_mw - prevision_rte_j_mw))::numeric)  AS erreur_moy_j_mw
FROM consommation
WHERE prevision_rte_j1_mw IS NOT NULL AND prevision_rte_j_mw IS NOT NULL
GROUP BY 1
ORDER BY 1;
-- pour j-1 l'erreur est plus forte le week-end (environ 200 de + d'écart avec la réalité que la semaine), pour j c'est la semaine (5 d'écart)



\echo 'consomation moyenne par saison'
SELECT CASE WHEN EXTRACT(MONTH FROM horodatage AT TIME ZONE 'Europe/Paris') IN (12, 1, 2)
            THEN 'hiver'
            WHEN EXTRACT(MONTH FROM horodatage AT TIME ZONE 'Europe/Paris') IN (3, 4, 5)
            THEN 'printemps'
            WHEN EXTRACT(MONTH FROM horodatage AT TIME ZONE 'Europe/Paris') IN (6, 7, 8)
            THEN 'ete'
            WHEN EXTRACT(MONTH FROM horodatage AT TIME ZONE 'Europe/Paris') IN (9, 10, 11)
            THEN 'automne'
       END AS saison,
       ROUND(AVG(consommation_mw)::numeric) AS conso_moyenne_mw
FROM consommation
GROUP BY 1
ORDER BY 1;
-- l'hiver est nettement au dessus, suivi du printemps, de l'automne et de l'été

\echo 'consomation moyenne par mois'
SELECT CASE EXTRACT(MONTH FROM horodatage AT TIME ZONE 'Europe/Paris')
         WHEN 1 THEN 'janvier'
         WHEN 2 THEN 'fevrier'
         WHEN 3 THEN 'mars'
         WHEN 4 THEN 'avril'
         WHEN 5 THEN 'mai'
         WHEN 6 THEN 'juin'
         WHEN 7 THEN 'juillet'
         WHEN 8 THEN 'aout'
         WHEN 9 THEN 'septembre'
         WHEN 10 THEN 'octobre'
         WHEN 11 THEN 'novembre'
         WHEN 12 THEN 'decembre'
       END AS mois,
       ROUND(AVG(consommation_mw)::numeric) AS conso_moyenne_mw
FROM consommation
GROUP BY 1
ORDER BY MIN(EXTRACT(MONTH FROM horodatage AT TIME ZONE 'Europe/Paris'));
-- janvier est le plus important suivi par les autres mois d'hiver , puis novembre