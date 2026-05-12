-- после закрытия требуемой суммы на мероприятия, деньги автоматически отправляются в копилку:
CREATE OR REPLACE PROCEDURE eco_bd.event_money_control(v_user_id integer, v_event_id integer,
v_transaction_amount decimal(15, 2), v_description text, v_timestamp timestamp)
AS $$
DECLARE
	v_raised decimal(15, 2);
	v_need decimal(15, 2);
	v_dif decimal(15, 2);
	v_left decimal(15, 2);
BEGIN
	SELECT money_raised, money_need INTO v_raised, v_need
	FROM eco_bd.event
	WHERE event_id = v_event_id;

	v_dif := v_need - v_raised;
	IF v_transaction_amount <= v_dif THEN
		UPDATE eco_bd.event
		SET money_raised = v_raised + v_transaction_amount
		WHERE event_id = v_event_id;
		INSERT INTO eco_bd.transaction (amount, type, event_id, user_id, description, timestamp)
		VALUES (v_transaction_amount, 'income', v_event_id, v_user_id, v_description, v_timestamp);
		RETURN;
	END IF;
	
	v_left := v_transaction_amount - v_dif;

	UPDATE eco_bd.event
	SET money_raised = money_need
	WHERE event_id = v_event_id;
	INSERT INTO eco_bd.transaction (amount, type, event_id, user_id, description, timestamp)
	VALUES (v_dif, 'income', v_event_id, v_user_id, v_description, v_timestamp);

	UPDATE eco_bd.piggy_bank
	SET balance = balance + v_left
	WHERE id = 1;
	INSERT INTO eco_bd.transaction (amount, type, event_id, user_id, description, timestamp)
	VALUES (v_left, 'income', NULL, v_user_id, 'Left from event ' || v_event_id || ': ' || v_description, v_timestamp);
END;
$$ LANGUAGE plpgsql;

-- подбор идеальных волонтеров по event_id
CREATE OR REPLACE FUNCTION eco_bd.event_ideal_volunteers(v_event_id integer)
RETURNS TABLE (
	t_user_id integer,
	t_name varchar(255),
	t_login varchar(50),
	t_age integer,
	t_email varchar(100),
	t_consent_pd boolean,
	t_matches bigint
) AS $$
BEGIN
	RETURN QUERY  -- QUERY выполняет SELECT и отправляет результат наружу в TABLE
	SELECT a.user_id, a.name, a.login, a.age, a.email, a.consent_pd, COUNT(us.skill_id) as matches
	FROM eco_bd.account a
	JOIN eco_bd.user_skill us ON a.user_id = us.user_id
	JOIN eco_bd.event_skill es ON us.skill_id = es.skill_id
	WHERE es.event_id = v_event_id
	GROUP BY a.user_id, a.name, a.login, a.age, a.email, a.consent_pd
	HAVING COUNT(us.skill_id) = (SELECT COUNT(*) FROM eco_bd.event_skill es WHERE es.event_id = v_event_id)
		AND EXISTS (SELECT 1 FROM eco_bd.event_skill es WHERE es.event_id = v_event_id)
	ORDER BY a.name;
END;
$$ LANGUAGE plpgsql;
	
-- проверка возможности совершения транзакции
CREATE OR REPLACE PROCEDURE eco_bd.check_safe_donation(v_transaction_amount decimal(15, 2), v_type varchar(10),
v_event_id integer, v_user_id integer, v_description text, v_timestamp timestamp)
AS $$
BEGIN
	-- на всякий случай
	IF v_type NOT IN ('income', 'expense') THEN 
		RAISE EXCEPTION 'Invalid transaction type: %', v_type;
	END IF;
	IF v_type = 'income' THEN
		If v_event_id IS NOT NULL THEN
			IF (SELECT e.event_status FROM eco_bd.event e WHERE e.event_id = v_event_id) != 'approved' THEN
				RAISE EXCEPTION 'Event is not approved yet. Impossible to donate to this event.
				Check out our piggy_bank system instead!';
			ELSE
				CALL eco_bd.event_money_control(v_user_id, v_event_id,
				v_transaction_amount, v_description, v_timestamp);
			END IF;
		ELSE
			CALL eco_bd.event_money_control(v_user_id, v_event_id,
				v_transaction_amount, v_description, v_timestamp);
		END IF;
	ELSE
		If v_event_id IS NOT NULL THEN
			IF (SELECT e.money_raised FROM eco_bd.event e WHERE e.event_id = v_event_id) < ABS(v_transaction_amount) THEN
				RAISE EXCEPTION 'Not enough money on event balance';
			ELSE
				INSERT INTO eco_bd.transaction (amount, type, event_id, user_id, description, timestamp) 
				VALUES (v_transaction_amount, v_type , v_event_id, v_user_id, v_description, v_timestamp);
				-- в таком случае v_transaction_amount < 0
				UPDATE eco_bd.event
				SET money_raised = money_raised + v_transaction_amount
				WHERE event_id = v_event_id;
			END IF;
		END IF;
	END IF;
END;
$$ LANGUAGE plpgsql;
