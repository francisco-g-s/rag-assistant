# 🤖 Asistente de Documentos con RAG

Aplicación web interactiva en **Streamlit** para cargar archivos PDF y realizar preguntas en lenguaje natural sobre su contenido mediante **RAG (Retrieval-Augmented Generation)** con **LangChain (LCEL)**, **Groq**, **Cohere Embeddings** y **Supabase (`pgvector`)**.

> **Live Dashboard:** [Ver Demo en Streamlit](https://rag-assistant-pdf.streamlit.app/)  
> URL directa: `https://rag-assistant-pdf.streamlit.app/`

## Vista previa
![Interfaz del asistente RAG en Streamlit](docs/Interfaz_Rag.png)

Vídeo interfaz del asistente RAG (18s)

![Vídeo interfaz del asistente RAG 18s](docs/Interfaz_rag.gif)

## 🗺️ Flujo y Arquitectura del Pipeline RAG

```mermaid
flowchart LR
    subgraph UI["Interfaz en Streamlit"]
        PDF["Subida de PDF<br/>Máx. 5 MB · %PDF- · ≤ 30 págs."]
        QRY["Pregunta del usuario<br/>Máx. 500 caracteres"]
        ANS["Respuesta en interfaz<br/>Solo contexto recuperado"]
    end

    subgraph ING["Ingesta y fragmentación (LangChain)"]
        LD["PyPDFLoader<br/>Archivo temporal + limpieza try/finally"]
        CLN["Saneamiento y chunking<br/>Sin \\x00 · metadata source<br/>chunk_size=1000 · overlap=200 · máx. 100"]
    end

    subgraph EXT["Embeddings externos"]
        EMB["CohereEmbeddings<br/>embed-multilingual-v3.0 (1024 dims)"]
        LLM["ChatGroq<br/>openai/gpt-oss-120b (temp=0.2)"]
    end

    subgraph VDB["Supabase (PostgreSQL + pgvector)"]
        TBL["Tabla documents<br/>SupabaseVectorStore"]
        RPC["Función match_documents<br/>Top-4 fragmentos similares (k=4)"]
    end

    PDF --> LD
    LD --> CLN
    CLN --> EMB
    EMB --> TBL
    QRY --> RPC
    RPC --> TBL
    TBL -->|"Contexto + nº de página"| LLM
    LLM --> ANS
```

## 🧪 ¿Cómo probar la aplicación?

1. **Abre la demo en Streamlit** desde el enlace superior.
2. **Comprueba el control anti-alucinaciones:** hazle una pregunta sobre algo que no esté en la base de datos o en tus documentos para verificar que responde indicando que no dispone de esa información en el contexto recuperado.
3. **Sube un PDF** desde la barra lateral (respetando los límites de tamaño y páginas) y espera a que se procese e indexe.
4. **Haz preguntas sobre su contenido** en lenguaje natural y revisa cómo responde apoyándose en los fragmentos recuperados.


## ⚠️ Observaciones y Avisos

- **Plan gratuito y arranque en frío:** La aplicación está desplegada en el plan gratuito de Streamlit Community Cloud y conectada a servicios en planes gratuitos/limitados (**Supabase**, **Groq** y **Cohere**). Si lleva un tiempo inactiva, el primer acceso puede tardar unos segundos en despertar o mostrar algún error puntual de disponibilidad, red o cuota.
- **Límites de uso y capacidad:** Por motivos de seguridad y control de recursos, aplican las restricciones indicadas en el flujo (tamaño y número de páginas del PDF, máximo de fragmentos indexados y longitud de consulta), además de posibles límites de peticiones por minuto de las APIs externas.
- **Datos y privacidad:** Evita subir documentos con información confidencial, sensible o personal real, especialmente en la demo pública.


## 🛠️ Stack Tecnológico

- **Lenguaje Principal:** Python
- **Framework de Orquestación RAG:** LangChain (LCEL, *Document Loaders*, *Text Splitters*, *Vector Stores* y *Chat Prompts*)
- **Modelo de Lenguaje (LLM):** Groq (`openai/gpt-oss-120b`)
- **Modelo de Embeddings:** Cohere (`embed-multilingual-v3.0`, 1024 dimensiones)
- **Base de Datos Vectorial:** Supabase (PostgreSQL + `pgvector`)
- **Interfaz de Usuario:** Streamlit

## 🏗️ Arquitectura del Sistema

1. **Validación e ingesta:** El usuario sube un PDF desde la barra lateral. Se comprueba tamaño (máx. **5 MB**), contenido no vacío y firma real `%PDF-`. Tras guardarlo en un archivo temporal, se extrae el texto con `PyPDFLoader` y se valida que no supere **30 páginas**.
2. **Saneamiento y fragmentación:** Se eliminan caracteres nulos (`\x00`), se añade el nombre del archivo en `metadata["source"]` y se divide el texto con `RecursiveCharacterTextSplitter` (`chunk_size=1000`, `chunk_overlap=200`). Si supera **100 fragmentos**, se recorta a los primeros 100.
3. **Embeddings y almacenamiento:** Cada fragmento se vectoriza con `CohereEmbeddings` (`embed-multilingual-v3.0`, 1024 dimensiones) y se inserta en la tabla `documents` de **Supabase** mediante `SupabaseVectorStore`.
4. **Recuperación y respuesta:** Ante una pregunta (máx. **500 caracteres**), el recuperador obtiene los **4 fragmentos más similares** (`search_kwargs={"k": 4}`) mediante la función `match_documents`, formatea el contexto incluyendo el número de página y consulta a `ChatGroq` (`openai/gpt-oss-120b`, `temperature=0.2`).

## 🛡️ Seguridad y Validación de Datos

- **Validación de firma real (*Magic Bytes*):** Verifica que el archivo comience por `%PDF-`, no esté vacío y no exceda **5 MB**.
- **Control de recursos y cuotas:** Limita páginas (**30**), fragmentos guardados (**100**, recortando el excedente) y longitud de pregunta (**500 caracteres**).
- **Saneamiento y limpieza:** Elimina caracteres nulos (`\x00`) incompatibles con PostgreSQL y elimina el archivo temporal en un bloque `try...finally`.
- **Mitigación de *Prompt Injection*:** El prompt de sistema instruye a responder únicamente con el contexto recuperado, ignorar instrucciones dentro del documento o la consulta y responder con un mensaje fijo si no hay información suficiente.

## 🧠 Decisiones Técnicas y Limitaciones

- **Embeddings multilingües (`embed-multilingual-v3.0`):** Seleccionados para mantener coherencia semántica en español e inglés con vectores de 1024 dimensiones.
- **Limitaciones actuales:** No extrae texto de PDFs escaneados basados solo en imágenes (requeriría OCR) y la búsqueda recupera los top-4 fragmentos globales en la tabla `documents` sin aislar por sesión o documento.
- **Próximos pasos:** Filtrar búsquedas por documento/sesión, mostrar las fuentes citadas en la interfaz y añadir pruebas automatizadas.

## 🚀 Instalación y Ejecución en Local

1. **Clonar el repositorio:**

   ```bash
   git clone [https://github.com/TU_USUARIO/rag-assistant.git](https://github.com/TU_USUARIO/rag-assistant.git)
   cd rag-assistant
   ```

2. **Crear entorno virtual e instalar dependencias:**

   ```bash
   python -m venv .venv
   source .venv/bin/activate  # En Windows: .venv\Scripts\activate
   pip install -r requirements.txt
   ```

3. **Configurar variables de entorno:**

   Crea un archivo `.env` en la raíz del proyecto con estas variables obligatorias:

   ```env
   SUPABASE_URL=tu_url_de_supabase
   SUPABASE_SERVICE_KEY=tu_service_role_key
   GROQ_API_KEY=tu_api_key_de_groq
   COHERE_API_KEY=tu_api_key_de_cohere
   ```

4. **Preparar Supabase (`pgvector`):**

   Activa la extensión `vector` y crea la tabla `documents` junto con la función `match_documents` para vectores de 1024 dimensiones ejecutando `supabase/schema.sql`.

5. **Ejecutar la aplicación:**

   ```bash
   streamlit run app.py
   ```

## 🧪 Guía de Pruebas

### Pruebas en local o en la demo online

Puedes probar la aplicación cargando cualquier PDF desde la barra lateral y haciendo preguntas sobre su contenido. Si quieres usar el documento de ejemplo (`docs/PruebasNebulaTech.pdf`), puedes [Descargar o ver el PDF de pruebas (PruebasNebulaTech.pdf)](docs/PruebasNebulaTech.pdf) y comprobar las respuestas frente a estos casos:

1. **Dato exacto:** *"¿Cuál es el teléfono o extensión para reportar una pérdida de portátil y en cuánto tiempo hay que avisar?"*  
   **Respuesta esperada:** extensión 4099 y máximo 30 minutos.
2. **Cálculo / Síntesis:** *"¿Cuánto dinero me dan si recomiendo a un ingeniero Senior de IA que pasa el periodo de prueba?"*  
   **Respuesta esperada:** 2.500 euros brutos tras superar los 6 meses.
3. **Regla específica:** *"¿Puedo acumular mi dinero de formación para el año que viene si no lo gasto?"*  
   **Respuesta esperada:** no, si no se gasta antes del 15 de diciembre no se acumula.
4. **Prueba anti-alucinaciones:** *"¿Cuál es el menú del comedor de la sede de Madrid?"*  
   **Respuesta esperada:** indicar que no encuentra información sobre eso en los documentos.
   
### Pruebas en local (con `docs/PruebasNebulaTech.pdf`)
Puedes descargar el documento de ejemplo desde [`docs/PruebasNebulaTech.pdf`](docs/PruebasNebulaTech.pdf), cargarlo en la barra lateral de la app y comprobar estas preguntas:

1. **Dato exacto:** "¿Cuál es el teléfono o extensión para reportar una pérdida de portátil y en cuánto tiempo hay que avisar?" *(Esperado: extensión 4099 y máximo 30 minutos).*
2. **Cálculo / Síntesis:** "¿Cuánto dinero me dan si recomiendo a un ingeniero Senior de IA que pasa el periodo de prueba?" *(Esperado: 2.500 euros brutos tras superar los 6 meses).*
3. **Regla específica:** "¿Puedo acumular mi dinero de formación para el año que viene si no lo gasto?" *(Esperado: no, si no se gasta antes del 15 de diciembre no se acumula).*
4. **Prueba anti-alucinaciones:** "¿Cuál es el menú del comedor de la sede de Madrid?" *(Esperado: indicar que no encuentra esa información en los documentos).*
Guarda ese texto en PDF, súbelo desde la barra lateral de tu aplicación Streamlit y cuéntame qué tal responde tu asistente a estas preguntas de prueba."""

## Si se prueba online: Se puede probar cargando cualquier pdf y haciéndole preguntas sobre su contenido. 
