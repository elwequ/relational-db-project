SELECT t.timestamp, t.amount, a.name
FROM eco_bd.transaction t INNER JOIN eco_bd.account a ON t.user_id = a.user_id
WHERE type = 'income' AND event_id IS NULL
ORDER BY timestamp, name DESC, amount
OFFSET 1;

SELECT name, email
FROM eco_bd.account JOIN eco_bd.user_skill ON account.user_id = user_skill.user_id
JOIN eco_bd.skill ON user_skill.skill_id = skill.skill_id 
WHERE skill_name = 'Посадка деревьев'
LIMIT 2;
-- GROUP BY не нужен, т.к. гарантирована уникальность юзеров

SELECT event_name, COUNT(user_id)
FROM eco_bd.event_participant ep JOIN eco_bd.event e ON ep.event_id = e.event_id
WHERE status = 'confirmed'
GROUP BY event_name
ORDER BY COUNT(user_id) DESC;

SELECT event_name, money_need, money_raised, ROUND((money_raised / money_need) * 100, 2) AS percent_complete
FROM eco_bd.event
WHERE money_need > 0 AND event_status = 'approved';

SELECT a.name, COUNT(e.event_id) as finished_projects_count
FROM eco_bd.account a JOIN eco_bd.event e ON a.user_id = e.user_id
WHERE e.event_status = 'finished'
GROUP BY a.user_id, a.name
ORDER BY finished_projects_count DESC
LIMIT 3;

SELECT e.event_name, en.item_name, en.quantity, en.quantity_bought
FROM eco_bd.event_need en JOIN eco_bd.event e ON en.event_id = e.event_id
WHERE en.quantity_bought < (en.quantity / 2.0);

SELECT a.name, a.email, COUNT(au.auth_id) as login_methods
FROM eco_bd.account a JOIN eco_bd.authenticate au ON a.user_id = au.user_id
GROUP BY a.user_id, a.name, a.email
HAVING COUNT(au.auth_id) > 1;

SELECT e.event_name, ROUND(AVG(a.age), 1) as average_age
FROM eco_bd.event_participant ep JOIN eco_bd.account a ON ep.user_id = a.user_id
JOIN eco_bd.event e ON ep.event_id = e.event_id
WHERE a.account_type = 'person'
GROUP BY e.event_id, e.event_name;

SELECT e.event_name, a.name as creator_name
FROM eco_bd.event e JOIN eco_bd.account a ON e.user_id = a.user_id
LEFT JOIN eco_bd.gallery g ON e.event_id = g.event_id AND g.is_main = true
WHERE e.event_status = 'approved' AND g.media_id IS NULL;

SELECT 
    CASE WHEN event_id IS NULL THEN 'Общая копилка' ELSE 'Мероприятия' END as target,
    ABS(SUM(amount)) as total_spent
FROM eco_bd.transaction
WHERE type = 'expense'
GROUP BY target;

SELECT ep.event_id, COUNT(ep.user_id), e.event_name
FROM eco_bd.event_participant ep JOIN eco_bd.event e ON ep.event_id = e.event_id
GROUP BY ep.event_id, e.event_name
ORDER BY COUNT(ep.user_id) DESC;
