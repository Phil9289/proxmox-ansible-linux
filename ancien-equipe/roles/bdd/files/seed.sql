-- Jeu de donnees de demonstration
USE appdb;
CREATE TABLE IF NOT EXISTS utilisateurs (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(50),
  courriel VARCHAR(100)
);
INSERT INTO utilisateurs (nom, courriel) VALUES
  ('Alice', 'alice@labo.local'),
  ('Bob',   'bob@labo.local');
