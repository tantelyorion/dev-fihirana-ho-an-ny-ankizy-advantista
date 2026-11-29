-- =====================================================================================
--  HIRAN'ANKIZY — BASE DE DONNÉES DES PAROLES (LYRICS)
-- =====================================================================================
--
--  ÉDITEUR DE LA BASE DE DONNÉES : Groupe Tantely ORION
--  COPYRIGHT (DROITS D'AUTEUR)   : Imprimerie Adventiste Madagascar
--  FINANCÉ PAR                   : FMSE (Federasiona Madagasikara Atsimo Atsinanana)
--
-- -------------------------------------------------------------------------------------
--  Ouvrage source : « Mihira miaraka amin'i Jesosy » (fihirana ho an'ny ankizy — recueil de cantiques)
--  Langue         : malgache (mg)
--  Contenu        : 272 cantiques, 837 strophes, 3602 lignes
--  Version schéma : 1.0.0
--
--  Les paroles sont reproduites sans correction orthographique. Les droits sur le
--  contenu appartiennent à Imprimerie Adventiste Madagascar.
--
-- -------------------------------------------------------------------------------------
--  STRUCTURE
--    database_info  1 ligne exactement : éditeur, copyright, financeur, ouvrage source
--    hymns          1 ligne par cantique              (PK : number)
--    stanzas        strophes d'un cantique, ordonnées (PK : hymn_number, position)
--                   kind = 'verse' (couplet) | 'refrain'
--    stanza_lines   lignes d'une strophe, ordonnées   (PK : hymn_number, stanza_position, position)
--    v_hymn_lyrics  vue : paroles complètes dans l'ordre de lecture
--    v_hymn_stats   vue : nombre de strophes / lignes par cantique
--
--  EXIGENCES
--    MySQL >= 8.0.16  ou  MariaDB >= 10.2.1  (les contraintes CHECK ne sont appliquées
--    qu'à partir de ces versions ; InnoDB obligatoire pour les clés étrangères).
--    Import en UTF-8 :  mysql --default-character-set=utf8mb4 < hiran_ankizy_lyrics.sql
--    Hébergement mutualisé sans droit CREATE DATABASE : supprimer les deux lignes
--    « CREATE DATABASE » et « USE » ci-dessous et importer dans une base existante vide.
-- =====================================================================================

SET NAMES utf8mb4;
SET time_zone = '+00:00';
SET sql_mode = 'STRICT_ALL_TABLES,NO_ZERO_DATE,NO_ZERO_IN_DATE,ERROR_FOR_DIVISION_BY_ZERO,ONLY_FULL_GROUP_BY,NO_ENGINE_SUBSTITUTION';
SET foreign_key_checks = 1;
SET unique_checks = 1;

CREATE DATABASE IF NOT EXISTS `hiran_ankizy`
    DEFAULT CHARACTER SET utf8mb4
    DEFAULT COLLATE utf8mb4_unicode_ci;
USE `hiran_ankizy`;

-- ------------------------------------------------------------------------------ nettoyage
-- (ordre inverse des dépendances ; limité aux objets de cette base)
DROP VIEW  IF EXISTS `v_hymn_stats`;
DROP VIEW  IF EXISTS `v_hymn_lyrics`;
DROP TABLE IF EXISTS `stanza_lines`;
DROP TABLE IF EXISTS `stanzas`;
DROP TABLE IF EXISTS `hymns`;
DROP TABLE IF EXISTS `database_info`;

-- ------------------------------------------------------------------------------ database_info
CREATE TABLE `database_info` (
    `id`               TINYINT UNSIGNED NOT NULL DEFAULT 1,
    `title`            VARCHAR(120)  NOT NULL,
    `source_work`      VARCHAR(255)  NOT NULL,
    `language_code`    CHAR(2)       NOT NULL,
    `editor`           VARCHAR(120)  NOT NULL COMMENT 'Éditeur de la base de données',
    `copyright_holder` VARCHAR(120)  NOT NULL COMMENT 'Détenteur du copyright',
    `funded_by`        VARCHAR(120)  NOT NULL COMMENT 'Financeur',
    `schema_version`   VARCHAR(16)   NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `chk_info_single_row`   CHECK (`id` = 1),
    CONSTRAINT `chk_info_lang`         CHECK (`language_code` REGEXP '^[a-z]{2}$'),
    CONSTRAINT `chk_info_not_blank`    CHECK (
        CHAR_LENGTH(TRIM(`title`)) > 0 AND CHAR_LENGTH(TRIM(`source_work`)) > 0 AND
        CHAR_LENGTH(TRIM(`editor`)) > 0 AND CHAR_LENGTH(TRIM(`copyright_holder`)) > 0 AND
        CHAR_LENGTH(TRIM(`funded_by`)) > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Métadonnées de la base : éditeur, copyright, financeur (une seule ligne)';

-- ------------------------------------------------------------------------------ hymns
CREATE TABLE `hymns` (
    `number`      SMALLINT UNSIGNED NOT NULL COMMENT 'Numéro officiel du cantique',
    `title`       VARCHAR(255)      NOT NULL,
    `source_file` VARCHAR(64)       NOT NULL COMMENT 'Fichier HTML d''origine (traçabilité)',
    PRIMARY KEY (`number`),
    UNIQUE KEY `uq_hymns_source_file` (`source_file`),
    KEY `idx_hymns_title` (`title`),
    FULLTEXT KEY `ft_hymns_title` (`title`),
    CONSTRAINT `chk_hymns_number`  CHECK (`number` >= 1),
    CONSTRAINT `chk_hymns_title`   CHECK (CHAR_LENGTH(TRIM(`title`)) > 0 AND CHAR_LENGTH(`title`) = CHAR_LENGTH(TRIM(`title`))),
    CONSTRAINT `chk_hymns_source`  CHECK (CHAR_LENGTH(TRIM(`source_file`)) > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Un cantique par ligne';

-- ------------------------------------------------------------------------------ stanzas
CREATE TABLE `stanzas` (
    `hymn_number` SMALLINT UNSIGNED NOT NULL,
    `position`    TINYINT UNSIGNED  NOT NULL COMMENT 'Rang de la strophe dans le cantique (1..n)',
    `kind`        ENUM('verse','refrain') NOT NULL COMMENT 'verse = couplet, refrain = refrain',
    PRIMARY KEY (`hymn_number`, `position`),
    CONSTRAINT `fk_stanzas_hymn` FOREIGN KEY (`hymn_number`) REFERENCES `hymns` (`number`)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT `chk_stanzas_position` CHECK (`position` >= 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Strophes ordonnées de chaque cantique';

-- ------------------------------------------------------------------------------ stanza_lines
CREATE TABLE `stanza_lines` (
    `hymn_number`     SMALLINT UNSIGNED NOT NULL,
    `stanza_position` TINYINT UNSIGNED  NOT NULL,
    `position`        TINYINT UNSIGNED  NOT NULL COMMENT 'Rang de la ligne dans la strophe (1..n)',
    `text`            VARCHAR(500)      NOT NULL,
    PRIMARY KEY (`hymn_number`, `stanza_position`, `position`),
    FULLTEXT KEY `ft_stanza_lines_text` (`text`),
    CONSTRAINT `fk_lines_stanza` FOREIGN KEY (`hymn_number`, `stanza_position`)
        REFERENCES `stanzas` (`hymn_number`, `position`)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT `chk_lines_position` CHECK (`position` >= 1),
    CONSTRAINT `chk_lines_text`     CHECK (CHAR_LENGTH(TRIM(`text`)) > 0 AND CHAR_LENGTH(`text`) = CHAR_LENGTH(TRIM(`text`)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Lignes ordonnées de chaque strophe';

-- ------------------------------------------------------------------------------ vues
CREATE VIEW `v_hymn_lyrics` AS
SELECT h.`number`          AS hymn_number,
       h.`title`           AS title,
       s.`position`        AS stanza_position,
       s.`kind`            AS stanza_kind,
       l.`position`        AS line_position,
       l.`text`            AS line_text
FROM `hymns` h
JOIN `stanzas` s       ON s.`hymn_number` = h.`number`
JOIN `stanza_lines` l  ON l.`hymn_number` = s.`hymn_number` AND l.`stanza_position` = s.`position`;

CREATE VIEW `v_hymn_stats` AS
SELECT h.`number`                    AS hymn_number,
       h.`title`                     AS title,
       COUNT(DISTINCT s.`position`)  AS stanza_count,
       COUNT(l.`position`)           AS line_count
FROM `hymns` h
LEFT JOIN `stanzas` s       ON s.`hymn_number` = h.`number`
LEFT JOIN `stanza_lines` l  ON l.`hymn_number` = s.`hymn_number` AND l.`stanza_position` = s.`position`
GROUP BY h.`number`, h.`title`;

-- ------------------------------------------------------------------------------ données
START TRANSACTION;

INSERT INTO `database_info`
    (`id`, `title`, `source_work`, `language_code`, `editor`, `copyright_holder`, `funded_by`, `schema_version`)
VALUES
    (1, 'Hiran''Ankizy — Paroles', 'Mihira miaraka amin''i Jesosy', 'mg', 'Groupe Tantely ORION', 'Imprimerie Adventiste Madagascar', 'FMSE (Federasiona Madagasikara Atsimo Atsinanana)', '1.0.0');


-- ---- 001 · TIAKO NY MIHIRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (1, 'TIAKO NY MIHIRA', 'lyrics1.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (1, 1, 'verse'), (1, 2, 'refrain'), (1, 3, 'verse'), (1, 4, 'refrain'), (1, 5, 'verse'), (1, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (1, 1, 1, 'Tiako ny mihira'),
    (1, 1, 2, 'Hankalaza anao'),
    (1, 1, 3, 'Ry Jeso Mpamonjiko'),
    (1, 1, 4, 'Sy Tompoko'),
    (1, 2, 1, 'Eny, hira fiderana'),
    (1, 2, 2, 'No atolotro Anao'),
    (1, 2, 3, 'Fa feno fifaliana'),
    (1, 2, 4, 'Ny fiainako;'),
    (1, 2, 5, 'Ny tànanao mihazona ny tanako'),
    (1, 3, 1, 'Tiako ny mihaino'),
    (1, 3, 2, 'Ny teny Masinao'),
    (1, 3, 3, 'Sy manatanteraka'),
    (1, 3, 4, 'Ny sitrakao'),
    (1, 4, 1, 'Eny, hira fiderana'),
    (1, 4, 2, 'No atolotro Anao'),
    (1, 4, 3, 'Fa feno fifaliana'),
    (1, 4, 4, 'Ny fiainako;'),
    (1, 4, 5, 'Ny tànanao mihazona ny tanako'),
    (1, 5, 1, 'Tiako mitory'),
    (1, 5, 2, 'Ny fitiavanao'),
    (1, 5, 3, 'Tiako ho lazaina koa'),
    (1, 5, 4, 'Fa ho avy Ianao'),
    (1, 6, 1, 'Eny, hira fiderana'),
    (1, 6, 2, 'No atolotro Anao'),
    (1, 6, 3, 'Fa feno fifaliana'),
    (1, 6, 4, 'Ny fiainako;'),
    (1, 6, 5, 'Ny tànanao mihazona ny tanako');

-- ---- 002 · HO DERAIKO IANAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (2, 'HO DERAIKO IANAO', 'lyrics2.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (2, 1, 'verse'), (2, 2, 'verse'), (2, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (2, 1, 1, 'Ho deraiko Ianao,'),
    (2, 1, 2, 'Ry Mpamonjiko ô!'),
    (2, 1, 3, 'Nanome aina ho ahy,'),
    (2, 1, 4, 'Fo sy saina, Fanahy,'),
    (2, 1, 5, 'Masoandro, sakafo sy zava-tsoa'),
    (2, 1, 6, 'Ho deraiko Ianao,'),
    (2, 1, 7, 'Ry Mpamonjiko ô!'),
    (2, 2, 1, 'Ho deraiko Ianao,'),
    (2, 2, 2, 'Ry Mpamonjiko ô!'),
    (2, 2, 3, 'Noho ny Teninao'),
    (2, 2, 4, 'Izay nambaranao,'),
    (2, 2, 5, 'Ao anatin''ny Baiboly Masina'),
    (2, 2, 6, 'Ho deraiko Ianao,'),
    (2, 2, 7, 'Ry Mpamonjiko ô!'),
    (2, 3, 1, 'Ho deraiko Ianao,'),
    (2, 3, 2, 'Ry Mpamonjiko ô!'),
    (2, 3, 3, 'Fa na dia ny ainao'),
    (2, 3, 4, 'Dia nafoinao'),
    (2, 3, 5, 'Teo an-kazo fijaliana mba ho ahy'),
    (2, 3, 6, 'Ho deraiko Ianao,'),
    (2, 3, 7, 'Ry Mpamonjiko ô!');

-- ---- 003 · DERAINAY IANAO RY RAY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (3, 'DERAINAY IANAO RY RAY', 'lyrics3.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (3, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (3, 1, 1, 'Derainay Ianao ry Ray'),
    (3, 1, 2, 'Noho ireo soa nataonao ho anay izay marobe ka tsy voatanisanay,'),
    (3, 1, 3, 'Fa fisaorana no atolotray');

-- ---- 004 · MISAOTRA ANAO JESO O!
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (4, 'MISAOTRA ANAO JESO O!', 'lyrics4.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (4, 1, 'verse'), (4, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (4, 1, 1, 'Misaotra Anao Jeso ô! Noho ny fitiavanao'),
    (4, 1, 2, 'Tamin''ny herinandro'),
    (4, 1, 3, 'Niarahanay taminao'),
    (4, 1, 4, 'Misaotra Anao koa izahay'),
    (4, 1, 5, 'Noho ireo tantara soa'),
    (4, 1, 6, 'Nohenoinay teo amin''ny'),
    (4, 1, 7, 'Sekoly Sabatanay'),
    (4, 2, 1, 'Ampio ''zahay Jeso mba ho hendry toa Anao;'),
    (4, 2, 2, 'Tsy mba hanesoeso'),
    (4, 2, 3, 'Fa ho tia namana'),
    (4, 2, 4, 'he maniry koa izahay'),
    (4, 2, 5, 'Mba ho tahaka ny Ray,'),
    (4, 2, 6, 'Ka ny sitrapony ihany'),
    (4, 2, 7, 'No hataonay hatrany');

-- ---- 005 · INDRETO NY MADINIKAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (5, 'INDRETO NY MADINIKAO', 'lyrics5.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (5, 1, 'verse'), (5, 2, 'refrain'), (5, 3, 'verse'), (5, 4, 'refrain'), (5, 5, 'verse'), (5, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (5, 1, 1, 'Indreto ny madinikao,'),
    (5, 1, 2, 'Ry Jeosy Zoky tia,'),
    (5, 1, 3, 'Avy mba hiaotra Anao,'),
    (5, 1, 4, 'Jesosy ô, avia'),
    (5, 2, 1, 'Mba raiso re, mba raiso re ''zao saotra aterinay izao'),
    (5, 2, 2, 'ka mba amboary izahay'),
    (5, 2, 3, 'Ho mendrika Anao'),
    (5, 3, 1, 'Finaritra, ry Jeso Zoky'),
    (5, 3, 2, 'Izany fo kelinay'),
    (5, 3, 3, 'Fa manana Anao ho toky'),
    (5, 3, 4, 'Sy Mpiahy anay'),
    (5, 4, 1, 'Mba raiso re, mba raiso re ''zao saotra aterinay izao'),
    (5, 4, 2, 'ka mba amboary izahay'),
    (5, 4, 3, 'Ho mendrika Anao'),
    (5, 5, 1, 'He tena sambatra tokoa'),
    (5, 5, 2, '''Zahay zandrikelinao'),
    (5, 5, 3, 'Fiainana ampoky ny soa'),
    (5, 5, 4, 'No iainanay izao'),
    (5, 6, 1, 'Mba raiso re, mba raiso re ''zao saotra aterinay izao'),
    (5, 6, 2, 'ka mba amboary izahay'),
    (5, 6, 3, 'Ho mendrika Anao');

-- ---- 006 · ENDREY IZANY HIRAN'NY LANITRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (6, 'ENDREY IZANY HIRAN''NY LANITRA', 'lyrics6.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (6, 1, 'verse'), (6, 2, 'refrain'), (6, 3, 'verse'), (6, 4, 'refrain'), (6, 5, 'verse'), (6, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (6, 1, 1, 'Endrey izany hiran''ny lanitra!'),
    (6, 1, 2, 'Fa kanto sy mahafinaritra'),
    (6, 1, 3, 'Manainga ny foko hihira hoe:'),
    (6, 1, 4, 'Haleloia, haleloia'),
    (6, 2, 1, 'Haleloia, Hiran''ny lanitra;'),
    (6, 2, 2, 'Haleloia,'),
    (6, 2, 3, 'Mahafinaritra'),
    (6, 2, 4, 'Haleloia ho an''Andriamanitra'),
    (6, 2, 5, 'Haleloia, haleloia'),
    (6, 3, 1, 'Jesosy mitondra fiainana,'),
    (6, 3, 2, 'Hamelona anao izay torovana'),
    (6, 3, 3, 'Fitiavana tsy manam-paharoa'),
    (6, 3, 4, 'Haleloia, haleloia'),
    (6, 4, 1, 'Haleloia, Hiran''ny lanitra;'),
    (6, 4, 2, 'Haleloia,'),
    (6, 4, 3, 'Mahafinaritra'),
    (6, 4, 4, 'Haleloia ho an''Andriamanitra'),
    (6, 4, 5, 'Haleloia, haleloia'),
    (6, 5, 1, 'Fahasalamana sy hery koa,'),
    (6, 5, 2, 'Dia samy omeny antsitrapo'),
    (6, 5, 3, 'Fitiavana tsy manam-paharoa'),
    (6, 5, 4, 'Haleloia, haleloia'),
    (6, 6, 1, 'Haleloia, Hiran''ny lanitra;'),
    (6, 6, 2, 'Haleloia,'),
    (6, 6, 3, 'Mahafinaritra'),
    (6, 6, 4, 'Haleloia ho an''Andriamanitra'),
    (6, 6, 5, 'Haleloia, haleloia');

-- ---- 007 · MITEHAFA TANANA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (7, 'MITEHAFA TANANA', 'lyrics7.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (7, 1, 'verse'), (7, 2, 'verse'), (7, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (7, 1, 1, 'Mitehafa tànana, rankizy kely ô!'),
    (7, 1, 2, 'Mitehafa tànana ho an''i Jeso'),
    (7, 1, 3, 'Tena mendrik''Azy anie ny hanaovanao hoe:'),
    (7, 1, 4, 'Mitehafa tànana, rankizy kely ô!'),
    (7, 2, 1, 'Ô, hobio, ankalazao, rankizy kely ô!'),
    (7, 2, 2, 'Ô, ankalazao ''lay Mpamonjinao'),
    (7, 2, 3, 'Dia Jesosy Tomponao izay tena tia anao'),
    (7, 2, 4, 'Mitehafa tànana, rankizy kely ô!'),
    (7, 3, 1, 'Haleloia, miderà, rankizy ô!'),
    (7, 3, 2, 'Haleloia, miderà ho an''i Jeso'),
    (7, 3, 3, 'Asandrato avo anio zany hira maminao'),
    (7, 3, 4, 'Mitehafa tànana, rankizy kely ô!');

-- ---- 008 · RAHA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (8, 'RAHA', 'lyrics8.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (8, 1, 'verse'), (8, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (8, 1, 1, 'Raha andraindrako ny tany vaovao'),
    (8, 1, 2, 'Solon''ny tranolay ety'),
    (8, 1, 3, '''Zay hifaliako indrindra Jeso ô'),
    (8, 1, 4, 'Hihira ny fiderana Anao'),
    (8, 1, 5, 'Hidera ny hasoavanao'),
    (8, 1, 6, 'Hidera ny fitiavanao'),
    (8, 1, 7, 'Mandrakizay hankalaza Anao'),
    (8, 1, 8, 'Mandrakizay hanompoako Anao'),
    (8, 1, 9, 'Ka ny foko rehetra'),
    (8, 1, 10, 'Hidera anao Jeso.'),
    (8, 2, 1, 'Raha hanavao ''zao rehetr''izao ny Ray'),
    (8, 2, 2, 'Ka hisy fiainambaovao'),
    (8, 2, 3, '''Zay antenaiko indrindra Jeso ô'),
    (8, 2, 4, 'Hitoetra Aminao mandrakizay'),
    (8, 2, 5, 'Hidera ny hasoavanao'),
    (8, 2, 6, 'Hidera ny fitiavanao'),
    (8, 2, 7, 'Mandrakizay hankalaza Anao'),
    (8, 2, 8, 'Mandrakizay hanompoako Anao'),
    (8, 2, 9, 'Ka ny foko rehetra'),
    (8, 2, 10, 'Hidera anao Jeso.');

-- ---- 009 · Feon-dakolosy, Renao ve ?
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (9, 'Feon-dakolosy, Renao ve ?', 'lyrics9.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (9, 1, 'verse'), (9, 2, 'refrain'), (9, 3, 'verse'), (9, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (9, 1, 1, 'Feon-dakolosy, Renao ve ?'),
    (9, 1, 2, 'Miantso anao''Lay Tompo tia'),
    (9, 1, 3, 'Jeso ''Lay Mpamonjy, Miantso hoe :'),
    (9, 1, 4, '" Faingana re avia "'),
    (9, 2, 1, 'Haleloia, Haleloia'),
    (9, 2, 2, 'Avia rankizy, mifalia'),
    (9, 2, 3, 'Haleloia, Haleloia'),
    (9, 2, 4, 'Miantso Jeso tia'),
    (9, 3, 1, 'Feon''ny trompetra, Renao ve ?'),
    (9, 3, 2, 'Jeso hoavy faingana'),
    (9, 3, 3, 'Ny olona rehetra dia handre,'),
    (9, 3, 4, 'Ny maty hitsangana'),
    (9, 4, 1, 'Feon''I Jesosy, Renao ve ?'),
    (9, 4, 2, 'Mibitsika ao am-po-nao ao.'),
    (9, 4, 3, 'Jeso efa niantso elabe'),
    (9, 4, 4, 'Rankizy oh, Andao.');

-- ---- 010 · TSOFY TSARA NY SODINA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (10, 'TSOFY TSARA NY SODINA', 'lyrics10.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (10, 1, 'verse'), (10, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (10, 1, 1, 'Tsofitsara ny sodinao,'),
    (10, 1, 2, 'Tendreo koa ny lokanganao'),
    (10, 1, 3, 'Ny feonao ezaho mba ho re izao;'),
    (10, 1, 4, 'Asandrato;'),
    (10, 1, 5, 'Hiderana ilay Mpamonjy tia'),
    (10, 1, 6, '''Zay mitantana ny dia.'),
    (10, 2, 1, 'Ireo tebiteby avelao,'),
    (10, 2, 2, 'Ary ny sorisorinao'),
    (10, 2, 3, 'Apetraho eo an-tànan''i Kristy'),
    (10, 2, 4, 'Ka matokia;'),
    (10, 2, 5, 'Izy no hitondra ny entanao'),
    (10, 2, 6, 'Dia hiadana ianao');

-- ---- 011 · HOY JESO TIA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (11, 'HOY JESO TIA', 'lyrics11.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (11, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (11, 1, 1, 'Hoy Jeso tia "Avia avia,'),
    (11, 1, 2, 'Manaraha Ahy'),
    (11, 1, 3, 'Na mora re na sarotra'),
    (11, 1, 4, 'Fa izaho tsy mandao"'),
    (11, 1, 5, 'Mizotra soa ny dianao manaraha Azy,'),
    (11, 1, 6, 'Ho sambatra ianao'),
    (11, 1, 7, 'Haleloia midera'),
    (11, 1, 8, 'Ankalazao fatratra'),
    (11, 1, 9, 'Haleloia mihira'),
    (11, 1, 10, 'Azy ''zao rehetr''izao'),
    (11, 1, 11, 'Jesosy Mpanjakanao ekeo raiso izao'),
    (11, 1, 12, 'Ho sambatra ianao');

-- ---- 012 · INDRETO JESO IZAHAY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (12, 'INDRETO JESO IZAHAY', 'lyrics12.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (12, 1, 'verse'), (12, 2, 'refrain'), (12, 3, 'verse'), (12, 4, 'refrain'), (12, 5, 'verse'), (12, 6, 'refrain'), (12, 7, 'verse'), (12, 8, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (12, 1, 1, 'Indreto Jeso izahay'),
    (12, 1, 2, 'Avy eto Aminao'),
    (12, 1, 3, 'Indreto Jeso izahay'),
    (12, 1, 4, 'Ianao no Mpanavotray'),
    (12, 2, 1, 'Saotra, dera no atao'),
    (12, 2, 2, 'Ho an''ny Mpamonjy tsy mandao'),
    (12, 2, 3, 'Indreto Jeso izahay'),
    (12, 2, 4, 'Ianao no Mpanavotray.'),
    (12, 3, 1, 'Ny vavaka izay atao'),
    (12, 3, 2, 'Mba henoy ka valio'),
    (12, 3, 3, 'Fisaorana ny Anaranao'),
    (12, 3, 4, 'Izay atao eto anio'),
    (12, 4, 1, 'Saotra, dera no atao'),
    (12, 4, 2, 'Ho an''ny Mpamonjy tsy mandao'),
    (12, 4, 3, 'Indreto Jeso izahay'),
    (12, 4, 4, 'Ianao no Mpanavotray.'),
    (12, 5, 1, 'Na dia nania, nanaram-po,'),
    (12, 5, 2, 'Izahay re izao.'),
    (12, 5, 3, 'Ry Tompo o, ovay ny fo'),
    (12, 5, 4, 'Aoka re mba honenanao'),
    (12, 6, 1, 'Saotra, dera no atao'),
    (12, 6, 2, 'Ho an''ny Mpamonjy tsy mandao'),
    (12, 6, 3, 'Indreto Jeso izahay'),
    (12, 6, 4, 'Ianao no Mpanavotray.'),
    (12, 7, 1, 'Amboary Jeso ny fonay'),
    (12, 7, 2, 'Mba ho tia vavaka'),
    (12, 7, 3, 'Ary mba ho tahafinay'),
    (12, 7, 4, 'Toetranao ''zay miavaka'),
    (12, 8, 1, 'Saotra, dera no atao'),
    (12, 8, 2, 'Ho an''ny Mpamonjy tsy mandao'),
    (12, 8, 3, 'Indreto Jeso izahay'),
    (12, 8, 4, 'Ianao no Mpanavotray.');

-- ---- 013 · RAHA NY ANKIZY REHETRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (13, 'RAHA NY ANKIZY REHETRA', 'lyrics13.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (13, 1, 'verse'), (13, 2, 'verse'), (13, 3, 'verse'), (13, 4, 'verse'), (13, 5, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (13, 1, 1, 'Raha ny ankizy rehetra'),
    (13, 1, 2, 'No afaka nanandra-peo'),
    (13, 1, 3, 'Dia ho niaraka nihira'),
    (13, 1, 4, 'Hankalaza Anao zahay'),
    (13, 1, 5, 'Dia ho niaraka nihira'),
    (13, 1, 6, 'Hankalaza Anao zahay'),
    (13, 2, 1, 'Raha teo i zoky sy i zandry'),
    (13, 2, 2, 'Ka afaka nanandra-peo'),
    (13, 2, 3, 'Dia ho niaraka nihira'),
    (13, 2, 4, 'Hankalaza Anao zahay'),
    (13, 2, 5, 'Dia ho niaraka nihira'),
    (13, 2, 6, 'Hankalaza Anao zahay'),
    (13, 3, 1, 'Raha teo i Dada sy i Neny'),
    (13, 3, 2, 'Ka afaka nanandra-peo'),
    (13, 3, 3, 'Dia ho niaraka nihira'),
    (13, 3, 4, 'Hankalaza Anao zahay'),
    (13, 3, 5, 'Dia ho niaraka nihira'),
    (13, 3, 6, 'Hankalaza Anao zahay'),
    (13, 4, 1, 'Eny, hira fiderana'),
    (13, 4, 2, 'No atolotro Anao'),
    (13, 4, 3, 'Fa feno fifaliana'),
    (13, 4, 4, 'Ny fiainako;'),
    (13, 4, 5, 'Ny tànanao mihazona ny tanako'),
    (13, 5, 1, 'Ndeha rankizy isika rehetra'),
    (13, 5, 2, 'Mba hitaona namana'),
    (13, 5, 3, 'Hiantso ny olona rehetra'),
    (13, 5, 4, 'Hankalaza an''i Jeso'),
    (13, 5, 5, 'Hiantso ny olona rehetra'),
    (13, 5, 6, 'Hankalaza an''i Jeso');

-- ---- 014 · MANENO NY LAKOLOSY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (14, 'MANENO NY LAKOLOSY', 'lyrics14.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (14, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (14, 1, 1, 'Ny lakolosy henoy, Miantso anao'),
    (14, 1, 2, 'Ary toa milaza hoe efa ora izao'),
    (14, 1, 3, 'Aoka hangina avokoa fa eto Jeso'),
    (14, 1, 4, 'Hira fiderana no aoka hatao');

-- ---- 015 · TIANAY RY JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (15, 'TIANAY RY JESO', 'lyrics15.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (15, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (15, 1, 1, 'Tianay, ry Jeso,'),
    (15, 1, 2, 'Raha Ianao Zokinay'),
    (15, 1, 3, 'Lavitra ny eso,'),
    (15, 1, 4, 'Falifaly izahay'),
    (15, 1, 5, 'Ny hira sy ny hoby re,'),
    (15, 1, 6, 'Hitohy tsy ho tapitra'),
    (15, 1, 7, 'Ka haleloia lehibe,'),
    (15, 1, 8, 'Ho zary hiran-danitra'),
    (15, 1, 9, 'Lavitra ny eso'),
    (15, 1, 10, 'Falifaly izahay');

-- ---- 016 · NY LANITRA AO AMBONY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (16, 'NY LANITRA AO AMBONY', 'lyrics16.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (16, 1, 'verse'), (16, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (16, 1, 1, 'Ny lanitra ao ambony ao'),
    (16, 1, 2, 'Ny ety an-tany koa'),
    (16, 1, 3, 'Dia miaraka manandra-peo'),
    (16, 1, 4, 'Midera Anao Tsitoha'),
    (16, 1, 5, 'Mpanjaka Masina tokoa'),
    (16, 1, 6, 'Ny Andriamanitray'),
    (16, 1, 7, 'Ry Tompo be famindram-po'),
    (16, 1, 8, '''Zay hiakohofanay'),
    (16, 1, 9, 'Manenika izao rehetra izao'),
    (16, 1, 10, 'Ny voninahitrao'),
    (16, 2, 1, 'Mandraisa anio ny vavakay'),
    (16, 2, 2, 'Ka mihainoa anay;'),
    (16, 2, 3, 'Ary hamasino izahay'),
    (16, 2, 4, 'Hahay midera Anao'),
    (16, 2, 5, 'Mpanjaka Masina tokoa'),
    (16, 2, 6, 'Ny Andriamanitray'),
    (16, 2, 7, 'Ry Tompo be famindram-po'),
    (16, 2, 8, '''Zay hiakohofanay'),
    (16, 2, 9, 'Manenika izao rehetra izao'),
    (16, 2, 10, 'Ny voninahitrao');

-- ---- 017 · NAMAKO O, HIALA SASATRA IANAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (17, 'NAMAKO O, HIALA SASATRA IANAO', 'lyrics17.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (17, 1, 'verse'), (17, 2, 'verse'), (17, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (17, 1, 1, 'Namako ô, Raha hiala sasatra ianao'),
    (17, 1, 2, 'Ataovy ho re izao hira izao'),
    (17, 1, 3, 'Aoka mba hanakoako eran-tany'),
    (17, 1, 4, 'Na inona fiara handehananao :'),
    (17, 1, 5, '«Hafaliana be'),
    (17, 1, 6, 'Ny eo amin ny Ray»'),
    (17, 2, 1, 'Namako ô! Raha any an-tsekoly ianao'),
    (17, 2, 2, 'Ataovy tsara ny fianaranao'),
    (17, 2, 3, 'Asa aloha vao milalao'),
    (17, 2, 4, 'Na sarotra ianaro,ny lesonao :'),
    (17, 2, 5, '«Fahombiazana'),
    (17, 2, 6, 'Ny eo amin ny Ray»'),
    (17, 3, 1, 'Namako ô! Tsarovy tsara ao an-tsainao'),
    (17, 3, 2, 'Fa handalo fisedrana ianao'),
    (17, 3, 3, 'Nefa raha matoky an i Jesosy tia'),
    (17, 3, 4, 'Dia ho sambatra anio sy hodoria'),
    (17, 3, 5, '«Mahasambatra ny eo amin ny Ray !'),
    (17, 3, 6, 'Dia ho sambatra anio sy hodoria');

-- ---- 018 · JEHOVAH ANDRIAMANITRA DIA FITIAVANA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (18, 'JEHOVAH ANDRIAMANITRA DIA FITIAVANA', 'lyrics18.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (18, 1, 'verse'), (18, 2, 'verse'), (18, 3, 'verse'), (18, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (18, 1, 1, 'Jehovah Andriamanitra dia fitiavana'),
    (18, 1, 2, 'Ny Baiboly manambara izany amiko'),
    (18, 2, 1, 'Feno sy tanteraka ny fitiavany'),
    (18, 2, 2, 'Ny voary no nilaza izany tamiko'),
    (18, 3, 1, 'Be fitiavana tokoa Andriamanitra'),
    (18, 3, 2, 'Ny masoandro no nilaza izany tamiko'),
    (18, 4, 1, 'Be fitiavana tokoa Andriamanitra'),
    (18, 4, 2, 'Ny orana no nilaza izany tamiko');

-- ---- 019 · ANDRIAMANITRA O, RAINAY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (19, 'ANDRIAMANITRA O, RAINAY', 'lyrics19.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (19, 1, 'verse'), (19, 2, 'verse'), (19, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (19, 1, 1, 'Andriamanitra ô, Rainay'),
    (19, 1, 2, 'Ray be fitia.'),
    (19, 1, 3, 'Misaotra Anao tokoa ''zahay,'),
    (19, 1, 4, 'Misaotra satria'),
    (19, 1, 5, 'Narovanao izahay,'),
    (19, 1, 6, 'Ka velon''aina'),
    (19, 1, 7, 'Sy nahatratra izao'),
    (19, 1, 8, 'Andronao lehibe'),
    (19, 2, 1, 'Fanahy, saina sy ny fo,'),
    (19, 2, 2, 'Ô! Ray diovy'),
    (19, 2, 3, 'Ny vava,maso,tanana.'),
    (19, 2, 4, 'Ray o, mba arovy'),
    (19, 2, 5, 'Tsy ho azon''ny Satana,'),
    (19, 2, 6, 'Fa ho madio ho Anao'),
    (19, 2, 7, 'Ka hankato Anao'),
    (19, 2, 8, 'Rainay ô, hatrizay'),
    (19, 3, 1, 'Ka na aiza na aiza alehanay'),
    (19, 3, 2, 'Mba aza afoy'),
    (19, 3, 3, '''Zay fantatrao fa soa ho anay'),
    (19, 3, 4, 'Ô, mba atoroy,'),
    (19, 3, 5, 'Mba hahazoanay'),
    (19, 3, 6, 'Ny famonjena anie.'),
    (19, 3, 7, 'Henoy ny vavakay'),
    (19, 3, 8, 'Rainay ô, maneke');

-- ---- 020 · Ô! TANTARAO NY FITIAVAN'ANDRIAMANITRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (20, 'Ô! TANTARAO NY FITIAVAN''ANDRIAMANITRA', 'lyrics20.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (20, 1, 'verse'), (20, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (20, 1, 1, 'Ô! tantarao ny fitiavan''Andriamanitra'),
    (20, 1, 2, 'Fa satrobolamena efa nomaniny'),
    (20, 1, 3, 'Homeny antsika,'),
    (20, 1, 4, 'Homeny antsika'),
    (20, 1, 5, 'Ho mariky ny fitiavany'),
    (20, 1, 6, 'Satroboninahitra'),
    (20, 2, 1, 'Lazao ombieny ombieny ilay tantara soa'),
    (20, 2, 2, 'Ankajo fotsy lava efa nomaniny'),
    (20, 2, 3, 'Homeny antsika,'),
    (20, 2, 4, 'Homeny antsika'),
    (20, 2, 5, 'Ankajo fotsy lava'),
    (20, 2, 6, 'Efa nomaniny');

-- ---- 021 · MANGA NY LANITRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (21, 'MANGA NY LANITRA', 'lyrics21.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (21, 1, 'verse'), (21, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (21, 1, 1, 'Manga ny lanitra ka falifaly aho'),
    (21, 1, 2, 'Eny sambatra tokoa'),
    (21, 1, 3, 'Faly aho satria Jesosy Tompoko'),
    (21, 1, 4, 'Mitoetra ato anatiko'),
    (21, 1, 5, 'Jeso ''lay Mpamonjiko'),
    (21, 1, 6, 'Efa nitsangana tokoa'),
    (21, 1, 7, 'Niakatra any an-danitra'),
    (21, 1, 8, '''Lay Tompo Andriamanitra'),
    (21, 2, 1, 'Mianatra Baiboly isa-maraina aho'),
    (21, 2, 2, 'Ka dia sambatra tokoa'),
    (21, 2, 3, 'Jeso mitantana ahy ka dia mihira aho'),
    (21, 2, 4, 'Eo ampandehanana'),
    (21, 2, 5, 'Jeso ''lay Mpamonjiko'),
    (21, 2, 6, 'Efa nitsangana tokoa'),
    (21, 2, 7, 'Niakatra any an-danitra'),
    (21, 2, 8, '''Lay Tompo Andriamanitra');

-- ---- 022 · AVELAO NY ZAZA HANANTONA AHY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (22, 'AVELAO NY ZAZA HANANTONA AHY', 'lyrics22.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (22, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (22, 1, 1, 'Avelao ny zaza hanantona Ahy,hoy Jesosy'),
    (22, 1, 2, 'Fa an''izay toa azy ny fanjakan''ny lanitra'),
    (22, 1, 3, 'Raha tsy miova ianao ho toy ny zaza kely,'),
    (22, 1, 4, 'Tsy handova ny Fiainana,dia fiainana mandrakizay');

-- ---- 023 · TOY NY ZAZAKELY REHETRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (23, 'TOY NY ZAZAKELY REHETRA', 'lyrics23.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (23, 1, 'verse'), (23, 2, 'refrain'), (23, 3, 'verse'), (23, 4, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (23, 1, 1, 'Toy ny zazakely rehetra'),
    (23, 1, 2, 'Jesosy no tantanana'),
    (23, 1, 3, 'Nefa nitombo saina,toetra'),
    (23, 1, 4, 'Hery sy fitiavana'),
    (23, 2, 1, 'Tiako ny hitombo koa'),
    (23, 2, 2, 'Amin''ny fitiavana'),
    (23, 2, 3, 'Tahaka an''i Jesosy soa'),
    (23, 2, 4, 'Manaja fa tsy miavona'),
    (23, 3, 1, 'Jeso nitombo fahendrena'),
    (23, 3, 2, 'Sady be fitiavana'),
    (23, 3, 3, 'Nanahaka ny toetran-dRainy'),
    (23, 3, 4, 'Izay any an-danitra'),
    (23, 4, 1, 'Tiako ny hitombo koa'),
    (23, 4, 2, 'Amin''ny fitiavana'),
    (23, 4, 3, 'Tahaka an''i Jesosy soa'),
    (23, 4, 4, 'Manaja fa tsy miavona');

-- ---- 024 · IZA ZAO MANDONA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (24, 'IZA ZAO MANDONA', 'lyrics24.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (24, 1, 'verse'), (24, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (24, 1, 1, 'Do! do! do! ô! iza izao mandona?'),
    (24, 1, 2, 'Do! do! do! ô! iza moa izao?'),
    (24, 1, 3, 'Ny devoly no te hiditra ao'),
    (24, 1, 4, 'Tsia,tsia,tsia,tsy avelako ianao'),
    (24, 2, 1, 'Do! do! do! ô! iza izao mandona?'),
    (24, 2, 2, 'Do! do! do! ô! iza moa izao?'),
    (24, 2, 3, 'I Jesosy no te hiditra ao'),
    (24, 2, 4, 'Eny,eny,eny,midira Jeso ô!');

-- ---- 025 · JESO'LAY MPIANDRY TSARA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (25, 'JESO''LAY MPIANDRY TSARA', 'lyrics25.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (25, 1, 'verse'), (25, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (25, 1, 1, 'Jeso,''Lay Mpiandry tsara no mitarika ahy'),
    (25, 1, 2, 'Ho eo amin''ny ahimaintso mavana'),
    (25, 1, 3, 'Faly aho entiny miaraka Aminy'),
    (25, 1, 4, 'Isan''andro'),
    (25, 1, 5, 'Jeso no (Jesosy no) Mpiandry tsara (Mpiandry Tsara)'),
    (25, 1, 6, 'Izy no (Izy no) Mpanmonjy tena tia'),
    (25, 1, 7, 'Jeso no Jesosy no Mpiandry tsara (Mpiandry tsara)'),
    (25, 1, 8, 'Izy no (Izy no) Mpanmonjy tia'),
    (25, 2, 1, 'Jeso, ''Lay Mpiandry mahalala tokoa'),
    (25, 2, 2, 'Ny amin''ny andian''ondriny'),
    (25, 2, 3, 'Raha misy mitady hamely azy ireo'),
    (25, 2, 4, 'Arovany'),
    (25, 2, 5, 'Entiny (Ho entiny) Ao ambala (Ao ambala)'),
    (25, 2, 6, 'Ny ondry izay (Ny ondry) tarihiny'),
    (25, 2, 7, 'Entiny (Ho entiny) Ao ambala (Ao ambala)'),
    (25, 2, 8, 'Ny ondry izay (Ny ondry) tarihiny');

-- ---- 026 · HO AVY INDRAY JESOSY KRISTY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (26, 'HO AVY INDRAY JESOSY KRISTY', 'lyrics26.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (26, 1, 'verse'), (26, 2, 'verse'), (26, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (26, 1, 1, 'Ho avy indray Jeso Kristy'),
    (26, 1, 2, 'Haka ny azy hafindra ary'),
    (26, 1, 3, 'Kely sisa ny fotoana'),
    (26, 1, 4, 'Ka miomana avokoa'),
    (26, 2, 1, 'Ny anjely no hanagona'),
    (26, 2, 2, 'Ireo voavonjy zay hiakatra'),
    (26, 2, 3, 'Ka trompetra no hotsofiny'),
    (26, 2, 4, 'Hanakoako mafy'),
    (26, 3, 1, 'Reo tsy mahalala ilazao,'),
    (26, 3, 2, 'Fa hilaozana ''zao hita izao,'),
    (26, 3, 3, 'Ka ho any an-tany vaovao'),
    (26, 3, 4, 'Namboarina ho antsika');

-- ---- 027 · TIAKO JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (27, 'TIAKO JESO', 'lyrics27.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (27, 1, 'verse'), (27, 2, 'verse'), (27, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (27, 1, 1, 'Tiako Jeso, tiako tokoa'),
    (27, 1, 2, 'Izy nanaiky hamonjy ahy'),
    (27, 1, 3, 'Namonjy ahy mba tsy ho very'),
    (27, 2, 1, 'Senton''ny fo, zava-manjo'),
    (27, 2, 2, 'Dia samy henony, fantany'),
    (27, 2, 3, 'Ka amboariny ho mahasoa'),
    (27, 3, 1, 'Sambatra aho Jesosy o'),
    (27, 3, 2, 'Manana anao ho Mpiandriko;'),
    (27, 3, 3, 'Mpiandry tsara fanahy tokoa');

-- ---- 028 · EFA AKAIKY NY ORA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (28, 'EFA AKAIKY NY ORA', 'lyrics28.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (28, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (28, 1, 1, 'Efa akaiky ny ora, tik,tak tik,tak'),
    (28, 1, 2, 'Hoy ny famantaranadro, tik,tak'),
    (28, 1, 3, 'Miainga izao, tik,tak tik,tak'),
    (28, 1, 4, 'Ho any amin''ny sekoly sabata vonona');

-- ---- 029 · NY OLONA REHETRA NO TOKONY HAHALALA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (29, 'NY OLONA REHETRA NO TOKONY HAHALALA', 'lyrics29.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (29, 1, 'refrain'), (29, 2, 'verse'), (29, 3, 'refrain'), (29, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (29, 1, 1, 'Ny olona rehetra no (Ny olona rehetra no)'),
    (29, 1, 2, 'Tokony hahalala avokoa (Tokony hahalala avokoa)'),
    (29, 1, 3, '''Lay Mpamonjy Tompo soa, an''lay Mpamonjy soa'),
    (29, 1, 4, 'Jeso Kristy, Jeso Kristy'),
    (29, 2, 1, 'Izy no lay lilia'),
    (29, 2, 2, 'Maniry eny an-dohasaha'),
    (29, 3, 1, 'Ny olona rehetra no (Ny olona rehetra no)'),
    (29, 3, 2, 'Tokony hahalala avokoa (Tokony hahalala avokoa)'),
    (29, 3, 3, '''Lay Mpamonjy Tompo soa, an''lay Mpamonjy soa'),
    (29, 3, 4, 'Jeso Kristy, Jeso Kristy'),
    (29, 4, 1, 'Ny ankzy dia lalainy'),
    (29, 4, 2, 'Izy no sakaizany');

-- ---- 030 · IZAHO, IZAHO DIA AN'I JESOSY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (30, 'IZAHO, IZAHO DIA AN''I JESOSY', 'lyrics30.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (30, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (30, 1, 1, 'Izaho ,izaho ,dia an''i Jesosy'),
    (30, 1, 2, 'Izaho , eny izaho, dia an''i Jesosiko');

-- ---- 031 · MOA MIFANDRAY AMIN'I KRISTY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (31, 'MOA MIFANDRAY AMIN''I KRISTY', 'lyrics31.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (31, 1, 'verse'), (31, 2, 'refrain'), (31, 3, 'verse'), (31, 4, 'refrain'), (31, 5, 'verse'), (31, 6, 'refrain'), (31, 7, 'verse'), (31, 8, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (31, 1, 1, 'Moa mifandray amin''i kristy ny fiainantsika rehetra ety?'),
    (31, 1, 2, 'Moa hita''izao tontolo izao amintsika ve jesesy?'),
    (31, 2, 1, 'Tazan''amiko ve jeso tazana aminao ve jeso (aminao ve i jesosy)'),
    (31, 2, 2, 'Mba mazava tsara moa zany maso, tena koa ,'),
    (31, 2, 3, 'Tazana aminao ve jeso'),
    (31, 3, 1, 'Toetran''iza moa no asehonao endrik''iza koa no ataratrao'),
    (31, 3, 2, 'Reo namana diso lalana lavoanaty hantsana'),
    (31, 4, 1, 'Tazan''amiko ve jeso tazana aminao ve jeso (aminao ve i jesosy)'),
    (31, 4, 2, 'Mba mazava tsara moa zany maso, tena koa ,'),
    (31, 4, 3, 'Tazana aminao ve jeso'),
    (31, 5, 1, 'Azonao atao ny hirotsaka mba ho andrin''ireo zay trotraka'),
    (31, 5, 2, 'Ô! Atsory re zato sandrinao hamikrany izao'),
    (31, 6, 1, 'Tazan''amiko ve jeso tazana aminao ve jeso (aminao ve i jesosy)'),
    (31, 6, 2, 'Mba mazava tsara moa zany maso, tena koa ,'),
    (31, 6, 3, 'Tazana aminao ve jeso'),
    (31, 7, 1, 'Toy ny boky iray voasoratra ny fiainantsika mivelatra'),
    (31, 7, 2, 'Eo imason''izao rehetr''izao zay mijery ny ato'),
    (31, 8, 1, 'Tazan''amiko ve jeso tazana aminao ve jeso (aminao ve i jesosy)'),
    (31, 8, 2, 'Mba mazava tsara moa zany maso, tena koa ,'),
    (31, 8, 3, 'Tazana aminao ve jeso');

-- ---- 032 · SAKAIZAKO MAHATOKY JESOSY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (32, 'SAKAIZAKO MAHATOKY JESOSY', 'lyrics32.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (32, 1, 'verse'), (32, 2, 'refrain'), (32, 3, 'verse'), (32, 4, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (32, 1, 1, 'Sakaizako mahatoky jesosy'),
    (32, 1, 2, 'Mitanany ny tsiambaratelo'),
    (32, 1, 3, 'Tia ahy tokoa , eny fantatro izany'),
    (32, 1, 4, 'Sakaizako izy akaikin''ny fo'),
    (32, 1, 5, 'Na ory na faly aho Izy tsy mandao fa mitoetra eo anilako'),
    (32, 2, 1, 'Koa tsy misy izay hampanahy ahy'),
    (32, 2, 2, 'Fa izy no mpiandry ahy'),
    (32, 3, 1, 'Sakaizako mahatoky jesosy'),
    (32, 3, 2, 'Iriny koa ho sakaizinao'),
    (32, 3, 3, 'Sakaiza tia tsy mahafoy hatrizay'),
    (32, 3, 4, 'Sakaiza anio sy mandrakizay'),
    (32, 3, 5, 'Na ory na faly aho , izay tsy mandao fa mitoetra eo anilako'),
    (32, 4, 1, 'Koa tsy misy izay hampanahy ahy'),
    (32, 4, 2, 'Fa izy no mpiandry ahy');

-- ---- 033 · REHEFA TERAKA JESOSY TIA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (33, 'REHEFA TERAKA JESOSY TIA', 'lyrics33.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (33, 1, 'verse'), (33, 2, 'verse'), (33, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (33, 1, 1, 'Rehefa teraka Jesosy tia ,'),
    (33, 1, 2, 'Tao antranon''omby fahizay,'),
    (33, 1, 3, 'Indro tazana namiratra ery'),
    (33, 1, 4, 'Kintana soa iray'),
    (33, 2, 1, 'Ireo mpihiran''ny lanitra'),
    (33, 2, 2, 'Nanao hira fiderana koa'),
    (33, 2, 3, 'Nitoery vaovao maha sambatra'),
    (33, 2, 4, 'Fa teraka jesosy'),
    (33, 3, 1, 'Nisy koa mpiandry ondry teo'),
    (33, 3, 2, 'Tonga mba hitsaoka azy re'),
    (33, 3, 3, 'Ny nentin''ny magy no mba jereo'),
    (33, 3, 4, 'Zava tsoa be dia be');

-- ---- 034 · TSY HITA IZY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (34, 'TSY HITA IZY', 'lyrics34.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (34, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (34, 1, 1, 'Tsy hita izy, tsy hita izy,'),
    (34, 1, 2, 'Tsy hita ato jeso ..'),
    (34, 1, 3, 'Kanefa ato, kanefa ato'),
    (34, 1, 4, 'Fantatro fa ato jeso');

-- ---- 035 · TIA ANAO JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (35, 'TIA ANAO JESO', 'lyrics35.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (35, 1, 'verse'), (35, 2, 'refrain'), (35, 3, 'verse'), (35, 4, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (35, 1, 1, 'Tia anao Jeso. Tianay ,Jeso'),
    (35, 1, 2, 'Tena tia dia tia tokoa , tena tia tokoa'),
    (35, 1, 3, 'Havanao Jeso havanay'),
    (35, 1, 4, 'Jeso zoky tena maminao'),
    (35, 1, 5, 'Tena maminay'),
    (35, 2, 1, 'Tia anay ianao tena tia tokoa havanay'),
    (35, 2, 2, 'Tena zoky maminay'),
    (35, 2, 3, 'Ka mba raiso na dia tsy mendrika , Jeso ô ny fitiavanay'),
    (35, 3, 1, 'Tanjakao Jeso .Tanjakay , Jeso'),
    (35, 3, 2, 'Aro sady tokinao ,tena tokinay'),
    (35, 3, 3, 'Volanao , Jeso volanay ,Jeso'),
    (35, 3, 4, 'Izy no harenanao sy fanananay'),
    (35, 3, 5, 'Tia anay ianao tena tia tokoa havanay'),
    (35, 3, 6, 'Tena zoky maminay'),
    (35, 3, 7, 'Ka mba raiso na dia tsy mendrika , Jeso ô ny fitiavanay'),
    (35, 4, 1, 'Tia anay ianao tena tia tokoa havanay'),
    (35, 4, 2, 'Tena zoky maminay'),
    (35, 4, 3, 'Ka mba raiso na dia tsy mendrika , Jeso ô ny fitiavanay');

-- ---- 036 · FANTATR'I JESOSY AVOAKOA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (36, 'FANTATR''I JESOSY AVOAKOA', 'lyrics36.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (36, 1, 'verse'), (36, 2, 'verse'), (36, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (36, 1, 1, 'Fantatr''i jesosy avokoa'),
    (36, 1, 2, 'Izay lazaina sy izay atao'),
    (36, 1, 3, 'Ny eritreritra ao am-po'),
    (36, 1, 4, 'Tsy misy miafina aminy'),
    (36, 1, 5, 'Tsia tsy misy mihitsy anie'),
    (36, 2, 1, 'Hitan''i jesosy avokoa'),
    (36, 2, 2, 'Rehefa mandainga isika'),
    (36, 2, 3, 'Mangalatra na tsy mankato'),
    (36, 2, 4, 'Tsy misy miafina aminy'),
    (36, 2, 5, 'Tsy misy miafina aminy'),
    (36, 3, 1, 'Ny tompo jesosy vonona'),
    (36, 3, 2, 'Hamela ny ota rehetra'),
    (36, 3, 3, 'Hanova ny toetra ratsy koa'),
    (36, 3, 4, 'Zay miantso azy ampiany'),
    (36, 3, 5, 'Tiany tokoa isika');

-- ---- 037 · MPIANATRA ROALAHY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (37, 'MPIANATRA ROALAHY', 'lyrics37.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (37, 1, 'verse'), (37, 2, 'verse'), (37, 3, 'verse'), (37, 4, 'verse'), (37, 5, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (37, 1, 1, 'Mpianatra roalahy'),
    (37, 1, 2, 'Indreo tafiaraka'),
    (37, 1, 3, 'Mitantara sy miahiahy'),
    (37, 1, 4, 'Ny amin''i jeso'),
    (37, 1, 5, 'Masina ,marina,'),
    (37, 1, 6, 'No homboin''ireo ratsy fanahy'),
    (37, 1, 7, 'Nahonena tokoa'),
    (37, 1, 8, '''Lay mpanjaka tsitoha'),
    (37, 1, 9, 'O! Tsy rariny re !'),
    (37, 1, 10, 'Vono ,eso, niaretany avokoa'),
    (37, 2, 1, 'Mpianatra roalahy'),
    (37, 2, 2, 'Indreo tafiaraka'),
    (37, 2, 3, 'Mitantara sy miahiahy'),
    (37, 2, 4, 'Ny amin''i jeso'),
    (37, 2, 5, 'Masina ,marina,'),
    (37, 2, 6, 'No homboin''ireo ratsy fanahy'),
    (37, 2, 7, 'Nahonena tokoa'),
    (37, 2, 8, '''Lay mpanjaka tsitoha'),
    (37, 2, 9, 'O! Tsy rariny re !'),
    (37, 2, 10, 'Vono ,eso, niaretany avokoa'),
    (37, 3, 1, 'Mpianatra roalahy'),
    (37, 3, 2, 'Indreo tafiaraka'),
    (37, 3, 3, 'Mitantara sy miahiahy'),
    (37, 3, 4, 'Ny amin''i Jeso'),
    (37, 3, 5, 'Masina ,marina,'),
    (37, 3, 6, 'No homboin''ireo ratsy fanahy'),
    (37, 3, 7, 'Nahonena tokoa'),
    (37, 3, 8, '''Lay mpanjaka tsitoha'),
    (37, 3, 9, 'O! Tsy rariny re !'),
    (37, 3, 10, 'Vono ,eso, niaretany avokoa'),
    (37, 4, 1, 'Mpianatra roalahy'),
    (37, 4, 2, 'Indreo tafiaraka'),
    (37, 4, 3, 'Mitantara sy miahiahy'),
    (37, 4, 4, 'Ny amin''i Jeso'),
    (37, 4, 5, 'Masina ,marina,'),
    (37, 4, 6, 'No homboin''ireo ratsy fanahy'),
    (37, 4, 7, 'Nahonena tokoa'),
    (37, 4, 8, '''Lay mpanjaka tsitoha'),
    (37, 4, 9, 'O! Tsy rariny re !'),
    (37, 4, 10, 'Vono ,eso, niaretany avokoa'),
    (37, 5, 1, 'Mpianatra roalahy'),
    (37, 5, 2, 'Indreo tafiaraka'),
    (37, 5, 3, 'Mitantara sy miahiahy'),
    (37, 5, 4, 'Ny amin''i Jeso'),
    (37, 5, 5, 'Masina ,marina,'),
    (37, 5, 6, 'No homboin''ireo ratsy fanahy'),
    (37, 5, 7, 'Nahonena tokoa'),
    (37, 5, 8, '''Lay mpanjaka tsitoha'),
    (37, 5, 9, 'O! Tsy rariny re !'),
    (37, 5, 10, 'Vono ,eso, niaretany avokoa');

-- ---- 038 · MOA FANTATRAO NAHOANA AHO???
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (38, 'MOA FANTATRAO NAHOANA AHO???', 'lyrics38.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (38, 1, 'verse'), (38, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (38, 1, 1, 'Moa fantatrao nahoana aho'),
    (38, 1, 2, 'No falifaly toy izao ?'),
    (38, 1, 3, 'He fantatro, zava dehibe tokoa :'),
    (38, 1, 4, 'Jesosy velona'),
    (38, 1, 5, 'Moa fantatrao nahoana aho'),
    (38, 1, 6, 'Nahoana aho no mivavaka ?'),
    (38, 2, 1, 'He fantatro ,jesosy velona'),
    (38, 2, 2, 'Sasy mandre tokoa'),
    (38, 2, 3, 'Moa fantatrao nahoana aho'),
    (38, 2, 4, 'No tia soratra masina ?'),
    (38, 2, 5, 'Voalaza ao ny tena làlana'),
    (38, 2, 6, 'Mankany an-danitra ?');

-- ---- 039 · 'NJAY FA MANDONA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (39, '''NJAY FA MANDONA', 'lyrics39.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (39, 1, 'verse'), (39, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (39, 1, 1, 'Njay fa mandona , mandona ao am-po'),
    (39, 1, 2, 'Ny feon''i Jesosy mpamonjiko'),
    (39, 1, 3, 'Toa mba miangavy ny mba hiditra ao'),
    (39, 1, 4, 'O! Mandrosoa , mandrosoa re ,Jeso'),
    (39, 2, 1, 'Raha Jesosy no manjaka'),
    (39, 2, 2, 'Ho faly izay , ho sambatra aho'),
    (39, 2, 3, 'Tena azo antoka ny ho aviko'),
    (39, 2, 4, 'Satria Jesosy no mitarika ahy');

-- ---- 040 · RAHA JESOSY NO AO AM-PO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (40, 'RAHA JESOSY NO AO AM-PO', 'lyrics40.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (40, 1, 'verse'), (40, 2, 'verse'), (40, 3, 'verse'), (40, 4, 'verse'), (40, 5, 'verse'), (40, 6, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (40, 1, 1, 'Raha Jesosy no aho am-po , sambatra tokoa ,'),
    (40, 1, 2, 'Sambatra tokoa ny ao antrano'),
    (40, 1, 3, 'Raha Jesosy no aho am-po ,'),
    (40, 1, 4, 'Sambatra tokoa ny ao antrano'),
    (40, 2, 1, 'Raha Neny akaikin''i Jeso ,sambatra tokoa ,'),
    (40, 2, 2, 'Sambatra tokoa ny ao antrano'),
    (40, 2, 3, 'Raha Neny akaikin''i Jeso ,'),
    (40, 2, 4, 'Sambatra tokoa ny ao antrano'),
    (40, 3, 1, 'Raha Dada akaikin''i Jeso ,sambatra tokoa ,'),
    (40, 3, 2, 'Sambatra tokoa ny ao antrano'),
    (40, 3, 3, 'Raha Dada akaikin''i Jeso ,'),
    (40, 3, 4, 'Sambatra tokoa ny ao antrano'),
    (40, 4, 1, 'Raha zoky akaikin''i Jeso ,sambatra tokoa ,'),
    (40, 4, 2, 'Sambatra tokoa ny ao antrano'),
    (40, 4, 3, 'Raha zoky akaikin''i Jeso ,'),
    (40, 4, 4, 'Sambatra tokoa ny ao antrano'),
    (40, 5, 1, 'Raha zandry akaikin''i Jeso ,sambatra tokoa ,'),
    (40, 5, 2, 'Sambatra tokoa ny ao antrano'),
    (40, 5, 3, 'Raha zandry akaikin''i Jeso ,'),
    (40, 5, 4, 'Sambatra tokoa ny ao antrano'),
    (40, 6, 1, 'Raha akaikin''i Jeso ny zazakely ,'),
    (40, 6, 2, 'Sambatra tokoa ny ao antrano'),
    (40, 6, 3, 'Raha akaikin''i Jeso ny zazakely,'),
    (40, 6, 4, 'Sambatra tokoa ny ao antrano');

-- ---- 041 · FANTATRAO ?
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (41, 'FANTATRAO ?', 'lyrics41.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (41, 1, 'verse'), (41, 2, 'refrain'), (41, 3, 'verse'), (41, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (41, 1, 1, 'Fantatrao ? jeso tia anao ,'),
    (41, 1, 2, 'Izy maty ho anao'),
    (41, 1, 3, 'Tiany ny ankizy rehetra'),
    (41, 1, 4, 'Tsy ataony tsinotsinona'),
    (41, 2, 1, 'Fantatrao? Izy nanao'),
    (41, 2, 2, 'Ny voninkazo rehetra'),
    (41, 2, 3, 'Sy mandefa ho antsika'),
    (41, 2, 4, 'Fiorana izay mahasoa'),
    (41, 3, 1, 'Fantatrao ? Jeso nandeha'),
    (41, 3, 2, 'Niakatr''any andanitra'),
    (41, 3, 3, 'Hanamboatra ho antsika'),
    (41, 3, 4, 'Fitoerana tsara tokoa'),
    (41, 4, 1, 'Fantatrao ? Jeso ho avy'),
    (41, 4, 2, 'Araka ny teniny'),
    (41, 4, 3, 'Ka itobdra izay tia azy'),
    (41, 4, 4, 'Honina ány an-danitra');

-- ---- 042 · JESO NO MANOMANA HO ANTSIKA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (42, 'JESO NO MANOMANA HO ANTSIKA', 'lyrics42.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (42, 1, 'verse'), (42, 2, 'verse'), (42, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (42, 1, 1, 'Jeso no manomana ho antsika,'),
    (42, 1, 2, 'Toerana tsara ho mandrakizay,'),
    (42, 1, 3, 'Toerana kanto, tsy misy tomika,'),
    (42, 1, 4, 'Toerana mamy "Ny tranon''ny Ray".'),
    (42, 2, 1, 'Izy niteny nampanantena'),
    (42, 2, 2, 'Fa tsy hpo ela ho avy indray'),
    (42, 2, 3, 'Ka miomana ianao mba hitsena'),
    (42, 2, 4, 'Fa tena tia ianao ho voaray'),
    (42, 3, 1, 'Ny voavonjy ho sambatra ao,'),
    (42, 3, 2, 'Hiara-manjaka amin''i Jeso'),
    (42, 3, 3, 'Moa ve mba vonona koa ianao?'),
    (42, 3, 4, 'Omeo ho sasany madio re ny fo');

-- ---- 043 · 'NDAO RANKIZY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (43, '''NDAO RANKIZY', 'lyrics43.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (43, 1, 'verse'), (43, 2, 'refrain'), (43, 3, 'verse'), (43, 4, 'refrain'), (43, 5, 'verse'), (43, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (43, 1, 1, '''Ndao, ndao, rankizy ô,'),
    (43, 1, 2, 'Ho avy indray Jesosy'),
    (43, 1, 3, '''Ndao, ndao, ho avy izy izao'),
    (43, 1, 4, '''Ndeha ilazao ny Nosy'),
    (43, 1, 5, '''Ndao, ndao, anio izao'),
    (43, 1, 6, 'Fa tsy ho ela ntsony'),
    (43, 2, 1, 'Ho avy ndray Jesosinay'),
    (43, 2, 2, 'Faly dia faly ny fonay'),
    (43, 2, 3, 'Ho avy indray ny Tomponay'),
    (43, 2, 4, 'Ho avy handray anay'),
    (43, 3, 1, '''Ndao, ''ndao, rankizy ô,'),
    (43, 3, 2, 'Aza manary toky'),
    (43, 3, 3, '''Ndao, ''ndao, ''ndeha ilazao'),
    (43, 3, 4, 'Ny zandrinao sy zoky'),
    (43, 3, 5, '''Ndao, ''ndao, aza ela re'),
    (43, 3, 6, 'Fa tsy ho ela intsony'),
    (43, 4, 1, 'Ho avy ndray Jesosinay'),
    (43, 4, 2, 'Faly dia faly ny fonay'),
    (43, 4, 3, 'Ho avy indray ny Tomponay'),
    (43, 4, 4, 'Ho avy handray anay'),
    (43, 5, 1, '''Ndao, ''ndao, rankizy ô,'),
    (43, 5, 2, 'Ny namanao tariho'),
    (43, 5, 3, '''Ndao, ''ndao,anio izao'),
    (43, 5, 4, 'Tsy ampitso fa anio'),
    (43, 5, 5, '''Ndao, ''ndao, faingana re'),
    (43, 5, 6, 'Fa tsy ho ela intsony'),
    (43, 6, 1, 'Ho avy ndray Jesosinay'),
    (43, 6, 2, 'Faly dia faly ny fonay'),
    (43, 6, 3, 'Ho avy indray ny Tomponay'),
    (43, 6, 4, 'Ho avy handray anay');

-- ---- 044 · RAHA NIVORY 'REO VAHOAKA SESEHENA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (44, 'RAHA NIVORY ''REO VAHOAKA SESEHENA', 'lyrics44.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (44, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (44, 1, 1, 'Raha nivory ireo vahoaka sesehena'),
    (44, 1, 2, 'Teo Jesosy no nifidy tsy terena'),
    (44, 1, 3, 'roambin''ny folo Hanambara ny hatry ny Filazantsara'),
    (44, 1, 4, 'Matio,Tadeo,Tomasy sy Bartolomeo,'),
    (44, 1, 5, 'Simona ilay Zelota, Filipo, Jaona, Andrea,'),
    (44, 1, 6, 'Mpanompo tena fatratra'),
    (44, 1, 7, 'Jakoba Jakoba zanak''i Alfeo sy Zebedio'),
    (44, 1, 8, 'PEtera sy Jodasy dia samy iray kilasy'),
    (44, 1, 9, 'Jodasy no no namadika');

-- ---- 045 · RAHA NITENY ANAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (45, 'RAHA NITENY ANAO', 'lyrics45.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (45, 1, 'verse'), (45, 2, 'refrain'), (45, 3, 'verse'), (45, 4, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (45, 1, 1, 'Raha niteny Ianao, tsy niahaino aho, Jeso'),
    (45, 1, 2, 'Raha niantsi anao,nihodina aho, Jeso'),
    (45, 1, 3, 'Raha namonjy Ianao, nihfika aho, Jeso'),
    (45, 2, 1, 'Ka meloka aho eo imasonao'),
    (45, 2, 2, 'Ifonako Jeso ny ota izay natao'),
    (45, 2, 3, 'Ifonako tokoa ''zao hadalako ''zao meteza Tompo o,diovy aho'),
    (45, 2, 4, 'Mba tsy hanameloka ahy ny ra nalatsakao'),
    (45, 3, 1, 'Raha hijaly Ianao, namadika aho, Jeso'),
    (45, 3, 2, 'Raha nohomboana Ianao, naneso aho, Jeso'),
    (45, 3, 3, 'Raha maty Ianao, nandositra aho, Jeso'),
    (45, 4, 1, 'Ka meloka aho eo imasonao'),
    (45, 4, 2, 'Ifonako Jeso ny ota izay natao'),
    (45, 4, 3, 'Ifonako tokoa ''zao hadalako ''zao meteza Tompo o,diovy aho'),
    (45, 4, 4, 'Mba tsy hanameloka ahy ny ra nalatsakao');

-- ---- 046 · JESO TIA ANTSIKA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (46, 'JESO TIA ANTSIKA', 'lyrics46.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (46, 1, 'verse'), (46, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (46, 1, 1, 'Jeso tia antska ankizy marobe Koa mifalia, matokia, Minoa sy maneke'),
    (46, 1, 2, 'Koa mifalia, matokia, Minoa sy maneke'),
    (46, 1, 3, 'Ho tsara orina ny finoantska'),
    (46, 1, 4, 'Fa Jeso miambina sy mamonjy antsika'),
    (46, 2, 1, 'Jeso tia ireo Ray sy Reny marobe'),
    (46, 2, 2, 'Koa mifalia, Matokia ry Dada sy Neny'),
    (46, 2, 3, 'Handray ny teniny izao isika izao'),
    (46, 2, 4, 'Hiara dia aminy izaho sy ianao');

-- ---- 047 · FA NAHOANA IANAO...
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (47, 'FA NAHOANA IANAO...', 'lyrics47.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (47, 1, 'verse'), (47, 2, 'verse'), (47, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (47, 1, 1, 'Fa nahoana ianao'),
    (47, 1, 2, 'Mitomany toy izao'),
    (47, 1, 3, 'Mba lazao hoe iza moa?'),
    (47, 1, 4, 'Iza no tadiavinao?'),
    (47, 1, 5, 'Sao dia azoko atao'),
    (47, 1, 6, 'Ny mba manolo-tsaina anao'),
    (47, 1, 7, 'Iza no tadiavinao?'),
    (47, 1, 8, 'Maria o!Iza re lazao!'),
    (47, 2, 1, 'Jeso no tadiaviko'),
    (47, 2, 2, 'Nefa dia tsy hitako'),
    (47, 2, 3, 'Lazao ahy raha ianao'),
    (47, 2, 4, 'No nangalatra azy tao'),
    (47, 2, 5, 'Teto no nitoerany'),
    (47, 2, 6, 'Nefa jereo fa foana ity'),
    (47, 2, 7, 'Aiza no alehako'),
    (47, 2, 8, 'Fa very ny Tompoko!'),
    (47, 3, 1, 'Maria o!Mangina re'),
    (47, 3, 2, 'Jereo sy henoy ange'),
    (47, 3, 3, '''Zaho no Jeso Tomponao'),
    (47, 3, 4, 'Velona hamonjy anao'),
    (47, 3, 5, 'Resiko ny fasana'),
    (47, 3, 6, 'Ny tany tsy nahahazona Ahy'),
    (47, 3, 7, 'Ndeha lazao ny namanao'),
    (47, 3, 8, 'Zao zava-dehibe izao');

-- ---- 048 · TSY MISY NAMANA TSARA KOKOA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (48, 'TSY MISY NAMANA TSARA KOKOA', 'lyrics48.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (48, 1, 'verse'), (48, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (48, 1, 1, 'Tsy misy namana tsara kokoa'),
    (48, 1, 2, 'Noho i Jeso sakaizako'),
    (48, 1, 3, 'Tsy misy havana mahafatra-po'),
    (48, 1, 4, 'Noho i Jeso zokiko'),
    (48, 1, 5, 'Na ao an-trano aho na milalao,'),
    (48, 1, 6, 'Na falifaly ahpo na mitalaho'),
    (48, 1, 7, 'Jeso manampy fa tsy mandao'),
    (48, 1, 8, 'Raiso Izy ho namanao'),
    (48, 2, 1, 'Be ftiavana, be indra-fo'),
    (48, 2, 2, 'Jesosy no Mpamonjiko'),
    (48, 2, 3, 'Izy no nalotra ny rany soa'),
    (48, 2, 4, 'Ho anao sy ho ahy koa'),
    (48, 2, 5, 'Omeko mba hanjakany ny fo.'),
    (48, 2, 6, 'Atolotro Azy ny talentako'),
    (48, 2, 7, 'Izay ananako foiko avokoa'),
    (48, 2, 8, 'Mba hanjakan''i Jeso.');

-- ---- 049 · JESO NO TSY MANDAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (49, 'JESO NO TSY MANDAO', 'lyrics49.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (49, 1, 'verse'), (49, 2, 'verse'), (49, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (49, 1, 1, 'Jeso no tsy mandao , no tsy mandao , no tsy mandao'),
    (49, 1, 2, 'Jeso no tsy mandao , tsy mandao'),
    (49, 2, 1, 'Jeso manafaka ,manafaka ,manafaka'),
    (49, 2, 2, 'Jeso manafaka heloka'),
    (49, 3, 1, 'Jeso handray anay , handray anay , handray anay'),
    (49, 3, 2, 'Jeso handray anay rahatrizay');

-- ---- 050 · LA LA LA LA LA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (50, 'LA LA LA LA LA', 'lyrics50.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (50, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (50, 1, 1, 'Lala , lala , la hihira aho (hira ) (Eny te hihira aho)'),
    (50, 1, 2, '(hira )'),
    (50, 1, 3, '(Eny te hihira aho)'),
    (50, 1, 4, 'Lala ,lala , la ho an''i Jeso'),
    (50, 1, 5, 'Ho an''i Jeso ny hirako'),
    (50, 1, 6, '(hirako)'),
    (50, 1, 7, '(Eny ho an''i jeso no.hirako)');

-- ---- 051 · MOA HENONAO JESO MANDONA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (51, 'MOA HENONAO JESO MANDONA', 'lyrics51.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (51, 1, 'verse'), (51, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (51, 1, 1, 'Moa henonao jeso mandona Te hiditr''ao an-tranonao?'),
    (51, 1, 2, 'Vohay ka ampandrosoy izy , sakaiza, aza lavinao (Nahoana?)'),
    (51, 1, 3, 'Jeso kristy no fanzavana'),
    (51, 1, 4, 'Ny aizina ao am-po'),
    (51, 1, 5, 'Dia hanenika anao ny mazava'),
    (51, 1, 6, 'Hasambatra anao'),
    (51, 2, 1, 'Moa fantatrao jeso maniry ny honina ao am-ponao ao?'),
    (51, 2, 2, 'Eny roahiny lay ratsy raha izy no mitoetra ao (zany tokoa)'),
    (51, 2, 3, 'Jeso kristy no fanzavana'),
    (51, 2, 4, 'Ny aizina ao am-po'),
    (51, 2, 5, 'Dia hanenika anao ny mazava'),
    (51, 2, 6, 'Hasambatra anao');

-- ---- 052 · REHEFA MIDITRA AO AM-PO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (52, 'REHEFA MIDITRA AO AM-PO', 'lyrics52.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (52, 1, 'verse'), (52, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (52, 1, 1, 'Rehefa miditra ao am-po jeso'),
    (52, 1, 2, 'Dia ho tompon''ny fiainana'),
    (52, 1, 3, 'Izy no hanjaka ao mandrakizay'),
    (52, 1, 4, 'Ny fanahiny no hampandre sy anao'),
    (52, 1, 5, 'Ka raha tonga ny devoly'),
    (52, 1, 6, 'Mba hamitaka anao'),
    (52, 1, 7, 'Hanankery ianao hamaly hoe :'),
    (52, 1, 8, '"Zaho zanak''i jeso "'),
    (52, 2, 1, 'Ampidiro aoam-po jeso'),
    (52, 2, 2, 'Avelao izy hanjaka aho'),
    (52, 2, 3, 'Hosasany mba hadio re ny fo'),
    (52, 2, 4, 'Ho masina , ho mendrika azy koa'),
    (52, 2, 5, 'Ka raha tonga ny devoly'),
    (52, 2, 6, 'Dia sahy milaza hoe :'),
    (52, 2, 7, 'Tsia , tsia tsy anaiky anao aho'),
    (52, 2, 8, 'Fa mpandoto fo ianao');

-- ---- 053 · TIAKO NY EO AKAIKINAO , JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (53, 'TIAKO NY EO AKAIKINAO , JESO', 'lyrics53.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (53, 1, 'verse'), (53, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (53, 1, 1, 'Tiako ny eo ankaikinao Jeso'),
    (53, 1, 2, 'Faniriako ny ho tantananao,'),
    (53, 1, 3, 'Ka ny tanako fihino aza avela'),
    (53, 1, 4, 'Ka anjakao re ry Tompo'),
    (53, 2, 1, 'Miaraka mandeha aminao aho Jeso'),
    (53, 2, 2, 'Fahasambarana sy fitsaharana'),
    (53, 2, 3, 'No atolotrao ahy tsy misy intsony mam-panahy'),
    (53, 2, 4, 'Ambarako tsy afeniko fa aminao no misy ny soa');

-- ---- 054 · AO AM- PON'I JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (54, 'AO AM- PON''I JESO', 'lyrics54.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (54, 1, 'verse'), (54, 2, 'verse'), (54, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (54, 1, 1, 'Ao am- pon''i Jeso ny fitiavana'),
    (54, 1, 2, 'Ampy ho zaraina ho ahy sy ianao'),
    (54, 1, 3, 'Koa nahoana moa ianao no misento toizao'),
    (54, 1, 4, 'Aza manirery fa Jeso dia tianao'),
    (54, 2, 1, 'Ao amin''i Jeso ny fiadanana'),
    (54, 2, 2, 'Omeny ho anao sy hoay koa'),
    (54, 2, 3, 'Ka nahoana moa ianao no misalasala izao'),
    (54, 2, 4, 'Mba handray izany ho anao koa'),
    (54, 3, 1, 'Eo amin''i Jeso azo antoka'),
    (54, 3, 2, 'Ny fanatenana sy fandresena'),
    (54, 3, 3, 'Koa nahoana moa ianao no dia kivy toizao'),
    (54, 3, 4, 'Mitsangana ianao fa homeny hery vao');

-- ---- 055 · 'ZAHO ANIE RY JESOSY TIA ...
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (55, '''ZAHO ANIE RY JESOSY TIA ...', 'lyrics55.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (55, 1, 'verse'), (55, 2, 'refrain'), (55, 3, 'verse'), (55, 4, 'refrain'), (55, 5, 'verse'), (55, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (55, 1, 1, 'Zaho anie ry Jesosy tia'),
    (55, 1, 2, 'Te hanaraka anao'),
    (55, 1, 3, 'E! Maniry hiaradia'),
    (55, 1, 4, 'Aminao hatrizao'),
    (55, 1, 5, 'Ho eo anilanao tokoa'),
    (55, 1, 6, 'Eo no hany maha soa'),
    (55, 2, 1, 'Miraka mandeha , na aiza na aiza aleha'),
    (55, 2, 2, 'No atolotro Anao'),
    (55, 2, 3, 'Tsy hisaraka aminao Jeso'),
    (55, 2, 4, 'Tsy hisaraka aminao Jeso'),
    (55, 2, 5, 'Eny hatrety ary ho doria , ao an-tany vaovao'),
    (55, 3, 1, 'Zaho anie ry Jesosy tia'),
    (55, 3, 2, 'Te hanompo anao tokoa'),
    (55, 3, 3, 'Te hanao izay sitrakao'),
    (55, 3, 4, 'Hankatoa anao eram-po'),
    (55, 3, 5, 'Nefa kely ny hery re'),
    (55, 3, 6, 'Koa toahano , hatanjaho'),
    (55, 4, 1, 'Miraka mandeha , na aiza na aiza aleha'),
    (55, 4, 2, 'No atolotro Anao'),
    (55, 4, 3, 'Tsy hisaraka aminao Jeso'),
    (55, 4, 4, 'Tsy hisaraka aminao Jeso'),
    (55, 4, 5, 'Eny hatrety ary ho doria , ao an-tany vaovao'),
    (55, 5, 1, 'Zaho anie ry jesosy tia'),
    (55, 5, 2, 'Te hanaraka anao'),
    (55, 5, 3, 'Miramirana faly koa'),
    (55, 5, 4, 'N''inon''inona atao'),
    (55, 5, 5, 'Koa ampio aho re izao'),
    (55, 5, 6, 'Raiso re ka aza lavinao'),
    (55, 6, 1, 'Miraka mandeha , na aiza na aiza aleha'),
    (55, 6, 2, 'No atolotro Anao'),
    (55, 6, 3, 'Tsy hisaraka aminao Jeso'),
    (55, 6, 4, 'Tsy hisaraka aminao Jeso'),
    (55, 6, 5, 'Eny hatrety ary ho doria , ao an-tany vaovao');

-- ---- 056 · MANOMPOTOMPO SAMPY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (56, 'MANOMPOTOMPO SAMPY', 'lyrics56.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (56, 1, 'verse'), (56, 2, 'verse'), (56, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (56, 1, 1, 'Manompotompo sampy ka mitaraina'),
    (56, 1, 2, 'Zaza mahantra mila mpanampy sy tohanaina koa'),
    (56, 1, 3, 'Ianao Jeso no zoky miantra ny zaza'),
    (56, 1, 4, 'Ary koa mahavonjy ny zaza rehetra'),
    (56, 2, 1, 'Ny andalam- pandrosoana omeo finoana'),
    (56, 2, 2, 'Ny rafimpiainana tena ambany no ivelomany'),
    (56, 2, 3, 'Ianao Jeso no zoky miantra ny zaza'),
    (56, 2, 4, 'Ary koa mahavonjy ny zaza rehetra'),
    (56, 3, 1, 'Iza no mba hitory ny teny fiainana'),
    (56, 3, 2, 'Amin''ny zaza zay tena ory sy mahonena e!'),
    (56, 3, 3, 'Ianao Jeso no zoky miantra ny zaza'),
    (56, 3, 4, 'Ary koa mahavonjy ny zaza rehetra');

-- ---- 057 · JESOSY O ,HARIVA NY ANDRO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (57, 'JESOSY O ,HARIVA NY ANDRO', 'lyrics57.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (57, 1, 'verse'), (57, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (57, 1, 1, 'Jesosy ô, hariva ny andro'),
    (57, 1, 2, 'Efa ho dify izao ny masoandro'),
    (57, 1, 3, 'Mitoera aminay'),
    (57, 1, 4, 'Matahotr''izahay'),
    (57, 1, 5, 'Hiaritory foana izahay'),
    (57, 1, 6, 'Raha tsy ianao no miambina anay'),
    (57, 1, 7, 'Jesosy ô, meteza hitoetra'),
    (57, 1, 8, 'Ety an-dasinay'),
    (57, 2, 1, 'Jesosy ô, ianao no mazava'),
    (57, 2, 2, 'Ny tahotray hisinda , ho rava'),
    (57, 2, 3, 'Hiposaka aminay'),
    (57, 2, 4, 'Ho sambatra izahay'),
    (57, 2, 5, 'Ny tsy finoana esory aminay'),
    (57, 2, 6, 'O! Misehoa mba ho tokinay'),
    (57, 2, 7, 'Jesosy ô, ianao no antenaina'),
    (57, 2, 8, 'Ianao no aronay');

-- ---- 058 · RAHA MIHIRATRA NY ANDRONAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (58, 'RAHA MIHIRATRA NY ANDRONAO', 'lyrics58.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (58, 1, 'verse'), (58, 2, 'verse'), (58, 3, 'verse'), (58, 4, 'verse'), (58, 5, 'verse'), (58, 6, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (58, 1, 1, 'Raha mihiratra ny andronao , o! Jereo Jeso'),
    (58, 1, 2, 'Fa izy eo anilanao na koa toa maloka ny andronao'),
    (58, 1, 3, 'Rahasem- bandrahona , o! Jereo Jeso'),
    (58, 2, 1, 'Mozika'),
    (58, 2, 2, 'Mozika'),
    (58, 2, 3, 'Mozika'),
    (58, 3, 1, 'Sambatra izahay manana anao , sambatr''izahay'),
    (58, 3, 2, 'Raha eo ankaikinao ho ampoky ny soa ny'),
    (58, 3, 3, 'Fiainanay sambatra izahay manana anao'),
    (58, 4, 1, 'La! La! La!'),
    (58, 4, 2, 'La! La! La!'),
    (58, 4, 3, 'La! La! La!'),
    (58, 5, 1, 'Na milalao , matory , na man- deha o jereo Jeso'),
    (58, 5, 2, 'Fa izy eo anilanao na mitomany malahelo koa'),
    (58, 5, 3, 'Na koa faly ianao o! Jereo Jeso'),
    (58, 6, 1, 'Mozika');

-- ---- 059 · TAMIN'NY ALINA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (59, 'TAMIN''NY ALINA', 'lyrics59.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (59, 1, 'verse'), (59, 2, 'refrain'), (59, 3, 'verse'), (59, 4, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (59, 1, 1, 'Tamin''ny alina teny antsaha nisy hazavana be'),
    (59, 1, 2, 'Zay nameno ny habakabaka , hazavana vetivety teo'),
    (59, 1, 3, 'Ka raikitahotr''ireo mpiandry ondry fahizay'),
    (59, 1, 4, 'Fanahin''anjelin''ny lanitra nihira teo'),
    (59, 2, 1, 'Ny voninahitra ho any amin''ny avo indrindra'),
    (59, 2, 2, 'Ny voninahitra ho any amin''ny avo indrindra'),
    (59, 2, 3, 'Ary fiadanana ho ety'),
    (59, 2, 4, 'Amin''ny hankasitrahana'),
    (59, 3, 1, 'Mety ho alina koa rehefa kelikely eo'),
    (59, 3, 2, 'No.hiverina ety jesosy ireo anjeliny maro be'),
    (59, 3, 3, 'Ho raikitahotr''indray angamba izao tontolo izao'),
    (59, 3, 4, 'F''izahay ankizy ho lanitra nihira teo'),
    (59, 4, 1, 'Ny voninahitra ho any amin''ny avo indrindra'),
    (59, 4, 2, 'Ny voninahitra ho any amin''ny avo indrindra'),
    (59, 4, 3, 'Ary fiadanana ho ety'),
    (59, 4, 4, 'Amin''ny hankasitrahana');

-- ---- 060 · HO AVY JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (60, 'HO AVY JESO', 'lyrics60.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (60, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (60, 1, 1, 'Ho avy jeso , ho avy jeso'),
    (60, 1, 2, 'Te hahit''azy aho'),
    (60, 1, 3, 'Ho faly aho, ho faly aho'),
    (60, 1, 4, 'Hahitan''i jesosy');

-- ---- 061 · AVY INDRAY KRISTY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (61, 'AVY INDRAY KRISTY', 'lyrics61.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (61, 1, 'verse'), (61, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (61, 1, 1, 'Avy indray kristia avy indray Kirsty'),
    (61, 1, 2, 'Fifalimbe ho an''izay niomana hitsena azy'),
    (61, 1, 3, 'Fifaliambe ho an''izay niomana mba hitsena azy'),
    (61, 2, 1, 'Aoka hovonona , aoka hovonona mba'),
    (61, 2, 2, 'Handraisan- tsika fifaliam- be andanitra mba'),
    (61, 2, 3, 'Andraisan- tsika fifaliam- be any andanitra');

-- ---- 062 · DO - RE - MI
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (62, 'DO - RE - MI', 'lyrics62.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (62, 1, 'verse'), (62, 2, 'refrain'), (62, 3, 'verse'), (62, 4, 'refrain'), (62, 5, 'verse'), (62, 6, 'refrain'), (62, 7, 'verse'), (62, 8, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (62, 1, 1, 'Do re mi , njay kristy'),
    (62, 1, 2, 'Mi fa so , njay jeso'),
    (62, 1, 3, 'Fa mi re , zay mandre'),
    (62, 1, 4, 'Do so do , ndao andao'),
    (62, 2, 1, 'Andao andao andao rankizy o ,'),
    (62, 2, 2, '(Andao) ''ndao hirao ny do re mi fa so'),
    (62, 2, 3, '(Andao) ''ndao hitsena an''i jeso'),
    (62, 2, 4, 'Do re mi fa so la so fa mi re do'),
    (62, 3, 1, 'Do re mi , malakia'),
    (62, 3, 2, 'Mi fa so , hoavy izao'),
    (62, 3, 3, 'Fa mi re , ny alim-be'),
    (62, 3, 4, 'Do so do , ndao andao'),
    (62, 4, 1, 'Andao andao andao rankizy o ,'),
    (62, 4, 2, '(Andao) ''ndao hirao ny do re mi fa so'),
    (62, 4, 3, '(Andao) ''ndao hitsena an''i jeso'),
    (62, 4, 4, 'Do re mi fa so la so fa mi re do'),
    (62, 5, 1, 'Do re mi , matokia'),
    (62, 5, 2, 'Mi fa so , ka hirao'),
    (62, 5, 3, 'Fa mi re , mafy hoe'),
    (62, 5, 4, 'Do so do , ndao andao'),
    (62, 6, 1, 'Andao andao andao rankizy o ,'),
    (62, 6, 2, '(Andao) ''ndao hirao ny do re mi fa so'),
    (62, 6, 3, '(Andao) ''ndao hitsena an''i jeso'),
    (62, 6, 4, 'Do re mi fa so la so fa mi re do'),
    (62, 7, 1, 'Do re mi , mifalia'),
    (62, 7, 2, 'Mi fa so , ianao'),
    (62, 7, 3, 'Fa mi re , fa ho re'),
    (62, 7, 4, 'Do so do , ny feo nao'),
    (62, 8, 1, 'Andao andao andao rankizy o ,'),
    (62, 8, 2, '(Andao) ''ndao hirao ny do re mi fa so'),
    (62, 8, 3, '(Andao) ''ndao hitsena an''i jeso'),
    (62, 8, 4, 'Do re mi fa so la so fa mi re do');

-- ---- 063 · JESO MIANTSO ANTSIKA MBA HIOMANA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (63, 'JESO MIANTSO ANTSIKA MBA HIOMANA', 'lyrics63.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (63, 1, 'verse'), (63, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (63, 1, 1, 'Jeso miantso antsika mba hiomana'),
    (63, 1, 2, 'Hiaraka Aminy any an-danitra'),
    (63, 1, 3, 'Iriny ho voavonjy isika rehetra'),
    (63, 1, 4, 'Hiaraka hitoetra Aminy'),
    (63, 2, 1, 'Jeso miantso antsika hiova marina'),
    (63, 2, 2, 'Handresy ny fahalemena rehetra'),
    (63, 2, 3, 'Aoka hibanjina an''Azy ampinoana'),
    (63, 2, 4, 'Hiankina Aminy tanteraka');

-- ---- 064 · INDRAY ANDRO ANY ITY 'ZAHO ITY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (64, 'INDRAY ANDRO ANY ITY ''ZAHO ITY', 'lyrics64.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (64, 1, 'verse'), (64, 2, 'verse'), (64, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (64, 1, 1, 'Indray andro any ity ''zaho ity'),
    (64, 1, 2, 'Dia hiseho eo amin''i kristy'),
    (64, 1, 3, 'Raha voasoratra any ny anarako re ,'),
    (64, 1, 4, 'Ho vohany ny lanitra'),
    (64, 1, 5, 'Raha voasoratra any ny anarako re ,'),
    (64, 1, 6, 'Ho vohany ny lanitra'),
    (64, 2, 1, 'Tsy maintsy hiseho eo koa ianao'),
    (64, 2, 2, 'Nefa raha jeso no namanao'),
    (64, 2, 3, 'Ka voasoratra any ny anaranao'),
    (64, 2, 4, 'Ho vohany ny lanitra'),
    (64, 2, 5, 'Raha voasoratra any ny anaranao'),
    (64, 2, 6, 'Ho vohany ny lanitra'),
    (64, 3, 1, 'Tompo, raiso ho anao izahay'),
    (64, 3, 2, 'O! ovay mba ho zanakao indray'),
    (64, 3, 3, 'Ho voasoratra ao anaty boky'),
    (64, 3, 4, 'Ny anaranay rehetra anie'),
    (64, 3, 5, 'Ho voasoratra ao anaty boky'),
    (64, 3, 6, 'Ny anaranay rehetra anie');

-- ---- 065 · IZA NO SAKAIZA MAHAFATRAPO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (65, 'IZA NO SAKAIZA MAHAFATRAPO', 'lyrics65.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (65, 1, 'verse'), (65, 2, 'refrain'), (65, 3, 'verse'), (65, 4, 'refrain'), (65, 5, 'verse'), (65, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (65, 1, 1, 'Iza no sakaiza mahafatrapo?'),
    (65, 1, 2, 'Jesosy no anarany'),
    (65, 1, 3, 'Tsara fanahy be indrafo?'),
    (65, 1, 4, 'Jesosy no anarany'),
    (65, 2, 1, 'Na iza no mifandray aminao'),
    (65, 2, 2, 'Mba ilazao izao hafatra izao'),
    (65, 2, 3, 'Raiso Jesosy mba ho namanao'),
    (65, 2, 4, 'Dia ho voavonjy ianao'),
    (65, 3, 1, 'Iza no afaka hammonjy koa,'),
    (65, 3, 2, 'Raha sendra ny zava-manjo?'),
    (65, 3, 3, 'Tsy misy namana tsara kokoa'),
    (65, 3, 4, 'Mioatra noho i Jeso'),
    (65, 4, 1, 'Na iza no mifandray aminao'),
    (65, 4, 2, 'Mba ilazao izao hafatra izao'),
    (65, 4, 3, 'Raiso Jesosy mba ho namanao'),
    (65, 4, 4, 'Dia ho voavonjy ianao'),
    (65, 5, 1, 'Avo tokoa ny fitiavany'),
    (65, 5, 2, 'Ankalazao ary hirao'),
    (65, 5, 3, 'Indro atsotrany ny tànany'),
    (65, 5, 4, 'Ho ahy sy ho anao'),
    (65, 6, 1, 'Na iza no mifandray aminao'),
    (65, 6, 2, 'Mba ilazao izao hafatra izao'),
    (65, 6, 3, 'Raiso Jesosy mba ho namanao'),
    (65, 6, 4, 'Dia ho voavonjy ianao');

-- ---- 066 · AVIA JESOSY TOMPO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (66, 'AVIA JESOSY TOMPO', 'lyrics66.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (66, 1, 'verse'), (66, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (66, 1, 1, 'Avia Jesosy Tompo'),
    (66, 1, 2, 'Ato am-poko Ianao'),
    (66, 1, 3, 'Manjakà,monena ao'),
    (66, 1, 4, 'O!Ry Mpamonjiko'),
    (66, 2, 1, 'Ampidino ao am-poko'),
    (66, 2, 2, 'Ny fitiavanao'),
    (66, 2, 3, 'Hanavao ny toetrako'),
    (66, 2, 4, 'Ho tena zandrinao');

-- ---- 067 · JESO NO NANAO AHY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (67, 'JESO NO NANAO AHY', 'lyrics67.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (67, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (67, 1, 1, 'Jeso no nanao ahy'),
    (67, 1, 2, 'Tanteraka tena tsara'),
    (67, 1, 3, 'Jeso no nanao ahy'),
    (67, 1, 4, 'Fa tiany aho');

-- ---- 068 · KANTO INDRINDRA NY ANARANY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (68, 'KANTO INDRINDRA NY ANARANY', 'lyrics68.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (68, 1, 'verse'), (68, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (68, 1, 1, 'Kanto indrindra,kanto indrindra'),
    (68, 1, 2, 'Ny anaran-tsoan''i Tompo Jeso'),
    (68, 1, 3, 'Mpanjaka lehibe be voninahitra'),
    (68, 1, 4, 'Kanto indrindra Tompo Jeso'),
    (68, 1, 5, 'Miaro ahy sy mikarakara tokoa'),
    (68, 1, 6, 'Ny fianako Izy'),
    (68, 1, 7, 'Tiavo Izy re ka miankohofa'),
    (68, 1, 8, 'Fa kanto indrindra ny fitiavany'),
    (68, 2, 1, 'Kanto indrindra,kanto indrindra'),
    (68, 2, 2, 'Ny anaran-tsoan''i Tompo Jeso'),
    (68, 2, 3, 'Fa izy no nanao izao rehetra izao'),
    (68, 2, 4, 'Kanto indrindra ny anarany'),
    (68, 2, 5, 'Mpiandry lehibe vatolampy mandrakiza&y'),
    (68, 2, 6, 'Izy no ilay Tsitoha'),
    (68, 2, 7, 'Tiavo Izy re ka miankohofa'),
    (68, 2, 8, 'Fa kanto indrindra ny fitiavany');

-- ---- 069 · RAHA MITOETRA ATO ANATIKO NY FANAHY MASINA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (69, 'RAHA MITOETRA ATO ANATIKO NY FANAHY MASINA', 'lyrics69.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (69, 1, 'verse'), (69, 2, 'verse'), (69, 3, 'verse'), (69, 4, 'verse'), (69, 5, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (69, 1, 1, 'Raha mitoetra ato anatiko ny fanahy masina'),
    (69, 1, 2, 'Raha mitoetra ato anatiko ny fanahy masina'),
    (69, 1, 3, 'Mihira aho,mihira aho'),
    (69, 1, 4, 'Mihira aho tahaka an''i Davida'),
    (69, 1, 5, 'Mihira aho,mihira aho'),
    (69, 1, 6, 'Tahaka an''i Davida'),
    (69, 2, 1, 'Raha mitoetra ato anatiko ny fanahy masina'),
    (69, 2, 2, 'Raha mitoetra ato anatiko ny fanahy masina'),
    (69, 2, 3, 'Mandresy aho,mandresy aho'),
    (69, 2, 4, 'Mihira aho tahaka an''i Samsona'),
    (69, 2, 5, 'Mandresy aho,mandresy aho'),
    (69, 2, 6, 'Tahaka an''i Samsona'),
    (69, 3, 1, 'Raha mitoetra ato anatiko ny fanahy masina'),
    (69, 3, 2, 'Raha mitoetra ato anatiko ny fanahy masina'),
    (69, 3, 3, 'Mihaino aho,mihaino aho'),
    (69, 3, 4, 'Mihira aho tahaka an''i Samoela'),
    (69, 3, 5, 'Mihaino aho,mihaino aho'),
    (69, 3, 6, 'Tahaka an''i Samoela'),
    (69, 4, 1, 'Raha mitoetra ato anatiko ny fanahy masina'),
    (69, 4, 2, 'Raha mitoetra ato anatiko ny fanahy masina'),
    (69, 4, 3, 'Mivavaka aho,mivavaka aho'),
    (69, 4, 4, 'Mihira aho tahaka an''i Daniela'),
    (69, 4, 5, 'Mivavaka aho,mivavaka aho'),
    (69, 4, 6, 'Tahaka an''i Daniela'),
    (69, 5, 1, 'Raha mitoetra ato anatiko ny fanahy masina'),
    (69, 5, 2, 'Raha mitoetra ato anatiko ny fanahy masina'),
    (69, 5, 3, 'Mitia aho,mitia aho'),
    (69, 5, 4, 'Mihira aho tahaka an''i Jeso'),
    (69, 5, 5, 'Mitia aho,mitia aho'),
    (69, 5, 6, 'Tahaka an''i Jeso');

-- ---- 070 · ZAZA KELY IZAHAY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (70, 'ZAZA KELY IZAHAY', 'lyrics70.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (70, 1, 'verse'), (70, 2, 'refrain'), (70, 3, 'verse'), (70, 4, 'refrain'), (70, 5, 'verse'), (70, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (70, 1, 1, 'Zaza kely izahay,'),
    (70, 1, 2, 'Mbola tsy mahay,'),
    (70, 1, 3, 'Mialona alona ao am-po,'),
    (70, 1, 4, 'Mifaneso koa,'),
    (70, 1, 5, 'Fa ny hany fantatray'),
    (70, 1, 6, 'Dia ny mifandray'),
    (70, 1, 7, 'Mifandray am-po sy mifanisy soa'),
    (70, 2, 1, 'Raiso ho Anao ry, ry Tompo tia ô,'),
    (70, 2, 2, 'Raiso ho Anao izao vavaka izao'),
    (70, 2, 3, 'Thirizo ho doria,'),
    (70, 2, 4, 'Tsy hiova sanatria'),
    (70, 2, 5, 'Ny fitiavanay mba ho Anao ry Ray'),
    (70, 3, 1, 'Ny fijery sy ny feo'),
    (70, 3, 2, 'Dia mampseho'),
    (70, 3, 3, 'Ny fahadiovam-po'),
    (70, 3, 4, 'Ka ny ady indrandray,'),
    (70, 3, 5, 'Sy fanahy koa'),
    (70, 3, 6, 'Ifanaovanay'),
    (70, 3, 7, 'Dia mandalo sy miserana tokoa'),
    (70, 4, 1, 'Raiso ho Anao ry, ry Tompo tia ô,'),
    (70, 4, 2, 'Raiso ho Anao izao vavaka izao'),
    (70, 4, 3, 'Thirizo ho doria,'),
    (70, 4, 4, 'Tsy hiova sanatria'),
    (70, 4, 5, 'Ny fitiavanay mba ho Anao ry Ray'),
    (70, 5, 1, 'O, rankizy o, avia'),
    (70, 5, 2, 'Mba hifankatia'),
    (70, 5, 3, 'Fa omen''i Jeso tia'),
    (70, 5, 4, 'Ho anao doria'),
    (70, 5, 5, 'Iry lapasoa iry'),
    (70, 5, 6, 'Ry ankoatra iry'),
    (70, 5, 7, 'Zay natokana ho anao doria, doria.'),
    (70, 6, 1, 'Raiso ho Anao ry, ry Tompo tia ô,'),
    (70, 6, 2, 'Raiso ho Anao izao vavaka izao'),
    (70, 6, 3, 'Thirizo ho doria,'),
    (70, 6, 4, 'Tsy hiova sanatria'),
    (70, 6, 5, 'Ny fitiavanay mba ho Anao ry Ray');

-- ---- 071 · NY ANKIZY REHEFA SAMBATRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (71, 'NY ANKIZY REHEFA SAMBATRA', 'lyrics71.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (71, 1, 'verse'), (71, 2, 'verse'), (71, 3, 'verse'), (71, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (71, 1, 1, 'Ny ankizy rehefa sambatra'),
    (71, 1, 2, 'Mihira lalandava izao'),
    (71, 1, 3, 'Toy izany no nanaovan''Andriamanitra azy'),
    (71, 2, 1, 'Ny alika kely manao hoe:'),
    (71, 2, 2, 'O!o!o!o!o!o!'),
    (71, 2, 3, 'Toy izany no nanaovan''Andriamanitra azy'),
    (71, 3, 1, 'Ny saka kely manao hoe:'),
    (71, 3, 2, 'Miao!miao!miao!miao!'),
    (71, 3, 3, 'Toy izany no nanaovan''Andriamanitra azy'),
    (71, 4, 1, 'Ny ganagana manao hoe:'),
    (71, 4, 2, 'Ga!ga!ga!ga!ga!ga!'),
    (71, 4, 3, 'Toy izany no nanaovan''Andriamanitra azy');

-- ---- 072 · AVIA FAINGANA RE RANKIZY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (72, 'AVIA FAINGANA RE RANKIZY', 'lyrics72.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (72, 1, 'verse'), (72, 2, 'verse'), (72, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (72, 1, 1, 'Avia faingana re rankizy,'),
    (72, 1, 2, 'Miarena fa maraina ny andro.'),
    (72, 1, 3, 'Samia mavitrika daholo'),
    (72, 1, 4, 'Ndao ary hitsambikimbikina e!'),
    (72, 1, 5, 'Hihirahira isika rehetra'),
    (72, 1, 6, 'Amin''izao maraina izao'),
    (72, 1, 7, 'Hihirahira isika rehetra'),
    (72, 1, 8, 'Ho ren''izao tontolo izao'),
    (72, 2, 1, 'Avia faingana re rankizy,'),
    (72, 2, 2, 'Voamaina ireo sakafo'),
    (72, 2, 3, 'Andao vorio ny mpianakavy'),
    (72, 2, 4, 'Lazao hoe:mazotoa homana'),
    (72, 2, 5, 'Misaotra anao zahay ry Ray'),
    (72, 2, 6, 'Noho izao sakafo atoandro izao'),
    (72, 2, 7, 'Ankasitrahanay tokoa'),
    (72, 2, 8, 'Misaotra fa sakafo soa'),
    (72, 3, 1, 'Avia faingana re rankizy,'),
    (72, 3, 2, 'Indro efa tonga ny hariva'),
    (72, 3, 3, 'Raiso,diniho ny baiboly'),
    (72, 3, 4, 'Isika koa hahita tory'),
    (72, 3, 5, 'Hatory izahay Jeso'),
    (72, 3, 6, 'Ka avy mba hisaotra Anao'),
    (72, 3, 7, 'Noho ny fitahiana'),
    (72, 3, 8, 'Sy fiarovana ataonao');

-- ---- 073 · ZAZA HENDRY IZAHAY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (73, 'ZAZA HENDRY IZAHAY', 'lyrics73.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (73, 1, 'verse'), (73, 2, 'verse'), (73, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (73, 1, 1, 'Zaza hendry izahay'),
    (73, 1, 2, 'Tsy mitabataba'),
    (73, 1, 3, 'Ato am-piangonana'),
    (73, 1, 4, 'Dia mangina tsara'),
    (73, 2, 1, 'Jeso dia mijery anay'),
    (73, 2, 2, 'Sady falifaly'),
    (73, 2, 3, 'Izy dia maniry anay'),
    (73, 2, 4, 'Mba ho zaza hendry'),
    (73, 3, 1, 'Ny mpampianatra tianay'),
    (73, 3, 2, 'Ka henoinay tsara'),
    (73, 3, 3, 'Dia mipetraka izahay'),
    (73, 3, 4, 'Tsy mitabataba');

-- ---- 074 · TIAKO SATRIA...
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (74, 'TIAKO SATRIA...', 'lyrics74.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (74, 1, 'verse'), (74, 2, 'verse'), (74, 3, 'verse'), (74, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (74, 1, 1, 'Tiako ny Reniko;tiako,tiako satria...'),
    (74, 1, 2, 'Satria ny tompo tia ahy sy ny Reniko ko'),
    (74, 1, 3, 'Jeso tia,tia ahy sy ny Reniko'),
    (74, 2, 1, 'Tiako ny Raiko;tiako,tiako satria...'),
    (74, 2, 2, 'Satria ny tompo tia ahy sy ny Reniko ko'),
    (74, 2, 3, 'Jeso tia,tia ahy sy ny Raiko'),
    (74, 3, 1, 'Tiako ny Zandriko;tiako,tiako satria...'),
    (74, 3, 2, 'Satria ny tompo tia ahy sy ny Zandriko ko'),
    (74, 3, 3, 'Jeso tia,tia ahy sy ny Zandriko'),
    (74, 4, 1, 'Tiako ny Zokiko;tiako,tiako satria...'),
    (74, 4, 2, 'Satria ny tompo tia ahy sy ny Zokiko ko'),
    (74, 4, 3, 'Jeso tia,tia ahy sy ny Zokiko');

-- ---- 075 · NITONDRA NY ZAZA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (75, 'NITONDRA NY ZAZA', 'lyrics75.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (75, 1, 'verse'), (75, 2, 'verse'), (75, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (75, 1, 1, 'Nitondra ny zaza ny Reny tao salema'),
    (75, 1, 2, 'Mba ho tahin''i Jeso'),
    (75, 1, 3, 'Kanefa voalaza fa tsy mba nekena'),
    (75, 1, 4, 'Mba ho rasn''i Jeso'),
    (75, 1, 5, 'Jeso niteny ireny zaza ireny'),
    (75, 1, 6, 'Ireny no tiako,ireny no tahiako'),
    (75, 1, 7, 'Izahay re,ry Neny mba ho ento eny'),
    (75, 1, 8, 'Ny ho tahaian''i Jeso'),
    (75, 2, 1, 'Nitondra ny zaza ny reny tao salema'),
    (75, 2, 2, 'Mba handovan''i Jeso'),
    (75, 2, 3, 'Ireo no sahaza fa ireny no tena'),
    (75, 2, 4, 'No tena zanak''Andriamanitra'),
    (75, 2, 5, 'Izay tsy miova tahaka ny zaza'),
    (75, 2, 6, 'Dia tsy mba handova na tsy mendrka aza'),
    (75, 2, 7, 'Izahay re ry neny mba ho ento makeny'),
    (75, 2, 8, 'Mba handova an''i Jeso'),
    (75, 3, 1, 'Nitondra ny zaza ny Reny tao salema'),
    (75, 3, 2, 'Hiaraka amin''ny Jeso'),
    (75, 3, 3, 'Fa na bitika aza tsy azo rarana'),
    (75, 3, 4, 'Haraka amin''ny Jeso'),
    (75, 3, 5, 'Na aiza,na aza,Jeso,no haleha'),
    (75, 3, 6, 'Na da sarotra aza,''zahay re mba handeha'),
    (75, 3, 7, 'zahay re ry neny mba ho ento makny'),
    (75, 3, 8, 'Hiaraka amn''ny Jeso');

-- ---- 076 · TSARA RE NY ANDRO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (76, 'TSARA RE NY ANDRO', 'lyrics76.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (76, 1, 'verse'), (76, 2, 'verse'), (76, 3, 'verse'), (76, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (76, 1, 1, 'Tsara re ny andro,'),
    (76, 1, 2, 'Sambatsambatra ery'),
    (76, 1, 3, 'Ny voronkely maniditsidina'),
    (76, 1, 4, 'Raha hariva ny andro'),
    (76, 1, 5, 'Dia tsy misy mania'),
    (76, 1, 6, 'Ndreny fa samy mamonjy fodiana'),
    (76, 2, 1, 'Sambatsambatra ery'),
    (76, 2, 2, 'Izy mianakavy'),
    (76, 2, 3, 'Mifankahita amin''ny zanany indray'),
    (76, 2, 4, 'Efa alina izao'),
    (76, 2, 5, 'Ao an-trano avy'),
    (76, 2, 6, 'Faly matory akain''ilay Ray'),
    (76, 3, 1, 'Vao maraina mifoha'),
    (76, 3, 2, 'Fa handeha indray,'),
    (76, 3, 3, 'Raha vao miposaka ny masoandro.'),
    (76, 3, 4, 'Ilay lahy no aloha'),
    (76, 3, 5, 'Izy moa no mahay'),
    (76, 3, 6, 'NY toeran-kaleha hihazana indray'),
    (76, 4, 1, 'Samba-tsambatra re'),
    (76, 4, 2, 'Ny voarnao ry Ray'),
    (76, 4, 3, 'Kolokoliona sy arovana koa'),
    (76, 4, 4, 'Fanomezana be'),
    (76, 4, 5, 'No atolotra anay'),
    (76, 4, 6, 'Ka saotra no asandratray,ry Jeso');

-- ---- 077 · IREO ZAZA MANERANTANY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (77, 'IREO ZAZA MANERANTANY', 'lyrics77.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (77, 1, 'verse'), (77, 2, 'verse'), (77, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (77, 1, 1, 'Ireo zaza maneran-tany'),
    (77, 1, 2, 'Mahatsiaro sambatra'),
    (77, 1, 3, 'Rehefa miposaka ny masoandro'),
    (77, 1, 4, 'Mitondra aina vaovao'),
    (77, 1, 5, 'Ny rivotra malefadefaka'),
    (77, 1, 6, 'Mitondra fifaliana,'),
    (77, 1, 7, 'Mamelombelona fanahy'),
    (77, 2, 1, 'Ireo zaza maneran-tany'),
    (77, 2, 2, 'Mahatsiaro sambatra'),
    (77, 2, 3, 'Rehefa mba milalao rano'),
    (77, 2, 4, 'Toy ireo trondro maro koa'),
    (77, 2, 5, 'Ny orana izay milatsaka'),
    (77, 2, 6, 'Mitondra fifaliana,'),
    (77, 2, 7, 'Mamelombelona fanahy'),
    (77, 3, 1, 'Ireo zaza maneran-tany'),
    (77, 3, 2, 'Mahatsiaro sambatra'),
    (77, 3, 3, 'Raha mahalala Ilay Mpahary'),
    (77, 3, 4, 'Sady Mpikarakara koa'),
    (77, 3, 5, 'Na sarotra, na mora ny dia,'),
    (77, 3, 6, 'Andriamanitra mitahy'),
    (77, 3, 7, 'Manampy sy mitantana');

-- ---- 078 · VONIKAZO SOA NO ATOLOTRO ANAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (78, 'VONIKAZO SOA NO ATOLOTRO ANAO', 'lyrics78.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (78, 1, 'verse'), (78, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (78, 1, 1, 'Voninkazo soa no atolotro anao'),
    (78, 1, 2, 'Fa tiako tokoa ianao ry Neny ô!'),
    (78, 1, 3, 'Ny toetra tsara dia ananao'),
    (78, 1, 4, 'Tonga lafatra ny ftiavanao'),
    (78, 2, 1, 'Mba ho tahian''i Jeso tokoa anie'),
    (78, 2, 2, 'Ianao sy ny nataonao ry Neny ô!'),
    (78, 2, 3, 'Ho tsaroako ireo anatrao be dia be'),
    (78, 2, 4, 'Misaotra indrindra re ry Neny!');

-- ---- 079 · TANY ANTRANON'I JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (79, 'TANY ANTRANON''I JESO', 'lyrics79.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (79, 1, 'verse'), (79, 2, 'verse'), (79, 3, 'verse'), (79, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (79, 1, 1, 'Tany antranon''i Jeso Be raharaha fanao'),
    (79, 1, 2, 'Toy ny mamafa, manadio, mitoto vary koa'),
    (79, 2, 1, 'Tsara ny tokatrano ety raha monina ao kristy'),
    (79, 2, 2, '''Zao zavatsoa rehetra izao dia samy omeny anao'),
    (79, 3, 1, 'Na miasa na mianatra,na lasa milalao'),
    (79, 3, 2, 'Dia eo Jeso mananatra manampy amin''ny atao'),
    (79, 4, 1, 'Ny tokatrano sambatra onenan''i Kristy'),
    (79, 4, 2, 'Hivoatra sy hisandratra ety sy hatrary');

-- ---- 080 · TIAKO I DADA SY I NENY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (80, 'TIAKO I DADA SY I NENY', 'lyrics80.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (80, 1, 'verse'), (80, 2, 'verse'), (80, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (80, 1, 1, 'Tiako i Dada, tiako i Dada,'),
    (80, 1, 2, 'Fa miasa hanasoa;'),
    (80, 1, 3, 'Tiako i Dada, tiako i Dada,'),
    (80, 1, 4, 'Ka hankatoaviko'),
    (80, 2, 1, 'Tiako i Neny, tako i Neny,'),
    (80, 2, 2, 'Tia sy tsara fanahy'),
    (80, 2, 3, 'Tiako i Neny, tako i Neny,'),
    (80, 2, 4, 'Sitrako ho sambatra'),
    (80, 3, 1, 'Tiako i Jeso, tiako i Jeso,'),
    (80, 3, 2, 'Be fitia, be indrafo'),
    (80, 3, 3, 'Tiako i Jeso, tiako i Jeso,'),
    (80, 3, 4, 'Jeso no Mpamonjiko');

-- ---- 081 · FALIFALY IZAHAY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (81, 'FALIFALY IZAHAY', 'lyrics81.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (81, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (81, 1, 1, 'Falifaly izahay izao ankehitriny izao'),
    (81, 1, 2, 'Fa mahita anareo, Ray sy reny, zokinay'),
    (81, 1, 3, 'Faly re (izahay) Faly re (izahay)'),
    (81, 1, 4, '''Zao ankehitriny izao (izahay faly re)'),
    (81, 1, 5, 'Faly re (izahay) Faly re izahay fa mahita anareo'),
    (81, 1, 6, 'Arahaba arahaba fa tratry ny anio');

-- ---- 082 · MANAO AHOANA ISIKA REHETRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (82, 'MANAO AHOANA ISIKA REHETRA', 'lyrics82.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (82, 1, 'verse'), (82, 2, 'verse'), (82, 3, 'verse'), (82, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (82, 1, 1, 'Manao ahoana isika rehetra?'),
    (82, 1, 2, 'Mifaly fa mifankahita indray'),
    (82, 1, 3, 'Eto amin''ny sekoly sabata'),
    (82, 1, 4, 'Mahafinaritra'),
    (82, 2, 1, 'Manao ahoana isika rehetra?'),
    (82, 2, 2, 'Ndao hiaraka mihira isika re'),
    (82, 2, 3, 'Ento amin''ny Sekoly Sabata'),
    (82, 2, 4, 'Mahafinaritra'),
    (82, 3, 1, 'Manao ahoana isika rehetra?'),
    (82, 3, 2, 'Andao hiaraka mivavaka'),
    (82, 3, 3, 'Ka ny fanahy no hampianatra'),
    (82, 3, 4, 'Mahafinaritra'),
    (82, 4, 1, 'Andeha ho etsy kely indray'),
    (82, 4, 2, 'Hijery vonikazo manitra'),
    (82, 4, 3, '''Zay mampiseho ny endriky ny Ray'),
    (82, 4, 4, 'Be voninahitra');

-- ---- 083 · MANDRAPIHAONA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (83, 'MANDRAPIHAONA', 'lyrics83.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (83, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (83, 1, 1, 'Hirava isika'),
    (83, 1, 2, 'Ka dia veloma'),
    (83, 1, 3, 'Mandrapihaona'),
    (83, 1, 4, 'Amin''ny Sabata indray'),
    (83, 1, 5, 'Jesosy anie'),
    (83, 1, 6, 'Homba anareo'),
    (83, 1, 7, 'Hiaro anareo rehetra');

-- ---- 084 · AKORY IANAREO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (84, 'AKORY IANAREO', 'lyrics84.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (84, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (84, 1, 1, 'Akory ianareo,ianareo rehetra.'),
    (84, 1, 2, 'He tonga ny sabata,andro fitsaharana'),
    (84, 1, 3, 'Manahoana daholo ianareo rehetra'),
    (84, 1, 4, 'Faly izahay miarahaba anareo tonga soa');

-- ---- 085 · FALY AHO...MAHITA ANAO ANIO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (85, 'FALY AHO...MAHITA ANAO ANIO', 'lyrics85.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (85, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (85, 1, 1, 'He faly aho sakaiza,'),
    (85, 1, 2, 'Fa mahita anao anio'),
    (85, 1, 3, 'He faly aho sakaiza,'),
    (85, 1, 4, 'Satria mahita anao'),
    (85, 1, 5, 'Derao!derao! ny Tompo'),
    (85, 1, 6, 'Fa Izy nahatoy izao'),
    (85, 1, 7, 'He faly aho, sakaizako'),
    (85, 1, 8, 'Miarahaba anao anio');

-- ---- 086 · HE HANDEHA IANAREO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (86, 'HE HANDEHA IANAREO', 'lyrics86.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (86, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (86, 1, 1, 'He handeha ianareo ka handao anay'),
    (86, 1, 2, 'O! Veloma hotahin''ny Tompo Jeso tia');

-- ---- 087 · HE MISY MPAMANGY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (87, 'HE MISY MPAMANGY', 'lyrics87.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (87, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (87, 1, 1, 'He misy mpamangy anio Salm,bonjour salam,bonjour'),
    (87, 1, 2, 'He misy mpamangy anio Salm,bonjour salam,bonjour');

-- ---- 088 · MANAHOANA,MANAHOANA?
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (88, 'MANAHOANA,MANAHOANA?', 'lyrics88.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (88, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (88, 1, 1, 'Manahoana,manahoana?'),
    (88, 1, 2, 'Faly tafahaona'),
    (88, 1, 3, 'Ravo mahita anao'),
    (88, 1, 4, 'Manahoana enao ?');

-- ---- 089 · AKORY IANAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (89, 'AKORY IANAO', 'lyrics89.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (89, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (89, 1, 1, 'Akory ianao ?'),
    (89, 1, 2, 'Salama ve ?'),
    (89, 1, 3, 'Anio tontolo anie'),
    (89, 1, 4, 'Jeso momba anao');

-- ---- 090 · RAHA MIFANDAO ISIKA IZAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (90, 'RAHA MIFANDAO ISIKA IZAO', 'lyrics90.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (90, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (90, 1, 1, 'Raha hifandao isika izao'),
    (90, 1, 2, 'Rankizy namako ô,'),
    (90, 1, 3, 'Aoka isika hivavaka hoe:'),
    (90, 1, 4, '«Mombà anay Jeso. Amen');

-- ---- 091 · VELOMA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (91, 'VELOMA', 'lyrics91.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (91, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (91, 1, 1, 'Veloma.Veloma.'),
    (91, 1, 2, 'Veloma.Veloma.'),
    (91, 1, 3, 'Mandrapihaona indray anie!'),
    (91, 1, 4, 'Mandrapihaona indray!');

-- ---- 092 · VITA HATREO INDRAY NY FIANARANAY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (92, 'VITA HATREO INDRAY NY FIANARANAY', 'lyrics92.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (92, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (92, 1, 1, 'Vita hatreo indray'),
    (92, 1, 2, 'Ny fianaranay'),
    (92, 1, 3, 'Tompo ô! mba henoy'),
    (92, 1, 4, 'Ny fivavakay'),
    (92, 1, 5, 'O! tahio zahay'),
    (92, 1, 6, 'Ka tantano re'),
    (92, 1, 7, 'Hiarak''Aminao'),
    (92, 1, 8, 'Ho sambatra tokoa'),
    (92, 1, 9, 'Amen!');

-- ---- 093 · FINOANA NO NAMPIRODANA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (93, 'FINOANA NO NAMPIRODANA', 'lyrics93.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (93, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (93, 1, 1, 'Finoana no nampirodana'),
    (93, 1, 2, 'Ilay mandan''i Jeriko'),
    (93, 1, 3, 'Eny tamin''ny finoana'),
    (93, 1, 4, 'Dia nirodana');

-- ---- 094 · Ô FALIFALY ISAN'ANDRO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (94, 'Ô FALIFALY ISAN''ANDRO', 'lyrics94.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (94, 1, 'verse'), (94, 2, 'verse'), (94, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (94, 1, 1, 'O ! Falifaly isan''andro re'),
    (94, 1, 2, 'Satria tian''i Jeso izahay'),
    (94, 1, 3, 'Ka na lalao na asa no atao'),
    (94, 1, 4, 'Izy no manome tolotsaina'),
    (94, 1, 5, '«Jeso,Jeso, Izy Mpampianatray'),
    (94, 2, 1, 'O! Falifaly isan''andro re'),
    (94, 2, 2, 'Fa mizotr''izao ny dianay'),
    (94, 2, 3, 'Na mafy ny lalankizoranay'),
    (94, 2, 4, 'Tsy ho kivy,handroso izahay'),
    (94, 2, 5, 'Jeso,Jeso, Izy Mpampianatray'),
    (94, 3, 1, 'Any andro tena ho sambatra izahay'),
    (94, 3, 2, 'Fa hihaona Aminao re ry Ray'),
    (94, 3, 3, 'Volamena mamirapiratra'),
    (94, 3, 4, '''Lay tanàna no vantaninay'),
    (94, 3, 5, 'Jeso,Jeso, hahita Anao ''zahay');

-- ---- 095 · AVIA RY TANORA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (95, 'AVIA RY TANORA', 'lyrics95.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (95, 1, 'verse'), (95, 2, 'refrain'), (95, 3, 'verse'), (95, 4, 'refrain'), (95, 5, 'verse'), (95, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (95, 1, 1, 'Avia ry tanora, Avia mandrosoa'),
    (95, 1, 2, 'Araho Jesosy ''Lay Mpamonjinao'),
    (95, 1, 3, 'Isika rehetra samy hankato,'),
    (95, 1, 4, 'Hiara-mandresy ny ratsy ho lao'),
    (95, 2, 1, 'Avia ry tanora ô ka mba sahia'),
    (95, 2, 2, 'Handresy ny ota izay mitaona anao'),
    (95, 2, 3, 'Jesosy ''Lay Filohantsika miandry anao'),
    (95, 2, 4, 'Manantóna Azy izao'),
    (95, 3, 1, 'Ny miaramilan''i Jeso Kristy'),
    (95, 3, 2, 'Manana filamatra tsara tokoa:'),
    (95, 3, 3, 'Ho madio fo sy handroso fitia'),
    (95, 3, 4, 'Marina sy tsara toetra avokoa'),
    (95, 4, 1, 'Avia ry tanora ô ka mba sahia'),
    (95, 4, 2, 'Handresy ny ota izay mitaona anao'),
    (95, 4, 3, 'Jesosy ''Lay Filohantsika miandry anao'),
    (95, 4, 4, 'Manantóna Azy izao'),
    (95, 5, 1, 'Ekeko, ry Tompo, zany antsona'),
    (95, 5, 2, 'Ka indro ny foko raiso ka mba sasao'),
    (95, 5, 3, 'Ka omeo ahy ny Fanahinao'),
    (95, 5, 4, 'NY ditra tamin''ny lasa avelao"'),
    (95, 6, 1, 'Avia ry tanora ô ka mba sahia'),
    (95, 6, 2, 'Handresy ny ota izay mitaona anao'),
    (95, 6, 3, 'Jesosy ''Lay Filohantsika miandry anao'),
    (95, 6, 4, 'Manantóna Azy izao');

-- ---- 096 · MIARAMILAN KELIN'I JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (96, 'MIARAMILAN KELIN''I JESO', 'lyrics96.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (96, 1, 'verse'), (96, 2, 'refrain'), (96, 3, 'verse'), (96, 4, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (96, 1, 1, 'Miaramila kelin i Jesosy'),
    (96, 1, 2, 'Miaramila kelin i Jesosy'),
    (96, 1, 3, 'Mijoroa izao,Misehoa'),
    (96, 1, 4, 'Mitrakà ianao fa lehilahy'),
    (96, 2, 1, 'Mitsangana ianao mitsangana ianao'),
    (96, 2, 2, 'Mitsangana ianao ka faingana'),
    (96, 2, 3, 'Efa akaiky anao ilay kanana'),
    (96, 3, 1, 'Miaramila kelin i Jesosy'),
    (96, 3, 2, 'Miaramila kelin i Jesosy'),
    (96, 3, 3, 'Mandrosoa izao, Eo aloha ianao'),
    (96, 3, 4, 'Mitrakà ianao fa lehilahy'),
    (96, 4, 1, 'Mitsangana ianao mitsangana ianao'),
    (96, 4, 2, 'Mitsangana ianao ka faingana'),
    (96, 4, 3, 'Efa akaiky anao ilay kanana');

-- ---- 097 · FIFALIANA, HASAMBARANA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (97, 'FIFALIANA, HASAMBARANA', 'lyrics97.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (97, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (97, 1, 1, 'Fifaliana, hasambarana'),
    (97, 1, 2, 'Raha Jesosy monina ao am-po'),
    (97, 1, 3, 'Fifaliana, hasambarana'),
    (97, 1, 4, 'Raha Jesosy monina ao am-po'),
    (97, 1, 5, 'Ambarako,lazaiko'),
    (97, 1, 6, 'Tsy misalasala aho'),
    (97, 1, 7, 'Andramo ka izahao. O! sahia ianao'),
    (97, 1, 8, 'Ho sambatra tokoa,sambatra ianao'),
    (97, 1, 9, 'JAndramo ka izahao.'),
    (97, 1, 10, 'O! sahia ianao');

-- ---- 098 · FONY IANAO MBOLA ZAZA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (98, 'FONY IANAO MBOLA ZAZA', 'lyrics98.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (98, 1, 'verse'), (98, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (98, 1, 1, 'Fony ianao mbola zaza'),
    (98, 1, 2, 'Marina sady soa,'),
    (98, 1, 3, 'Mahitsy fo sy tsara laza,'),
    (98, 1, 4, 'Nitombo saina koa'),
    (98, 1, 5, 'Ny Ray dia tia anao,'),
    (98, 1, 6, '''''Zahay toy izany koa.'),
    (98, 1, 7, 'Hitovy Aminao'),
    (98, 1, 8, 'No tena tiako'),
    (98, 2, 1, 'Ho toa Anao no tiako Jeso'),
    (98, 2, 2, 'Fa hendry Ianao'),
    (98, 2, 3, 'Tsy atahorako ny eso'),
    (98, 2, 4, 'Raha miaraka Aminao'),
    (98, 2, 5, 'Tsy misy toa Anao'),
    (98, 2, 6, 'Tsara fanahy tokoa'),
    (98, 2, 7, 'Hanahaka Anao'),
    (98, 2, 8, 'No faniriako');

-- ---- 099 · RY TANORA O METEZA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (99, 'RY TANORA O METEZA', 'lyrics99.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (99, 1, 'verse'), (99, 2, 'verse'), (99, 3, 'verse'), (99, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (99, 1, 1, 'Ry tanora o, meteza; miantso anao ny Tompo izao'),
    (99, 1, 2, 'He ny fony antra anao fa tiany ho sambatra hianao'),
    (99, 1, 3, 'Moa tsy fantatrao fa Izy dia nanavotra anao?'),
    (99, 1, 4, 'O! Omena Azy ny fona'),
    (99, 2, 1, 'Ry tanora o, meteza; Jeso miangavy anao'),
    (99, 2, 2, 'ô afoizo re ny ota sao dia hanimba anao'),
    (99, 2, 3, 'Na mangirifiry aza tsy hisy anenenanao'),
    (99, 2, 4, 'Raha mandà ny ratsy ianao'),
    (99, 3, 1, 'Ry tanora o, meteza; Jeso miantso anao izao'),
    (99, 3, 2, 'Aoka Izy irery no fidionao mba bo Tomponao'),
    (99, 3, 3, 'Fa ny hatsaran-toetra dia hitombo eo Aminao'),
    (99, 3, 4, 'Ka handresy hatrany hianao'),
    (99, 4, 1, 'Ry tanora o, meteza; Jeso no Mpitarika'),
    (99, 4, 2, 'Ndeha hitady ireo fanahy very mila famonjena izao'),
    (99, 4, 3, 'Ny talentanao rehetra dia hitombo avokoa'),
    (99, 4, 4, 'Ianao ho sambatra tokoa');

-- ---- 100 · JESOSINAY O!
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (100, 'JESOSINAY O!', 'lyrics100.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (100, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (100, 1, 1, 'Fifaliana, hasambarana'),
    (100, 1, 2, 'Raha Jesosy monina ao am-po'),
    (100, 1, 3, 'Fifaliana, hasambarana'),
    (100, 1, 4, 'Raha Jesosy monina ao am-po'),
    (100, 1, 5, 'Ambarako,lazaiko'),
    (100, 1, 6, 'Tsy misalasala aho'),
    (100, 1, 7, 'Andramo ka izahao. O! sahia ianao'),
    (100, 1, 8, 'Ho sambatra tokoa,sambatra ianao'),
    (100, 1, 9, 'JAndramo ka izahao.'),
    (100, 1, 10, 'O! sahia ianao');

-- ---- 101 · O! AMPIO , AMPIO AHO JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (101, 'O! AMPIO , AMPIO AHO JESO', 'lyrics101.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (101, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (101, 1, 1, 'O! Ampio , ampio aho jeso mba hitovy aminao'),
    (101, 1, 2, 'O! Ampio , ampio aho jeso mba hitovy aminao');

-- ---- 102 · O! JESO , TIAKO TOKOA IANAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (102, 'O! JESO , TIAKO TOKOA IANAO', 'lyrics102.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (102, 1, 'verse'), (102, 2, 'verse'), (102, 3, 'verse'), (102, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (102, 1, 1, 'O! Jeso , tiako tokoa ianao'),
    (102, 1, 2, 'Tiako amin''ny foko rehetra'),
    (102, 2, 1, 'Maniry ahohanarak''anao'),
    (102, 2, 2, 'Ny hanompo anao no sitrako'),
    (102, 3, 1, 'Apetrako re eo aminao'),
    (102, 3, 2, 'Ka dia tantanao ny fiainako'),
    (102, 4, 1, 'Omeko izao anao ny foko'),
    (102, 4, 2, 'Anao irery ka anjakao');

-- ---- 103 · NY VOADY IZAY NATAOKO AMINAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (103, 'NY VOADY IZAY NATAOKO AMINAO', 'lyrics103.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (103, 1, 'verse'), (103, 2, 'refrain'), (103, 3, 'verse'), (103, 4, 'refrain'), (103, 5, 'verse'), (103, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (103, 1, 1, 'Ny voady ''zay ataoko aminao, nataoko aminao,'),
    (103, 1, 2, 'Ekeo, jeso (Ekeo jeso)'),
    (103, 1, 3, 'Ny foko rehetra omeko anao, omeko anao'),
    (103, 1, 4, 'Ekeo jeso'),
    (103, 2, 1, 'Izao rehetra tazako izao manakona ahy tsy hahita anao, kanefa (tantananao jeso)'),
    (103, 2, 2, 'Kanefa izay matoky anao handresy izao, sambatra re'),
    (103, 3, 1, 'Mbola tanora mora mania, ka mora mania'),
    (103, 3, 2, 'Jereo, jeso'),
    (103, 3, 3, 'Tsy manankery hiadiana ety, hiadina ety'),
    (103, 3, 4, 'Jereo, jeso'),
    (103, 4, 1, 'Izao rehetra tazako izao manakona ahy tsy hahita anao, kanefa (tantananao jeso)'),
    (103, 4, 2, 'Kanefa izay matoky anao handresy izao, sambatra re'),
    (103, 5, 1, 'Omeo ahy ny fanahinao, ny fanahinao,'),
    (103, 5, 2, 'Omeo, jeso'),
    (103, 5, 3, 'Ka mba tafio ny herinao, tafio ny herinao'),
    (103, 5, 4, 'Omeo, jeso'),
    (103, 6, 1, 'Izao rehetra tazako izao manakona ahy tsy hahita anao, kanefa (tantananao jeso)'),
    (103, 6, 2, 'Kanefa izay matoky anao handresy izao, sambatra re');

-- ---- 104 · INDRETO IZAHAY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (104, 'INDRETO IZAHAY', 'lyrics104.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (104, 1, 'verse'), (104, 2, 'refrain'), (104, 3, 'verse'), (104, 4, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (104, 1, 1, 'Indreto izahay'),
    (104, 1, 2, 'Manatona anao'),
    (104, 2, 1, 'Henoy jeso , henoy'),
    (104, 2, 2, 'Ny vavaka asandratray'),
    (104, 2, 3, 'SY hira koa manako'),
    (104, 2, 4, '''Zay ventesinay'),
    (104, 3, 1, 'Henoy ny vavakay'),
    (104, 3, 2, 'Ny fonay anjakao'),
    (104, 4, 1, 'Henoy jeso , henoy'),
    (104, 4, 2, 'Ny vavaka asandratray'),
    (104, 4, 3, 'SY hira koa manako'),
    (104, 4, 4, '''Zay ventesinay');

-- ---- 105 · MOA MPANOMPO VONONA VE IANAO ?
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (105, 'MOA MPANOMPO VONONA VE IANAO ?', 'lyrics105.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (105, 1, 'verse'), (105, 2, 'verse'), (105, 3, 'verse'), (105, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (105, 1, 1, 'Moa mpanompo vonona ve ianao?'),
    (105, 1, 2, 'Moa vitanao avokoa'),
    (105, 1, 3, '''Rony asa nomena hatao ?'),
    (105, 1, 4, 'Moa ankasitrahany tokoa ?'),
    (105, 2, 1, 'Misy rivitra mitsoka izao'),
    (105, 2, 2, 'Te hamono re ny jironao'),
    (105, 2, 3, 'Koa tandremo ny fanaovanjiro'),
    (105, 2, 4, 'Andrao dia hesorina aminao'),
    (105, 3, 1, 'Tsy ho ela hanakoako'),
    (105, 3, 2, '''Zany feo miantso hoe :Avia'),
    (105, 3, 3, 'Dia hita maso ilay rahona'),
    (105, 3, 4, '''Zay nomena ho famatarana'),
    (105, 4, 1, 'Asehoy fa vonona ianao'),
    (105, 4, 2, 'Mba handova lanitra ary'),
    (105, 4, 3, 'Ka ho sambatra ao an-tany vaovao'),
    (105, 4, 4, 'Handray satroboninahitra');

-- ---- 106 · TIAKO TOkOA IANAO JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (106, 'TIAKO TOkOA IANAO JESO', 'lyrics106.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (106, 1, 'verse'), (106, 2, 'verse'), (106, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (106, 1, 1, 'Tiako tokoa ianao , jeso'),
    (106, 1, 2, 'Tiako ny ho namanao'),
    (106, 1, 3, 'Tiako indrindra jesosy'),
    (106, 1, 4, 'Mpamonjiko ianao'),
    (106, 2, 1, 'Tiako tokoa ianao , jeso'),
    (106, 2, 2, 'Fa toky hery ho ahy'),
    (106, 2, 3, 'Tiako indrindra jesosy'),
    (106, 2, 4, 'Tsara fanahy tokoa'),
    (106, 3, 1, 'Jeso tsara indrindra'),
    (106, 3, 2, 'Rankizy o! Raisonao'),
    (106, 3, 3, 'Fiainana soa indrindra'),
    (106, 3, 4, 'Atolony ho ahy');

-- ---- 107 · JESOSY , TIAKO TOKOA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (107, 'JESOSY , TIAKO TOKOA', 'lyrics107.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (107, 1, 'verse'), (107, 2, 'verse'), (107, 3, 'verse'), (107, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (107, 1, 1, 'Jesosy tiako , tiako tokoa'),
    (107, 1, 2, 'Tiako amin''ny foko rehetra'),
    (107, 2, 1, 'Maniry aho hanaraka anao'),
    (107, 2, 2, 'Ny hanampo anao no sitrako'),
    (107, 3, 1, 'Apetrako re eo aminao'),
    (107, 3, 2, 'Ka dia tantano ny fiainako'),
    (107, 4, 1, 'Omeko anao ny foko kely'),
    (107, 4, 2, 'Ho anao irery ka anjakao');

-- ---- 108 · NA DIA MBOLA KELY AHO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (108, 'NA DIA MBOLA KELY AHO', 'lyrics108.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (108, 1, 'verse'), (108, 2, 'refrain'), (108, 3, 'verse'), (108, 4, 'refrain'), (108, 5, 'verse'), (108, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (108, 1, 1, 'Na dia mbola kely aho'),
    (108, 1, 2, 'Dia mitady an''i Kristy'),
    (108, 1, 3, 'Miarak''Aminy isan''andro'),
    (108, 1, 4, 'Sy miantra Aminy'),
    (108, 2, 1, 'Jeso tena tia ahy'),
    (108, 2, 2, 'Maty mba ho soloko'),
    (108, 2, 3, 'Amin''ny foko rehetra'),
    (108, 2, 4, 'Tiako ''Lay Jesosiko'),
    (108, 3, 1, 'Vonona aho handeha hatrany'),
    (108, 3, 2, 'Raha maniraka ahy Jeso'),
    (108, 3, 3, 'Na sia mbola kely aza'),
    (108, 3, 4, 'Fantatro ny feony'),
    (108, 4, 1, 'Jeso tena tia ahy'),
    (108, 4, 2, 'Maty mba ho soloko'),
    (108, 4, 3, 'Amin''ny foko rehetra'),
    (108, 4, 4, 'Tiako ''Lay Jesosiko'),
    (108, 5, 1, 'Jeso no mpanafaka ahy'),
    (108, 5, 2, 'Amin''ny ita rehetra'),
    (108, 5, 3, 'Faly aho mampiditra azy'),
    (108, 5, 4, 'Honina ao am-poko ao'),
    (108, 6, 1, 'Jeso tena tia ahy'),
    (108, 6, 2, 'Maty mba ho soloko'),
    (108, 6, 3, 'Amin''ny foko rehetra'),
    (108, 6, 4, 'Tiako ''Lay Jesosiko');

-- ---- 109 · IZAO DIA KINTANA HANAMBARA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (109, 'IZAO DIA KINTANA HANAMBARA', 'lyrics109.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (109, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (109, 1, 1, 'Izaho dia kintana hanambara an''i Jesosy'),
    (109, 1, 2, 'Mamiratra ho Azy isan''andro fa tohanany'),
    (109, 1, 3, 'Izao kintana faly, mamiratra ,kintana ho an''i Jeso'),
    (109, 1, 4, 'Izao kintana faly, mamiratra ,kintana ho an''i jeso');

-- ---- 110 · TIAKO HOHIRAINA JESO TIA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (110, 'TIAKO HOHIRAINA JESO TIA', 'lyrics110.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (110, 1, 'verse'), (110, 2, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (110, 1, 1, 'Tiako ho hiraina , Jeso tia,'),
    (110, 1, 2, 'Ny anaranao ''zay mamiko'),
    (110, 1, 3, 'Finaritra aho hiaradia Aminao, ry Tompoko'),
    (110, 1, 4, 'Tiako ny ho vavolombelonao'),
    (110, 1, 5, 'Hilaza amin''ny namako'),
    (110, 1, 6, 'Ny fahasambarako satria hianao namonjy ahy tokoa'),
    (110, 2, 1, 'Iriko indrindra , Jeso Tompo'),
    (110, 2, 2, 'Ny hiara-miasa Aminao'),
    (110, 2, 3, 'Hanome voninahitra Anao zay no faniriako'),
    (110, 2, 4, 'Tiako ny namako rehetra'),
    (110, 2, 5, 'Mba samy hahafantatra'),
    (110, 2, 6, 'Ny fitiavanao izay maniry hamonjy azy ireo');

-- ---- 111 · DO! DO! DO! DO!
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (111, 'DO! DO! DO! DO!', 'lyrics111.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (111, 1, 'verse'), (111, 2, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (111, 1, 1, 'Do, do, do, do,'),
    (111, 1, 2, 'Iza?'),
    (111, 1, 3, 'Do, do, do, do,'),
    (111, 1, 4, 'Izaho Jeso,'),
    (111, 1, 5, 'Hay Ianao;'),
    (111, 1, 6, 'Ry Tompoko ?'),
    (111, 1, 7, 'Avia,mandrosoa'),
    (111, 2, 1, 'Faly aho re mahita Anao,'),
    (111, 2, 2, 'Tonga mba mitsidika'),
    (111, 2, 3, '''Ty foko kely ity'),
    (111, 2, 4, 'Tiako,Jeso, honenano'),
    (111, 2, 5, 'Ato anatiko izao'),
    (111, 2, 6, 'Aza miala re!');

-- ---- 112 · MITSANGANA? MIHAZAVA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (112, 'MITSANGANA? MIHAZAVA', 'lyrics112.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (112, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (112, 1, 1, 'Mintsangàna,Mihazavà'),
    (112, 1, 2, 'Mihazavà,Mihazavà'),
    (112, 1, 3, 'Mitsangàna,Mihazavà'),
    (112, 1, 4, 'Fa tonga ny fahazavanao'),
    (112, 1, 5, 'Mitsangàna,Mihazavà'),
    (112, 1, 6, 'Mitsangàna,Mihazavà'),
    (112, 1, 7, 'Mitsangàna,Mihazavà'),
    (112, 1, 8, 'Fa tonga ny fahazavanao');

-- ---- 113 · OMEKO ANAO JESO NY FOKO KELY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (113, 'OMEKO ANAO JESO NY FOKO KELY', 'lyrics113.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (113, 1, 'verse'), (113, 2, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (113, 1, 1, 'Omeko Anao Jeso ny foko kely'),
    (113, 1, 2, 'Omeko Anao Jeso ny foko kely'),
    (113, 1, 3, 'Omeko Anao Jeso ny foko kely'),
    (113, 1, 4, 'Omeko Anao tontolo hatr''izao'),
    (113, 2, 1, 'Hatr''izao ny foko efa lasanao'),
    (113, 2, 2, 'Hatr''izao ny foko efa lasanao'),
    (113, 2, 3, 'Hatr''izao ny foko efa lasanao'),
    (113, 2, 4, 'Jesosy ô, hazony ho Anao');

-- ---- 114 · JESOSINAY Ô!
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (114, 'JESOSINAY Ô!', 'lyrics114.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (114, 1, 'verse'), (114, 2, 'verse'), (114, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (114, 1, 1, 'Jesosinay ô!'),
    (114, 1, 2, 'Zaza izahay'),
    (114, 1, 3, 'Tonga hankalaza'),
    (114, 1, 4, 'Ny Anaranao'),
    (114, 1, 5, 'Na kely aza'),
    (114, 1, 6, 'Ka tsy mahay'),
    (114, 1, 7, 'Jesosinay ô!'),
    (114, 1, 8, 'Henoy zahay'),
    (114, 2, 1, 'Jesosinay ô!'),
    (114, 2, 2, '''Zay tianay'),
    (114, 2, 3, 'Avia mandraisa'),
    (114, 2, 4, 'Ny saotranay'),
    (114, 2, 5, 'Ka ny talenta'),
    (114, 2, 6, 'Sy ny fonay'),
    (114, 2, 7, 'Jesosinay ô'),
    (114, 2, 8, 'Raiso ho anao'),
    (114, 3, 1, 'Jesosinay ô!'),
    (114, 3, 2, 'Ho anay tokoa'),
    (114, 3, 3, 'Ny famonjena'),
    (114, 3, 4, '''Zay vitanao'),
    (114, 3, 5, 'Tazony mafy'),
    (114, 3, 6, 'Mba ho Anao'),
    (114, 3, 7, 'Jesosinay ô'),
    (114, 3, 8, 'Ny fiainanay');

-- ---- 115 · INDRO NY FOKO KELY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (115, 'INDRO NY FOKO KELY', 'lyrics115.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (115, 1, 'verse'), (115, 2, 'verse'), (115, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (115, 1, 1, 'Indro ny foko kely'),
    (115, 1, 2, 'Omeko Anao'),
    (115, 1, 3, 'Ry Jeso ô! avia'),
    (115, 1, 4, 'Midira ao Ianao'),
    (115, 2, 1, 'Ny fokelinareo koa'),
    (115, 2, 2, 'Omeo ho Azy'),
    (115, 2, 3, 'Tiavo Jesosy soa'),
    (115, 2, 4, 'Fa tany ny ankizy'),
    (115, 3, 1, 'Ny fotsika rehetra'),
    (115, 3, 2, 'Omeo omeo'),
    (115, 3, 3, 'Omeo tsy misy fetra'),
    (115, 3, 4, 'An''i Jeso, omeo');

-- ---- 116 · MISY FAMONJENA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (116, 'MISY FAMONJENA', 'lyrics116.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (116, 1, 'verse'), (116, 2, 'refrain'), (116, 3, 'verse'), (116, 4, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (116, 1, 1, 'Misy famonjena tsy vidina omena anio'),
    (116, 1, 2, 'Ho an''ireo rehetra mino an''i Jeso'),
    (116, 1, 3, 'Raha misy mety ho sasany dia hadio'),
    (116, 1, 4, 'Mpamonjy tia mamindra fo Jeso'),
    (116, 2, 1, 'Tsy haiko ho lazaina ny hafaliana anatiko ao'),
    (116, 2, 2, 'Satria,manaiky ahy koa Jeso'),
    (116, 2, 3, 'Ary ho ahy koa ny lanitra ao ambony ao'),
    (116, 2, 4, '''Zay lova soa avy amin''i Jeso'),
    (116, 3, 1, 'Raha Jesosy no manjaka ao am-potsika anio'),
    (116, 3, 2, 'Ka tempolin''ny Fanahy tokoa isika izao'),
    (116, 3, 3, 'Tsy ho ela dia ho tonga anaty rahona ao'),
    (116, 3, 4, 'Hamonjy antsika rehetr''izao Jeso'),
    (116, 4, 1, 'Tsy haiko ho lazaina ny hafaliana anatiko ao'),
    (116, 4, 2, 'Satria,manaiky ahy koa Jeso'),
    (116, 4, 3, 'Ary ho ahy koa ny lanitra ao ambony ao'),
    (116, 4, 4, '''Zay lova soa avy amin''i Jeso');

-- ---- 117 · SATRO-DIADEMA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (117, 'SATRO-DIADEMA', 'lyrics117.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (117, 1, 'verse'), (117, 2, 'verse'), (117, 3, 'verse'), (117, 4, 'verse'), (117, 5, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (117, 1, 1, 'Satro-diadema miandry ahy ary'),
    (117, 1, 2, 'Miandry ahy ary,miandry ahy ary'),
    (117, 1, 3, 'Satro-diadema miandry ahy ary'),
    (117, 1, 4, 'Faly aho faly aho'),
    (117, 2, 1, 'Akanjo fotsy lava miandry ahy ary'),
    (117, 2, 2, 'Miandry ahy ary,miandry ahy ary'),
    (117, 2, 3, 'Ankajo fotsy lava miandry ahy ary'),
    (117, 2, 4, 'Faly aho faly aho'),
    (117, 3, 1, 'Seza volamena miandry ahy ary'),
    (117, 3, 2, 'Miandry ahy ary,miandry ahy ary'),
    (117, 3, 3, 'Seza volamena miandry ahy ary'),
    (117, 3, 4, 'Faly aho faly aho'),
    (117, 4, 1, 'Lokanga volamena miandry ahy ary'),
    (117, 4, 2, 'Miandry ahy ary,miandry ahy ary'),
    (117, 4, 3, 'Lokanga volamena miandry ahy ary'),
    (117, 4, 4, 'Faly aho faly aho'),
    (117, 5, 1, 'Jeso ''Lay Filoha miandry ahy ary'),
    (117, 5, 2, 'Miandry ahy ary,miandry ahy ary'),
    (117, 5, 3, 'Jeso ''Lay Filoha miandry ahy ary'),
    (117, 5, 4, 'Faly aho faly aho');

-- ---- 118 · TOMPO MALAZA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (118, 'TOMPO MALAZA', 'lyrics118.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (118, 1, 'verse'), (118, 2, 'refrain'), (118, 3, 'verse'), (118, 4, 'refrain'), (118, 5, 'verse'), (118, 6, 'refrain'), (118, 7, 'verse'), (118, 8, 'refrain'), (118, 9, 'verse'), (118, 10, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (118, 1, 1, 'Tompo malaza,'),
    (118, 1, 2, 'Be herin-tsandry,'),
    (118, 1, 3, 'Ireto zaza'),
    (118, 1, 4, 'Efa sasa-miandry'),
    (118, 2, 1, 'Tongava ety hanavaka'),
    (118, 2, 2, 'Mba ho ery izay mivavaka'),
    (118, 3, 1, 'Reo zaza kely'),
    (118, 3, 2, 'Maro dia maro'),
    (118, 3, 3, 'Mila anjely'),
    (118, 3, 4, 'Afaka hiaro'),
    (118, 4, 1, 'Tongava ety hanavaka'),
    (118, 4, 2, 'Mba ho ery izay mivavaka'),
    (118, 5, 1, 'Raiso ka ento'),
    (118, 5, 2, 'Ho any Aminao'),
    (118, 5, 3, 'Ho afa-tsento'),
    (118, 5, 4, 'Fa tsy ho toy izao'),
    (118, 6, 1, 'Tongava ety hanavaka'),
    (118, 6, 2, 'Mba ho ery izay mivavaka'),
    (118, 7, 1, 'He! efa ela'),
    (118, 7, 2, 'Ory izahay'),
    (118, 7, 3, 'Ady mafana'),
    (118, 7, 4, 'No atrehinay'),
    (118, 8, 1, 'Tongava ety hanavaka'),
    (118, 8, 2, 'Mba ho ery izay mivavaka'),
    (118, 9, 1, 'Any Aminao'),
    (118, 9, 2, 'Ô! fantatray'),
    (118, 9, 3, 'Aina vaovao'),
    (118, 9, 4, 'Ho mandrakizay'),
    (118, 10, 1, 'Tongava ety hanavaka'),
    (118, 10, 2, 'Mba ho ery izay mivavaka');

-- ---- 119 · MISAOTRA ANAO JESO O!
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (119, 'MISAOTRA ANAO JESO O!', 'lyrics119.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (119, 1, 'verse'), (119, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (119, 1, 1, 'Misaotra Anao Jeso o! noho ny fitiavanao'),
    (119, 1, 2, 'Tamin''ny herinandro niarahanay taminao,'),
    (119, 1, 3, 'Misaotra Anao koa izahay noho ireo tantara soa'),
    (119, 1, 4, 'Nohenoinay teo amin''ny Sekoly Sabatanay'),
    (119, 2, 1, 'Ampio ''zahay ry Jeso ho tahaka Anao;'),
    (119, 2, 2, 'Tsy mba hanesoeso fa ho tia namana,'),
    (119, 2, 3, 'He maniry koa izahay mba ho tahaka ny Ray'),
    (119, 2, 4, 'Ka ny sitrapony ihany no hataonay hatrany');

-- ---- 120 · MANATRIKA ETO JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (120, 'MANATRIKA ETO JESO', 'lyrics120.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (120, 1, 'verse'), (120, 2, 'verse'), (120, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (120, 1, 1, 'Minoa fa eto Jeso'),
    (120, 1, 2, 'Ka aoka hangina'),
    (120, 1, 3, 'Mangina izao'),
    (120, 2, 1, 'Misaotra Anao,Jeso o!'),
    (120, 2, 2, 'Fa Ianao nitahy'),
    (120, 2, 3, 'Ny zanakao'),
    (120, 3, 1, 'Jesosy o! ny foko re'),
    (120, 3, 2, 'Omeko ho anao'),
    (120, 3, 3, 'Monena ao');

-- ---- 121 · MBA HO FANAJANA AN'I JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (121, 'MBA HO FANAJANA AN''I JESO', 'lyrics121.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (121, 1, 'verse'), (121, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (121, 1, 1, 'Mba ho fanajana an''i Jeso mivavaha toy izao'),
    (121, 1, 2, 'Mba ho fanajana an''i Jeso mivavaha toy izao'),
    (121, 2, 1, 'NB: Ampiarahina amin''ny fihetsika: Mandohalika,manakipy ny maso, manondrika ny loha ary manakambana ny tànana');

-- ---- 122 · FIOMANANA HO AMIN'NY VAVAKA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (122, 'FIOMANANA HO AMIN''NY VAVAKA', 'lyrics122.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (122, 1, 'verse'), (122, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (122, 1, 1, 'Ndeha isika hiresaka'),
    (122, 1, 2, 'Zao maraina izao'),
    (122, 1, 3, 'Amin''Ilay Raintsika'),
    (122, 1, 4, 'Any an-danitra'),
    (122, 2, 1, 'Akimpio ny masonao'),
    (122, 2, 2, 'Fa hivavaka'),
    (122, 2, 3, 'Dia akambano koa'),
    (122, 2, 4, 'Ireo tànana');

-- ---- 123 · RAHA MIANTSO AN-TELEFAONINA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (123, 'RAHA MIANTSO AN-TELEFAONINA', 'lyrics123.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (123, 1, 'verse'), (123, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (123, 1, 1, 'Raha miantso an-telefaonina aho'),
    (123, 1, 2, 'Dia mihaino ianao'),
    (123, 1, 3, 'Raha miantso an-telefaonina aho'),
    (123, 1, 4, 'Dia mihaino ianao'),
    (123, 2, 1, 'Raha miantso amin''ny vavaka aho'),
    (123, 2, 2, 'Dia mihaino Jeso'),
    (123, 2, 3, 'Raha miantso amin''ny vavaka aho'),
    (123, 2, 4, 'Dia henoin''ny Jeso');

-- ---- 124 · TANORA Ô! ASANDRATO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (124, 'TANORA Ô! ASANDRATO', 'lyrics124.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (124, 1, 'verse'), (124, 2, 'refrain'), (124, 3, 'verse'), (124, 4, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (124, 1, 1, 'Tanora ô, mba asandrato ny hiranao'),
    (124, 1, 2, 'Ombay vavaka ireo rehetra kivy fo'),
    (124, 1, 3, 'Na zaza,na tanora,na ray sy reny koa,vonjeo'),
    (124, 1, 4, 'Ampaherezo avokoa,Tolory soa'),
    (124, 2, 1, 'Jeso ô! hazony izahay'),
    (124, 2, 2, 'Ho eo akaikinao'),
    (124, 2, 3, 'Hiaraka aminao'),
    (124, 2, 4, 'Ianao mitantana ny dïa'),
    (124, 2, 5, 'Ka azo antoka hotody soa àry'),
    (124, 3, 1, 'Ny vavaka akarinay Aminao,Ray'),
    (124, 3, 2, 'Hijoro ho mahatoky hatrany anie izahay'),
    (124, 3, 3, 'Hahatsiaro sambatra,handeha ho irakao'),
    (124, 3, 4, 'Hampiditra ao ambalanao ireo ondrinao'),
    (124, 4, 1, 'Jeso ô! hazony izahay'),
    (124, 4, 2, 'Ho eo akaikinao'),
    (124, 4, 3, 'Hiaraka aminao'),
    (124, 4, 4, 'Ianao mitantana ny dïa'),
    (124, 4, 5, 'Ka azo antoka hotody soa àry');

-- ---- 125 · RAINAY 'ZAY ANY AN-DANITRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (125, 'RAINAY ''ZAY ANY AN-DANITRA', 'lyrics125.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (125, 1, 'verse'), (125, 2, 'verse'), (125, 3, 'verse'), (125, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (125, 1, 1, 'Rainay ''zay any an-danitra,'),
    (125, 1, 2, 'Ankasitrahanay tokoa'),
    (125, 1, 3, 'Ireo fanomezana soa'),
    (125, 1, 4, 'Narotsakao mba ho anay'),
    (125, 2, 1, 'Ny fitiavanao lehibe'),
    (125, 2, 2, 'Sy ny famelankeloka'),
    (125, 2, 3, 'Ao amin''i Jeso Kristy'),
    (125, 2, 4, 'Isaoranay Anao tokoa'),
    (125, 3, 1, 'Misaotra Anao koa zahay'),
    (125, 3, 2, 'Noho ny hakanton''ireo'),
    (125, 3, 3, 'Zavatra noharinao'),
    (125, 3, 4, 'Izahay manodidina anay'),
    (125, 4, 1, 'Misaotra Anao indrindra koa'),
    (125, 4, 2, 'Noho ny teninao Masina'),
    (125, 4, 3, '''Zay mampahafantatra anay'),
    (125, 4, 4, 'An'' Jeso ''Lay Mpamonjy soa');

-- ---- 126 · TIAKO,TIAKO JESO TOMPO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (126, 'TIAKO,TIAKO JESO TOMPO', 'lyrics126.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (126, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (126, 1, 1, 'Tiako,tiako Jeso Tompo'),
    (126, 1, 2, 'Tiako Jeso Tompo Izy tia ahy koa'),
    (126, 1, 3, 'Tiako,tiako Jeso Tompo'),
    (126, 1, 4, 'Tiako Jeso Tompo Izy tena tia ahy');

-- ---- 127 · TIAKO IANAO RY JESO TOMPO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (127, 'TIAKO IANAO RY JESO TOMPO', 'lyrics127.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (127, 1, 'verse'), (127, 2, 'refrain'), (127, 3, 'verse'), (127, 4, 'refrain'), (127, 5, 'verse'), (127, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (127, 1, 1, 'Tiako Ianao ry Jeso Tompoko'),
    (127, 1, 2, 'Ny anaranao no ankalazaiko'),
    (127, 1, 3, 'Tiako raha ny olona rehetra samy handre,'),
    (127, 1, 4, 'Hahalala ny fitiavanao'),
    (127, 2, 1, 'Ilay fitiavanao lehibe'),
    (127, 2, 2, 'Tsy hitsahatra ny fiderako Anao'),
    (127, 2, 3, 'Ry Jesosy Mpamonjioko'),
    (127, 3, 1, 'Tiako Ianao ry Jeso Tompoko'),
    (127, 3, 2, 'Ianao no namonjy anay'),
    (127, 3, 3, 'Endrey ny hafalianay hahita Anao'),
    (127, 3, 4, 'Raha ho avy indray Ianao'),
    (127, 4, 1, 'Ilay fitiavanao lehibe'),
    (127, 4, 2, 'Tsy hitsahatra ny fiderako Anao'),
    (127, 4, 3, 'Ry Jesosy Mpamonjioko'),
    (127, 5, 1, 'Ireo asan''ny tànanao,ry Tompo ô,'),
    (127, 5, 2, 'Ny tany sy ny lanitra koa'),
    (127, 5, 3, 'Dia samy maneho aminay avokoa'),
    (127, 5, 4, 'Ny hankaton''ny Fitiavany'),
    (127, 6, 1, 'Ilay fitiavanao lehibe'),
    (127, 6, 2, 'Tsy hitsahatra ny fiderako Anao'),
    (127, 6, 3, 'Ry Jesosy Mpamonjioko');

-- ---- 128 · NY HO TIA ANAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (128, 'NY HO TIA ANAO', 'lyrics128.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (128, 1, 'verse'), (128, 2, 'verse'), (128, 3, 'verse'), (128, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (128, 1, 1, 'Ny ho tia Anao no sitrako,'),
    (128, 1, 2, 'Ny ho tia Anao,Jeso'),
    (128, 1, 3, 'Ho tia Anao isan''andro ry Jeso'),
    (128, 1, 4, 'Ho tia sy hanoa Anao'),
    (128, 2, 1, 'Ho tia ny ray sy reniko,'),
    (128, 2, 2, 'Ho tia azy ireo tokoa'),
    (128, 2, 3, 'Ho tia ireo ray aman-dReniko'),
    (128, 2, 4, 'Ho tia azy ireo tokoa'),
    (128, 3, 1, 'Ho tiako ireo namako,'),
    (128, 3, 2, 'Tena tiako avokoa'),
    (128, 3, 3, 'Ho tiako avokoa ireo namako'),
    (128, 3, 4, 'Tena tiako avokoa'),
    (128, 4, 1, 'Ho tiako ny Baiboliko,'),
    (128, 4, 2, 'Vakiko sy arahiko'),
    (128, 4, 3, 'Ho tiako tokoa ny Baiboliko'),
    (128, 4, 4, 'Vakiko sy arahiko');

-- ---- 129 · TSARA KOKOA NY TRANOKO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (129, 'TSARA KOKOA NY TRANOKO', 'lyrics129.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (129, 1, 'verse'), (129, 2, 'verse'), (129, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (129, 1, 1, 'Tsara kokoa ny tranoko'),
    (129, 1, 2, 'Tsy mbola misy toy izany'),
    (129, 1, 3, 'Ny lapasoa sy kanto'),
    (129, 1, 4, 'Tsy hahatratra ny hatsarany'),
    (129, 2, 1, '''Lay tranoko dia perila'),
    (129, 2, 2, 'Sy volamena kanto indrindra'),
    (129, 2, 3, 'Ny toetrana misy ato'),
    (129, 2, 4, 'Moa azonareo an-tsaina ve?'),
    (129, 3, 1, '''Lay tranoko any an-danitra'),
    (129, 3, 2, 'Jesosy manomana ho ahy'),
    (129, 3, 3, 'Sy ho an''izay tia Azy'),
    (129, 3, 4, 'Toerana ''zay tsara tokoa');

-- ---- 130 · MOA VE NENY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (130, 'MOA VE NENY', 'lyrics130.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (130, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (130, 1, 1, 'Moa ve,(Moa ve) Neny (Neny) Fantatrao ?'),
    (130, 1, 2, 'Neny, (ry Neny ô) Neny, tiako ianao');

-- ---- 131 · FITIAVANA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (131, 'FITIAVANA', 'Lyrics131.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (131, 1, 'verse'), (131, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (131, 1, 1, 'Fitiavana,fitiavana,'),
    (131, 1, 2, '''Zay no ambaran''ny Filazantsara'),
    (131, 1, 3, 'O! tiava re ny namanao tahaka ny tenanao'),
    (131, 2, 1, 'Fitiavana,fitiavana,'),
    (131, 2, 2, '''Zay no ambaran''ny Filazantsara'),
    (131, 2, 3, 'Andriamanitra dia fitiavana Fitiavana');

-- ---- 132 · HASAMBARANA ETO AN-TANY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (132, 'HASAMBARANA ETO AN-TANY', 'lyrics132.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (132, 1, 'verse'), (132, 2, 'refrain'), (132, 3, 'verse'), (132, 4, 'refrain'), (132, 5, 'verse'), (132, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (132, 1, 1, 'Hasambarana eto an-tany'),
    (132, 1, 2, 'Moa misy ve zany?'),
    (132, 1, 3, 'Inona ary no atao?'),
    (132, 1, 4, 'Liana aho fa mba lazao'),
    (132, 2, 1, 'Mifampitantana hatrany Afrika'),
    (132, 2, 2, 'Mifampitanana any Argentine sy Meksika,'),
    (132, 2, 3, 'Any Eoropa,Chine,hatraty amintsika,'),
    (132, 2, 4, 'Mifampitanana'),
    (132, 3, 1, 'Hasambarana eto an-tany'),
    (132, 3, 2, 'Moa misy ve zany?'),
    (132, 3, 3, 'Eny,tiavo re Jeso,'),
    (132, 3, 4, 'Raisonao ny tànana'),
    (132, 4, 1, 'Mifampitantana hatrany Afrika'),
    (132, 4, 2, 'Mifampitanana any Argentine sy Meksika,'),
    (132, 4, 3, 'Any Eoropa,Chine,hatraty amintsika,'),
    (132, 4, 4, 'Mifampitanana'),
    (132, 5, 1, 'Hasambarana eto an-tany'),
    (132, 5, 2, 'Moa misy ve zany?'),
    (132, 5, 3, 'Ny Baiboly no vakio'),
    (132, 5, 4, 'Aoka hifampitanana'),
    (132, 6, 1, 'Mifampitantana hatrany Afrika'),
    (132, 6, 2, 'Mifampitanana any Argentine sy Meksika,'),
    (132, 6, 3, 'Any Eoropa,Chine,hatraty amintsika,'),
    (132, 6, 4, 'Mifampitanana');

-- ---- 133 · IZAHO MANANA SARIBAKOLY ROA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (133, 'IZAHO MANANA SARIBAKOLY ROA', 'lyrics133.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (133, 1, 'verse'), (133, 2, 'verse'), (133, 3, 'verse'), (133, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (133, 1, 1, 'Izaho manana saribakoly roa'),
    (133, 1, 2, 'Ianao anefa tsy manana'),
    (133, 1, 3, 'Saingy tiako ianao ka noho ''zany'),
    (133, 1, 4, 'Omeko anao ny anankiray'),
    (133, 2, 1, 'Izaho manana manga tsara roa'),
    (133, 2, 2, 'Ianao anefa tsy manana'),
    (133, 2, 3, 'Saingy tiako ianao ka noho ''zany'),
    (133, 2, 4, 'Omeko anao ny anankiray'),
    (133, 3, 1, 'Izaho manana paiso roa'),
    (133, 3, 2, 'Ianao anefa tsy manana'),
    (133, 3, 3, 'Saingy tiako ianao ka noho ''zany'),
    (133, 3, 4, 'Omeko anao ny anankiray'),
    (133, 4, 1, 'Izaho manana Baiboly roa'),
    (133, 4, 2, 'Ianao anefa tsy manana'),
    (133, 4, 3, 'Saingy tiako ianao ka noho ''zany'),
    (133, 4, 4, 'Omeko anao ny anankiray');

-- ---- 134 · TIAKO TOKOA 'ZAO TONTOLO 'ZAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (134, 'TIAKO TOKOA ''ZAO TONTOLO ''ZAO', 'lyrics134.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (134, 1, 'verse'), (134, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (134, 1, 1, 'Tiako tokoa ''Zao tontolo izao'),
    (134, 1, 2, 'Noharina mba hahasoa'),
    (134, 1, 3, 'Ahy sy anao Zandrin''i Jeso,'),
    (134, 1, 4, 'Isika tena tiany'),
    (134, 2, 1, 'Hianao tiany Izaho tiany'),
    (134, 2, 2, 'Endrey ''zany fitiavany'),
    (134, 2, 3, '''Zao rehetra àry ''zao ''zay tsara tokoa'),
    (134, 2, 4, 'Nataony ho ahy sy ho anao');

-- ---- 135 · TIAKO NY ANY AM-PIANGONANA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (135, 'TIAKO NY ANY AM-PIANGONANA', 'lyrics135.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (135, 1, 'verse'), (135, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (135, 1, 1, 'Tiako ny any am-piangonana'),
    (135, 1, 2, 'Mihira ny fitiavanao'),
    (135, 1, 3, 'Mihaino ny teny masina'),
    (135, 1, 4, 'Avy aminao ry Jeso'),
    (135, 2, 1, 'Tiako ny manao fanatitra'),
    (135, 2, 2, 'Izay omeko antsitrapo'),
    (135, 2, 3, 'Mba hisy maro hahafantatra'),
    (135, 2, 4, 'Ny Aminao ry Jeso');

-- ---- 136 · MAZOTO AHO MANKANY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (136, 'MAZOTO AHO MANKANY', 'lyrics136.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (136, 1, 'verse'), (136, 2, 'verse'), (136, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (136, 1, 1, 'Mazoto aho mankany am-piangonana'),
    (136, 1, 2, 'Fa tiako ny mihira sy ny mivavaka'),
    (136, 2, 1, 'Vakiako ny Baiboly fa tiako tokoa'),
    (136, 2, 2, 'Satria manoro ahy ny amin''i Jeso'),
    (136, 3, 1, 'Ny ho tahaka Anao no tiako Jeso'),
    (136, 3, 2, 'Ka hanampy ny hafa sy mba ho hendry koa');

-- ---- 137 · RAHA MIHIRA AO AM-PIANGONANA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (137, 'RAHA MIHIRA AO AM-PIANGONANA', 'lyrics137.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (137, 1, 'verse'), (137, 2, 'refrain'), (137, 3, 'verse'), (137, 4, 'refrain'), (137, 5, 'verse'), (137, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (137, 1, 1, 'Raha mihira ao am-piangonana'),
    (137, 1, 2, 'Dia mitsangana'),
    (137, 1, 3, 'Dia mipetraka isika handre ny tantara'),
    (137, 2, 1, 'Mihainoa tsara, rankizy, sao misy ny tsy heno re'),
    (137, 2, 2, 'Ary hiara-mitsangana izao isika rehetra'),
    (137, 3, 1, 'Ka rehefa manontany'),
    (137, 3, 2, 'Ny mpampianatra,'),
    (137, 3, 3, 'Ny tànana no atsangana mba hamaliana'),
    (137, 4, 1, 'Mihainoa tsara, rankizy, sao misy ny tsy heno re'),
    (137, 4, 2, 'Ary hiara-mitsangana izao isika rehetra'),
    (137, 5, 1, 'Miteny amin''iJesosy'),
    (137, 5, 2, 'Rehefa mivavaka'),
    (137, 5, 3, 'Dia aondrika ny loha mba hanaja an''i Jeso'),
    (137, 6, 1, 'Mihainoa tsara, rankizy, sao misy ny tsy heno re'),
    (137, 6, 2, 'Ary hiara-mitsangana izao isika rehetra');

-- ---- 138 · TAO AMIN'NY TEMPOLY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (138, 'TAO AMIN''NY TEMPOLY', 'lyrics138.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (138, 1, 'verse'), (138, 2, 'verse'), (138, 3, 'verse'), (138, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (138, 1, 1, 'Tao amin''Lay Tempoly izay tao Jerosalema'),
    (138, 1, 2, 'Nisy zaza nampianatra ny raby vory teo'),
    (138, 1, 3, 'Jeso Kristy ilay zaza'),
    (138, 1, 4, 'Ary izay nambarany'),
    (138, 1, 5, 'Dia naneho fahalalana'),
    (138, 1, 6, 'Fahendrena lalina'),
    (138, 2, 1, 'Tsy nahita an''i Jeso ny ray amandreniny'),
    (138, 2, 2, 'Very hevitra tokoa telo andro izy ireo'),
    (138, 2, 3, 'Tena gaga sy variana'),
    (138, 2, 4, 'Rehefa nahatazana'),
    (138, 2, 5, 'Ilay zaza sy ireo raby'),
    (138, 2, 6, 'Niaraka niresaka'),
    (138, 3, 1, 'Hoy Jesosy tamin''izay, raha namaly azy ireo'),
    (138, 3, 2, '''Zaho tsy maintsy hitoetra eto an-tranon''ny Raiko'),
    (138, 3, 3, 'Na dia mbola kely aza'),
    (138, 3, 4, 'Jeso dia vonona'),
    (138, 3, 5, 'Ny hanao ny asan-dRainy'),
    (138, 3, 6, 'Izay any an-danitra'),
    (138, 4, 1, 'Jeso zaza dia namaly ny fanontaniana'),
    (138, 4, 2, '''Zay napetraky ny raby liana nihaino Azy ery'),
    (138, 4, 3, 'Gaga loatra izy ireo'),
    (138, 4, 4, 'Noho ny valinteniny'),
    (138, 4, 5, 'Sy ny fahalemem-panahy'),
    (138, 4, 6, '''Zay nambabo fo tokoa');

-- ---- 139 · TRANON'I JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (139, 'TRANON''I JESO', 'lyrics139.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (139, 1, 'verse'), (139, 2, 'verse'), (139, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (139, 1, 1, 'Tranon''ny Jesosy,'),
    (139, 1, 2, 'Ity trano ity,'),
    (139, 1, 3, 'Tranon''i Jesosy ka tiako.'),
    (139, 2, 1, 'Tranon''i Jesosy,'),
    (139, 2, 2, 'Tranon''i Jeso,'),
    (139, 2, 3, 'Tranon''i Jeso ka hajaiko'),
    (139, 3, 1, 'Tranon''ny Jesosy,'),
    (139, 3, 2, 'Ity trano ity,'),
    (139, 3, 3, 'Tranon''i Jesosy koa aho');

-- ---- 140 · O! MBA MANOMEZA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (140, 'O! MBA MANOMEZA', 'lyrics140.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (140, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (140, 1, 1, 'O! mba manomeza, manomeza vola ho an''ny asan''ny Tomponao');

-- ---- 141 · TSY HO SORENA MIHINTSY IANAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (141, 'TSY HO SORENA MIHINTSY IANAO', 'lyrics141.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (141, 1, 'verse'), (141, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (141, 1, 1, 'Tsy ho sorena mihintsy ianao'),
    (141, 1, 2, 'Tsy ho sorena mihintsy ianao'),
    (141, 1, 3, 'Aoka re mba hanao fanandramana'),
    (141, 1, 4, 'Miaraka amin''ny Tompo ianao'),
    (141, 2, 1, 'Jeso ''zaho hanaraka Anao'),
    (141, 2, 2, 'Jeso ''zaho hanaraka Anao'),
    (141, 2, 3, 'Izay mitady fahasambarana'),
    (141, 2, 4, 'Dia hahita azy ao Aminao');

-- ---- 142 · JESOSY NANAO NY SAKAFO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (142, 'JESOSY NANAO NY SAKAFO', 'lyrics142.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (142, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (142, 1, 1, 'Jesosy nanao ny sakafo mahasoa,tena soa'),
    (142, 1, 2, 'Jesosy nanao ny sakafo mahasoa tokoa');

-- ---- 143 · TANTARA IZAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (143, 'TANTARA IZAO', 'lyrics143.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (143, 1, 'verse'), (143, 2, 'verse'), (143, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (143, 1, 1, '1.Tanatara izao (henoy),'),
    (143, 1, 2, 'Tanatara izao (henoy),'),
    (143, 1, 3, 'Tanatara izao ka mihainoa tsara'),
    (143, 2, 1, '2.Tadidinao ve (lazao),'),
    (143, 2, 2, 'Tadidinao ve (lazao),'),
    (143, 2, 3, 'Tadidinao ve ilay tantara teo ?'),
    (143, 3, 1, 'NB: 1. Alohan''ny tantara'),
    (143, 3, 2, '2. Aorian''ny tantara');

-- ---- 144 · MANDONA AM-BARAVARAM-POKO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (144, 'MANDONA AM-BARAVARAM-POKO', 'lyrics144.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (144, 1, 'verse'), (144, 2, 'verse'), (144, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (144, 1, 1, 'Mandona am-baravaram-poko ao'),
    (144, 1, 2, 'Satana loza be'),
    (144, 2, 1, 'Valiako tsy mihambahamba hoe:'),
    (144, 2, 2, 'Jesosy efa ao'),
    (144, 2, 3, 'Tsy mamerina miantso'),
    (144, 2, 4, 'Fa lasa manalavitra'),
    (144, 3, 1, 'Mandona am-baravaran''ny fonao'),
    (144, 3, 2, 'Jesosy ka vohay!');

-- ---- 145 · ANJELY MAZAVA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (145, 'ANJELY MAZAVA', 'lyrics145.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (145, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (145, 1, 1, 'Anjely mazava no miambina ahy'),
    (145, 1, 2, 'Anjely mazava no eo anilako');

-- ---- 146 · RANKIZY Ô!
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (146, 'RANKIZY Ô!', 'lyrics146.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (146, 1, 'verse'), (146, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (146, 1, 1, 'Rankizy ô!'),
    (146, 1, 2, 'Raha manao fanatitra'),
    (146, 1, 3, 'Fantar izao:'),
    (146, 1, 4, 'Ataovy am-po'),
    (146, 1, 5, 'Aoka ho falifaly re'),
    (146, 1, 6, 'Sy ho miramirana'),
    (146, 1, 7, 'Ka hisaotra an''i Jeso'),
    (146, 1, 8, 'Hankasitraka'),
    (146, 2, 1, 'Tsarovy izao'),
    (146, 2, 2, 'Aoka tsy ho hadinoinao'),
    (146, 2, 3, 'Ny misaotra'),
    (146, 2, 4, 'Ilay Tomponao'),
    (146, 2, 5, 'Manome tsy tapaka'),
    (146, 2, 6, '''Zay rehetra ilainao'),
    (146, 2, 7, 'Vatana salama koa'),
    (146, 2, 8, 'Omeny avokoa');

-- ---- 147 · AVY ITY NY ALINA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (147, 'AVY ITY NY ALINA', 'lyrics147.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (147, 1, 'verse'), (147, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (147, 1, 1, 'Avy ity ny alina'),
    (147, 1, 2, 'Ka hatory ''zao'),
    (147, 1, 3, 'Jesosy ô henoinao'),
    (147, 1, 4, 'Ny fivavahako'),
    (147, 1, 5, 'Ô! tahio ny marary'),
    (147, 1, 6, '''Reo kamboty koa'),
    (147, 1, 7, 'Ireo mahantra maro be'),
    (147, 1, 8, 'Vonjeo re!'),
    (147, 2, 1, 'Atsory re ny tànanao'),
    (147, 2, 2, 'Ô! ry Jeso tia'),
    (147, 2, 3, 'Ny tebitebinay toneo'),
    (147, 2, 4, 'Ry Tompo ô jereo'),
    (147, 2, 5, 'Vangio,ampaherezo'),
    (147, 2, 6, 'Ireo zaza ireo'),
    (147, 2, 7, 'Ny alina lalovany'),
    (147, 2, 8, 'Arovanao');

-- ---- 148 · MISAOTRA ANAO 'ZAHAY JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (148, 'MISAOTRA ANAO ''ZAHAY JESO', 'lyrics148.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (148, 1, 'verse'), (148, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (148, 1, 1, 'Misaotra Anao ''zahay Jeso;'),
    (148, 1, 2, 'Satria Ianao dia tia anay'),
    (148, 1, 3, 'Ampio ''zahay mba ho hendry'),
    (148, 1, 4, 'Hankato ny didinao'),
    (148, 2, 1, 'Raha miampy indray ny taonanay,'),
    (148, 2, 2, 'Ny fanirianay,Jeso,'),
    (148, 2, 3, 'Hanompo Anao na mbola zaza,'),
    (148, 2, 4, 'Hatr''izao sy mandrakizay');

-- ---- 149 · ARAHABA! ARAHABA!
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (149, 'ARAHABA! ARAHABA!', 'lyrics149.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (149, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (149, 1, 1, 'Arahaba! Arahaba! Arahaba ianao!'),
    (149, 1, 2, 'Arahaba tratry ny nahaterahanao');

-- ---- 150 · ANKALAZAINTSIKA ANDROANY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (150, 'ANKALAZAINTSIKA ANDROANY', 'lyrics150.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (150, 1, 'verse'), (150, 2, 'refrain'), (150, 3, 'verse'), (150, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (150, 1, 1, 'Ankalazaintsika androany'),
    (150, 1, 2, 'Ny fetin ny ankizy iray'),
    (150, 1, 3, 'Iza anefa re izany ?'),
    (150, 1, 4, 'Lazao mba ho fantatray.'),
    (150, 2, 1, '[1 - Anaran ilay ankizy] no iantsoanao azy'),
    (150, 2, 2, 'Andro lehibe anio'),
    (150, 2, 3, 'Falifaly koa zahay'),
    (150, 2, 4, 'Miarahaba anao izao'),
    (150, 3, 1, '[2 - Ny taonan ilay ankizy] taona anao izao'),
    (150, 3, 2, 'ka misaora an i Jeso'),
    (150, 3, 3, 'Omeo ampifaliana'),
    (150, 3, 4, 'ho Azy Ny fanatitrao'),
    (150, 4, 1, 'Notahianao fahizay,'),
    (150, 4, 2, 'Ny ankizy, Jeso o'),
    (150, 4, 3, 'O! tahio koa [2 - Anaran ilay ankizy]'),
    (150, 4, 4, 'Araka ny fombanao.');

-- ---- 151 · HENOY ANGE
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (151, 'HENOY ANGE', 'lyrics151.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (151, 1, 'verse'), (151, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (151, 1, 1, 'Henoy ange ! Henoy ange !'),
    (151, 1, 2, 'Henoinareo ry vahoaka'),
    (151, 1, 3, 'Henoy ange ! Henoy ange !'),
    (151, 1, 4, 'Ny adin i Davida sy Goliata'),
    (151, 1, 5, 'Indray mandeha raha niady ny Isiraely,'),
    (151, 1, 6, 'dia toy olon-kanosa'),
    (151, 1, 7, 'Tena toran-kovitra'),
    (151, 1, 8, 'Ireo filistina kosa vonona sy nibitaka'),
    (151, 1, 9, 'Sahy nihaika fa i Goliata, no nianteherany'),
    (151, 2, 1, 'Henoy ange ! Henoy ange !'),
    (151, 2, 2, 'Henoinareo ry vahoaka'),
    (151, 2, 3, 'Henoy ange ! Henoy ange !'),
    (151, 2, 4, 'Ny anatra ho antsika eto izao'),
    (151, 2, 5, 'Raha niantsoanto i Goliata Sady nanantona,'),
    (151, 2, 6, 'Dia indro i Davida kely, Tamy nihazakazaka'),
    (151, 2, 7, 'Nasiany ny Antsamotady, tamin ny anaran i Jehovah'),
    (151, 2, 8, 'Hoho ny finoana, resy i Goliata,'),
    (151, 2, 9, 'Fa nandresy i Davida');

-- ---- 152 · NISY FIARA IZAY NATAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (152, 'NISY FIARA IZAY NATAO', 'lyrics152.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (152, 1, 'verse'), (152, 2, 'refrain'), (152, 3, 'verse'), (152, 4, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (152, 1, 1, 'Nisy fiara zay natao'),
    (152, 1, 2, 'tao ambony Neily'),
    (152, 1, 3, 'Zazakely zay no tao,'),
    (152, 1, 4, 'Nambenan ny anjely'),
    (152, 1, 5, 'O, matoria, Mosesy, matoria'),
    (152, 2, 1, 'Ny Tompo mila anao'),
    (152, 2, 2, 'Hanao ny asany'),
    (152, 2, 3, 'Ny Tompo mila anao'),
    (152, 2, 4, 'Hanao ny asany'),
    (152, 3, 1, 'Tao anaty fiara tao,'),
    (152, 3, 2, 'Mosesy natory'),
    (152, 3, 3, 'Nisy annjely niambina,'),
    (152, 3, 4, 'Zay niaro azy'),
    (152, 3, 5, 'Mitomboa tsara, Mosesy kely o'),
    (152, 4, 1, 'Ny Tompo mila anao'),
    (152, 4, 2, 'sy mila ahy koa.'),
    (152, 4, 3, 'Ny Tompo mila anao'),
    (152, 4, 4, 'sy mila ahy koa.');

-- ---- 153 · JONA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (153, 'JONA', 'lyrics153.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (153, 1, 'verse'), (153, 2, 'verse'), (153, 3, 'verse'), (153, 4, 'verse'), (153, 5, 'verse'), (153, 6, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (153, 1, 1, 'Henoinareo ange ity tantara iray :'),
    (153, 1, 2, 'Jona dia tovolahy nirahin Andriamanitra'),
    (153, 1, 3, 'Hitory ao Ninive;'),
    (153, 1, 4, 'Hilaza sy hampahafantatra ny hafatry ny Ray'),
    (153, 2, 1, 'Tsy nankato Jona, indrisy indrisy,'),
    (153, 2, 2, 'Fa lalankafa indray no indro fa nizorany,'),
    (153, 2, 3, 'Zay tiany no nataony'),
    (153, 2, 4, 'Ny hafatra tsy nentiny fa he nandositra izy.'),
    (153, 3, 1, 'Tian Andriamanitra hanarina i Jona'),
    (153, 3, 2, 'Ka rivo-doza be no indro fa nalefany'),
    (153, 3, 3, 'Nahatsiaro tena i Jona,'),
    (153, 3, 4, 'Naneho fibebahana, Niaiky ny hadisoany'),
    (153, 4, 1, 'Ny alaolana any anaty rano, Natsipy i Jona'),
    (153, 4, 2, 'mba hampitsahatra indray ny tafiotra'),
    (153, 4, 3, 'Io trondro lehibe iray'),
    (153, 4, 4, 'Nitelina an i Jona'),
    (153, 5, 1, 'Tsy maty i Jona tao anaty trondro'),
    (153, 5, 2, 'Fa io nivavaka, nana-pakevitra indray ny hanka ny Tompo'),
    (153, 5, 3, 'Handeha ho any Ninive'),
    (153, 5, 4, 'Hitory sy hanompo'),
    (153, 6, 1, 'Telo andro avy eo indry ery Jona'),
    (153, 6, 2, 'Fa tafa-petraka tsy lavitra morona'),
    (153, 6, 3, 'Ka dia nitsangana izy'),
    (153, 6, 4, 'Handeha ho any Ninive, Hitory ao antanana');

-- ---- 154 · INDRAY HARIVA IZAY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (154, 'INDRAY HARIVA IZAY', 'lyrics154.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (154, 1, 'verse'), (154, 2, 'verse'), (154, 3, 'verse'), (154, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (154, 1, 1, 'Indray hariva izay'),
    (154, 1, 2, 'Raha nidina mba handro,'),
    (154, 1, 3, 'Ny andriam-bavy izay tsara tarehy'),
    (154, 1, 4, 'Zanaky ny mpanjaka lehibe'),
    (154, 1, 5, 'Dia nahita fiara kely zozoro'),
    (154, 2, 1, 'Tiako io fiara io,'),
    (154, 2, 2, 'Ndeha alao re mba ho ahy'),
    (154, 2, 3, 'Hijereko izay ao anatiny,'),
    (154, 2, 4, 'Hoy ny andriambavy efa faly ery'),
    (154, 2, 5, 'Inona ary moa ? Toa zazakely soa ?'),
    (154, 3, 1, 'Nitomany lay zaza'),
    (154, 3, 2, 'Ka nangoraka ny fony,'),
    (154, 3, 3, 'Nahatsiaro ny didin i Farao,'),
    (154, 3, 4, 'Zaza hebreo ity mantsy ity izao.'),
    (154, 3, 5, 'Ontsa, Ontsa ery, raisiko ho ahy ity'),
    (154, 4, 1, 'Moa ve mila mpitaiza ? Misy azoko antsoina,'),
    (154, 4, 2, 'Hoy ny tenin ny anabaviny,'),
    (154, 4, 3, 'Izay naka faingana an-dreniny'),
    (154, 4, 4, 'Moa ve fantatrao ?'),
    (154, 4, 5, 'Mosesy anie no tao');

-- ---- 155 · ANDRIAMANITRA NAHITA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (155, 'ANDRIAMANITRA NAHITA', 'lyrics155.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (155, 1, 'verse'), (155, 2, 'refrain'), (155, 3, 'verse'), (155, 4, 'refrain'), (155, 5, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (155, 1, 1, 'Andriamanitra nahita fa nitombo ny haratsiana'),
    (155, 1, 2, 'Tezitra sy tia tena ireo olombelona'),
    (155, 1, 3, 'Ho saziako nefa aoka kely aloha i Noa,tsotra fo sy marina'),
    (155, 1, 4, 'Dia ho vonjeko izy sy ireo ankohonany'),
    (155, 2, 1, 'Manamboara sambo fiara manana rihana.'),
    (155, 2, 2, 'kingakinga i Noa nandray ireo fitaovana'),
    (155, 2, 3, 'Panpan pan panpan panpan, i Noa namantsika.'),
    (155, 2, 4, 'pan, pan pan, pan pan, pan zay no feo henonao'),
    (155, 3, 1, 'Gaga zendana daholo ireo mpiray tanaana'),
    (155, 3, 2, 'Biby kely sy lehibe no indro mi-tandahatra'),
    (155, 3, 3, 'Bimbambim bam bimbam boum indro hitanao mandeha'),
    (155, 3, 4, 'bim bam, bim bam bim bamboum elefanta ngeza be'),
    (155, 3, 5, 'Indro koa ny vitsika ny vorona ny bibidia.'),
    (155, 4, 1, 'Tsara lamin i Noa tokoa re ireo biby'),
    (155, 4, 2, 'Dia nakaton Andriamanitra ny varavarana'),
    (155, 4, 3, 'Njao sasasasa be, latsaka ny orana Njao sasasasa be, miakatra ny rano be'),
    (155, 4, 4, 'Maty ringana an ivelany ireo vahoaka be'),
    (155, 5, 1, 'Noa nahazo fialofana ary koa fitahiana'),
    (155, 5, 2, 'Voavonjy avokoa ireo fianakaviana'),
    (155, 5, 3, 'Aoka ho toa an i Noa avokoa isik izao'),
    (155, 5, 4, 'Fa tsy ho ela dia ho rava izao tontolo izao raha Jesosy no fialofanao voavonjy ianao');

-- ---- 156 · ESTERA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (156, 'ESTERA', 'lyrics156.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (156, 1, 'verse'), (156, 2, 'verse'), (156, 3, 'verse'), (156, 4, 'verse'), (156, 5, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (156, 1, 1, 'Henoy ity tantara'),
    (156, 1, 2, 'Tantara soa'),
    (156, 1, 3, 'Tantaran''i Estera'),
    (156, 1, 4, 'Tena fandresena tokoa'),
    (156, 1, 5, 'Tantaran''i Estera'),
    (156, 1, 6, 'Mordekay no solon-drainy'),
    (156, 2, 1, 'Ny vadin''ny mpanjaka'),
    (156, 2, 2, 'Vasty izay'),
    (156, 2, 3, 'Tsy nanaiky ho'),
    (156, 2, 4, 'Tamin''ny fanasana iray'),
    (156, 2, 5, 'Tsy nanaiky hiseho'),
    (156, 2, 6, 'Fa nanda ilay mpanjaka'),
    (156, 3, 1, 'Indro fa tezitra àry'),
    (156, 3, 2, 'Ny mpanjaka'),
    (156, 3, 3, 'Noaroahina i Vasty'),
    (156, 3, 4, 'Tsy ho eo anatrehany'),
    (156, 3, 5, 'Noroahina i Vasty'),
    (156, 3, 6, 'Tsy ho vadin''ny mpanjaka'),
    (156, 4, 1, 'Estera no nasolo'),
    (156, 4, 2, 'An''i Vasty'),
    (156, 4, 3, 'Fa tsara tarehy izy'),
    (156, 4, 4, 'Noho ireo vehivevy teo'),
    (156, 4, 5, 'Fa tsara tarehy izy'),
    (156, 4, 6, 'Tena tian''ilay mpanjaka'),
    (156, 5, 1, 'Tena hendry Estera'),
    (156, 5, 2, 'No sady sahy'),
    (156, 5, 3, 'Namonjy firenena'),
    (156, 5, 4, 'Tamin''olon-dratsy fanahy'),
    (156, 5, 5, 'Namonjy firenena'),
    (156, 5, 6, 'Tamin''olon-doza be');

-- ---- 157 · INDRAY ANDRO IZAY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (157, 'INDRAY ANDRO IZAY', 'lyrics157.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (157, 1, 'verse'), (157, 2, 'verse'), (157, 3, 'verse'), (157, 4, 'verse'), (157, 5, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (157, 1, 1, 'Indray andro izay Maria'),
    (157, 1, 2, 'Sy Marta rahavaviny'),
    (157, 1, 3, 'Nampiantrano an''i Kristy'),
    (157, 1, 4, 'Ilay sakaiza tiany'),
    (157, 2, 1, 'Io mitoetra i Maria'),
    (157, 2, 2, 'An-tongotr''i Jeso tia'),
    (157, 2, 3, 'Ka mihaino faly ery'),
    (157, 2, 4, 'Nahazo anjara soa'),
    (157, 3, 1, 'Fa sahirana tokoa'),
    (157, 3, 2, 'Nahandro ny sakafony'),
    (157, 3, 3, 'Sy nanao ''zay hahasoa'),
    (157, 3, 4, 'Marta, ka he niantso'),
    (157, 4, 1, '"Tompo ô! mba avelao'),
    (157, 4, 2, 'Hanampy ahy re Maria'),
    (157, 4, 3, 'Fa tsy vita izay atao'),
    (157, 4, 4, 'Fa manahirana ery"'),
    (157, 5, 1, '"Marta,Marta!" hoy Jeso'),
    (157, 5, 2, '"Maro ahina ianao'),
    (157, 5, 3, 'Nefa zava-dray loha'),
    (157, 5, 4, 'No hany tena ilaina');

-- ---- 158 · DANIELA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (158, 'DANIELA', 'lyrics158.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (158, 1, 'verse'), (158, 2, 'verse'), (158, 3, 'verse'), (158, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (158, 1, 1, 'Fa didy jadona no he! navoaka;'),
    (158, 1, 2, 'Mpanjaka tokana no hiankohofana'),
    (158, 1, 3, '''Zay manda izany halatsaka'),
    (158, 1, 4, 'Ao an-davaka ''zay misy liona'),
    (158, 1, 5, 'Efa vonona ny handarapaka'),
    (158, 1, 6, 'Satria reraky ny hanoanana'),
    (158, 2, 1, 'Daniela sahy dia sahy ka tsy nihemotra'),
    (158, 2, 2, 'Maraina sy hariva dia io mivavaka'),
    (158, 2, 3, 'Amin''ilay Ray any an-danitra'),
    (158, 2, 4, '''Zay inoany sy itokiany'),
    (158, 2, 5, 'Kanjo nony hitany dia tapaka'),
    (158, 2, 6, 'Fa halatsaka ao anaty lavaka'),
    (158, 3, 1, 'Vonon-kandramatra ireo liona;'),
    (158, 3, 2, 'Fa tsy natahotra izany zatovolahy'),
    (158, 3, 3, 'Satria manana Andriamanitra'),
    (158, 3, 4, '''Zay matanjaka noho ny liona;'),
    (158, 3, 5, 'Tsy nihetsika fa tavela teo'),
    (158, 3, 6, 'Lasa mpankato ireo biby ireo'),
    (158, 4, 1, 'Nikombombava re ireo liona;'),
    (158, 4, 2, 'Voavonjy i Daniela, tena fahasambarana'),
    (158, 4, 3, 'Nandeha nody tany an-tranony'),
    (158, 4, 4, 'Satria hitafa olona marina'),
    (158, 4, 5, 'Andriamanitra dia manafaka'),
    (158, 4, 6, '''Zay rehetra mino toa an''i Daniela');

-- ---- 159 · IZY TELO MIANADAHY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (159, 'IZY TELO MIANADAHY', 'lyrics159.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (159, 1, 'verse'), (159, 2, 'verse'), (159, 3, 'verse'), (159, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (159, 1, 1, 'Izy telo mianadahy'),
    (159, 1, 2, '''Zay tao Betania'),
    (159, 1, 3, 'Maria,Marta,Lazarosy'),
    (159, 1, 4, 'Dia tena nifankatia'),
    (159, 2, 1, 'Kanjo tratry ny aretina'),
    (159, 2, 2, 'I Lazarosy io'),
    (159, 2, 3, 'Niharatsy hatrany dia maty'),
    (159, 2, 4, 'Indrisy tsy teo Jeso'),
    (159, 3, 1, 'Nony tonga Jesosy tia'),
    (159, 3, 2, 'Ilay sakaizany'),
    (159, 3, 3, 'Onena ny olony Izay'),
    (159, 3, 4, 'Ka dia nitomanay koa'),
    (159, 4, 1, '"Ry Lazarosy mivoaha"'),
    (159, 4, 2, 'Hoy ny antson''i Jeso'),
    (159, 4, 3, 'Dia indro izy nivoaka'),
    (159, 4, 4, 'He! Resy ny fasana');

-- ---- 160 · NY ZARIDAINAN'NY FOKO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (160, 'NY ZARIDAINAN''NY FOKO', 'lyrics160.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (160, 1, 'verse'), (160, 2, 'verse'), (160, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (160, 1, 1, 'Moa ve mba fantatrareo'),
    (160, 1, 2, '''Lay zaridainako'),
    (160, 1, 3, 'Maro ireo voninkazo izay maniry eo'),
    (160, 1, 4, 'Ny lisy sy ny pika tena kanto tokoa'),
    (160, 1, 5, 'Ny raozy manim-pofona isankarazany'),
    (160, 2, 1, 'Ny foko kely mantsy'),
    (160, 2, 2, 'Io zaridaina io'),
    (160, 2, 3, 'Jesosy no mikarakara sady Tompony'),
    (160, 2, 4, 'Ireo ahidratsy dia hongotany'),
    (160, 2, 5, 'Ka dia fatratra tokoa ny zaridainako.'),
    (160, 3, 1, 'Jeso Hianao irery'),
    (160, 3, 2, 'No hianteherako'),
    (160, 3, 3, 'Hanampy ahy mba handresy nyo-ta rehetra'),
    (160, 3, 4, 'Ka dia mitoera ao am-poko Ianao'),
    (160, 3, 5, 'Arovy tsy ho simba ilay zaridainako.');

-- ---- 161 · MAINTY,FOTSY,MAVO,MENA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (161, 'MAINTY,FOTSY,MAVO,MENA', 'lyrics161.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (161, 1, 'verse'), (161, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (161, 1, 1, 'Mainty re ny zaza Afrikana'),
    (161, 1, 2, 'Fotsibe ny Eropeana'),
    (161, 1, 3, 'Mavo ny zanaka Sinoa'),
    (161, 1, 4, 'Mena kosa ireo Indiana'),
    (161, 1, 5, 'Nefa Jeso tia ankizy re'),
    (161, 1, 6, 'Mitovy avokoa ireo'),
    (161, 2, 1, 'Dadanay dia mpamboly izao'),
    (161, 2, 2, 'Ny an''i Solo mpandrafitra'),
    (161, 2, 3, 'Dadanao dia mpanefy vy'),
    (161, 2, 4, 'Tantsaha ny dadan''i Maria'),
    (161, 2, 5, '''Reo ray sy renintsika koa'),
    (161, 2, 6, 'Tian''i Jesosy avokoa');

-- ---- 162 · NATAO MBA HIAHAINO NY SOFINAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (162, 'NATAO MBA HIAHAINO NY SOFINAO', 'lyrics162.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (162, 1, 'verse'), (162, 2, 'verse'), (162, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (162, 1, 1, 'Natao mba hiahino ny sofinao'),
    (162, 1, 2, 'Nefa raha satana no te ho re'),
    (162, 1, 3, 'Dia tapeno tsy ho voataona ianao'),
    (162, 1, 4, 'Dia ho faly ny Mpamonjy Lehibe'),
    (162, 2, 1, 'Ireo varavaran''ny masonao'),
    (162, 2, 2, 'Ara-nofo na am-panahy'),
    (162, 2, 3, 'Aoka re mba hositranin''i Jesosy'),
    (162, 2, 4, 'Na aiza misy anao mihazavà'),
    (162, 3, 1, 'Mba tandremo ihany koa ireo molotrao'),
    (162, 3, 2, 'Tsy handainga na hoe hamitaka'),
    (162, 3, 3, 'Teniteny foana izay fanao'),
    (162, 3, 4, 'Ajanony hahafaly an''i Jeso');

-- ---- 163 · FALY AHO MANADIO NY TAVA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (163, 'FALY AHO MANADIO NY TAVA', 'lyrics163.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (163, 1, 'verse'), (163, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (163, 1, 1, 'Faly aho manadio ny tava'),
    (163, 1, 2, 'Amin''ny savony dia hadio tokoa'),
    (163, 1, 3, 'Tongotra sy tanana sy loha,'),
    (163, 1, 4, 'Voadio avokoa'),
    (163, 2, 1, 'Raha ny fo kosa no maloto'),
    (163, 2, 2, 'Jeso tompo no mahay manadio'),
    (163, 2, 3, 'Izy no manaisotra ny loto'),
    (163, 2, 4, 'Ka ento aminy anio');

-- ---- 164 · HE MITSANGANA AHO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (164, 'HE MITSANGANA AHO', 'lyrics164.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (164, 1, 'verse'), (164, 2, 'verse'), (164, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (164, 1, 1, 'He mitsangana aho'),
    (164, 1, 2, 'Toy izao toy izao'),
    (164, 1, 3, 'Dia mijoro tsara'),
    (164, 1, 4, 'Fa jeso no nanao'),
    (164, 2, 1, 'Dia miodina aho'),
    (164, 2, 2, 'Toy izao toy izao'),
    (164, 2, 3, 'Mihodina tsara'),
    (164, 2, 4, 'Fa jeso no nanao'),
    (164, 3, 1, 'Dia mipetraka aho'),
    (164, 3, 2, 'Toy izao toy izao'),
    (164, 3, 3, 'Mipetraha tsara'),
    (164, 3, 4, 'Fa jeso no nana');

-- ---- 165 · RY JESOSIKO IRETO MASOKO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (165, 'RY JESOSIKO IRETO MASOKO', 'lyrics165.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (165, 1, 'verse'), (165, 2, 'verse'), (165, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (165, 1, 1, 'Ry jesosiko ireto masoko'),
    (165, 1, 2, 'Tsy hijery afatsy izay sitrakao'),
    (165, 1, 3, 'Ary vonona ireto sofiko'),
    (165, 1, 4, 'Handre ny feonao ''zay mamaiko tokoa'),
    (165, 2, 1, 'Inty ny vavako fa hanambara'),
    (165, 2, 2, 'Ny halehiben''ny fitiavanao'),
    (165, 2, 3, 'Vonona handeha ireto tongotro'),
    (165, 2, 4, 'Tsy hanao afatsy ny marina'),
    (165, 3, 1, '''Reto tanako sy ny talentako'),
    (165, 3, 2, 'Indro ampiasao ho anao ry Tompo'),
    (165, 3, 3, 'Ampifaliana no anolorako'),
    (165, 3, 4, 'Ho anao ny tenako sy ny fiainako');

-- ---- 166 · JESO TIA NO NANAO MASO ROA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (166, 'JESO TIA NO NANAO MASO ROA', 'lyrics166.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (166, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (166, 1, 1, 'Jeso tia no nanao maso roa'),
    (166, 1, 2, 'Mba ho ahy ny maso roa'),
    (166, 1, 3, 'Hijereko ireo zava-tsoa nataony ho ahy');

-- ---- 167 · IZAHO NOMEN'I JESOSY SOFINA KELY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (167, 'IZAHO NOMEN''I JESOSY SOFINA KELY', 'lyrics167.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (167, 1, 'verse'), (167, 2, 'verse'), (167, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (167, 1, 1, 'Izaho nomen''i jesosy'),
    (167, 1, 2, 'Sofina kely anankiroa'),
    (167, 1, 3, 'Izay tena sorobidy'),
    (167, 1, 4, 'Hihainoko ny zava-tsoa'),
    (167, 1, 5, 'Jesosy nanome ahy'),
    (167, 1, 6, 'Ireo sofiko hahafantarako'),
    (167, 1, 7, 'Hahalalako ny feony'),
    (167, 2, 1, 'Ny sofiko mihaino tsara'),
    (167, 2, 2, 'Ny teny soan''i Jesosy'),
    (167, 2, 3, 'Ireo.hira sy tantara'),
    (167, 2, 4, 'Sy kalokalon''ny vorona'),
    (167, 2, 5, 'Jesosy nanome ahy'),
    (167, 2, 6, 'Ireo sofiko hahafantarako'),
    (167, 2, 7, 'Hahalalako ny feony'),
    (167, 3, 1, 'Ny sofiko mihaino tsara'),
    (167, 3, 2, 'Ny teny soan''i Jesosy'),
    (167, 3, 3, 'Ireo.hira sy tantara'),
    (167, 3, 4, 'Sy kalokalon''ny vorona'),
    (167, 3, 5, 'Jesosy nanome ahy'),
    (167, 3, 6, 'Ireo sofiko hahafantarako'),
    (167, 3, 7, 'Hahalalako ny feony');

-- ---- 168 · TE HO SALAMA VE IANAO?
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (168, 'TE HO SALAMA VE IANAO?', 'lyrics168.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (168, 1, 'verse'), (168, 2, 'verse'), (168, 3, 'verse'), (168, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (168, 1, 1, 'Te ho salama ve ianao ?'),
    (168, 1, 2, 'Te ho salama ve ianao ?'),
    (168, 1, 3, 'Diovy tsara avokoa'),
    (168, 1, 4, 'Ny ao antokan-tranonao'),
    (168, 2, 1, 'Te ho salama ve ianao ?'),
    (168, 2, 2, 'Te ho salama ve ianao ?'),
    (168, 2, 3, 'Halaviro ny sigara y'),
    (168, 2, 4, 'Fadio koa ny toaka'),
    (168, 3, 1, 'Mbola misy anankiray'),
    (168, 3, 2, 'Mbola misy anankiray'),
    (168, 3, 3, 'Aleveno ny paraky'),
    (168, 3, 4, 'Fa manimba anao tokoa'),
    (168, 4, 1, 'Aza hadino nefa ity'),
    (168, 4, 2, 'Aza hadino anefa ity :'),
    (168, 4, 3, 'Jeso no Tompon''ny aina :'),
    (168, 4, 4, 'Manatona azy ''zao');

-- ---- 169 · NATAO HITEHAFANA NY TANANA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (169, 'NATAO HITEHAFANA NY TANANA', 'lyrics169.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (169, 1, 'verse'), (169, 2, 'verse'), (169, 3, 'verse'), (169, 4, 'verse'), (169, 5, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (169, 1, 1, 'Natao hitehafana ny tanana'),
    (169, 1, 2, 'Ary mba handraisana ny kilalao'),
    (169, 1, 3, 'Natao handehanana ny tongotra'),
    (169, 1, 4, 'Izay noforoninao , Jeso'),
    (169, 2, 1, 'Afaka mihetsika ny lohako'),
    (169, 2, 2, 'Afaka mamihina ny tanako'),
    (169, 2, 3, 'Afaka mihira koa ny vavako'),
    (169, 2, 4, 'Izay noforoninao , Jeso'),
    (169, 3, 1, 'Hihainoako anao izao ny sofiko'),
    (169, 3, 2, 'Hiderako anao.ireo molotro'),
    (169, 3, 3, 'Ary hitiavako anao ny fo'),
    (169, 3, 4, 'Izay noforoninao , Jeso'),
    (169, 4, 1, 'Mahagaga loatra, Jeso tiako !'),
    (169, 4, 2, 'Kanto loatra hisaorako anao'),
    (169, 4, 3, 'Ny nanaovanao zao tenako izao'),
    (169, 4, 4, 'Izay noforoninao , Jeso'),
    (169, 5, 1, 'Ndeha handohalika isika izao'),
    (169, 5, 2, 'Akambano ireo tananao'),
    (169, 5, 3, 'Ireo masonao koa akipio'),
    (169, 5, 4, 'Fa hisaotra an''i Jesosy tia');

-- ---- 170 · MASO VE NA TONGOTRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (170, 'MASO VE NA TONGOTRA', 'lyrics170.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (170, 1, 'verse'), (170, 2, 'verse'), (170, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (170, 1, 1, 'Maso ve na tongotra'),
    (170, 1, 2, 'hifampiteny hoe:'),
    (170, 1, 3, 'Tsy ilaina ny fisianao fa ampy aho?'),
    (170, 1, 4, 'Tsy ny maso sy ny tongotra no ''ndeha hifanao tsinotsinona moa ve ny vatana afaka mba mandeha na koa mba manoratra?'),
    (170, 2, 1, 'Raha ny sofina indray'),
    (170, 2, 2, 'Hiteny hanao hoe:'),
    (170, 2, 3, 'Nahoana aho no tsy mba maso ka hitazana'),
    (170, 2, 4, 'Moa ho reko ve hanakoako kipantsona sy anjomara raha maso ihany aho? ka ny maso mijery ny sofina mandre'),
    (170, 3, 1, 'Ary raha ny tongotra'),
    (170, 3, 2, 'No te ho orona'),
    (170, 3, 3, 'Dia hahantra indrindra zany izaho ka hitalaho'),
    (170, 3, 4, 'Ô! tsy mba izany no deraina f''izy rehetra sa ny ilaina mahasoa satria efa natao hahasoa antsika izy rehetra');

-- ---- 171 · ANANAKO RE
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (171, 'ANANAKO RE', 'lyrics171.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (171, 1, 'verse'), (171, 2, 'refrain'), (171, 3, 'verse'), (171, 4, 'refrain'), (171, 5, 'verse'), (171, 6, 'refrain'), (171, 7, 'verse'), (171, 8, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (171, 1, 1, 'Ananako re'),
    (171, 1, 2, 'Loha tsara be'),
    (171, 1, 3, 'Nomen''i Jesosy'),
    (171, 1, 4, 'Ô! tsara tarehy'),
    (171, 2, 1, 'Indro adoladolako ity lohako'),
    (171, 2, 2, 'Jesosy nanome, nanome ny lohako'),
    (171, 2, 3, 'Haleloia'),
    (171, 3, 1, 'Ananako re'),
    (171, 3, 2, 'Maso tsara be'),
    (171, 3, 3, 'Nomen''i Jesosy'),
    (171, 3, 4, 'Ô! tsara tarehy'),
    (171, 4, 1, 'Indro akipikipiko ''reto masoko'),
    (171, 4, 2, 'Jesosy nanome, nanome ny masoko'),
    (171, 4, 3, 'Haleloia'),
    (171, 5, 1, 'Ananako re'),
    (171, 5, 2, 'Tànana tsara be'),
    (171, 5, 3, 'Nomen''i Jesosy'),
    (171, 5, 4, 'Ô! tsara tarehy'),
    (171, 6, 1, 'Indro ahetsiketsiko ''reto tànako'),
    (171, 6, 2, 'Jesosy nanome, nanome ny tàanako'),
    (171, 6, 3, 'Haleloia'),
    (171, 7, 1, 'Ananako re'),
    (171, 7, 2, 'Tongotra tsara be'),
    (171, 7, 3, 'Nomen''i Jesosy'),
    (171, 7, 4, 'Ô! tsara tarehy'),
    (171, 8, 1, 'Indro andehanako ''reto tongotro'),
    (171, 8, 2, 'Jesosy nanome, nanome ny tongotro'),
    (171, 8, 3, 'Haleloia');

-- ---- 172 · NY SITRAKAO JESOSY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (172, 'NY SITRAKAO JESOSY', 'lyrics172.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (172, 1, 'verse'), (172, 2, 'verse'), (172, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (172, 1, 1, 'Natao mba hihaino ny sofinao'),
    (172, 1, 2, 'Nefa raha Satana no re'),
    (172, 1, 3, 'Dia tapeno tsy ho voataona ianao'),
    (172, 1, 4, 'Dia ho faly ny Mpamonjy Lehibe'),
    (172, 2, 1, 'Ireo varavaran''ny masonao'),
    (172, 2, 2, 'Ara-nofo na am-panahy'),
    (172, 2, 3, 'Aoka re mba hositranin''i Jesosy'),
    (172, 2, 4, 'Na aiza misy anao mihazavà'),
    (172, 3, 1, 'Mba tandremo ihany koa ireo molotrao'),
    (172, 3, 2, 'Tsy handainga na hoe hamitaka'),
    (172, 3, 3, 'Teniteny foana izay fanao'),
    (172, 3, 4, 'Ajanony hahafaly an''i Jeso');

-- ---- 173 · FANIRIANAY TOKOA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (173, 'FANIRIANAY TOKOA', 'lyrics173.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (173, 1, 'verse'), (173, 2, 'verse'), (173, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (173, 1, 1, 'Fanirianay tokoa'),
    (173, 1, 2, 'Raha ny sitraponay no to;'),
    (173, 1, 3, 'Nefa ao re ny Anao'),
    (173, 1, 4, 'Jeso, no hataonay izao'),
    (173, 2, 1, 'Mbola kely moa ny tena'),
    (173, 2, 2, 'Mbola osa tokoa ny saina'),
    (173, 2, 3, 'Fa ny fahendrena re'),
    (173, 2, 4, 'Jeso, no mba omeo anay'),
    (173, 3, 1, 'Vola tsy anananay'),
    (173, 3, 2, 'Fa ny lova any an-dantra'),
    (173, 3, 3, 'Nampanantenana anay'),
    (173, 3, 4, 'Ampy mba hahasambatra');

-- ---- 174 · AOKA ISIKA HO TSARA FANAHY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (174, 'AOKA ISIKA HO TSARA FANAHY', 'lyrics174.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (174, 1, 'verse'), (174, 2, 'verse'), (174, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (174, 1, 1, 'Aoka isika ho tsara fanahy'),
    (174, 1, 2, 'Tsy ho mpampijaly biby'),
    (174, 1, 3, 'Aoka isika ho tsara fanahy'),
    (174, 1, 4, 'Dia ho faly ery Jeso'),
    (174, 2, 1, 'Aoka isika ho tsara fanahy'),
    (174, 2, 2, 'Amin''ireo namantsika'),
    (174, 2, 3, 'Aoka isika ho tsara fanahy'),
    (174, 2, 4, 'Dia ho faly ery Jeso'),
    (174, 3, 1, 'Aoka isika mba ho mpankanto'),
    (174, 3, 2, 'Ny ray aman-drenintsika'),
    (174, 3, 3, 'Aoka isika mba ho mpankanto'),
    (174, 3, 4, 'Dia ho faly ery Jeso');

-- ---- 175 · AOKA HO HENDRY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (175, 'AOKA HO HENDRY', 'lyrics175.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (175, 1, 'verse'), (175, 2, 'verse'), (175, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (175, 1, 1, 'Ô! rankizy kely,'),
    (175, 1, 2, 'Aoka ho hendry ianao'),
    (175, 1, 3, 'Sady ho mirandava'),
    (175, 1, 4, 'Mahafinaritra'),
    (175, 2, 1, 'Ô! rankizy kely,'),
    (175, 2, 2, 'Mitandrema re'),
    (175, 2, 3, 'Mba tsy ho mpandainga'),
    (175, 2, 4, 'Fa ho marina e'),
    (175, 3, 1, 'Ô! rankizy kely,'),
    (175, 3, 2, 'Aoka hifankatia'),
    (175, 3, 3, 'Jeso no modely'),
    (175, 3, 4, 'Izy tena tia');

-- ---- 176 · TIAKO NY HITOVY TSARA AMIN'I JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (176, 'TIAKO NY HITOVY TSARA AMIN''I JESO', 'lyrics176.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (176, 1, 'refrain'), (176, 2, 'verse'), (176, 3, 'refrain'), (176, 4, 'verse'), (176, 5, 'refrain'), (176, 6, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (176, 1, 1, 'Tiako ny hitovy tsara'),
    (176, 1, 2, 'Amin''i Jesosy Kristy'),
    (176, 1, 3, 'Hiray lova sy anjara'),
    (176, 2, 1, 'Ny ho velona ho Azy'),
    (176, 2, 2, 'Sy hiasa toa Azy koa'),
    (176, 2, 3, 'Hankatoa sy hanaja'),
    (176, 2, 4, 'Mihevitra ny hanome'),
    (176, 3, 1, 'Tiako ny hitovy tsara'),
    (176, 3, 2, 'Amin''i Jesosy Kristy'),
    (176, 3, 3, 'Hiray lova sy anjara'),
    (176, 4, 1, 'Ny mivavaka isan''andro'),
    (176, 4, 2, 'Tia manampy koa ny hafa'),
    (176, 4, 3, 'Fony Jeso mbola zaza'),
    (176, 4, 4, 'Nitombo saina sy fitia'),
    (176, 5, 1, 'Tiako ny hitovy tsara'),
    (176, 5, 2, 'Amin''i Jesosy Kristy'),
    (176, 5, 3, 'Hiray lova sy anjara'),
    (176, 5, 4, 'Hatrety ka hatrary'),
    (176, 6, 1, 'Fony Jeso mbola zaza'),
    (176, 6, 2, 'Nampianarina ny hino'),
    (176, 6, 3, 'Hino Ilay Ray Tsitoha'),
    (176, 6, 4, '''Zay monina ao an-danitra ao');

-- ---- 177 · TENA SAMBATRA AHO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (177, 'TENA SAMBATRA AHO', 'lyrics177.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (177, 1, 'verse'), (177, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (177, 1, 1, 'Tena samabtra aho jeso'),
    (177, 1, 2, 'Isan''ireo ondrinao'),
    (177, 1, 3, 'Ny ho tia anao tokoa'),
    (177, 1, 4, 'No mba tarigetrako'),
    (177, 2, 1, 'Tsy handaingalainga aho'),
    (177, 2, 2, 'Tsy handray izay tsy ahy'),
    (177, 2, 3, 'Hiezaka aho ho mpankato'),
    (177, 2, 4, 'Sy ho zaza hendry');

-- ---- 178 · REHEFA MIANTSO I NENY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (178, 'REHEFA MIANTSO I NENY', 'lyrics178.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (178, 1, 'verse'), (178, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (178, 1, 1, 'Rehefa miantso i neny'),
    (178, 1, 2, 'Ka mana hoe:"Avia"'),
    (178, 1, 3, 'Dia mamaly "Eny " aho'),
    (178, 1, 4, 'Ka mankato'),
    (178, 2, 1, 'Rehefa miantso i neny'),
    (178, 2, 2, 'Ka mana hoe:"Avia"'),
    (178, 2, 3, 'Dia mamaly "Eny " aho'),
    (178, 2, 4, 'Faly jeso');

-- ---- 179 · TSARA DIA TSARA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (179, 'TSARA DIA TSARA', 'lyrics179.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (179, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (179, 1, 1, 'Tsara dia tsara ka mba tiako indrindra'),
    (179, 1, 2, 'Ny hitovy toetra amin''i Jeso');

-- ---- 180 · HENOY , INJANY MISY FEO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (180, 'HENOY , INJANY MISY FEO', 'lyrics180.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (180, 1, 'verse'), (180, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (180, 1, 1, 'Henoy injany misy feo'),
    (180, 1, 2, 'I neny no miantso anao'),
    (180, 1, 3, 'Valio haingana tokoa'),
    (180, 1, 4, 'Fa tian''i jesosy ny mankato'),
    (180, 2, 1, 'Rankizy moa henonareo'),
    (180, 2, 2, 'O! Faingáa fa antsoina'),
    (180, 2, 3, 'Kinga re mba miteny hoe:'),
    (180, 2, 4, '"Ahoana tompoko ô ", "ndreto izahay "');

-- ---- 181 · AOKA HO MARINA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (181, 'AOKA HO MARINA', 'lyrics181.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (181, 1, 'verse'), (181, 2, 'verse'), (181, 3, 'verse'), (181, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (181, 1, 1, 'Aoka ho marina'),
    (181, 1, 2, 'Malemy fanahy'),
    (181, 1, 3, 'Manampy ny hafa'),
    (181, 1, 4, 'Toa an''i Jeso tia'),
    (181, 2, 1, 'Aoka ho sambatra'),
    (181, 2, 2, 'Falifaly koa'),
    (181, 2, 3, 'Mihirà, mihobia'),
    (181, 2, 4, 'Fa ampian''i Jeso'),
    (181, 3, 1, 'Eny ampiany'),
    (181, 3, 2, 'Hahatandrina'),
    (181, 3, 3, 'Ny lalàna izay'),
    (181, 3, 4, 'Didim-pitiavana'),
    (181, 4, 1, 'Ô! iza avy no'),
    (181, 4, 2, 'Ho any an-danitra'),
    (181, 4, 3, 'Tsy iza fa ireo ''zay'),
    (181, 4, 4, 'Sakaizan''i Kristy');

-- ---- 182 · NY ADALA NO MANAO HOE
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (182, 'NY ADALA NO MANAO HOE', 'lyrics182.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (182, 1, 'verse'), (182, 2, 'verse'), (182, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (182, 1, 1, 'Ny adala no manao hoe'),
    (182, 1, 2, 'Tsy misy Andriamanitra'),
    (182, 1, 3, 'Ny adala no manao hoe'),
    (182, 1, 4, 'Tsy misy Andriamanitra'),
    (182, 1, 5, 'Ireo zava-boary iray manontolo'),
    (182, 1, 6, 'Dia asa tànany'),
    (182, 1, 7, 'Dia asa tànany'),
    (182, 2, 1, 'Na inona na inona ambarany'),
    (182, 2, 2, 'Rankizy mba tandremo re'),
    (182, 2, 3, 'Na inona na inona ambarany'),
    (182, 2, 4, 'Rankizy mba tandremo re'),
    (182, 2, 5, 'Ireo teny nianaranao'),
    (182, 2, 6, 'Tano ho ampinganao'),
    (182, 2, 7, 'Tano ho ampinganao'),
    (182, 3, 1, 'Jeso Zokinay malala ô'),
    (182, 3, 2, 'Indreto re ny zanakao'),
    (182, 3, 3, 'Te hanaraka ny teninao'),
    (182, 3, 4, 'Sy hanambara izany koa'),
    (182, 3, 5, 'Tarigetra soa tazoninay'),
    (182, 3, 6, 'Ny ho hendry sy mahay'),
    (182, 3, 7, 'Ny ho hendry sy mahay');

-- ---- 183 · TOMPO O! TANTANONAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (183, 'TOMPO O! TANTANONAO', 'lyrics183.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (183, 1, 'verse'), (183, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (183, 1, 1, 'Tompo ô! tantanonao'),
    (183, 1, 2, 'Tantano ny dia'),
    (183, 1, 3, 'Ho eo anatrehanao tsy haniasia'),
    (183, 1, 4, 'Eny an-dalana aleha'),
    (183, 1, 5, 'Misy ratsy marobe'),
    (183, 1, 6, 'Tazony aho re ry Jeso Tompo Lehibe'),
    (183, 2, 1, 'Fantatrao ny ho aviko'),
    (183, 2, 2, 'Misy tolona'),
    (183, 2, 3, 'Alamino avokoa mba ho vonona'),
    (183, 2, 4, 'Dia ho sambatra tokoa'),
    (183, 2, 5, 'Sy ho ampoky ny soa'),
    (183, 2, 6, 'Tazony aho re ry Jeso Tompo Lehibe');

-- ---- 184 · MOA NY ANKIZY MBA SAHIRANA ?
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (184, 'MOA NY ANKIZY MBA SAHIRANA ?', 'lyrics184.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (184, 1, 'verse'), (184, 2, 'verse'), (184, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (184, 1, 1, 'Moa ny ankizy mba sahirana ?'),
    (184, 1, 2, 'Moa ny ankizy mba be ahiahy'),
    (184, 1, 3, 'Mba sorena tokoa izahay'),
    (184, 1, 4, 'Raha mandrahona ny lanitray'),
    (184, 2, 1, 'Miezaka isan''andro izahay'),
    (184, 2, 2, 'Ny fianarana ho tia anay'),
    (184, 2, 3, 'Ho mazoto tsy ho kivy koa'),
    (184, 2, 4, 'Fa hikatsaka izay mahasoa'),
    (184, 3, 1, 'Raha lehibe, hanana asa izahay'),
    (184, 3, 2, 'Ka hanatrika tolona indray'),
    (184, 3, 3, 'Nefa Ilay Mpampahery mahay'),
    (184, 3, 4, 'No hitarika ny dianay');

-- ---- 185 · MISY LALANA MAHATAHOTRA ?
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (185, 'MISY LALANA MAHATAHOTRA ?', 'lyrics185.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (185, 1, 'verse'), (185, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (185, 1, 1, 'Misy làlana mahatahotra'),
    (185, 1, 2, 'Nefa misy antenaiko'),
    (185, 1, 3, 'Ny anjely tonga mitaratra'),
    (185, 1, 4, 'Izay rehetra alehako'),
    (185, 2, 1, 'Eo aloha Jesosy Mpitarika'),
    (185, 2, 2, 'Anilako koa ny Fanahy'),
    (185, 2, 3, 'Ny anjely tonga miambina'),
    (185, 2, 4, 'Ny anjely dia manodidina');

-- ---- 186 · HEREZO NY DIA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (186, 'HEREZO NY DIA', 'lyrics186.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (186, 1, 'verse'), (186, 2, 'refrain'), (186, 3, 'verse'), (186, 4, 'refrain'), (186, 5, 'verse'), (186, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (186, 1, 1, 'Herezo ny dia ka matokia'),
    (186, 1, 2, 'Tohizo ny ezakao Jeso momba anao'),
    (186, 2, 1, 'Jeso hitantana ny alehanao,raiso ny Fanahy ka matokia'),
    (186, 2, 2, 'Raiso ny tànany ka matokia'),
    (186, 3, 1, 'Manandrata feo ka mihirà'),
    (186, 3, 2, 'Aza kivy fa jereo Ilay Tomponao'),
    (186, 4, 1, 'Jeso hitantana ny alehanao,raiso ny Fanahy ka matokia'),
    (186, 4, 2, 'Raiso ny tànany ka matokia'),
    (186, 5, 1, 'Ataovy ny asa,eny vitao'),
    (186, 5, 2, 'Jesosy hanampy anao raha mino ianao'),
    (186, 6, 1, 'Jeso hitantana ny alehanao,raiso ny Fanahy ka matokia'),
    (186, 6, 2, 'Raiso ny tànany ka matokia');

-- ---- 187 · TOMPO Ô! FANTATRAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (187, 'TOMPO Ô! FANTATRAO', 'lyrics187.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (187, 1, 'verse'), (187, 2, 'refrain'), (187, 3, 'verse'), (187, 4, 'refrain'), (187, 5, 'verse'), (187, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (187, 1, 1, 'Tompo ô, Fantatrao izay ao amp-poko ao'),
    (187, 1, 2, 'Fantatrao ny antony raha mitomany aho'),
    (187, 2, 1, 'Tompo, fantatrao ny ao am-poko ao'),
    (187, 3, 1, 'Tompo ô, hitanao ny mba fiezahako'),
    (187, 3, 2, 'Ny zavatra rehetra hitanao avokoa'),
    (187, 4, 1, 'Tompo, fantatrao ny ao am-poko ao'),
    (187, 5, 1, 'Tompo ô, henonao izay fivavahako'),
    (187, 5, 2, 'Ny tsiambara teloko tehirizinao tokoa'),
    (187, 6, 1, 'Tompo, fantatrao ny ao am-poko ao');

-- ---- 188 · ANDRIAMANITRA MIAMBINA MANDRAKARIVA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (188, 'ANDRIAMANITRA MIAMBINA MANDRAKARIVA', 'lyrics188.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (188, 1, 'verse'), (188, 2, 'verse'), (188, 3, 'verse'), (188, 4, 'verse'), (188, 5, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (188, 1, 1, 'Raha mandositra Jakoba lavitra ny trano ny'),
    (188, 1, 2, 'Andriamanitra niambina azy teo an-dalana'),
    (188, 2, 1, 'Raha tao an-davaky ny liona Daniela fahizay'),
    (188, 2, 2, 'Andriamanitra niambina azy tsy haninona'),
    (188, 3, 1, 'Raha teraka tao Betlehema Jeso fahizay'),
    (188, 3, 2, 'Andriamanitra niambina Azy mandrakariva'),
    (188, 4, 1, 'Raha tao amin''ny fiara zozoro Mesesy'),
    (188, 4, 2, 'Andriamanitra niambina teo amin''ny Neily'),
    (188, 5, 1, 'Raha matory aho na milalao fantatro tokoa'),
    (188, 5, 2, 'Andriamanitra miambina ahy mandrakariva');

-- ---- 189 · RAHA SENDRA NY MANJO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (189, 'RAHA SENDRA NY MANJO', 'lyrics189.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (189, 1, 'verse'), (189, 2, 'refrain'), (189, 3, 'verse'), (189, 4, 'refrain'), (189, 5, 'verse'), (189, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (189, 1, 1, 'Raha sendra ny manjo'),
    (189, 1, 2, 'Hanaraka an''i Jeso'),
    (189, 1, 3, 'Raha falifaly fo'),
    (189, 1, 4, 'Hanaraka an''i Jeso'),
    (189, 1, 5, 'Na ratsy na soa'),
    (189, 1, 6, 'Hanaraka an''i Jeso'),
    (189, 2, 1, 'Na ho mora na ho mafy'),
    (189, 2, 2, 'Hanaraka Anao'),
    (189, 2, 3, 'Na hitsiky na hihafy'),
    (189, 2, 4, 'Hanaraka Anao'),
    (189, 2, 5, 'Ka avia rankizy ô!'),
    (189, 2, 6, 'Hanaraka an''i Jeso'),
    (189, 2, 7, 'Fa tsara Izy ô'),
    (189, 2, 8, 'Hanaraka an''i Jeso'),
    (189, 2, 9, 'Miandry Izy izao'),
    (189, 2, 10, 'Hanaraka an''i Jeso'),
    (189, 2, 11, 'No hirahiranay'),
    (189, 2, 12, 'Hanaraka an''i Jeso'),
    (189, 2, 13, 'No hirahiranay'),
    (189, 3, 1, 'Raha ory ny fanahy'),
    (189, 3, 2, 'Hanaraka an''i Jeso'),
    (189, 3, 3, 'Tsy misy mampanahy'),
    (189, 3, 4, 'Hanaraka an''i Jeso'),
    (189, 3, 5, 'Jesosy mitahy'),
    (189, 3, 6, 'Hanaraka an''i Jeso'),
    (189, 4, 1, 'Na ho mora na ho mafy'),
    (189, 4, 2, 'Hanaraka Anao'),
    (189, 4, 3, 'Na hitsiky na hihafy'),
    (189, 4, 4, 'Hanaraka Anao'),
    (189, 4, 5, 'Ka avia rankizy ô!'),
    (189, 4, 6, 'Hanaraka an''i Jeso'),
    (189, 4, 7, 'Fa tsara Izy ô'),
    (189, 4, 8, 'Hanaraka an''i Jeso'),
    (189, 4, 9, 'Miandry Izy izao'),
    (189, 4, 10, 'Hanaraka an''i Jeso'),
    (189, 4, 11, 'No hirahiranay'),
    (189, 4, 12, 'Hanaraka an''i Jeso'),
    (189, 4, 13, 'No hirahiranay'),
    (189, 5, 1, 'Tsy kizvy sanatria'),
    (189, 5, 2, 'Hanaraka an''i Jeso'),
    (189, 5, 3, 'Tsy mba haniasia'),
    (189, 5, 4, 'Hanaraka an''i Jeso'),
    (189, 5, 5, 'Jesosy befitia'),
    (189, 5, 6, 'Hanaraka an''i Jeso'),
    (189, 6, 1, 'Na ho mora na ho mafy'),
    (189, 6, 2, 'Hanaraka Anao'),
    (189, 6, 3, 'Na hitsiky na hihafy'),
    (189, 6, 4, 'Hanaraka Anao'),
    (189, 6, 5, 'Ka avia rankizy ô!'),
    (189, 6, 6, 'Hanaraka an''i Jeso'),
    (189, 6, 7, 'Fa tsara Izy ô'),
    (189, 6, 8, 'Hanaraka an''i Jeso'),
    (189, 6, 9, 'Miandry Izy izao'),
    (189, 6, 10, 'Hanaraka an''i Jeso'),
    (189, 6, 11, 'No hirahiranay'),
    (189, 6, 12, 'Hanaraka an''i Jeso'),
    (189, 6, 13, 'No hirahiranay');

-- ---- 190 · ENTO EO AMIN'I KRISTY NY ENTANAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (190, 'ENTO EO AMIN''I KRISTY NY ENTANAO', 'lyrics190.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (190, 1, 'verse'), (190, 2, 'verse'), (190, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (190, 1, 1, 'Ento eo amin''i Kristy'),
    (190, 1, 2, 'Ny entanao mavesatra ento eo Aminy'),
    (190, 1, 3, 'Manantona fa omeny'),
    (190, 1, 4, 'Ho anao ny fitsaharana'),
    (190, 2, 1, 'Ento eo amin''i Kristy'),
    (190, 2, 2, 'Ny zava-mahory izay tsy zakanao'),
    (190, 2, 3, 'Izy miahy anao tokoa'),
    (190, 2, 4, 'Apetraho Aminy avokoa'),
    (190, 3, 1, 'Ento eo amin''i Kristy'),
    (190, 3, 2, 'Ny entanao izao,izay hanohana anao'),
    (190, 3, 3, 'Eny, Izy hanampy anao'),
    (190, 3, 4, 'Ny herinao dia havaoziny');

-- ---- 191 · AZA MANAHY NY AMPITSO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (191, 'AZA MANAHY NY AMPITSO', 'lyrics191.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (191, 1, 'verse'), (191, 2, 'refrain'), (191, 3, 'verse'), (191, 4, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (191, 1, 1, 'Jereo iry vorona manidina iry'),
    (191, 1, 2, 'Tsy miasa na mitaon''an-tsompitra'),
    (191, 1, 3, 'Ny Ray an-danitra mamelon''azy'),
    (191, 2, 1, 'Tsy mainka va ianao ''zay zanany?'),
    (191, 2, 2, 'Koa aza manahy ny ampitso ianao'),
    (191, 2, 3, 'Ny Ray an-danitra dia tia anao'),
    (191, 2, 4, 'Ny entanao apetraho aminy'),
    (191, 3, 1, 'Jereo ny voninkazo eny an-tsaha'),
    (191, 3, 2, 'Tsy miasa na mamoly sanatria'),
    (191, 3, 3, 'Ny Ray an-danitra manafy azy'),
    (191, 4, 1, 'Tsy mainka va ianao ''zay zanany?'),
    (191, 4, 2, 'Koa aza manahy ny ampitso ianao'),
    (191, 4, 3, 'Ny Ray an-danitra dia tia anao'),
    (191, 4, 4, 'Ny entanao apetraho aminy');

-- ---- 192 · AROVY RE RY TOMPO TIA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (192, 'AROVY RE RY TOMPO TIA', 'lyrics192.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (192, 1, 'verse'), (192, 2, 'refrain'), (192, 3, 'verse'), (192, 4, 'refrain'), (192, 5, 'verse'), (192, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (192, 1, 1, 'Arovy re ry Tompo tia'),
    (192, 1, 2, 'Izahay mba tsy haniasia'),
    (192, 1, 3, 'Tantano izahay Kristy'),
    (192, 1, 4, 'Mba tsy ho solafaka ny dia'),
    (192, 2, 1, 'Tompo o!Tantano re'),
    (192, 2, 2, 'Na aiza na aiza lalana aleha'),
    (192, 2, 3, 'Tompo o!Tantano re'),
    (192, 2, 4, 'Fa Ianao no Tompo Lehibe'),
    (192, 3, 1, 'Tsy ampy raha ny herinay'),
    (192, 3, 2, 'Be ny ratsy izay manintona'),
    (192, 3, 3, 'Marefo ka ho lavo indray'),
    (192, 3, 4, 'Raha tafasaraka Aminao'),
    (192, 4, 1, 'Tompo o!Tantano re'),
    (192, 4, 2, 'Na aiza na aiza lalana aleha'),
    (192, 4, 3, 'Tompo o!Tantano re'),
    (192, 4, 4, 'Fa Ianao no Tompo Lehibe'),
    (192, 5, 1, 'Matoky Anao izahay'),
    (192, 5, 2, 'Ry Mpitaridalana mahay'),
    (192, 5, 3, 'Ianao no hasambaranay'),
    (192, 5, 4, 'Sy fiainanay mandrakzay'),
    (192, 6, 1, 'Tompo o!Tantano re'),
    (192, 6, 2, 'Na aiza na aiza lalana aleha'),
    (192, 6, 3, 'Tompo o!Tantano re'),
    (192, 6, 4, 'Fa Ianao no Tompo Lehibe');

-- ---- 193 · BE NY MANJO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (193, 'BE NY MANJO', 'lyrics193.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (193, 1, 'verse'), (193, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (193, 1, 1, 'Be ny manjo'),
    (193, 1, 2, 'Mandreraka ny fo'),
    (193, 1, 3, 'Jeso no jereo'),
    (193, 1, 4, 'Ny heriny ekeo'),
    (193, 1, 5, 'Raha be ny manjo'),
    (193, 1, 6, 'Mandreraka ny fo'),
    (193, 1, 7, 'Jesosy no jereo'),
    (193, 1, 8, 'Fa tia ny lalany ianareo'),
    (193, 2, 1, 'Ny zava-tsoa'),
    (193, 2, 2, 'Zay avy taminao'),
    (193, 2, 3, 'Isaorana Anao'),
    (193, 2, 4, 'Ry Tompo tia anay'),
    (193, 2, 5, 'FA ny fiainanay'),
    (193, 2, 6, 'Ankinina Aminao'),
    (193, 2, 7, 'Ka mba omeo anay'),
    (193, 2, 8, 'NY fitahianao');

-- ---- 194 · SAMBATRA,ENY SAMBATRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (194, 'SAMBATRA,ENY SAMBATRA', 'lyrics194.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (194, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (194, 1, 1, 'Sambatra,eny sambatra eo Aminao,Ray'),
    (194, 1, 2, 'Sambatra,eny sambatra fa tafaray'),
    (194, 1, 3, 'Sambatra,eny sambatra fa ny Sabata'),
    (194, 1, 4, 'No nampiray antsika indray Jeso'),
    (194, 1, 5, 'Ny sabata no marika izao'),
    (194, 1, 6, 'Amiko sy Aminao,ry Jeso'),
    (194, 1, 7, 'Ny Sabata no ahy sy Anao'),
    (194, 1, 8, 'Hatramin''izao ka ho mandrakizay');

-- ---- 195 · ANDRO MAHASAMBATRA TOKOA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (195, 'ANDRO MAHASAMBATRA TOKOA', 'lyrics195.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (195, 1, 'verse'), (195, 2, 'verse'), (195, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (195, 1, 1, 'Andro mahasambatra tokoa'),
    (195, 1, 2, 'Ny andro Sabata'),
    (195, 1, 3, 'Andro nomen''ny Tompontsika'),
    (195, 1, 4, 'Ka mahasoa tokoa'),
    (195, 2, 1, 'Natao ho fahafinaretantsika'),
    (195, 2, 2, 'HO fitsaharana'),
    (195, 2, 3, 'Andron''i Jeso Tompontsika'),
    (195, 2, 4, 'Ho fivavahana'),
    (195, 3, 1, 'Tsarovy re ny andro Sabata'),
    (195, 3, 2, 'Fa andro masina'),
    (195, 3, 3, 'Mitsahara,aza miasa'),
    (195, 3, 4, 'Fa andro masina');

-- ---- 196 · TONGA INDRAY NY SABATA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (196, 'TONGA INDRAY NY SABATA', 'lyrics196.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (196, 1, 'verse'), (196, 2, 'verse'), (196, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (196, 1, 1, 'Tonga indray ny Sabata izao,Tena andro fifalianay'),
    (196, 1, 2, 'Hiderana ''zany voninahitrao,Andriamanitray'),
    (196, 1, 3, 'Andro izay nitsaharanao'),
    (196, 1, 4, 'Mba ho fitsaharana ho anay'),
    (196, 1, 5, 'Tahanao sy hamasininao'),
    (196, 1, 6, 'Soa ho mandrakizay'),
    (196, 2, 1, 'Tonga indray ny Sabata izao,Tena andro fifalianay'),
    (196, 2, 2, 'Hiderana ''zany voninahitrao,Andriamanitray'),
    (196, 2, 3, 'Andro izay Nohamasininao'),
    (196, 2, 4, 'Ho tandreman''izay olonao'),
    (196, 2, 5, 'Mba handraisan-kery vaovao'),
    (196, 2, 6, 'Ho enti-manompo Anao'),
    (196, 3, 1, 'Tonga indray ny Sabata izao,Tena andro fifalianay'),
    (196, 3, 2, 'Hiderana ''zany voninahitrao,Andriamanitray'),
    (196, 3, 3, 'Andro izay fahatsiarovana'),
    (196, 3, 4, 'Tsy miova ho mandrakizay'),
    (196, 3, 5, 'Manda,hery,fiarovana'),
    (196, 3, 6, 'Nomenao ho anay');

-- ---- 197 · NDEHA RE HIFALY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (197, 'NDEHA RE HIFALY', 'lyrics197.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (197, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (197, 1, 1, 'Ndeha re Hifaly'),
    (197, 1, 2, 'Fa Sabata anio'),
    (197, 1, 3, 'Ndeha re Hifaly'),
    (197, 1, 4, 'Fa sabata anio');

-- ---- 198 · ANDRO SABATA FALY AHO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (198, 'ANDRO SABATA FALY AHO', 'lyrics198.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (198, 1, 'verse'), (198, 2, 'verse'), (198, 3, 'verse'), (198, 4, 'verse'), (198, 5, 'verse'), (198, 6, 'verse'), (198, 7, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (198, 1, 1, 'Andro Sabata faly aho mitsangatsangana'),
    (198, 1, 2, 'Handeha hizaha ny zavaboari''Andriamanitra'),
    (198, 2, 1, 'Indro misy hazo lava be sady tsara tarehy'),
    (198, 2, 2, 'Jehovah no nanao ahy, hoy izy nanome aloka'),
    (198, 3, 1, 'Anaty saha ny sahona iray mitsipika'),
    (198, 3, 2, 'Toa niteny hoe:Faly aho Izy namorona ahy'),
    (198, 4, 1, 'Ny voronkely iray ambonin''ny hazo'),
    (198, 4, 2, 'Mihira hoe:Faly aho Izy namorona ahy'),
    (198, 5, 1, 'Ny trondro anakiray anaty rano nitsambikina'),
    (198, 5, 2, 'Toa niteny hoe:Faly aho Izy namorona ahy'),
    (198, 6, 1, 'Toy ny hazo sy sahona,''reo biby hafa koa'),
    (198, 6, 2, 'Faly aho mihira hoe:Izy namorona ahy'),
    (198, 7, 1, 'Hariva ny andro,hody aho,ny foko faly'),
    (198, 7, 2, 'Misaotra ny Mpahary noho izay rehetra vitany');

-- ---- 199 · HATONIKO NY MPAMONJY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (199, 'HATONIKO NY MPAMONJY', 'lyrics199.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (199, 1, 'verse'), (199, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (199, 1, 1, 'Hatoniko ny Mpamonjiko'),
    (199, 1, 2, 'Endrey ny hafaliany'),
    (199, 1, 3, 'Tonga eto koa ny anjeliny'),
    (199, 1, 4, 'izao sabata anio izao'),
    (199, 2, 1, 'Ianao, Jeso, no Mpamonjiko'),
    (199, 2, 2, 'Nanome ''zao sabata izao'),
    (199, 2, 3, 'Ampianaro sy tariho'),
    (199, 2, 4, 'Ho mendrika ny lanitra');

-- ---- 200 · ENDREY MAHAFINARITRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (200, 'ENDREY MAHAFINARITRA', 'lyrics200.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (200, 1, 'verse'), (200, 2, 'verse'), (200, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (200, 1, 1, 'Endrey mahafinaritra'),
    (200, 1, 2, 'Ny sabata anio.'),
    (200, 1, 3, 'Ny rivotra soa sy madio'),
    (200, 1, 4, 'Manga ny lanitra'),
    (200, 2, 1, 'Njao misy fofo-manitra'),
    (200, 2, 2, 'Alefan''ny Raozy'),
    (200, 2, 3, 'Izay ao anaty vazy'),
    (200, 2, 4, 'Mahafinaritra'),
    (200, 3, 1, 'Andeha re hiangona,'),
    (200, 3, 2, 'Misaotra an''i Jeso'),
    (200, 3, 3, 'Ka hira re no venteso'),
    (200, 3, 4, 'Mba ho fisaorana.');

-- ---- 201 · TONGA NY SABATA RE
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (201, 'TONGA NY SABATA RE', 'lyrics201.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (201, 1, 'verse'), (201, 2, 'verse'), (201, 3, 'verse'), (201, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (201, 1, 1, 'Tonga ny Sabata re mifalia, rankizy maro be.'),
    (201, 1, 2, 'Hira lalandava izao'),
    (201, 1, 3, 'Toy izany no nanaovan''Andriamanitra azy'),
    (201, 2, 1, 'Ny alika kely manao hoe : o! o!'),
    (201, 2, 2, 'o! o! o! o! o! o!'),
    (201, 2, 3, 'Toy izany no nanaovan''Andriamanitra azy'),
    (201, 3, 1, 'Ny saka kely manao hoe : mia o!'),
    (201, 3, 2, 'mia o! mia o! mia o!'),
    (201, 3, 3, 'Toy izany no nanaovan''Andriamanitra azy'),
    (201, 4, 1, 'Ny ganagana manao hoe : ga!'),
    (201, 4, 2, 'ga! ga! ga! ga! ga! ga! ga!'),
    (201, 4, 3, 'Toy izany no nanaovan''Andriamanitra azy');

-- ---- 202 · ANDRO FITO NO NOMENA ANAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (202, 'ANDRO FITO NO NOMENA ANAO', 'lyrics202.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (202, 1, 'verse'), (202, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (202, 1, 1, 'Andro fito no nomena anao'),
    (202, 1, 2, 'Andro enina no andro iasanao'),
    (202, 1, 3, 'Ny fahafito andro masina,'),
    (202, 1, 4, 'Ndao ho ao antranon''i Jehovah'),
    (202, 1, 5, 'Hidera azy amin''ny fo tokoa'),
    (202, 2, 1, 'Ny Sabata, sambatra izahay'),
    (202, 2, 2, 'Andro maminay, fitsaharanay'),
    (202, 2, 3, 'Ny Baiboly fampianarana,'),
    (202, 2, 4, 'Reo tantara marobe fahizay,'),
    (202, 2, 5, 'Raki-tsarobidy nomena anay');

-- ---- 203 · 'REO ANDRO OMENAO JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (203, '''REO ANDRO OMENAO JESO', 'lyrics203.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (203, 1, 'verse'), (203, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (203, 1, 1, 'Reo andro omenao Jeso'),
    (203, 1, 2, 'Sy ny, herinadro fiasanay koa,'),
    (203, 1, 3, 'Andrenesanay ny feonao'),
    (203, 1, 4, '''zay nilazany famindrampo-nao'),
    (203, 1, 5, 'Ka isaoranay Anao, Tompo.'),
    (203, 2, 1, 'Ny Sabata ''zay natokanao'),
    (203, 2, 2, 'Mba ho andro-nao masina sy soa,'),
    (203, 2, 3, 'Ivorianay hianatra aminao'),
    (203, 2, 4, 'Ny tantaran''ny avotr''i Jeso,'),
    (203, 2, 5, 'Ka isaoranay Anao tokoa.');

-- ---- 204 · NY ANDRO SABATA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (204, 'NY ANDRO SABATA', 'lyrics204.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (204, 1, 'verse'), (204, 2, 'refrain'), (204, 3, 'verse'), (204, 4, 'refrain'), (204, 5, 'verse'), (204, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (204, 1, 1, 'Ny andro Sabata mahasambatra,'),
    (204, 1, 2, 'Fa andro ihaonana amin''ny Jeso'),
    (204, 2, 1, 'Akory ianao,'),
    (204, 2, 2, 'Akory re'),
    (204, 2, 3, 'Faly isika mifampiarahaba'),
    (204, 3, 1, 'Jeso ato am-poko ka dia faly aho'),
    (204, 3, 2, 'Hankalaza ny anarany masina'),
    (204, 4, 1, 'Akory ianao,'),
    (204, 4, 2, 'Akory re'),
    (204, 4, 3, 'Faly isika mifampiarahaba'),
    (204, 5, 1, 'Ho tandreman-tsika any andanitra indray'),
    (204, 5, 2, 'Ny Sabata, miaraka amin''ny Jeso'),
    (204, 6, 1, 'Akory ianao,'),
    (204, 6, 2, 'Akory re'),
    (204, 6, 3, 'Hoy Jesosykoa miarahaba anao');

-- ---- 205 · SABATA IZAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (205, 'SABATA IZAO', 'lyrics205.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (205, 1, 'verse'), (205, 2, 'refrain'), (205, 3, 'verse'), (205, 4, 'refrain'), (205, 5, 'verse'), (205, 6, 'refrain'), (205, 7, 'verse'), (205, 8, 'refrain'), (205, 9, 'verse'), (205, 10, 'refrain'), (205, 11, 'verse'), (205, 12, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (205, 1, 1, 'Sabata izao, tsy miasa izahay'),
    (205, 1, 2, 'Midera anao mpamorona,'),
    (205, 2, 1, 'falifaly izahay'),
    (205, 2, 2, 'Mahita anao Jeso'),
    (205, 3, 1, 'Ny lanitra mivelatra'),
    (205, 3, 2, 'Midera anao mpamorona,'),
    (205, 4, 1, 'falifaly izahay'),
    (205, 4, 2, 'Mahita anao Jeso'),
    (205, 5, 1, 'Ny vorona manidina'),
    (205, 5, 2, 'Midera anao mpamorona,'),
    (205, 6, 1, 'falifaly izahay'),
    (205, 6, 2, 'Mahita anao Jeso'),
    (205, 7, 1, 'Ny biby koa miriaria'),
    (205, 7, 2, 'Midera anao mpamorona,'),
    (205, 8, 1, 'falifaly izahay'),
    (205, 8, 2, 'Mahita anao Jeso'),
    (205, 9, 1, 'Vonikazo mamerovero'),
    (205, 9, 2, 'Midera anao mpamorona,'),
    (205, 10, 1, 'falifaly izahay'),
    (205, 10, 2, 'Mahita anao Jeso'),
    (205, 11, 1, 'Ny zanakao, sabata izao mivory'),
    (205, 11, 2, 'Midera anao mpamorona,'),
    (205, 12, 1, 'falifaly izahay'),
    (205, 12, 2, 'Mahita anao Jeso');

-- ---- 206 · DING, DONG, DING, DONG
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (206, 'DING, DONG, DING, DONG', 'lyrics206.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (206, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (206, 1, 1, 'Ding, Dong, Ding, Dong'),
    (206, 1, 2, 'Ding, O! henoy izao, sabata anio,'),
    (206, 1, 3, 'Ding, Dong, Ding, Dong, Ding'),
    (206, 1, 4, 'Aoka ho vonona re isika izao.');

-- ---- 207 · FALIFALY RE NY FO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (207, 'FALIFALY RE NY FO', 'lyrics207.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (207, 1, 'verse'), (207, 2, 'refrain'), (207, 3, 'verse'), (207, 4, 'refrain'), (207, 5, 'verse'), (207, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (207, 1, 1, 'Falifaly re ny fo'),
    (207, 1, 2, 'Mirana ny sainay koa'),
    (207, 1, 3, 'Tratr''izao sabata anio izao'),
    (207, 1, 4, 'Ka mihira hoe :'),
    (207, 2, 1, 'Hosana, Hosana'),
    (207, 2, 2, 'Ho anao, ry Avo indrindra o!'),
    (207, 2, 3, 'Ka Haleloia'),
    (207, 3, 1, 'Ny Sabatanao ry Ray'),
    (207, 3, 2, 'Dia nataonao ho anay'),
    (207, 3, 3, 'Handraisanay fitahiana'),
    (207, 3, 4, 'Faly izahay'),
    (207, 4, 1, 'Hosana, Hosana'),
    (207, 4, 2, 'Ho anao, ry Avo indrindra o!'),
    (207, 4, 3, 'Ka Haleloia'),
    (207, 5, 1, 'Rehefa mby any aminao'),
    (207, 5, 2, 'Izahay zanakao'),
    (207, 5, 3, 'Amin''ny sabata toy izao'),
    (207, 5, 4, 'Dia manandram-peo'),
    (207, 6, 1, 'Hosana, Hosana'),
    (207, 6, 2, 'Ho anao, ry Avo indrindra o!'),
    (207, 6, 3, 'Ka Haleloia');

-- ---- 208 · ISAN'ANDRO IZAHAY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (208, 'ISAN''ANDRO IZAHAY', 'lyrics208.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (208, 1, 'verse'), (208, 2, 'verse'), (208, 3, 'verse'), (208, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (208, 1, 1, 'Isan''andro izahay'),
    (208, 1, 2, 'Dia miomana tokoa'),
    (208, 1, 3, 'Fa miandry ny Sabata'),
    (208, 1, 4, 'Ka miasa tsara'),
    (208, 2, 1, 'Raha miposaka ny masoandro'),
    (208, 2, 2, 'Ny zoma tolakandro'),
    (208, 2, 3, 'dia efa madio avokoa'),
    (208, 2, 4, 'Ny zava-drehetra'),
    (208, 3, 1, 'Na fitafy, na sakafo'),
    (208, 3, 2, 'Efa vonona tokoa'),
    (208, 3, 3, 'Hafaliana, haravoana'),
    (208, 3, 4, 'No mameno ny fo'),
    (208, 4, 1, 'Hoy Jehovah : "Mahatsiarova'),
    (208, 4, 2, 'ilay andro sabata'),
    (208, 4, 3, 'Hamasino ny sabata'),
    (208, 4, 4, 'Fa andron''ny Tompo.');

-- ---- 209 · HO TONGA ILAY ANDRO MALAZA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (209, 'HO TONGA ILAY ANDRO MALAZA', 'lyrics209.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (209, 1, 'verse'), (209, 2, 'verse'), (209, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (209, 1, 1, 'Ho tonga ilay andro malaza hanatrehanay anao'),
    (209, 1, 2, 'Ho faly ny fonay hahita anao,'),
    (209, 1, 3, 'Ry Jeso Mpamonjy o!'),
    (209, 2, 1, 'Ho hamasinin''ny voavonjy any an-tany vaovao'),
    (209, 2, 2, 'Ny andro masin''ny Sabatanao'),
    (209, 2, 3, 'Ry Jeso mpamonjy o!'),
    (209, 3, 1, 'Mba raiso re ny fiderana asandratray aminao'),
    (209, 3, 2, 'Izao sabata ety antany izao,'),
    (209, 3, 3, 'Santatry ny rahatrizay.');

-- ---- 210 · NY SEKOLY SABATANAY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (210, 'NY SEKOLY SABATANAY', 'lyrics210.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (210, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (210, 1, 1, 'Ny Sekoly Sabatanay'),
    (210, 1, 2, 'Dia atrehin''i Jesosy'),
    (210, 1, 3, 'Faly aho raha mankao'),
    (210, 1, 4, 'Mahita an''i Jeso');

-- ---- 211 · NJAO NY ORA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (211, 'NJAO NY ORA', 'lyrics211.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (211, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (211, 1, 1, 'Njao ny ora tik tak tik tak'),
    (211, 1, 2, 'Manaitra anao'),
    (211, 1, 3, 'Njao ny ora tik tak tik tak'),
    (211, 1, 4, 'Miantso hoe "andao"');

-- ---- 212 · ATREHONAO JESO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (212, 'ATREHONAO JESO', 'lyrics212.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (212, 1, 'verse'), (212, 2, 'verse'), (212, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (212, 1, 1, 'Atrehonao Jeso'),
    (212, 1, 2, 'Ny fianaranay'),
    (212, 1, 3, 'Midira ao am-po,'),
    (212, 1, 4, 'Tomoera aminay'),
    (212, 2, 1, 'Ireo lesona'),
    (212, 2, 2, 'Hianaranay'),
    (212, 2, 3, 'O! raketo ao'),
    (212, 2, 4, 'am-ponay, ry Ray'),
    (212, 3, 1, 'Jeso zokinay'),
    (212, 3, 2, 'Hazony izahay'),
    (212, 3, 3, 'Hanaraka anao,'),
    (212, 3, 4, 'Hatramin''izao');

-- ---- 213 · AMPIRIMIKO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (213, 'AMPIRIMIKO', 'lyrics213.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (213, 1, 'verse'), (213, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (213, 1, 1, 'Ampirimiko ny fitaovako'),
    (213, 1, 2, 'Efa hody izahay'),
    (213, 1, 3, 'Ampirimiko ny fitaovako'),
    (213, 1, 4, 'Tsy ho very na iray'),
    (213, 2, 1, 'Ndao hivoaka mora ry ry, namako.'),
    (213, 2, 2, 'Tsy mirotoroto be,'),
    (213, 2, 3, 'Fa zanak''Andriamanitra,'),
    (213, 2, 4, 'Tia filaminana');

-- ---- 214 · MIEZAKA AHO HAMONJY NY FOTOANA MARINA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (214, 'MIEZAKA AHO HAMONJY NY FOTOANA MARINA', 'lyrics214.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (214, 1, 'verse'), (214, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (214, 1, 1, 'Miezaka aho hamonjy ny fotoana marina'),
    (214, 1, 2, 'Rehefa mankany ampiangonana hivavaka'),
    (214, 2, 1, 'Vimbiniko ny Baiboly sy ny lesona'),
    (214, 2, 2, 'Mba hianarako ireo tantaran''i Jeso.');

-- ---- 215 · TIK TAK
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (215, 'TIK TAK', 'lyrics215.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (215, 1, 'verse'), (215, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (215, 1, 1, 'Tik tak, Tik tak tonga ny fotoan''izao'),
    (215, 1, 2, 'Tik tak, Tik tak, Tik tak Tonga ny fotoan''izao'),
    (215, 1, 3, 'Tik tak, Tik tak ka hanomboka izao ka'),
    (215, 1, 4, 'Tik tak, Tik tak Sekoly sabata'),
    (215, 1, 5, 'Tik tak, Tik tak faly aho manatrika'),
    (215, 2, 1, 'Tik tak, Tik tak tonga ny fotoan''izao'),
    (215, 2, 2, 'Tik tak, Tik tak, Tik tak hihira sy hivavaka'),
    (215, 2, 3, 'Tik tak, Tik tak isika manatrika'),
    (215, 2, 4, 'Tik tak, Tik tak dia hiresaka ny momba an''i Jesosy');

-- ---- 216 · ATREHONAO RY TOMPONAY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (216, 'ATREHONAO RY TOMPONAY', 'lyrics216.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (216, 1, 'verse'), (216, 2, 'verse'), (216, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (216, 1, 1, 'Atrehonao, ry Tomponay, ny fianarany'),
    (216, 1, 2, 'omeo tsilotsaina re sy fahendrena koa'),
    (216, 1, 3, 'omeo tsilotsaina re'),
    (216, 1, 4, 'sy fahendrena koa'),
    (216, 2, 1, 'Tahio ny mpampianatray'),
    (216, 2, 2, 'Hanao ny sitrakao,'),
    (216, 2, 3, 'Hampianatra sy hanabe'),
    (216, 2, 4, 'Anay ho olonao'),
    (216, 3, 1, 'Izay rehetra ataonay'),
    (216, 3, 2, 'ampiangonanay'),
    (216, 3, 3, 'Ho voninahitrao anie,'),
    (216, 3, 4, 'Jesosy Tomponay');

-- ---- 217 · NDI NDAO NDI NDAO LAKOLOSY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (217, 'NDI NDAO NDI NDAO LAKOLOSY', 'lyrics217.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (217, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (217, 1, 1, 'Ndi Ndao Ndi Ndao Lakolosy'),
    (217, 1, 2, 'Ndi Ndao Ndi Ndao renao ve?'),
    (217, 1, 3, 'Ndi Ndao Ndi Ndao Lakolosy'),
    (217, 1, 4, 'Sekoly Sabata izao');

-- ---- 218 · MANGINA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (218, 'MANGINA', 'lyrics218.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (218, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (218, 1, 1, 'Mangina ianao'),
    (218, 1, 2, 'Sekoly sabata izao'),
    (218, 1, 3, 'Mangina ianao'),
    (218, 1, 4, 'Henoy Jesosy miteny');

-- ---- 219 · FALY IZAHAY MANDRAY ANAREO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (219, 'FALY IZAHAY MANDRAY ANAREO', 'lyrics219.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (219, 1, 'verse'), (219, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (219, 1, 1, 'Faly izahay'),
    (219, 1, 2, 'Mandray anareo'),
    (219, 1, 3, 'Tonga soa amantsara eto'),
    (219, 1, 4, 'eto amin''ny sekoly sabata'),
    (219, 1, 5, 'Arahaba tongasoa'),
    (219, 2, 1, 'Faly Jesosy'),
    (219, 2, 2, 'Mahita anareo'),
    (219, 2, 3, 'Tonga soa amantsara eto'),
    (219, 2, 4, 'eto amin''ny sekoly sabata'),
    (219, 2, 5, 'Arahaba tongasoa');

-- ---- 220 · EFA AKAIKY NY ORA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (220, 'EFA AKAIKY NY ORA', 'lyrics220.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (220, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (220, 1, 1, 'Efa akaiky ny ora, tik,tak tik,tak'),
    (220, 1, 2, 'Hoy ny famantaranadro, tik,tak'),
    (220, 1, 3, 'Miainga izao, tik,tak tik,tak'),
    (220, 1, 4, 'Ho any amin''ny sekoly sabata vonona');

-- ---- 221 · NY SEKOLY SABATA HIFARANA IZAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (221, 'NY SEKOLY SABATA HIFARANA IZAO', 'lyrics221.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (221, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (221, 1, 1, 'Ny sekoly sabata,'),
    (221, 1, 2, 'Hifarana izao'),
    (221, 1, 3, 'veloma, veloma mandra-pihaona indray'),
    (221, 1, 4, 'veloma, veloma mandra-pihaona indray');

-- ---- 222 · O ! TIAKO NY MIHIRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (222, 'O ! TIAKO NY MIHIRA', 'lyrics222.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (222, 1, 'verse'), (222, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (222, 1, 1, 'o! o! o! o! o! Tiako tokoa re ny mihira,'),
    (222, 1, 2, 'o! o! o! o! o! Tiako tokoa re ny mihira'),
    (222, 1, 3, 'Ny hira tiako tokoa sy mamiko'),
    (222, 1, 4, 'Dia ireo hiran''ny Baiboly'),
    (222, 1, 5, 'Fa mahasoa ny fiainako'),
    (222, 1, 6, 'Mamelona ny fo'),
    (222, 2, 1, 'o! o! o! o! o! Tiako tokoa re ny tantara,'),
    (222, 2, 2, 'o! o! o! o! o! Tiako tokoa re ny tantara'),
    (222, 2, 3, 'tiako sy mamiko ny baiboly,'),
    (222, 2, 4, 'tantara mahafinaritra ahy'),
    (222, 2, 5, 'Fa mahasoa ny fiainako'),
    (222, 2, 6, 'ireo tantara ambarany');

-- ---- 223 · MANORO ANAY NY HALEHA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (223, 'MANORO ANAY NY HALEHA', 'lyrics223.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (223, 1, 'verse'), (223, 2, 'refrain'), (223, 3, 'verse'), (223, 4, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (223, 1, 1, 'Manoro anay ny haleha isan''andro ny teninao'),
    (223, 1, 2, 'Manazava sy manitsy, manome fifaliana'),
    (223, 2, 1, 'Manatona an''i Jeso fa ho dioviny ny fonao'),
    (223, 2, 2, 'Ny sainao havaoziny, ny lanitra ho lovanao'),
    (223, 2, 3, 'olon''ny Kristy ianao efa tonga olombaovao'),
    (223, 3, 1, 'O! ry ory sy mijaly lavitra an''Andriamanitra'),
    (223, 3, 2, 'Mba minoa an''i Jesosy, manome fiainam-baovao'),
    (223, 4, 1, 'Manatona an''i Jeso fa ho dioviny ny fonao'),
    (223, 4, 2, 'Ny sainao havaoziny, ny lanitra ho lovanao'),
    (223, 4, 3, 'olon''ny Kristy ianao efa tonga olombaovao');

-- ---- 224 · FANTATRO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (224, 'FANTATRO', 'lyrics224.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (224, 1, 'verse'), (224, 2, 'verse'), (224, 3, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (224, 1, 1, 'Fantatro fa ny Tompo Jesosy'),
    (224, 1, 2, 'Dia tia ny ankizy rehetra'),
    (224, 1, 3, 'Misy anefa ny mitsipaka izany'),
    (224, 1, 4, 'Izaho kosa mino fa marina'),
    (224, 1, 5, 'satria voalazan''ny baiboly'),
    (224, 2, 1, 'Ny tenin''Andriamanitra dia'),
    (224, 2, 2, 'ilay teny fahamarinana;'),
    (224, 2, 3, 'Misy milaza fa angano ilay baiboly'),
    (224, 2, 4, 'Izaho mino fa tsy mamitaka'),
    (224, 2, 5, 'antsika akory Andriamanitra'),
    (224, 3, 1, 'Misy milaza fa eto ihany'),
    (224, 3, 2, 'Ny fiainantsika olombelona'),
    (224, 3, 3, 'Izaho anefa mino fa mbola misy koa'),
    (224, 3, 4, 'Fiainana soa any andanitra'),
    (224, 3, 5, 'dia ny fiainana Mandrakizay');

-- ---- 225 · MATIO-MARKA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (225, 'MATIO-MARKA', 'lyrics225.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (225, 1, 'verse'), (225, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (225, 1, 1, 'Matio Marka Lioka Jaona'),
    (225, 1, 2, 'Asan''ny Apostoly Romanina'),
    (225, 1, 3, 'Koritianina isa roa'),
    (225, 1, 4, 'Samy indreo avokoa'),
    (225, 1, 5, 'Titosy ary Filemona'),
    (225, 1, 6, 'Hebreo sy Jakoba'),
    (225, 1, 7, 'Petera isa roa'),
    (225, 1, 8, 'Jaona misy telo koa'),
    (225, 2, 1, 'Galatianina Efesianina'),
    (225, 2, 2, 'Filipianina Kolosianina'),
    (225, 2, 3, 'Tesalonianina isa roa'),
    (225, 2, 4, 'Timoty koa misy roa'),
    (225, 2, 5, 'Joda sy Apokalipsy'),
    (225, 2, 6, 'Reo no sisa voatanisa'),
    (225, 2, 7, 'Ao anaty bokinao'),
    (225, 2, 8, 'Dia ny Testameta Vaovao');

-- ---- 226 · HARENA SAROBIDY
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (226, 'HARENA SAROBIDY', 'lyrics226.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (226, 1, 'verse'), (226, 2, 'refrain'), (226, 3, 'verse'), (226, 4, 'refrain'), (226, 5, 'verse'), (226, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (226, 1, 1, 'Harena tena sarobidy'),
    (226, 1, 2, 'Ny Baiboly Masina'),
    (226, 1, 3, 'Fa ao no misy ireo ireo didy'),
    (226, 1, 4, 'Mitondra fiainana'),
    (226, 2, 1, 'Ny teninao Jeso tia'),
    (226, 2, 2, 'Tena sarobidy aminay'),
    (226, 2, 3, 'Hitarika ny mpania'),
    (226, 2, 4, 'Hiverina amin''ny Ray'),
    (226, 3, 1, 'Fa teny izay manazava'),
    (226, 3, 2, 'Ny haizina mitatao'),
    (226, 3, 3, 'Ka tiako ho re lalandava'),
    (226, 3, 4, 'Hitarika ahy izao'),
    (226, 4, 1, 'Ny teninao Jeso tia'),
    (226, 4, 2, 'Tena sarobidy aminay'),
    (226, 4, 3, 'Hitarika ny mpania'),
    (226, 4, 4, 'Hiverina amin''ny Ray'),
    (226, 5, 1, 'Izay ambaran''ny Baiboly'),
    (226, 5, 2, 'No fahamarinana'),
    (226, 5, 3, 'Handresena ny devoly'),
    (226, 5, 4, 'Ilay mpaka fanahy'),
    (226, 6, 1, 'Ny teninao Jeso tia'),
    (226, 6, 2, 'Tena sarobidy aminay'),
    (226, 6, 3, 'Hitarika ny mpania'),
    (226, 6, 4, 'Hiverina amin''ny Ray');

-- ---- 227 · INOANAO VE ?
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (227, 'INOANAO VE ?', 'lyrics227.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (227, 1, 'verse'), (227, 2, 'verse'), (227, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (227, 1, 1, 'Inoanao ve ? Inoanao ve ?'),
    (227, 1, 2, 'Tia ankizy anie Jeso, Ny Baiboly'),
    (227, 1, 3, 'Ny Baiboly no milaza izany re'),
    (227, 2, 1, 'Inoanao ve ? Inoanao ve ?'),
    (227, 2, 2, 'Fa mamonjy anie Jeso, Ny Baiboly'),
    (227, 2, 3, 'Ny Baiboly no milaza izany re'),
    (227, 3, 1, 'Inoanao ve ? Inoanao ve ?'),
    (227, 3, 2, 'Momba antsika anie Jeso, Ny Baiboly'),
    (227, 3, 3, 'Ny Baiboly no milaza izany re');

-- ---- 228 · GEN-EKSO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (228, 'GEN-EKSO', 'lyrics228.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (228, 1, 'verse'), (228, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (228, 1, 1, 'GenEksoLeviNom'),
    (228, 1, 2, 'Deotornom JosMpiRo'),
    (228, 1, 3, 'Sam''ray sam''roa Mpanj''ray mpan''roa'),
    (228, 1, 4, 'Tant''ray sy roa'),
    (228, 2, 1, 'EzNehemEsteJo'),
    (228, 2, 2, 'SalOhab'),
    (228, 2, 3, 'MpitoTon'),
    (228, 2, 4, 'IsaJereFitom Eze'),
    (228, 2, 5, 'DanHosJoe'),
    (228, 2, 6, 'AmosOba'),
    (228, 2, 7, 'Jona Mika'),
    (228, 2, 8, 'NahomHaba ZefaHagaZakaMala');

-- ---- 229 · RAHA HANORINA TRANO IANAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (229, 'RAHA HANORINA TRANO IANAO', 'lyrics229.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (229, 1, 'verse'), (229, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (229, 1, 1, 'Raha hanorina trano ianao'),
    (229, 1, 2, 'Aza atao ambony fasika'),
    (229, 1, 3, 'Na dia vitanao izy'),
    (229, 1, 4, 'Ary toa tsara ery'),
    (229, 1, 5, 'Tsy ho ela dia hirodana'),
    (229, 2, 1, 'Vatolampy no fidionao;'),
    (229, 2, 2, 'mafy ny fototra, tsy mihontsona'),
    (229, 2, 3, 'Na dia mikija ny orambe,'),
    (229, 2, 4, 'Ny tranonao ho azo antoka e!');

-- ---- 230 · TONGA IZAO NY ORA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (230, 'TONGA IZAO NY ORA', 'lyrics230.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (230, 1, 'verse'), (230, 2, 'refrain'), (230, 3, 'verse'), (230, 4, 'refrain'), (230, 5, 'verse'), (230, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (230, 1, 1, 'Mitsangana, tonga izao ny ora'),
    (230, 1, 2, 'Mandehana ry tanora !'),
    (230, 1, 3, 'Entonao ny hafa-pamonjena'),
    (230, 1, 4, 'Mba ho ren''izao tontolo izao'),
    (230, 2, 1, 'Faly tokoa ity zanakao,'),
    (230, 2, 2, 'Ry Mpamonjiko'),
    (230, 2, 3, 'Mba hanambara'),
    (230, 2, 4, 'Ny fitiavan''i Jeso'),
    (230, 3, 1, 'Mitoria amim-pahasahiana'),
    (230, 3, 2, 'Sy amin''ny fitiavana'),
    (230, 3, 3, 'An''i Jeso maty ho antsika'),
    (230, 3, 4, 'Resiny ny fahafatesana'),
    (230, 4, 1, 'Faly tokoa ity zanakao,'),
    (230, 4, 2, 'Ry Mpamonjiko'),
    (230, 4, 3, 'Mba hanambara'),
    (230, 4, 4, 'Ny fitiavan''i Jeso'),
    (230, 5, 1, 'Ambarao fa io Jesosy io'),
    (230, 5, 2, 'Tsy ho ela dia ho avy indray'),
    (230, 5, 3, 'Ka ny fonao aoka mba hadio'),
    (230, 5, 4, 'Handray ny fiainana mandrakizay'),
    (230, 6, 1, 'Ho falifaly ho finaritra'),
    (230, 6, 2, 'Ao andanitra'),
    (230, 6, 3, 'Mba hanambara'),
    (230, 6, 4, 'Ny fitiavan''i Jeso');

-- ---- 231 · TANO AHO, JESO !
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (231, 'TANO AHO, JESO !', 'lyrics231.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (231, 1, 'verse'), (231, 2, 'verse'), (231, 3, 'verse'), (231, 4, 'verse'), (231, 5, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (231, 1, 1, 'Tano aho Jeso, o!'),
    (231, 2, 1, 'Ho zanakao, ho zanakao.'),
    (231, 2, 2, 'Ho zanakao'),
    (231, 2, 3, 'Manoa anao'),
    (231, 3, 1, 'Ho irakao, Ho irakao'),
    (231, 3, 2, 'Ho irakao'),
    (231, 3, 3, 'hilaza Anao'),
    (231, 4, 1, 'Hanompo anao, hanompo anao'),
    (231, 4, 2, 'Hanompo anao'),
    (231, 4, 3, 'Mandrakizay'),
    (231, 5, 1, 'Tohano ny herinao');

-- ---- 232 · MANDEHANA MITORIA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (232, 'MANDEHANA MITORIA', 'lyrics232.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (232, 1, 'verse'), (232, 2, 'verse'), (232, 3, 'verse'), (232, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (232, 1, 1, 'Mandehana mitoria'),
    (232, 1, 2, 'Io no baiko ho anao'),
    (232, 1, 3, 'Aza kivy fa sahia,'),
    (232, 1, 4, 'Ny Mahery no momba anao'),
    (232, 2, 1, 'Mbola misy izay tsy mandre'),
    (232, 2, 2, 'Ao anaty haizina'),
    (232, 2, 3, 'Miantso mba ho reny'),
    (232, 2, 4, 'Sao dia tsiny ho anao'),
    (232, 3, 1, 'Fa ny Tompo mampahery'),
    (232, 3, 2, 'tsy misaraka aminao'),
    (232, 3, 3, 'Ka tadiavo ny olombery'),
    (232, 3, 4, 'Dia ho sambatra ianao'),
    (232, 4, 1, 'Mba ampio ireo mijaly,'),
    (232, 4, 2, 'sy mahantra, ory fo'),
    (232, 4, 3, 'Ndeha tsaboy ny marary,'),
    (232, 4, 4, 'Miezaha mba hanao soa.');

-- ---- 233 · TSY HANGINA AHO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (233, 'TSY HANGINA AHO', 'lyrics233.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (233, 1, 'verse'), (233, 2, 'verse'), (233, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (233, 1, 1, 'Tsy hangina aho, eny tsy hangina'),
    (233, 1, 2, 'Noho ny aminao ry Ziona o!'),
    (233, 1, 3, 'Ambara-piposaky ny andro'),
    (233, 1, 4, 'Hamiratra kanto tokoa'),
    (233, 1, 5, 'Ny herimpanahy ato anaty'),
    (233, 1, 6, 'Manery ahy hilaza hoe :'),
    (233, 1, 7, 'Tsy hangina aho, Tsy hangina aho'),
    (233, 1, 8, 'Raha mbola mitempo ny fo'),
    (233, 2, 1, 'Hitory ny hafa-pamonjena'),
    (233, 2, 2, 'omena anao ry Ziona o!'),
    (233, 2, 3, 'Hilazana anao ry Jerosalema o!'),
    (233, 2, 4, 'Ny fahamarinana koa'),
    (233, 2, 5, 'Izaho tsy hitsaha-miteny'),
    (233, 2, 6, 'Ilay endriny kanto sy soa'),
    (233, 2, 7, 'Tsy hangina aho, Tsy hangina aho'),
    (233, 2, 8, 'Raha mbola mitrmpo ny fo'),
    (233, 3, 1, 'Ny hira hiraiko ho faneva'),
    (233, 3, 2, 'Ventesin-tsika hatram''izao'),
    (233, 3, 3, 'Hanangan''anao ry salema,'),
    (233, 3, 4, 'Hanandratra ny anaranao'),
    (233, 3, 5, 'Hanandratr''anao ho fanilo'),
    (233, 3, 6, 'Hitaratr''izao rehetr''izao'),
    (233, 3, 7, 'Tsy hangina aho, Tsy hangina aho'),
    (233, 3, 8, 'Raha mbola mitrmpo ny fo');

-- ---- 234 · MANDEHANA MITORIA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (234, 'MANDEHANA MITORIA', 'lyrics234.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (234, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (234, 1, 1, 'Mandehana, mandehana mitoria'),
    (234, 1, 2, 'Mandehana, mandehana mitoria'),
    (234, 1, 3, 'Ka lazao ny tantaran''i Jesosy'),
    (234, 1, 4, 'Tantarao i Jesosy.');

-- ---- 235 · JEHOVAH NAMORONA NY HAZANDRANO LEHIBE
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (235, 'JEHOVAH NAMORONA NY HAZANDRANO LEHIBE', 'lyrics235.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (235, 1, 'verse'), (235, 2, 'verse'), (235, 3, 'verse'), (235, 4, 'verse'), (235, 5, 'verse'), (235, 6, 'verse'), (235, 7, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (235, 1, 1, 'Jehovah namorona ny hazandrano lehibe'),
    (235, 1, 2, 'Ao andranomasina,'),
    (235, 1, 3, 'Misaotra Tompo o!'),
    (235, 2, 1, 'Jehovah namorona ny elefanta'),
    (235, 2, 2, 'matanjaka tokoa'),
    (235, 2, 3, 'Misaotra Tompo o!'),
    (235, 3, 1, 'Jehovah namorona sakakely be lalao,'),
    (235, 3, 2, 'Mierotra moramora'),
    (235, 3, 3, 'Misaotra Tompo o!'),
    (235, 4, 1, 'Jehovah namorona ny bitro rehetra'),
    (235, 4, 2, 'Mitsambikimbikina'),
    (235, 4, 3, 'Misaotra Tompo o!'),
    (235, 5, 1, 'Jehovah namorona ondry izay manome'),
    (235, 5, 2, 'Volon''ondry fotsy'),
    (235, 5, 3, 'Tena malefaka'),
    (235, 6, 1, 'Jehovah namorona ireo gana marobe'),
    (235, 6, 2, 'fatra mpilalao rano'),
    (235, 6, 3, 'Misaotra Tompo o!'),
    (235, 7, 1, 'Jehovah namorona ireo gidro mailaka,'),
    (235, 7, 2, 'Mitsambikimbikina'),
    (235, 7, 3, 'Izay mitety hazo');

-- ---- 236 · JESO NANAO NY TRONDRO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (236, 'JESO NANAO NY TRONDRO', 'lyrics236.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (236, 1, 'verse'), (236, 2, 'verse'), (236, 3, 'verse'), (236, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (236, 1, 1, 'Jesosy nanao reo trondro maro be.'),
    (236, 1, 2, 'Izay mahavariana mba hevero ange,'),
    (236, 1, 3, 'Ao ny lehibe ao ny madinika'),
    (236, 1, 4, 'Ary maro be koa ireo karazany'),
    (236, 2, 1, 'Nataon''i Jeso tsara tarehy tokoa.'),
    (236, 2, 2, 'Mahafinaritra ery ny lokony,'),
    (236, 2, 3, 'misy zany manga, maintso, mena koa'),
    (236, 2, 4, 'Samy tsara tsara tokoa ireo karazany'),
    (236, 3, 1, 'Moa efa hitanao izireo.'),
    (236, 3, 2, 'Miriaria ao anaty rano,'),
    (236, 3, 3, 'Toa tiany ery zato fonenany'),
    (236, 3, 4, 'Nomen''ny Mpahary hitoerany'),
    (236, 4, 1, 'Jeso koa nano reo vorona'),
    (236, 4, 2, 'Izay manjak''eny amin''ny habakabaka'),
    (236, 4, 3, 'Nataony hamalifaly antsika'),
    (236, 4, 4, 'Jeso tianay ireo zava-boary');

-- ---- 237 · ZAVA-DEHIBE TOKOA NO HITA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (237, 'ZAVA-DEHIBE TOKOA NO HITA', 'lyrics237.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (237, 1, 'verse'), (237, 2, 'verse'), (237, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (237, 1, 1, 'Zava-dehibe tokoa hita ao an''ala ao'),
    (237, 1, 2, 'Mahagaga, mahaliana. Ataovy sary antsaina ange'),
    (237, 1, 3, 'Elefanta ngezabe, midoladola fandeha'),
    (237, 1, 4, 'Jereo reto zanany : Indreo manaraka ny reniny'),
    (237, 1, 5, 'Mahavariana fatratra, voarin''Andriamanitra'),
    (237, 2, 1, 'Zava-dehibe tokoa ny ao an-dranomasina ao'),
    (237, 2, 2, 'Mahagaga, mahaliana. Ataovy sary antsaina ange'),
    (237, 2, 3, 'Ireo Trondro ngeza be, mifamoivoy e!'),
    (237, 2, 4, 'Mampiseho fahaizana, ka kinga kinga sady mailaka'),
    (237, 2, 5, 'Mampiseho fahaizana, ka kinga kinga sady mailaka'),
    (237, 3, 1, 'Andrandrao ny lohanao, Jereo ity vorona.'),
    (237, 3, 2, 'Mahagaga, mahaliana. Ataovy sary antsaina ange'),
    (237, 3, 3, 'Io, misidintsidina, Hay ka hitsikitsika.'),
    (237, 3, 4, 'Tsara feo, Jereonareo : fa maila-mailaka ery mandihy'),
    (237, 3, 5, 'Tena mahavariana, voarin''Andriamanitra.');

-- ---- 238 · IREO LALOMENA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (238, 'IREO LALOMENA', 'lyrics238.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (238, 1, 'verse'), (238, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (238, 1, 1, 'Ireo lalomena anaty ony be,'),
    (238, 1, 2, 'Ireo Voronkely anaty ala,'),
    (238, 1, 3, 'Na ireo madinidinika na ny lehibe'),
    (238, 1, 4, 'Dia nomen''ny Tompo fahafahana'),
    (238, 1, 5, 'Ka omeo azy ny fahafahany'),
    (238, 1, 6, 'Na aiza na aiza no misy azy ireo.'),
    (238, 2, 1, 'Na ireo bitro haingana fandeha,'),
    (238, 2, 2, 'Na ny tanalahy tsy mba kingakinga'),
    (238, 2, 3, 'Na ireo madinidinika na ny lehibe'),
    (238, 2, 4, 'Dia nomen''ny Tompo fahafahana'),
    (238, 2, 5, 'Ka omeo azy ny fahafahany'),
    (238, 2, 6, 'Na aiza na aiza no misy azy ireo.');

-- ---- 239 · SOKATRA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (239, 'SOKATRA', 'lyrics239.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (239, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (239, 1, 1, 'Misy sokatra sy sahona mpihira'),
    (239, 1, 2, 'ary sakoririka maneno'),
    (239, 1, 3, 'Misy hala sy kankana ary orana'),
    (239, 1, 4, 'Ampototry ny hazo malahelo'),
    (239, 1, 5, 'Kely sy lehibe nataon''ny Tompo,'),
    (239, 1, 6, 'Nefa tiako indrindra ireo sokatra'),
    (239, 1, 7, 'Endrey, tsara ny lolo sy jorery koa,'),
    (239, 1, 8, 'Ny trondro milalao no tiako koa.');

-- ---- 240 · VORONKELY TSARA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (240, 'VORONKELY TSARA', 'lyrics240.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (240, 1, 'verse'), (240, 2, 'verse'), (240, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (240, 1, 1, 'Ao an-tranonay misy saka iray;'),
    (240, 1, 2, 'Ny volony tsara sy malefaka.'),
    (240, 1, 3, 'Rehefa trotroina izy, mamitsaka'),
    (240, 1, 4, 'Mirohondrohona, matory, tsy mihetsika'),
    (240, 2, 1, 'Malemy fanahy koa ny sakako.'),
    (240, 2, 2, 'Mamitsaka nony safosafoiko,'),
    (240, 2, 3, 'Omeko ronono sy sakafo koa;'),
    (240, 2, 4, 'Misaotra anao, Jesosy tena tsy foiko'),
    (240, 3, 1, 'Ny mitanina andro dia tiany tokoa'),
    (240, 3, 2, 'Manao boribory, toa ondana soa,'),
    (240, 3, 3, 'Sakaiza tsy foiko io sakako io'),
    (240, 3, 4, 'Misaotra Anao, Jesosy, Misaotra Jeso');

-- ---- 241 · NDRENY FA MIARA-DIA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (241, 'NDRENY FA MIARA-DIA', 'lyrics241.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (241, 1, 'verse'), (241, 2, 'refrain'), (241, 3, 'verse'), (241, 4, 'refrain'), (241, 5, 'verse'), (241, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (241, 1, 1, 'Ndreny fa miara-dia, Satria mifankatia'),
    (241, 1, 2, 'Ny ondry sy ny liona, Falifaly ery'),
    (241, 1, 3, 'Bera, osy, tigra, Miara miara-milalao;'),
    (241, 1, 4, 'Ny ondry sy ny liona'),
    (241, 1, 5, 'Ravo koa ny ankizy ka'),
    (241, 2, 1, 'Mihira an-danitra ao'),
    (241, 2, 2, 'Ka mihira avokoa'),
    (241, 2, 3, 'Ny any andanitra.'),
    (241, 3, 1, 'Tanora sy antitra, sy zazakely koa'),
    (241, 3, 2, 'Indreo fa manatitra saotra eram-po'),
    (241, 3, 3, 'Ho an''Andriamanitra ,'),
    (241, 3, 4, '''Lay Tompo Ray Tsitoha'),
    (241, 3, 5, 'Faly fa voavotra'),
    (241, 4, 1, 'Mihira an-danitra ao'),
    (241, 4, 2, 'Ka mihira avokoa'),
    (241, 4, 3, 'Ny any andanitra.'),
    (241, 5, 1, 'Reo anjely marobe, Indreo manandra-peo'),
    (241, 5, 2, 'Mihira, Midera hoe :'),
    (241, 5, 3, 'Saotra, voninahitra'),
    (241, 5, 4, 'Ho an''Andriamanitra;'),
    (241, 5, 5, 'Toera-mahasambatra'),
    (241, 6, 1, 'Mihira an-danitra ao'),
    (241, 6, 2, 'Ka mihira avokoa'),
    (241, 6, 3, 'Ny any andanitra.');

-- ---- 242 · JAKO KELY AMBONY HAZO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (242, 'JAKO KELY AMBONY HAZO', 'lyrics242.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (242, 1, 'verse'), (242, 2, 'refrain'), (242, 3, 'verse'), (242, 4, 'refrain'), (242, 5, 'verse'), (242, 6, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (242, 1, 1, 'Jako kely ambony hazo miantsampi-tsampy'),
    (242, 1, 2, 'Sidintsidina, papango misangodina'),
    (242, 1, 3, 'Mahaliana ireo biby, mba diniho ange'),
    (242, 2, 1, 'Manan''endrika sy loko fatratra e!'),
    (242, 2, 2, 'Tiako mba ho jerena akaiky ireo biby ireo'),
    (242, 3, 1, 'Omby ao anaty vala tena tsara volo'),
    (242, 3, 2, 'Voronkely ao an''ala'),
    (242, 3, 3, 'Misio-tsioka'),
    (242, 4, 1, 'Manan''endrika sy loko fatratra e!'),
    (242, 4, 2, 'Tiako mba ho jerena akaiky ireo biby ireo'),
    (242, 5, 1, 'Jereo ny alika kely mahafatifaty'),
    (242, 5, 2, 'Sangisangy no ataony'),
    (242, 5, 3, 'Miantsambotra'),
    (242, 6, 1, 'Manan''endrika sy loko fatratra e!'),
    (242, 6, 2, 'Tiako mba ho jerena akaiky ireo biby ireo');

-- ---- 243 · AMBARAKO AMINAO
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (243, 'AMBARAKO AMINAO', 'lyrics243.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (243, 1, 'verse'), (243, 2, 'verse'), (243, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (243, 1, 1, 'Ambarako aminao'),
    (243, 1, 2, 'Zava-baovao'),
    (243, 1, 3, 'Mety hahaliana anao'),
    (243, 1, 4, 'Ndeha haka toerana'),
    (243, 1, 5, 'Ny ondry sy ny liona,'),
    (243, 1, 6, 'Tena mahazendana re'),
    (243, 1, 7, 'Bitro sy gidro koa'),
    (243, 1, 8, 'Miaraka tsara jereo'),
    (243, 1, 9, 'Bitro sy gidro koa'),
    (243, 1, 10, 'Miaraka tsara jereo'),
    (243, 2, 1, 'Reo bibidia zay masiaka'),
    (243, 2, 2, 'Halemy fanahy'),
    (243, 2, 3, 'Reo adiady tsy hita'),
    (243, 2, 4, 'Tsy misy ny mampanahy'),
    (243, 2, 5, 'Tena Zava-baovao'),
    (243, 2, 6, 'Aiza re no misy izany?'),
    (243, 2, 7, 'Tiako ho hita ka lazao;'),
    (243, 2, 8, 'Lazalazao, eny ambarao'),
    (243, 2, 9, 'Tiako ho hita ka lazao;'),
    (243, 2, 10, 'Lazalazao, eny ambarao'),
    (243, 3, 1, 'Ho feno ny hafaliana'),
    (243, 3, 2, 'Ka asaiko ianao'),
    (243, 3, 3, 'Handry fahalemana isika'),
    (243, 3, 4, 'Fa manana an''i Jeso.'),
    (243, 3, 5, 'Tsy ho ela intsony re'),
    (243, 3, 6, 'Ho tanteraka ireo'),
    (243, 3, 7, 'Aoka mba hiomana e!'),
    (243, 3, 8, 'Ho amin''izany ianao.'),
    (243, 3, 9, 'Aoka mba hiomana e!'),
    (243, 3, 10, 'Ho amin''izany ianao.');

-- ---- 244 · VORONKELY TSARA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (244, 'VORONKELY TSARA', 'lyrics244.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (244, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (244, 1, 1, 'Voronkely tsara'),
    (244, 1, 2, 'Voronkely tsara'),
    (244, 1, 3, 'Jeso no nanao'),
    (244, 1, 4, 'Ny vorona manidina');

-- ---- 245 · Mihira indray ny vorona
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (245, 'Mihira indray ny vorona', 'lyrics245.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (245, 1, 'verse'), (245, 2, 'verse'), (245, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (245, 1, 1, 'Mihira indray ny vorona , kio kio kio kio kio kio'),
    (245, 1, 2, 'Misaotra an''i Jesosy Tompony'),
    (245, 1, 3, 'Misio-tsioka ao anaty ampanga,'),
    (245, 1, 4, 'Milaza hoe: Jeso tia ahy sy ianao.'),
    (245, 2, 1, 'Ny Tompo no nampianatra anao'),
    (245, 2, 2, 'Feon-kira tsara toy izany'),
    (245, 2, 3, 'Faly ery ny mihaino anao'),
    (245, 2, 4, 'Zahay ankizy koa mba mifaly'),
    (245, 3, 1, 'Isaoranay, ry Jeso Ianao'),
    (245, 3, 2, 'Namorona voron-tsara feo'),
    (245, 3, 3, 'Atolotray ny hira izao'),
    (245, 3, 4, 'Ho fiderana anao, Jeso, ekeo.');

-- ---- 246 · Ry Voronkely mangamanga
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (246, 'Ry Voronkely mangamanga', 'lyrics246.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (246, 1, 'verse'), (246, 2, 'verse'), (246, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (246, 1, 1, 'Ry voronkely mangamanga'),
    (246, 1, 2, 'Tiako'),
    (246, 1, 3, 'Misio-tsioka ao anaty ampanga,'),
    (246, 1, 4, 'Milaza hoe: Jeso tia ahy sy ianao.'),
    (246, 2, 1, 'Ny Tompo no nampianatra anao'),
    (246, 2, 2, 'Feon-kira tsara toy izany'),
    (246, 2, 3, 'Faly ery ny mihaino anao'),
    (246, 2, 4, 'Zahay ankizy koa mba mifaly'),
    (246, 3, 1, 'Isaoranay, ry Jeso Ianao'),
    (246, 3, 2, 'Namorona voron-tsara feo'),
    (246, 3, 3, 'Atolotray ny hira izao'),
    (246, 3, 4, 'Ho fiderana anao, Jeso, ekeo.');

-- ---- 247 · Izay rehetra manan'aina
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (247, 'Izay rehetra manan''aina', 'lyrics247.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (247, 1, 'verse'), (247, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (247, 1, 1, 'Izay rehetra manan''aina, Samy mila ravoravo koa:'),
    (247, 1, 2, 'Na ny Biby any an''Ala, na ny vonikazo soa,'),
    (247, 1, 3, 'Ny olona rehetra eto antany Dia mila toy izany koa.'),
    (247, 1, 4, 'Mangetaheta aok''izany raha lavitra rano.'),
    (247, 2, 1, 'Ny fon-tsika sy ny fanahy, Tena mila rano tokoa;'),
    (247, 2, 2, 'Rano velona madiotsara sy mahafapo'),
    (247, 2, 3, 'Ireo tenin''ny Baiboly, no mamelona ny fanahy.'),
    (247, 2, 4, 'Io no rano izay mitondra aina ho mandrakizay.');

-- ---- 248 · Jesosy nanao ny masoandro
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (248, 'Jesosy nanao ny masoandro', 'lyrics248.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (248, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (248, 1, 1, 'Jeso no nanao ny masoandro'),
    (248, 1, 2, 'Hampifalifaly ahy re');

-- ---- 249 · He tiako tokoa ny tontolo
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (249, 'He tiako tokoa ny tontolo', 'lyrics249.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (249, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (249, 1, 1, 'Indro misy lolo kely'),
    (249, 1, 2, 'Lolo kely, lolo kely'),
    (249, 1, 3, '''Zay nataon''i Jesosy,'),
    (249, 1, 4, 'Misidina ambony.');

-- ---- 250 · Jereo ny Voronkely
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (250, 'Jereo ny Voronkely', 'lyrics250.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (250, 1, 'verse'), (250, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (250, 1, 1, 'Jereo ny voronkely mihira, milalao'),
    (250, 1, 2, 'Ny biby mikarenjy ''zay ao an''ala ao'),
    (250, 1, 3, 'Ny vonikazo koa sy bozaka aman''ahitra'),
    (250, 1, 4, 'Ny kintana tomefy ''zay haingon-danitra,'),
    (250, 1, 5, 'Ny Masoandro koa sy volana baliaka,'),
    (250, 1, 6, 'ary koa ny rahona fotsy sy botsiaka'),
    (250, 1, 7, 'Dia mba tantarao ary koa lazao raha'),
    (250, 1, 8, 'mety ho takatrao ny Sain''ilay Mpanao'),
    (250, 2, 1, 'Manenika ny tany ny vonikahitrao,'),
    (250, 2, 2, 'Ry Tompo sy mpitahy izao rehetr''izao'),
    (250, 2, 3, 'Ny voaary manontolo zay efa noforoninnao,'),
    (250, 2, 4, 'Mitory avokoa fa hendry Ianao'),
    (250, 2, 5, 'Ny lanitra ao ambony sy izay ety antany,'),
    (250, 2, 6, 'Na ireo tsy hita sy mbola takon''any,'),
    (250, 2, 7, 'zahay ankizy koa vory eto anio'),
    (250, 2, 8, 'Dia manambara indray fa hendry Ianao.');

-- ---- 251 · Raha lolo kely aho
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (251, 'Raha lolo kely aho', 'lyrics251.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (251, 1, 'verse'), (251, 2, 'refrain'), (251, 3, 'verse'), (251, 4, 'refrain');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (251, 1, 1, 'Raha lolo kely aho, Misaotra Ray noho ireo elatro'),
    (251, 1, 2, 'Raha vorona manidina aho. Ho entiko ny hafatrao'),
    (251, 1, 3, 'Raha trondro kosa indray, any anaty rano aho no hidera anao'),
    (251, 1, 4, 'Misaotra Ray nanao ahy toy izao'),
    (251, 2, 1, 'Ho deraina anie ny Tompo lehibe.'),
    (251, 2, 2, 'he faly ny fo, tena sambatra koa.'),
    (251, 2, 3, 'Misaotra ray nanao ahy toy izao'),
    (251, 3, 1, 'Raha kankana kely aho, Hiolikolika an-tany ao'),
    (251, 3, 2, 'raha toa voay kosa indray, hitsiky be ny vavako'),
    (251, 3, 3, 'Raha bera voloina be Ianao no nanao ka isaorako re:'),
    (251, 3, 4, 'Misaotra Ray nanao ahy toy izao'),
    (251, 4, 1, 'Ho deraina anie ny Tompo lehibe.'),
    (251, 4, 2, 'he faly ny fo, tena sambatra koa.'),
    (251, 4, 3, 'Misaotra ray nanao ahy toy izao');

-- ---- 252 · Nisy voa kely izay latsaka
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (252, 'Nisy voa kely izay latsaka', 'lyrics252.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (252, 1, 'verse'), (252, 2, 'verse'), (252, 3, 'verse'), (252, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (252, 1, 1, 'Nisy voa kely izay latsaka,'),
    (252, 1, 2, 'Ao anaty tany voaomana'),
    (252, 1, 3, 'Mbola nitoetra elaela tao,'),
    (252, 1, 4, 'Toa sondrian-tory, tsy nihetsika.'),
    (252, 2, 1, 'Tiany ny miaraka mba milalao'),
    (252, 2, 2, 'Amin''ny alika keliny,'),
    (252, 2, 3, 'Ny mizaha ireo biby eny antsaha'),
    (252, 2, 4, 'Tena tiany koa'),
    (252, 3, 1, 'Indro ny masoandro tonga hampifoha,'),
    (252, 3, 2, 'Mitondra hafanana tena mahasa.'),
    (252, 3, 3, 'Avy koa ny orana nanondraka.'),
    (252, 3, 4, 'Dia nisy tsiry, ''Zay nipoitra.'),
    (252, 4, 1, 'Nitombo hatrany ka nandravina'),
    (252, 4, 2, '''Lay zavamaniry ''zay maroroka.'),
    (252, 4, 3, 'Namontsina koa sy namelana'),
    (252, 4, 4, 'Jeso, mahagaga, ny asa vitanao.');

-- ---- 253 · Endrey, Endrey Ny hatsaran'ny lanitra
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (253, 'Endrey, Endrey Ny hatsaran''ny lanitra', 'lyrics253.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (253, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (253, 1, 1, 'Endrey, Endrey, ny hatsara''ny lanitra.'),
    (253, 1, 2, 'Tsara ny lanitra'),
    (253, 1, 3, 'Tsara ny lanitra'),
    (253, 1, 4, 'Tsara tokoa, tsara tokoa');

-- ---- 254 · He tiako tokoa ny tontolo
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (254, 'He tiako tokoa ny tontolo', 'lyrics254.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (254, 1, 'verse'), (254, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (254, 1, 1, 'He tiako tokoa ny tontolo'),
    (254, 1, 2, '''zay noharian''Andriamanitra'),
    (254, 1, 3, 'Kanto loatra, mahagaga koa'),
    (254, 1, 4, 'Nataony ho ahy sy ho anao koa'),
    (254, 2, 1, 'Ianao tia ahy, Izaho koa tiany'),
    (254, 2, 2, 'Endrey ''zany fitiavany.'),
    (254, 2, 3, '''zao rehetra izao,''Zay tsara tokoa'),
    (254, 2, 4, 'Nataony ho ahy sy ho anao');

-- ---- 255 · Jereo ny avana
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (255, 'Jereo ny avana', 'lyrics255.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (255, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (255, 1, 1, 'Jereo ny avana, tsara tokoa'),
    (255, 1, 2, 'Jereo ery andanitra.'),
    (255, 1, 3, 'Jereo ny lokony nataon''i Jesosy'),
    (255, 1, 4, 'Mahafinaritra');

-- ---- 256 · He feno vonikazo soa
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (256, 'He feno vonikazo soa', 'lyrics256.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (256, 1, 'verse'), (256, 2, 'verse'), (256, 3, 'verse'), (256, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (256, 1, 1, 'He ! feno vonikazo soa ''zao tontolo'),
    (256, 1, 2, 'He ! feno soa sy manitra.'),
    (256, 1, 3, 'Jehovah no namorona'),
    (256, 1, 4, 'Jehovah no namorona azy ireny'),
    (256, 2, 1, 'He ! feno vorona izay faly ery, faly ery'),
    (256, 2, 2, 'he ! feno vorona izao tontolo izao.'),
    (256, 2, 3, 'Jehovah no namorona'),
    (256, 2, 4, 'Jehovah no namorona azy ireny'),
    (256, 3, 1, 'He ! feno kintana tokoa, tena mamiratra'),
    (256, 3, 2, 'He ! feno kintana ery ny lanitra.'),
    (256, 3, 3, 'Jehovah no namorona'),
    (256, 3, 4, 'Jehovah no namorona azy ireny'),
    (256, 4, 1, 'Nameno ny foko tokoa ny fitiavanao'),
    (256, 4, 2, 'Ny fitiavanao Andriamanitra'),
    (256, 4, 3, 'Misaotra Anao, ry Tompo o,'),
    (256, 4, 4, 'Ny foko feno fitiavana Anao');

-- ---- 257 · Fony mbola zaza toa anay Jeso
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (257, 'Fony mbola zaza toa anay Jeso', 'lyrics257.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (257, 1, 'verse'), (257, 2, 'verse'), (257, 3, 'verse'), (257, 4, 'verse'), (257, 5, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (257, 1, 1, 'Fony mbola zaza toa anay Jeso'),
    (257, 1, 2, 'Dia mba nitsangatsangana'),
    (257, 1, 3, 'sy nioty vonikazo manitra'),
    (257, 1, 4, 'Tao antsahany.'),
    (257, 2, 1, 'Tiany ny miaraka mba milalao'),
    (257, 2, 2, 'Amin''ny alika keliny,'),
    (257, 2, 3, 'Ny mizaha ireo biby eny antsaha'),
    (257, 2, 4, 'Tena tiany koa'),
    (257, 3, 1, 'Ireo saka kely ao antranony'),
    (257, 3, 2, 'Mahafinaritra Azy ery'),
    (257, 3, 3, 'Ny zava-boaary tsy ankanavaka'),
    (257, 3, 4, 'Samy tiany'),
    (257, 4, 1, 'Niasa mba hanampy an-drainy sy ny reniny,'),
    (257, 4, 2, 'Ilay Jesosy mpankato'),
    (257, 4, 3, 'Nianatra ny tenin''Andriamanitra'),
    (257, 4, 4, 'sy nivavaka'),
    (257, 5, 1, 'Ny ho toa Anao koa Jeso o'),
    (257, 5, 2, 'No mba irinay fatratra'),
    (257, 5, 3, 'Ampianaro hanana ny toetranao'),
    (257, 5, 4, 'Izahay izao.');

-- ---- 258 · Iza ary no nahary ?
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (258, 'Iza ary no nahary ?', 'lyrics258.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (258, 1, 'verse'), (258, 2, 'verse'), (258, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (258, 1, 1, 'Iza ary no nahary, Ny voay sy ny vitsika?'),
    (258, 1, 2, 'Avy aiza koa ny tany, ny volana sy kintana ?'),
    (258, 1, 3, 'Reo sifotra sy tanalahy mamindra mora dia mora'),
    (258, 1, 4, 'Mba mahagaga loatra sy tena mahatalanjona'),
    (258, 2, 1, 'iza ary no nahary, ny goaika sy ny tsintsina ?'),
    (258, 2, 2, 'Avy aiza koa ny voanjo, ny paoma sy ny voaloboka ?'),
    (258, 2, 3, 'Ny trozona ny antsantsa koa biby masiaka avokoa'),
    (258, 2, 4, 'Mba mahagaga loatra sy tena mahatalanjona'),
    (258, 3, 1, 'Iza ary no nahary, ny raozy, pika, lisy koa ?'),
    (258, 3, 2, 'Avy aiza koa ny vary, Ny saonjo, katsaka, Laisoa ?'),
    (258, 3, 3, 'Reo olona samihafa koa : fotsy sy mainty, mena koa'),
    (258, 3, 4, 'Jehovah Ray, Mpahary no nahavita ireo tokoa');

-- ---- 259 · Ny hazavana vao maraina
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (259, 'Ny hazavana vao maraina', 'lyrics259.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (259, 1, 'verse'), (259, 2, 'verse'), (259, 3, 'verse'), (259, 4, 'verse'), (259, 5, 'verse'), (259, 6, 'verse'), (259, 7, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (259, 1, 1, 'Ny hazavana vao maraina, manao hoe:'),
    (259, 1, 2, 'Jehovah namorona ahy'),
    (259, 1, 3, 'Mbamin''ireo loko mahafinaritra'),
    (259, 1, 4, 'Ny andro voalohany'),
    (259, 2, 1, 'Ny lanitra mangamanga manao hoe:'),
    (259, 2, 2, 'Jehovah namorona ahy'),
    (259, 2, 3, 'sy ireo rahona ''zay namako'),
    (259, 2, 4, 'Ny andro faharoa'),
    (259, 3, 1, 'Hoy ireo ny raozy kely ''zay tsaratarehy'),
    (259, 3, 2, 'Jehovah namorona ahy'),
    (259, 3, 3, 'Mbamin''ireo vonikazo marobe'),
    (259, 3, 4, 'Ny andro fahatelo'),
    (259, 4, 1, 'hoy koa ny volana baliaka'),
    (259, 4, 2, 'Jehovah namorona ahy'),
    (259, 4, 3, 'Mbamin''ireo kintana manjopiaka'),
    (259, 4, 4, 'Ny andro fahaefatra'),
    (259, 5, 1, 'Ramatoa Ragàna manambara hoe:'),
    (259, 5, 2, 'Jehovah namorona ahy'),
    (259, 5, 3, 'Miaraka amin''ireo fianakaviako'),
    (259, 5, 4, 'Ny andro fahadimy'),
    (259, 6, 1, 'Ilay reniakoho-nay manao hoe :'),
    (259, 6, 2, 'Jehovah namorona ahy'),
    (259, 6, 3, 'Miaraka amin''ireo fianakaviako'),
    (259, 6, 4, 'Ny andro fahadimy'),
    (259, 7, 1, 'Ramatoa Rasaka manambara hoe:'),
    (259, 7, 2, 'Jehovah namorona ahy'),
    (259, 7, 3, 'Miaraka amin''ireo fianakaviako'),
    (259, 7, 4, 'Ny andro fahaenina');

-- ---- 260 · Mba Jereonao ange misy rahona
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (260, 'Mba Jereonao ange misy rahona', 'lyrics260.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (260, 1, 'verse'), (260, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (260, 1, 1, 'Mba jereonao ange, Misy rahona mainty be,'),
    (260, 1, 2, '''Zay mandrakotra ny lanitra.'),
    (260, 1, 3, 'Zao no ambarany aminao. Hovy ny izao'),
    (260, 1, 4, 'Ny zava-maniry rehetra ho tondrahana.'),
    (260, 2, 1, 'Mba jereonao ange, ity rahona,'),
    (260, 2, 2, 'Akaiky hilatsaka izao ny orana.'),
    (260, 2, 3, 'He tsara tarehy tokoa ''Zay jeren''ny masonao.'),
    (260, 2, 4, 'Ho avy izao ny orana ''zay nandrasana');

-- ---- 261 · Ny Tompo no nahary
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (261, 'Ny Tompo no nahary', 'lyrics261.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (261, 1, 'verse'), (261, 2, 'verse'), (261, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (261, 1, 1, 'Ny Tompo no nahary Izao rehetra hita izao'),
    (261, 1, 2, 'Ny tendrombohitra avo, ny lohasaha lalina'),
    (261, 1, 3, 'Ny fahendreny lehibe namoronany i! i! i!'),
    (261, 1, 4, 'Ny teniny mahery no mampitoetra ireo.'),
    (261, 2, 1, 'Ny alina sy andro mizara ny fotoana'),
    (261, 2, 2, 'Volana sy masoandro mitondra hery velona.'),
    (261, 2, 3, 'Tsy diso ny anjarany ''Reo biby marobe e! e! e!'),
    (261, 2, 4, 'Andriamanitra no mpanome fiainana azireo'),
    (261, 3, 1, '''Reo zava-manan''aina manerana ny tany koa'),
    (261, 3, 2, 'Ireo zava-maniry, vonikazo madera soa'),
    (261, 3, 3, 'Dia mankalaza avokoa an''Andriamanitra a! a! a!'),
    (261, 3, 4, 'Derainay ianao, Ray, Mpahary sy Mpamonjy anay.');

-- ---- 262 · Iza no nanao ity
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (262, 'Iza no nanao ity', 'lyrics262.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (262, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (262, 1, 1, 'Iza no nanao ity'),
    (262, 1, 2, 'Vonikazo tsara ity'),
    (262, 1, 3, 'Jeso no nanao ity'),
    (262, 1, 4, 'Vonikazo tsara ity');

-- ---- 263 · Mba iza no nanao ny voninkazo
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (263, 'Mba iza no nanao ny voninkazo', 'lyrics263.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (263, 1, 'verse'), (263, 2, 'verse'), (263, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (263, 1, 1, 'Mba iza no nanao'),
    (263, 1, 2, 'ireo vonikazo'),
    (263, 1, 3, '''Zay tsara tarehy?'),
    (263, 1, 4, 'Jeso tia.'),
    (263, 2, 1, 'Mba iza no nanao'),
    (263, 2, 2, 'Ireo voron-kely'),
    (263, 2, 3, '''Zay tsara tarehy?'),
    (263, 2, 4, 'Jeso tia.'),
    (263, 3, 1, 'Mba iza no nanao'),
    (263, 3, 2, 'Ny lanitra manga'),
    (263, 3, 3, '''Zay tsara tarehy?'),
    (263, 3, 4, 'Jeso tia.');

-- ---- 264 · Jehovah nanao ny tantely
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (264, 'Jehovah nanao ny tantely', 'lyrics264.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (264, 1, 'verse'), (264, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (264, 1, 1, 'Jehovah nanao ny tantely,'),
    (264, 1, 2, 'Ny vonikazo, Ny rahona'),
    (264, 1, 3, 'sy ny Masoandro koa'),
    (264, 1, 4, '''Zay tsara tokoa'),
    (264, 2, 1, 'Jehovah nanao ny vitsika'),
    (264, 2, 2, 'ary ny trondro'),
    (264, 2, 3, 'Izy no nanao ny vorona'),
    (264, 2, 4, '''Zay tsara tokoa');

-- ---- 265 · Avy ny orana
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (265, 'Avy ny orana', 'lyrics265.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (265, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (265, 1, 1, 'Avy ny orana mihira hoe:'),
    (265, 1, 2, '"Moa fantatrao ?, Jeso tia anao !"'),
    (265, 1, 3, 'Avy ny orana mihira hoe :'),
    (265, 1, 4, 'Jeso tia anao');

-- ---- 266 · EFA AKAIKY NY ORA
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (266, 'EFA AKAIKY NY ORA', 'lyrics266.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (266, 1, 'verse'), (266, 2, 'verse'), (266, 3, 'verse'), (266, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (266, 1, 1, 'He, tena kanto loatra re'),
    (266, 1, 2, 'Ny lokon''iry avana.'),
    (266, 1, 3, 'Tsy tratry ny orana milatsaka'),
    (266, 1, 4, 'fa vao maika mamiratra sy mavana'),
    (266, 2, 1, 'Endrey izany lokony'),
    (266, 2, 2, 'Nataon''Andriamanitra:'),
    (266, 2, 3, 'volomparasy, mena sy vony'),
    (266, 2, 4, 'maitso, mavo, manga ho haingon-danitra'),
    (266, 3, 1, 'Ny erika manify koa,'),
    (266, 3, 2, 'Tsy mahavasoka azy re.'),
    (266, 3, 3, 'Sarin''ilay fitiavana soa.'),
    (266, 3, 4, '''Zay naseho hamonjena ny marobe'),
    (266, 4, 1, 'Raha indro fa misoritra'),
    (266, 4, 2, 'Ny avana eny andrahona'),
    (266, 4, 3, 'Tsarovy re fa andriamanitra'),
    (266, 4, 4, 'Manana fitia tsy mba semban-drahona');

-- ---- 267 · Voankazo mamy
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (267, 'Voankazo mamy', 'lyrics267.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (267, 1, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (267, 1, 1, 'Voankazo mamy, mamy,'),
    (267, 1, 2, 'Iza re no nanao ity ?'),
    (267, 1, 3, 'Voankazo mamy mamy,'),
    (267, 1, 4, 'Jeso nanao azy ho ahy.');

-- ---- 268 · Raha lolo kely aho izay
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (268, 'Raha lolo kely aho izay', 'lyrics268.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (268, 1, 'verse'), (268, 2, 'verse'), (268, 3, 'verse'), (268, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (268, 1, 1, 'Raha lolo kely aho izay,'),
    (268, 1, 2, 'Afaka nanidin-tsidina'),
    (268, 1, 3, 'Dia niakatra hiakatra any andanitra'),
    (268, 1, 4, 'Ao Jeso no miandry ahy'),
    (268, 2, 1, 'Raha tantely ihany koa,'),
    (268, 2, 2, 'Nitety isam-baravarana'),
    (268, 2, 3, 'Hampitrak''ireo reraka sy kivy fo,'),
    (268, 2, 4, 'Raha tantely ihany koa.'),
    (268, 3, 1, 'Na dia trondro kely aza re,'),
    (268, 3, 2, 'Afaka mitety ranobe,'),
    (268, 3, 3, 'izao tontolo izao, na ny lavitr''aza'),
    (268, 3, 4, 'Dia handre ny feon''i Jeso'),
    (268, 4, 1, 'Indro fa nakizy aho moa,'),
    (268, 4, 2, 'Ny ataoko dia ny mankato'),
    (268, 4, 3, 'An''i Dada, neny sy ireo zoky koa,'),
    (268, 4, 4, 'Ka hanaiky izay mahasoa.');

-- ---- 269 · JEREO ANGE
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (269, 'JEREO ANGE', 'lyrics269.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (269, 1, 'verse'), (269, 2, 'verse'), (269, 3, 'verse'), (269, 4, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (269, 1, 1, 'Jereo ange''ty paoma'),
    (269, 1, 2, 'masaka ampotony'),
    (269, 1, 3, 'Matsiro, mahasalama'),
    (269, 1, 4, 'Misaotra Jeso o!'),
    (269, 2, 1, 'Jereo ange''ty manga,'),
    (269, 2, 2, 'Masaka ampotony'),
    (269, 2, 3, 'Matsiro, mahasalama'),
    (269, 2, 4, 'Misaotra Jeso o!'),
    (269, 3, 1, 'Jereo ange''ty paiso'),
    (269, 3, 2, 'Masaka ampotony'),
    (269, 3, 3, 'Matsiro, mahasalama'),
    (269, 3, 4, 'Misaotra Jeso o!'),
    (269, 4, 1, 'Jereo ange''ty poara'),
    (269, 4, 2, 'Masaka ampotony'),
    (269, 4, 3, 'Matsiro, mahasalama'),
    (269, 4, 4, 'Misaotra Jeso o!');

-- ---- 270 · Ny hazo mamelana
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (270, 'Ny hazo mamelana', 'lyrics270.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (270, 1, 'verse'), (270, 2, 'refrain'), (270, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (270, 1, 1, 'Ny hazo mamelana,'),
    (270, 1, 2, 'Voron-kely indreo misio-tsioka'),
    (270, 1, 3, 'Ny hazo mamelana,'),
    (270, 1, 4, 'Ny vorona falifaly'),
    (270, 2, 1, 'Fa ny ao am-poko ao,'),
    (270, 2, 2, 'Hafaliam-be tokoa,'),
    (270, 2, 3, 'Azo antoka satria,'),
    (270, 2, 4, 'Valona Jesosy tia'),
    (270, 3, 1, 'Ny ankizy ravo koa,'),
    (270, 3, 2, 'Fa mamiratra ny masoandro'),
    (270, 3, 3, 'Midola fa faly'),
    (270, 3, 4, 'ireo ankizy milalao.');

-- ---- 271 · Mba iza re no nanao ny avana ?
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (271, 'Mba iza re no nanao ny avana ?', 'lyrics271.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (271, 1, 'verse'), (271, 2, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (271, 1, 1, 'Mba iza re no nanao ny avana ?'),
    (271, 1, 2, 'He fantatro fa Jesosy izay tia ahy tokoa'),
    (271, 2, 1, 'Nataony tsara tarehy ny avana'),
    (271, 2, 2, 'Fa tiany mba ho fantatro ny fitiavany');

-- ---- 272 · Ireo kintan-kely
INSERT INTO `hymns` (`number`, `title`, `source_file`) VALUES (272, 'Ireo kintan-kely', 'lyrics272.html');
INSERT INTO `stanzas` (`hymn_number`, `position`, `kind`) VALUES (272, 1, 'verse'), (272, 2, 'verse'), (272, 3, 'verse');
INSERT INTO `stanza_lines` (`hymn_number`, `stanza_position`, `position`, `text`) VALUES
    (272, 1, 1, 'Ireo kintan-kely eny andanitra'),
    (272, 1, 2, '''Zay mamiratra ery ambony ery'),
    (272, 1, 3, 'Mitangorona ho vahindanitra,'),
    (272, 1, 4, 'Manambara fa tsara Jesosy tia.'),
    (272, 2, 1, 'Ireo kintana ''zay alin-kisa ireo,'),
    (272, 2, 2, 'Nefa tazan-tsika na dia lavitra,'),
    (272, 2, 3, 'Samy mihira na dia tsy misy feo'),
    (272, 2, 4, 'Hoe: "Jesosy dia be voninahitra"'),
    (272, 3, 1, 'Misaotra, Jeso oh, nohony kintana,'),
    (272, 3, 2, 'Nataonao mazava mahafinaritra,'),
    (272, 3, 3, '''Zay mampiseho ny endrika mirana,'),
    (272, 3, 4, 'Sy ny "fitiavan''Andriamanitra"');

COMMIT;

-- ------------------------------------------------------------------------------ contrôle d'intégrité
-- Chaque ligne doit afficher status = 'OK'.
SELECT 'cantiques'              AS controle, COUNT(*) AS valeur, 272 AS attendu, IF(COUNT(*) = 272, 'OK', 'ERREUR') AS status FROM `hymns`
UNION ALL
SELECT 'strophes',               COUNT(*), 837, IF(COUNT(*) = 837, 'OK', 'ERREUR') FROM `stanzas`
UNION ALL
SELECT 'lignes',                 COUNT(*), 3602, IF(COUNT(*) = 3602, 'OK', 'ERREUR') FROM `stanza_lines`
UNION ALL
SELECT 'cantiques sans strophe', COUNT(*), 0, IF(COUNT(*) = 0, 'OK', 'ERREUR')
  FROM `hymns` h WHERE NOT EXISTS (SELECT 1 FROM `stanzas` s WHERE s.`hymn_number` = h.`number`)
UNION ALL
SELECT 'strophes sans ligne',    COUNT(*), 0, IF(COUNT(*) = 0, 'OK', 'ERREUR')
  FROM `stanzas` s WHERE NOT EXISTS (SELECT 1 FROM `stanza_lines` l WHERE l.`hymn_number` = s.`hymn_number` AND l.`stanza_position` = s.`position`)
UNION ALL
SELECT 'numeros non contigus (1..max)', COUNT(*) - MAX(`number`), 0, IF(COUNT(*) = MAX(`number`), 'OK', 'ERREUR') FROM `hymns`
UNION ALL
SELECT 'lignes de metadonnees',  COUNT(*), 1, IF(COUNT(*) = 1, 'OK', 'ERREUR') FROM `database_info`;

-- FIN — Groupe Tantely ORION · Copyright Imprimerie Adventiste Madagascar · Financé par FMSE

