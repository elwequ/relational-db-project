-- Сначала ускорим все JOIN-ы (Postgres не создает индексы на FK автоматически, хотя при частых JOIN-ах это будет полезно)
-- Выбираем везде B-tree, т.к. лучший вариант для сравнения и сортировок
CREATE INDEX IF NOT EXISTS idx_event_user_id ON eco_bd.event(user_id);
CREATE INDEX IF NOT EXISTS idx_transaction_event_id ON eco_bd.transaction(event_id);
CREATE INDEX IF NOT EXISTS idx_transaction_user_id ON eco_bd.transaction(user_id);
CREATE INDEX IF NOT EXISTS idx_article_user_id ON eco_bd.article(user_id);
CREATE INDEX IF NOT EXISTS idx_gallery_event_id ON eco_bd.gallery(event_id);
CREATE INDEX IF NOT EXISTS idx_authenticate_user_id ON eco_bd.authenticate(user_id);
-- Теперь несколько индексов, которые ускорят нам работу
CREATE INDEX IF NOT EXISTS idx_transaction_timestamp ON eco_bd.transaction(timestamp);
CREATE INDEX IF NOT EXISTS idx_event_time ON eco_bd.event(time);
CREATE INDEX IF NOT EXISTS idx_event_place_status ON eco_bd.event(place, event_status);
-- Дальнейшие индексы нужны, если мы хотим найти людей по skill_id (у нас в PK на первом месте user_id, поэтому это будет долго)
CREATE INDEX IF NOT EXISTS idx_user_skill_skill_id ON eco_bd.user_skill(skill_id);
CREATE INDEX IF NOT EXISTS idx_event_skill_skill_id ON eco_bd.event_skill(skill_id);
-- JFF
CREATE INDEX IF NOT EXISTS idx_article_resent_title ON eco_bd.article(created_at DESC, title ASC);
-- Покрывающий индекс: тут мы сразу храним amount, не обязательно идти по ссылке в transaction, тоже JFF (прочитал в инете)
CREATE INDEX IF NOT EXISTS idx_transaction_date_amount
ON eco_bd.transaction(timestamp)
INCLUDE(amount);