-- сделаем версионность для статей типом SCD 4, чтобы не нагружать таблицу articles и оставить скорость и удобство
CREATE TABLE IF NOT EXISTS eco_bd.article_history (
	history_id SERIAL PRIMARY KEY,
	article_id INTEGER,
	archived_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	title VARCHAR(255) NOT NULL,
	text TEXT NOT NULL,
	user_id INTEGER,
	event_id INTEGER,
	created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION eco_bd.add_article_change_to_history()
RETURNS TRIGGER AS $$
BEGIN
	INSERT INTO eco_bd.article_history (article_id, title, text, user_id, event_id, created_at)
	VALUES (OLD.article_id, OLD.title, OLD.text, OLD.user_id, OLD.event_id, OLD.created_at);
	IF TG_OP = 'DELETE' THEN -- если запрос - DELETE, мы должны удалить старую статью (TG_OP - служебная переменная)
		RETURN OLD;
	END IF;
	RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_add_article_change_to_history
BEFORE UPDATE OR DELETE ON eco_bd.article
FOR EACH ROW
EXECUTE FUNCTION add_article_change_to_history();