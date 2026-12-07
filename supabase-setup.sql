-- Proyecto Final · MysteryFoot · Vector Store para el RAG
-- Pegar en Supabase → SQL Editor → Run, en el proyecto nuevo del curso.
-- 1024 dimensiones = Cohere embed-multilingual-v3.0. Si cambia el modelo de embeddings, cambia este número.

-- 1. Activar pgvector
create extension if not exists vector;

-- 2. Tabla donde n8n guarda los fragmentos del documento
create table if not exists documents (
  id bigserial primary key,
  content text,            -- el texto del fragmento
  metadata jsonb,          -- de qué documento y sección viene
  embedding vector(1024)   -- el vector del fragmento
);

-- 3. Función de búsqueda que usa el nodo Supabase Vector Store de n8n
create or replace function match_documents (
  query_embedding vector(1024),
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
#variable_conflict use_column
begin
  return query
  select
    id,
    content,
    metadata,
    1 - (documents.embedding <=> query_embedding) as similarity
  from documents
  where metadata @> filter
  order by documents.embedding <=> query_embedding
  limit match_count;
end;
$$;

-- La tabla de memoria del agente (n8n_chat_histories) la crea sola
-- el nodo Postgres Chat Memory la primera vez que se ejecuta.

-- Permisos para la clave secreta (service_role) que usa n8n
grant usage on schema public to service_role;
grant select, insert, update, delete on table public.documents to service_role;
grant usage, select on sequence public.documents_id_seq to service_role;
grant execute on function public.match_documents(vector, int, jsonb) to service_role;
