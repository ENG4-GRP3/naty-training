CREATE TABLE IF NOT EXISTS permission (
    id bigint GENERATED ALWAYS AS IDENTITY,
    description varchar(255) DEFAULT NULL,
    PRIMARY KEY (id)
);
