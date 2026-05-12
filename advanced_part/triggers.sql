-- основной функционал будут выполнять процедуры/функции, триггеры будут вспомогательными, выполнять технические штуки
-- и следить за корректностью выполнения запросов, т.е. за бэком

-- контроль единственности главной фотки + замена главной фотки
CREATE OR REPLACE FUNCTION eco_bd.check_main_photo()
RETURNS TRIGGER AS $$
BEGIN
	IF NEW.event_id IS NOT NULL AND NEW.is_main IS TRUE THEN
		UPDATE eco_bd.gallery
		SET is_main = FALSE
		WHERE event_id = NEW.event_id
		AND is_main = TRUE
		AND media_id IS DISTINCT FROM NEW.media_id; -- пока не вставили строку, NEW.media_id может быть NULL.
		-- поэтому сравниваем так
	END IF;
	RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_main_photo
BEFORE INSERT OR UPDATE ON eco_bd.gallery
FOR EACH ROW
EXECUTE FUNCTION eco_bd.check_main_photo();


-- удаление всех связанных с мероприятием данных при отказе
CREATE OR REPLACE FUNCTION eco_bd.delete_rejected_event_info()
RETURNS TRIGGER AS $$
BEGIN
	IF NEW.event_status = 'rejected' THEN
		IF OLD.event_status IS DISTINCT FROM 'rejected' THEN  -- удаляем связанную инфу только 1-й раз при смене статуса
			DELETE FROM eco_bd.event_skill
			WHERE event_id = NEW.event_id;

			DELETE FROM eco_bd.event_need
			WHERE event_id = NEW.event_id;
		END IF;
	END IF;
	RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_delete_rejected_event_info
AFTER UPDATE ON eco_bd.event
FOR EACH ROW
EXECUTE FUNCTION eco_bd.delete_rejected_event_info();


-- проверка, подходит ли человек по скиллам на мероприятия (использоваться это не будет - не хочу, чисто в обучающих целях)
CREATE OR REPLACE FUNCTION eco_bd.check_person_skills()
RETURNS TRIGGER AS $$
BEGIN
	IF NEW.status = 'confirmed' THEN
		IF EXISTS (SELECT 1 FROM eco_bd.event_skill WHERE event_id = NEW.event_id) THEN
			IF EXISTS ((SELECT es.skill_id FROM eco_bd.event_skill es WHERE es.event_id = NEW.event_id) EXCEPT
			(SELECT us.skill_id FROM eco_bd.user_skill us WHERE us.user_id = NEW.user_id)) THEN
				RAISE EXCEPTION 'User doesn''t have all skills, required for this event';
			-- разностью множеств проверили, есть ли нужный скилл, которого нет у пользователя
			END IF;
		END IF;
	END IF;
	RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_person_skills
BEFORE INSERT OR UPDATE ON eco_bd.event_participant
FOR EACH ROW
EXECUTE FUNCTION eco_bd.check_person_skills();
