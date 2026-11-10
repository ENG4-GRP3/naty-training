CREATE TABLE forgot_password (
  fpid            integer  NOT NULL,
  token           integer NOT NULL,
  expiration_time timestamp NOT NULL,
  user_id         uuid     NOT NULL,
  PRIMARY KEY (fpid),
  CONSTRAINT fk_forgot_password_user FOREIGN KEY (user_id) REFERENCES person (id_user) ON DELETE CASCADE
);