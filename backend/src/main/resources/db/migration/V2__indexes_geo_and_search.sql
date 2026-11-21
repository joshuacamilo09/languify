-- =====================================================================
-- V2 — índices de performance: mapa, pesquisa e listagens.
-- Separado do V1 para mostrar como o esquema evolui com migrações.
-- =====================================================================

-- Extensão de trigramas: permite pesquisar utilizadores por parte do nome com índice.
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Mapa: índice espacial GiST para consultas geográficas (ST_DWithin, etc.).
CREATE INDEX ix_conversations_location ON conversations USING GIST (location);

-- Listagem de conversas ordenadas por atividade.
CREATE INDEX ix_conversations_last_activity ON conversations (COALESCE(last_message_at, created_at) DESC);
CREATE INDEX ix_conversations_created_by ON conversations (created_by);

-- Mensagens de uma conversa, da mais recente para a mais antiga (paginação por cursor).
CREATE INDEX ix_messages_conversation_created ON messages (conversation_id, created_at DESC);

-- Pesquisa full-text no histórico.
CREATE INDEX ix_messages_search ON messages USING GIN (search_vector);

-- Pesquisa de utilizadores por nome (LIKE '%texto%').
CREATE INDEX ix_users_name_trgm ON users USING GIN (lower(name) gin_trgm_ops);

-- Explicações/resumos do agente.
CREATE INDEX ix_agent_insights_message ON agent_insights (message_id, type, language);
CREATE INDEX ix_agent_insights_conversation ON agent_insights (conversation_id, type, language);
