-- Base vectorial para el RAG de Sofia's Hotel (n8n + Ollama nomic-embed-text, 768 dimensiones)

-- 1. Activar pgvector
create extension if not exists vector;

-- 2. Tabla donde n8n guarda los fragmentos del documento
create table if not exists documents (
  id bigserial primary key,
  content text,
  metadata jsonb,
  embedding vector(768)
);

-- 3. Función de búsqueda que usa el nodo Supabase Vector Store de n8n
create or replace function match_documents (
  query_embedding vector(768),
  match_count int default null,
  filter jsonb default '{}'
) returns table (
  id bigint,
  content text,
  metadata jsonb,
  similarity float
)
language plpgsql
as $$
begin
  return query
  select
    documents.id,
    documents.content,
    documents.metadata,
    1 - (documents.embedding <=> query_embedding) as similarity
  from documents
  where documents.metadata @> filter
  order by documents.embedding <=> query_embedding
  limit match_count;
end;
$$;

-- 4. Seguridad: la tabla solo se usa desde n8n con la service_role key
alter table documents enable row level security;
