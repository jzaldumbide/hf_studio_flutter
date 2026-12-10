# HF Studio (`hf_studio_flutter`)

![Flutter](https://img.shields.io/badge/Flutter-3.50%2B-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14%2B-0175C2?logo=dart&logoColor=white)
![Platforms](https://img.shields.io/badge/Plataformas-Android%20%7C%20iOS%20%7C%20Web-3DDC84)
![HuggingFace](https://img.shields.io/badge/Hugging%20Face-Spaces%20%7C%20Router%20%7C%20Hub-FFD21E)

Aplicación multiplataforma en **Flutter** (Android, iOS y Web) para **Traducción multilingüe**, **Generación de texto** y **Resumen de documentos**, diseñada con arquitectura **híbrida gratuita** compatible con:

1. **Hugging Face Spaces gratuitos (Gradio REST SSE)** — incluye la plantilla Python lista (`hf_space_backend/`) para desplegar tu propio backend gratuito en CPU Basic de Hugging Face sin tarjeta ni créditos.
2. **Proveedores gratuitos OpenAI-compatible** — presets de 1 clic para **Groq (Free Tier)**, **OpenRouter (modelos `:free`)**, **LM Studio local** y **Ollama local**.
3. **Hugging Face Inference Router oficial** (`router.huggingface.co/v1/chat/completions`) — para cuentas PRO o con créditos prepago.
4. **Explorador en vivo de Hugging Face Hub** (`https://huggingface.co/api/models`, 100% público y gratuito, sin token).

---

## Funcionalidades principales

- **Traductor IA**: 8 idiomas (`Español`, `Inglés`, `Francés`, `Alemán`, `Portugués`, `Italiano`, `Japonés`, `Chino`), intercambio rápido de idiomas, ejemplos precargados y copia en un toque.
- **Generación de texto**: 6 estilos (`Equilibrado`, `Profesional`, `Creativo`, `Explicación simple`, `Código / Técnico`, `Marketing`) y control de creatividad (`temperature` `0.0–1.2`).
- **Resumen de textos**: 3 formatos (`Breve`, `Puntos clave`, `Detallado`) con indicador automático de porcentaje de compresión.
- **Ajustes y persistencia**: presets rápidos, prueba de conexión, buscador de modelos en el **Hugging Face Hub** e historial reciente persistido con `SharedPreferences`.

---

## Cómo usarlo 100% gratis

### Opción 1: Tu propio Hugging Face Space gratuito (Recomendado)
1. Crea un Space nuevo en https://huggingface.co/new-space eligiendo **SDK: Gradio** y **Hardware: CPU Basic (Free)**.
2. Sube los dos archivos incluidos en `hf_space_backend/`:
   - `hf_space_backend/app.py`
   - `hf_space_backend/requirements.txt`
3. Espera a que el Space pase a estado **Running** y copia su URL directa `.hf.space` (ej. `https://tu-usuario-hf-studio.hf.space`).
4. En la app Flutter, abre la pestaña **Ajustes**, selecciona el preset **HF Space Propio (Gratis)**, pega tu URL y pulsa **Probar conexión**.

### Opción 2: Groq Free Tier / OpenRouter `:free`
- En **Ajustes**, selecciona **Groq Free Tier** o **OpenRouter (:free)**, pega tu API Key gratuita y pulsa **Guardar**.

### Opción 3: 100% local y offline (LM Studio / Ollama)
- Inicia **LM Studio** (puerto `1234`) u **Ollama** (puerto `11434`) con un modelo de Hugging Face (ej. `Qwen2.5`) y elige el preset local en **Ajustes** (no requiere API Key).

---

## Arquitectura

```mermaid
flowchart LR
    UI["Flutter UI (Traducir / Generar / Resumir)"] --> Client["HfAiClient"]
    Client -->|"POST + SSE GET"| Space["Hugging Face Space (Gradio Gratis)"]
    Client -->|"POST /v1/chat/completions"| OpenAI["Groq / OpenRouter / LM Studio / Ollama / HF Router"]
    Settings["Ajustes + Explorador Hub"] --> Hub["Hugging Face Hub API (Gratis)"]
```

---

## Ejecución y pruebas

```bash
cd hf_studio_flutter
flutter pub get

# Ejecutar en Web o Móvil
flutter run -d chrome
flutter run

# Análisis y pruebas
flutter analyze
flutter test
flutter build web
```
