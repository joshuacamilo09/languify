-- =====================================================================
-- V1 — esquema inicial do Languify.
--
-- O Flyway corre este ficheiro uma única vez (fica registado na tabela
-- flyway_schema_history). NUNCA se edita uma migração já aplicada:
-- para mudar o esquema cria-se uma nova (V3__..., V4__...).
-- =====================================================================

-- PostGIS: tipos e funções geográficas (usado no mapa de conversas).
CREATE EXTENSION IF NOT EXISTS postgis;

-- ---------------------------------------------------------------------
-- Utilizadores (+ definições embutidas na mesma tabela)
-- ---------------------------------------------------------------------
CREATE TABLE users (
    id                        uuid PRIMARY KEY,
    name                      varchar(80)  NOT NULL,
    email                     varchar(254) NOT NULL,
    -- NULL para quem só entra com Google/Apple.
    password_hash             varchar(100),
    google_subject            varchar(255),
    apple_subject             varchar(255),
    native_language           varchar(10)  NOT NULL,
    role                      varchar(20)  NOT NULL DEFAULT 'USER',
    -- Definições
    voice_type                varchar(20)  NOT NULL DEFAULT 'FEMALE',
    theme_mode                varchar(20)  NOT NULL DEFAULT 'SYSTEM',
    auto_play_tts             boolean      NOT NULL DEFAULT true,
    location_consent          boolean      NOT NULL DEFAULT false,
    context_aware_translation boolean      NOT NULL DEFAULT true,
    created_at                timestamptz  NOT NULL,
    updated_at                timestamptz  NOT NULL
);

-- Email único sem distinguir maiúsculas/minúsculas.
CREATE UNIQUE INDEX ux_users_email ON users (lower(email));
CREATE UNIQUE INDEX ux_users_google_subject ON users (google_subject) WHERE google_subject IS NOT NULL;
CREATE UNIQUE INDEX ux_users_apple_subject ON users (apple_subject) WHERE apple_subject IS NOT NULL;

-- ---------------------------------------------------------------------
-- Refresh tokens (guardamos só o HASH, nunca o token em claro)
-- ---------------------------------------------------------------------
CREATE TABLE refresh_tokens (
    id          uuid PRIMARY KEY,
    user_id     uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    token_hash  varchar(64) NOT NULL UNIQUE,
    expires_at  timestamptz NOT NULL,
    revoked_at  timestamptz,
    created_at  timestamptz NOT NULL
);
CREATE INDEX ix_refresh_tokens_user ON refresh_tokens (user_id);

-- ---------------------------------------------------------------------
-- Conversas
-- ---------------------------------------------------------------------
CREATE TABLE conversations (
    id              uuid PRIMARY KEY,
    type            varchar(20)  NOT NULL,           -- REMOTE | FACE_TO_FACE
    status          varchar(20)  NOT NULL,           -- ACTIVE | ENDED
    created_by      uuid REFERENCES users (id) ON DELETE SET NULL,
    latitude        double precision,
    longitude       double precision,
    city            varchar(120),
    country         varchar(120),
    -- Coluna geográfica calculada automaticamente a partir de lat/lng.
    -- A app (JPA) só escreve latitude/longitude; o PostgreSQL mantém esta coluna.
    location        geography(Point, 4326) GENERATED ALWAYS AS (
                        CASE
                            WHEN latitude IS NULL OR longitude IS NULL THEN NULL
                            ELSE ST_SetSRID(ST_MakePoint(longitude, latitude), 4326)::geography
                        END
                    ) STORED,
    created_at      timestamptz NOT NULL,
    ended_at        timestamptz,
    last_message_at timestamptz
);

-- ---------------------------------------------------------------------
-- Participantes: quem está em cada conversa e em que língua fala.
-- user_id é NULL para o convidado do modo cara-a-cara (não tem conta).
-- ---------------------------------------------------------------------
CREATE TABLE participants (
    id               uuid PRIMARY KEY,
    conversation_id  uuid        NOT NULL REFERENCES conversations (id) ON DELETE CASCADE,
    user_id          uuid REFERENCES users (id) ON DELETE SET NULL,
    display_name     varchar(80) NOT NULL,
    language         varchar(10) NOT NULL,
    joined_at        timestamptz NOT NULL,
    last_read_at     timestamptz
);
CREATE INDEX ix_participants_conversation ON participants (conversation_id);
CREATE INDEX ix_participants_user ON participants (user_id);
CREATE UNIQUE INDEX ux_participants_conversation_user
    ON participants (conversation_id, user_id) WHERE user_id IS NOT NULL;

-- ---------------------------------------------------------------------
-- Mensagens (texto original + tradução + metadados da tradução)
-- ---------------------------------------------------------------------
CREATE TABLE messages (
    id                      uuid PRIMARY KEY,
    conversation_id         uuid        NOT NULL REFERENCES conversations (id) ON DELETE CASCADE,
    sender_participant_id   uuid        NOT NULL REFERENCES participants (id) ON DELETE CASCADE,
    input_type              varchar(10) NOT NULL,     -- TEXT | VOICE
    original_text           text        NOT NULL,
    original_language       varchar(10) NOT NULL,
    translated_text         text        NOT NULL,
    target_language         varchar(10) NOT NULL,
    translation_provider    varchar(30) NOT NULL,
    translation_latency_ms  integer     NOT NULL,
    created_at              timestamptz NOT NULL,
    -- Vetor de pesquisa full-text, mantido pelo PostgreSQL.
    -- Config 'simple' = não depende da língua (temos mensagens em várias línguas).
    search_vector           tsvector GENERATED ALWAYS AS (
                                to_tsvector('simple', original_text || ' ' || translated_text)
                            ) STORED
);

-- ---------------------------------------------------------------------
-- Resultados do agente contextual (explicações e resumos)
-- ---------------------------------------------------------------------
CREATE TABLE agent_insights (
    id               uuid PRIMARY KEY,
    conversation_id  uuid        NOT NULL REFERENCES conversations (id) ON DELETE CASCADE,
    message_id       uuid REFERENCES messages (id) ON DELETE CASCADE,
    requested_by     uuid REFERENCES users (id) ON DELETE CASCADE,
    type             varchar(20) NOT NULL,             -- EXPLANATION | SUMMARY
    language         varchar(10) NOT NULL,             -- língua em que o texto foi escrito
    content          text        NOT NULL,
    created_at       timestamptz NOT NULL
);

-- ---------------------------------------------------------------------
-- Dispositivos para notificações push (FCM)
-- ---------------------------------------------------------------------
CREATE TABLE device_tokens (
    id            uuid PRIMARY KEY,
    user_id       uuid         NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    token         varchar(512) NOT NULL UNIQUE,
    platform      varchar(10)  NOT NULL,               -- ANDROID | IOS
    created_at    timestamptz  NOT NULL,
    last_seen_at  timestamptz  NOT NULL
);
CREATE INDEX ix_device_tokens_user ON device_tokens (user_id);
