-- 自定义修改：在同一连接中选择游戏库并设置 @ratwood_prefix 后执行；见 SQL/utf8mb4_5_13.md。
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_520_ci;
SET @ratwood_old_mode = @@SESSION.sql_mode, @ratwood_old_innodb_strict = @@SESSION.innodb_strict_mode;
SET @ratwood_old_unique_checks = @@SESSION.unique_checks;
SET SESSION sql_mode = CONCAT_WS(',', NULLIF(@@SESSION.sql_mode, ''), 'STRICT_ALL_TABLES', 'NO_AUTO_VALUE_ON_ZERO');
SET SESSION innodb_strict_mode = ON;
SET SESSION unique_checks = ON; /* 自定义修改：预检期间强制检查目标排序规则下的唯一键。 */

DROP PROCEDURE IF EXISTS ratwood_upgrade_5_13;
DELIMITER $$
CREATE PROCEDURE ratwood_upgrade_5_13(IN p_prefix VARCHAR(64) CHARACTER SET utf8mb4)
SQL SECURITY INVOKER
BEGIN
    DECLARE v_tables TEXT DEFAULT 'admin,admin_log,admin_ranks,ban,connection_log,death,feedback,ipintel,legacy_population,library,messages,role_time,role_time_log,player,player_dob,poll_option,poll_question,poll_textreply,poll_vote,round,schema_revision,stickyban,stickyban_matched_ckey,stickyban_matched_ip,stickyban_matched_cid,achievements,achievement_metadata,ticket,whitelists';
    DECLARE v_remaining TEXT;
    DECLARE v_lookup VARBINARY(256);
    DECLARE v_schema VARBINARY(256);
    DECLARE v_base VARCHAR(64);
    DECLARE v_name VARCHAR(64) CHARACTER SET utf8mb4;
    DECLARE v_quoted VARCHAR(130) CHARACTER SET utf8mb4;
    DECLARE v_revision VARCHAR(130) CHARACTER SET utf8mb4;
    DECLARE v_default VARCHAR(64);
    DECLARE v_row_format VARCHAR(16);
    DECLARE v_alter TEXT;
    DECLARE v_pass INT DEFAULT 1;
    DECLARE v_probe_created BOOL DEFAULT FALSE;
    DECLARE v_lock VARCHAR(64);
    DECLARE v_locked INT DEFAULT 0;
    DECLARE v_message VARCHAR(128) CHARACTER SET utf8mb4;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_probe_created THEN DROP TEMPORARY TABLE ratwood_513_probe; END IF;
        IF v_locked = 1 THEN DO RELEASE_LOCK(v_lock); END IF;
        RESIGNAL;
    END;

    -- 自定义修改：同一游戏库一次只允许一份迁移，并按配置前缀读取现有版本。
    SET v_schema = IF(@@lower_case_table_names = 0, DATABASE(), LOWER(DATABASE()));
    SET v_lock = SHA2(CONCAT('ratwood_5_13:', v_schema), 256);
    SET v_locked = GET_LOCK(v_lock, 0);
    IF COALESCE(v_locked, 0) <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another Ratwood UTF-8 migration is running';
    END IF;
    SET v_revision = CONCAT('`', REPLACE(p_prefix, '`', '``'), 'schema_revision`');
    SET @ratwood_sql = CONCAT('SELECT (SELECT CONCAT(major, ''.'', minor) FROM ', v_revision,
        ' ORDER BY major DESC, minor DESC LIMIT 1) INTO @ratwood_version');
    PREPARE stmt FROM @ratwood_sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
    IF @ratwood_version IS NULL OR @ratwood_version NOT IN ('5.12', '5.13') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Expected schema 5.12 or 5.13; verify the database, prefix and migration history';
    END IF;

    -- 自定义修改：第一遍检查全部表，第二遍转换正式表，第三遍核对实际列定义；重跑时跳过已完成的表。
    WHILE v_pass <= 3 DO
        SET v_remaining = v_tables;
        table_loop: WHILE v_remaining <> '' DO
            SET v_base = SUBSTRING_INDEX(v_remaining, ',', 1);
            SET v_remaining = SUBSTRING(v_remaining, CHAR_LENGTH(v_base) + 2);
            SET v_name = CONCAT(p_prefix, v_base);
            SET v_lookup = IF(@@lower_case_table_names = 0, v_name, LOWER(v_name));
            SET v_quoted = CONCAT('`', REPLACE(v_name, '`', '``'), '`');
            SELECT MAX(table_collation), MAX(CASE WHEN engine = 'InnoDB' THEN row_format END)
                INTO v_default, v_row_format FROM information_schema.tables
                WHERE table_schema = DATABASE() AND IF(@@lower_case_table_names = 0, table_schema, LOWER(table_schema)) = v_schema
                  AND IF(@@lower_case_table_names = 0, table_name, LOWER(table_name)) = v_lookup AND table_type = 'BASE TABLE';
            IF v_default IS NULL THEN
                IF v_base IN ('player_dob', 'whitelists') THEN ITERATE table_loop; END IF;
                SET v_message = CONCAT('Missing game table: ', v_name);
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
            END IF;
            IF v_default = 'utf8mb4_unicode_520_ci' AND NOT EXISTS (
                SELECT 1 FROM information_schema.columns
                WHERE table_schema = DATABASE() AND IF(@@lower_case_table_names = 0, table_schema, LOWER(table_schema)) = v_schema
                  AND IF(@@lower_case_table_names = 0, table_name, LOWER(table_name)) = v_lookup AND (
                    (collation_name IS NOT NULL AND collation_name <> 'utf8mb4_unicode_520_ci'
                        AND NOT (v_base = 'feedback' AND column_name = 'json'))
                    OR (v_base = 'library' AND column_name = 'content' AND data_type = 'text')
                    OR (v_base = 'ban' AND column_name = 'edits' AND data_type = 'text')
                )
            ) THEN ITERATE table_loop; END IF;

            IF v_pass = 3 THEN
                SET v_message = CONCAT('UTF-8 metadata verification failed: ', v_name);
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
            END IF;

            SET v_alter = ' CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_520_ci';
            IF v_base = 'feedback' THEN
                -- 自定义修改：仅转换已知普通文本列，MariaDB 的 JSON 别名保留二进制排序和校验约束。
                SET v_alter = CONCAT(' DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_520_ci,',
                    ' MODIFY key_name VARCHAR(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_520_ci NOT NULL,',
                    ' MODIFY key_type ENUM(''text'',''amount'',''tally'',''nested tally'',''associative'')',
                    ' CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_520_ci NOT NULL');
            ELSEIF v_base = 'library' THEN
                SET v_alter = CONCAT(v_alter, ', MODIFY content MEDIUMTEXT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_520_ci NOT NULL');
            ELSEIF v_base = 'ban' THEN
                SET v_alter = CONCAT(v_alter, ', MODIFY edits MEDIUMTEXT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_520_ci NULL DEFAULT NULL');
            END IF;

            SELECT v_name AS game_table, v_pass AS migration_pass;
            IF v_pass = 1 THEN
                -- 自定义修改：用源表结构、引擎和索引预演 ALTER，让数据库按实际索引字节上限检查。
                SET @ratwood_sql = CONCAT('CREATE TEMPORARY TABLE ratwood_513_probe LIKE ', v_quoted);
                PREPARE stmt FROM @ratwood_sql;
                EXECUTE stmt;
                DEALLOCATE PREPARE stmt;
                SET v_probe_created = TRUE;
                SET @ratwood_sql = CONCAT('ALTER TABLE ratwood_513_probe', v_alter);
                IF v_row_format IN ('Compact', 'Redundant', 'Dynamic', 'Compressed') THEN
                    SET @ratwood_sql = CONCAT(@ratwood_sql, ', ROW_FORMAT=', v_row_format); /* 自定义修改：按旧表实际行格式检查索引字节上限。 */
                END IF;
            ELSE
                SET @ratwood_sql = CONCAT('ALTER TABLE ', v_quoted, v_alter);
            END IF;
            PREPARE stmt FROM @ratwood_sql;
            EXECUTE stmt;
            DEALLOCATE PREPARE stmt;

            IF v_pass = 1 THEN
                IF EXISTS (
                    SELECT 1 FROM information_schema.statistics s
                    JOIN information_schema.columns c USING (table_schema, table_name, column_name)
                    WHERE s.table_schema = DATABASE() AND IF(@@lower_case_table_names = 0, s.table_schema, LOWER(s.table_schema)) = v_schema
                        AND IF(@@lower_case_table_names = 0, s.table_name, LOWER(s.table_name)) = v_lookup
                        AND s.non_unique = 0 AND c.character_set_name IS NOT NULL
                ) THEN
                    -- 自定义修改：在目标排序规则的临时唯一索引上检查全部现有键，重名会在修改正式表之前报错。
                    SET @ratwood_sql = CONCAT('INSERT INTO ratwood_513_probe SELECT * FROM ', v_quoted);
                    PREPARE stmt FROM @ratwood_sql;
                    EXECUTE stmt;
                    DEALLOCATE PREPARE stmt;
                END IF;
                DROP TEMPORARY TABLE ratwood_513_probe;
                SET v_probe_created = FALSE;
            END IF;
        END WHILE;
        SET v_pass = v_pass + 1;
    END WHILE;

    -- 自定义修改：所有游戏表成功后才设置库级默认值并登记版本，失败后可在同一前缀续跑。
    ALTER DATABASE CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_520_ci;
    IF @ratwood_version = '5.12' THEN
        SET @ratwood_sql = CONCAT('INSERT INTO ', v_revision, ' (major, minor) VALUES (5, 13)');
        PREPARE stmt FROM @ratwood_sql;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
    END IF;
    DO RELEASE_LOCK(v_lock);
END$$
DELIMITER ;
CALL ratwood_upgrade_5_13(COALESCE(@ratwood_prefix, ''));
DROP PROCEDURE ratwood_upgrade_5_13;
SET SESSION sql_mode = @ratwood_old_mode, SESSION innodb_strict_mode = @ratwood_old_innodb_strict,
    SESSION unique_checks = @ratwood_old_unique_checks;
