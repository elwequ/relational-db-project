CREATE SCHEMA IF NOT EXISTS eco_bd;

CREATE TABLE eco_bd.account (
	user_id SERIAL PRIMARY KEY,
	account_type VARCHAR(10) NOT NULL CHECK (account_type IN ('person', 'company')),
	name VARCHAR(255) NOT NULL,
	login VARCHAR(50) NOT NULL UNIQUE,
	age INTEGER CHECK (age > 0),
	email VARCHAR(100) NOT NULL UNIQUE,
	consent_pd BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE eco_bd.authenticate (
	auth_id SERIAL PRIMARY KEY,
	user_id INTEGER NOT NULL REFERENCES eco_bd.account (user_id),
	method_type VARCHAR(20) NOT NULL,
	identifier VARCHAR(255) NOT NULL,
	password_hash VARCHAR(255),
	
	CONSTRAINT check_auth_method CHECK (
		(method_type IN ('google', 'yandex') AND password_hash IS NULL)
		OR
		(password_hash IS NOT NULL)
	)
);

CREATE TABLE eco_bd.event (
	event_id SERIAL PRIMARY KEY,
	event_name VARCHAR(255) NOT NULL,
	user_id INTEGER NOT NULL REFERENCES eco_bd.account (user_id),
	place TEXT NOT NULL,
	time TIMESTAMP NOT NULL,
	event_status VARCHAR(10) NOT NULL CHECK (event_status in ('draft', 'pending', 'approved', 'rejected', 'finished')),
	money_raised DECIMAL(15, 2) DEFAULT 0 CHECK (money_raised >= 0),
	money_need DECIMAL(15, 2) DEFAULT 0 CHECK (money_need >= 0)
);

CREATE TABLE eco_bd.transaction (
	transaction_id SERIAL PRIMARY KEY,
	amount DECIMAL(15, 2) NOT NULL CHECK (amount <> 0),
	type VARCHAR(10) CHECK (type IN ('income', 'expense')),
	event_id INTEGER REFERENCES eco_bd.event (event_id),
	user_id INTEGER REFERENCES eco_bd.account (user_id),
	description TEXT,
	timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	
	CONSTRAINT check_transaction_type CHECK (
		(type = 'income' AND amount > 0)
		OR
		(type = 'expense' AND amount < 0)	
	)
);

CREATE TABLE eco_bd.skill (
	skill_id SERIAL PRIMARY KEY,
	skill_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE eco_bd.user_skill (
	user_id INTEGER,
	skill_id INTEGER,
	
	PRIMARY KEY (user_id, skill_id),
	FOREIGN KEY (user_id) REFERENCES eco_bd.account (user_id),
	FOREIGN KEY (skill_id) REFERENCES eco_bd.skill (skill_id)
);

CREATE TABLE eco_bd.event_skill (
	event_id INTEGER,
	skill_id INTEGER,
	
	PRIMARY KEY (event_id, skill_id),
	FOREIGN KEY (event_id) REFERENCES eco_bd.event (event_id),
	FOREIGN KEY (skill_id) REFERENCES eco_bd.skill (skill_id)
);

CREATE TABLE eco_bd.event_need (
	need_id SERIAL PRIMARY KEY,
	event_id INTEGER NOT NULL REFERENCES eco_bd.event (event_id),
	item_name VARCHAR(255) NOT NULL,
	price DECIMAL(15, 2) CHECK (price > 0),
	quantity INTEGER CHECK (quantity > 0),
	quantity_bought INTEGER DEFAULT 0 CHECK (quantity_bought >= 0),
	
	UNIQUE(event_id, item_name)
);

CREATE TABLE eco_bd.event_participant (
	event_id INTEGER,
	user_id INTEGER,
	reg_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	status VARCHAR(20) NOT NULL CHECK (status in ('came', 'not came', 'pending', 'confirmed')),
	-- пока что никому не будет приходить реджект
	
	PRIMARY KEY (event_id, user_id),
	FOREIGN KEY (event_id) REFERENCES eco_bd.event (event_id),
	FOREIGN KEY (user_id) REFERENCES eco_bd.account (user_id)
);

CREATE TABLE eco_bd.piggy_bank (
	id INTEGER DEFAULT 1 PRIMARY KEY CHECK (id = 1),
	balance DECIMAL(15, 2) DEFAULT 0 CHECK (balance >= 0)
);

CREATE TABLE eco_bd.gallery (
	media_id SERIAL PRIMARY KEY,
	event_id INTEGER REFERENCES eco_bd.event (event_id),
	file_url VARCHAR(500) NOT NULL,
	is_main BOOLEAN DEFAULT FALSE
);

CREATE TABLE eco_bd.article (
	article_id SERIAL PRIMARY KEY,
	title VARCHAR(255) NOT NULL,
	text TEXT NOT NULL,
	user_id INTEGER NOT NULL REFERENCES eco_bd.account (user_id),
	event_id INTEGER REFERENCES eco_bd.event (event_id),
	created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- сразу создаем одну строку для piggy_bank вместо csv файла

INSERT INTO eco_bd.piggy_bank (id, balance) VALUES (1, 0.00)



CREATE OR REPLACE FUNCTION eco_bd.update_piggy_balance()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.event_id IS NULL THEN
        UPDATE eco_bd.piggy_bank 
        SET balance = balance + NEW.amount 
        WHERE id = 1;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_update_piggy_bank
AFTER INSERT ON eco_bd.transaction
FOR EACH ROW
EXECUTE FUNCTION eco_bd.update_piggy_balance();
