-- обычные VIEW, т.к. часто нужна эта инфа и она часто обновляется
CREATE OR REPLACE VIEW eco_bd.v_event_dashboard AS
SELECT
	e.event_id,
	e.event_name,
	a.name AS organizer_name,
	e.place,
	e.time,
	e.money_need,
	e.money_raised,
	(e.money_need - e.money_raised::decimal) AS money_left
FROM eco_bd.event e
JOIN eco_bd.account a ON e.user_id = a.user_id;

CREATE OR REPLACE VIEW eco_bd.v_user_public_profile AS
SELECT
	a.user_id,
	a.account_type,
	a.name,
	a.login,
	a.age,
	json_agg(s.skill_name) FILTER (WHERE s.skill_name IS NOT NULL) AS skills
FROM eco_bd.account a
LEFT JOIN eco_bd.user_skill us ON a.user_id = us.user_id
LEFT JOIN eco_bd.skill s ON us.skill_id = s.skill_id
GROUP BY a.user_id, a.account_type, a.name, a.login, a.age;

-- т.к. проект пока что небольшой, огромных вычислений, где допустима большая задержка не предстоит - пожалуй, везде
-- эффективнее будет обычный VIEW. Но на перспективу вот MATERIALIZED VIEW - в финансовых движениях он будет лучше
-- к тому же нам удобно записать один раз и потом долгое время использовать эти показатели:

CREATE MATERIALIZED VIEW eco_bd.mv_all_time_transactions AS
SELECT
	t.type,
	t.event_id,
	SUM(t.amount) AS profit
FROM eco_bd.transaction t
WHERE t.event_id IS NOT NULL
GROUP BY t.event_id, t.type;

REFRESH MATERIALIZED VIEW eco_bd.mv_all_time_transactions;
