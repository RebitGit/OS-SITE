-- ============================================================
-- NEXUS OS — database.sql
-- ============================================================

CREATE DATABASE IF NOT EXISTS nexus_os
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE nexus_os;

CREATE TABLE users (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  username        VARCHAR(32)  NOT NULL,
  email           VARCHAR(190) NOT NULL,
  password_hash   VARCHAR(255) NOT NULL,
  display_name    VARCHAR(64)  NOT NULL DEFAULT '',
  bio             VARCHAR(500) NOT NULL DEFAULT '',
  avatar_path     VARCHAR(255) NULL,
  role            ENUM('user','admin') NOT NULL DEFAULT 'user',
  status          ENUM('active','blocked') NOT NULL DEFAULT 'active',
  email_verified  TINYINT(1) NOT NULL DEFAULT 0,
  last_login_at   DATETIME NULL,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_username (username),
  UNIQUE KEY uq_users_email    (email),
  KEY idx_users_role           (role),
  KEY idx_users_status         (status)
) ENGINE=InnoDB;

CREATE TABLE user_settings (
  user_id              BIGINT UNSIGNED NOT NULL,
  theme                ENUM('dark','midnight','aurora','light') NOT NULL DEFAULT 'dark',
  accent_color         VARCHAR(7) NOT NULL DEFAULT '#6C8CFF',
  secondary_accent     VARCHAR(7) NOT NULL DEFAULT '#9B7CFF',
  wallpaper            VARCHAR(64) NOT NULL DEFAULT 'aurora',
  ui_opacity           TINYINT UNSIGNED NOT NULL DEFAULT 92,
  ui_scale             ENUM('compact','normal','comfortable') NOT NULL DEFAULT 'normal',
  taskbar_position     ENUM('bottom','top') NOT NULL DEFAULT 'bottom',
  notif_toast_enabled  TINYINT(1) NOT NULL DEFAULT 1,
  notif_sound_enabled  TINYINT(1) NOT NULL DEFAULT 0,
  notif_history_limit  SMALLINT UNSIGNED NOT NULL DEFAULT 50,
  show_clock_seconds   TINYINT(1) NOT NULL DEFAULT 0,
  auto_lock_minutes    SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  updated_at           DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id),
  CONSTRAINT fk_settings_user
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE user_sessions (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  session_id      CHAR(64) NOT NULL,
  ip_address      VARCHAR(45) NOT NULL DEFAULT '',
  user_agent      VARCHAR(255) NOT NULL DEFAULT '',
  last_activity   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_user_sessions_sid (session_id),
  KEY idx_user_sessions_user (user_id, last_activity),
  CONSTRAINT fk_sessions_user
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE user_files (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  parent_id       BIGINT UNSIGNED NULL,
  kind            ENUM('folder','file') NOT NULL,
  name            VARCHAR(255) NOT NULL,
  extension       VARCHAR(32) NULL,
  mime_type       VARCHAR(128) NULL,
  size_bytes      BIGINT UNSIGNED NOT NULL DEFAULT 0,
  storage_name    CHAR(36) NULL,
  is_trashed      TINYINT(1) NOT NULL DEFAULT 0,
  trashed_at      DATETIME NULL,
  is_favorite     TINYINT(1) NOT NULL DEFAULT 0,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_files_user_parent (user_id, parent_id, is_trashed),
  KEY idx_files_user_kind   (user_id, kind, is_trashed),
  KEY idx_files_trash       (user_id, is_trashed, trashed_at),
  UNIQUE KEY uq_files_parent_name (user_id, parent_id, name),
  CONSTRAINT fk_files_user   FOREIGN KEY (user_id)   REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_files_parent FOREIGN KEY (parent_id) REFERENCES user_files(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE editor_documents (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  file_id         BIGINT UNSIGNED NULL,
  title           VARCHAR(255) NOT NULL DEFAULT 'Untitled',
  content         MEDIUMTEXT NOT NULL,
  is_dirty        TINYINT(1) NOT NULL DEFAULT 0,
  is_open_tab     TINYINT(1) NOT NULL DEFAULT 1,
  tab_order       SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  opened_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_docs_user_tab (user_id, is_open_tab, tab_order),
  CONSTRAINT fk_docs_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_docs_file FOREIGN KEY (file_id) REFERENCES user_files(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE user_notes (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  title           VARCHAR(150) NOT NULL DEFAULT '',
  body            TEXT NOT NULL,
  category        VARCHAR(64) NOT NULL DEFAULT 'general',
  color           VARCHAR(7) NOT NULL DEFAULT '#6C8CFF',
  is_pinned       TINYINT(1) NOT NULL DEFAULT 0,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_notes_user_pinned (user_id, is_pinned, updated_at),
  KEY idx_notes_user_cat    (user_id, category),
  CONSTRAINT fk_notes_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE user_events (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  title           VARCHAR(150) NOT NULL,
  description     TEXT NULL,
  category        VARCHAR(64) NOT NULL DEFAULT 'general',
  starts_at       DATETIME NOT NULL,
  ends_at         DATETIME NULL,
  all_day         TINYINT(1) NOT NULL DEFAULT 0,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_events_user_start (user_id, starts_at),
  KEY idx_events_user_cat   (user_id, category),
  CONSTRAINT fk_events_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE gallery_images (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  title           VARCHAR(150) NOT NULL DEFAULT '',
  description     VARCHAR(500) NOT NULL DEFAULT '',
  category        VARCHAR(64) NOT NULL DEFAULT 'general',
  original_name   VARCHAR(255) NOT NULL,
  storage_name    CHAR(36) NOT NULL,
  mime_type       VARCHAR(64) NOT NULL,
  size_bytes      BIGINT UNSIGNED NOT NULL DEFAULT 0,
  width           INT UNSIGNED NULL,
  height          INT UNSIGNED NULL,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_gallery_user (user_id, created_at),
  KEY idx_gallery_cat  (user_id, category),
  UNIQUE KEY uq_gallery_storage (storage_name),
  CONSTRAINT fk_gallery_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE user_notifications (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  type            ENUM('file_created','file_deleted','operation_error',
                       'system','settings_changed','login','event_created',
                       'security','admin') NOT NULL,
  title           VARCHAR(150) NOT NULL,
  body            VARCHAR(500) NOT NULL DEFAULT '',
  level           ENUM('info','success','warning','error') NOT NULL DEFAULT 'info',
  is_read         TINYINT(1) NOT NULL DEFAULT 0,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_notif_user_unread (user_id, is_read, created_at),
  CONSTRAINT fk_notif_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE user_activity_logs (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NULL,
  action          VARCHAR(64) NOT NULL,
  subject_type    VARCHAR(32) NULL,
  subject_id      BIGINT UNSIGNED NULL,
  details         JSON NULL,
  ip_address      VARCHAR(45) NOT NULL DEFAULT '',
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_activity_user (user_id, created_at),
  KEY idx_activity_action (action, created_at),
  CONSTRAINT fk_activity_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE user_login_history (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NULL,
  email           VARCHAR(190) NOT NULL,
  success         TINYINT(1) NOT NULL,
  ip_address      VARCHAR(45) NOT NULL DEFAULT '',
  user_agent      VARCHAR(255) NOT NULL DEFAULT '',
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_login_user (user_id, created_at),
  KEY idx_login_email (email, created_at),
  CONSTRAINT fk_login_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE login_attempts (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  email           VARCHAR(190) NOT NULL,
  ip_address      VARCHAR(45) NOT NULL,
  attempted_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_attempts_email_ip (email, ip_address, attempted_at)
) ENGINE=InnoDB;

CREATE TABLE user_applications (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  app_key         VARCHAR(32) NOT NULL,
  title           VARCHAR(120) NOT NULL DEFAULT '',
  state_json      JSON NULL,
  position_x      SMALLINT NOT NULL DEFAULT 80,
  position_y      SMALLINT NOT NULL DEFAULT 80,
  size_w          SMALLINT UNSIGNED NOT NULL DEFAULT 720,
  size_h          SMALLINT UNSIGNED NOT NULL DEFAULT 480,
  is_minimized    TINYINT(1) NOT NULL DEFAULT 0,
  is_active       TINYINT(1) NOT NULL DEFAULT 0,
  z_index         SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  opened_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_apps_user_active (user_id, is_active),
  KEY idx_apps_user_open   (user_id, is_minimized),
  CONSTRAINT fk_apps_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE password_reset_tokens (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  token_hash      CHAR(64) NOT NULL,
  expires_at      DATETIME NOT NULL,
  used_at         DATETIME NULL,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_reset_token (token_hash),
  KEY idx_reset_user (user_id, expires_at),
  CONSTRAINT fk_reset_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE user_desktop_state (
  user_id         BIGINT UNSIGNED NOT NULL,
  startmenu_open  TINYINT(1) NOT NULL DEFAULT 0,
  notifcenter_open TINYINT(1) NOT NULL DEFAULT 0,
  active_app_id   BIGINT UNSIGNED NULL,
  updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id),
  CONSTRAINT fk_desktop_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Seed (пароль заменить после импорта!)
INSERT INTO users (username, email, password_hash, display_name, role, status, email_verified)
VALUES ('admin', 'admin@nexus.local', 'REPLACE_ME_AFTER_HASH', 'NEXUS Administrator', 'admin', 'active', 1);
INSERT INTO user_settings (user_id) VALUES (1);
INSERT INTO user_desktop_state (user_id) VALUES (1);
INSERT INTO user_files (user_id, parent_id, kind, name) VALUES (1, NULL, 'folder', '/');
