-- 1. Activar la extensión vectorial pgvector
create extension if not exists vector;

-- 2. Crear la tabla donde se guardarán tus documentos (1024 dimensiones para BAAI/bge-m3)
create table documents (
  id bigserial primary key,
  content text,
  metadata jsonb,
  embedding vector(1024)
);

-- 3. Crear la función que usará LangChain para buscar los fragmentos más parecidos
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