<div align="center">

# 🤗 HF Studio

### Inteligencia artificial generativa desde Flutter

Traduce, genera y resume textos utilizando modelos de lenguaje en la nube o en tu propia infraestructura.

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14%2B-0175C2?logo=dart&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?logo=python&logoColor=white)
![Hugging Face](https://img.shields.io/badge/Hugging%20Face-FFD21E?logo=huggingface&logoColor=black)
![Platforms](https://img.shields.io/badge/Android%20%7C%20iOS%20%7C%20Web-3DDC84)
![Version](https://img.shields.io/badge/version-1.0.0-blue)

[Funcionalidades](#funcionalidades) · [Arquitectura](#arquitectura) · [Instalación](#instalación) · [Configuración](#configuración-de-proveedores) · [Retos](#retos-académicos)

</div>

---

## Descripción

HF Studio es un laboratorio de integración de modelos de lenguaje (LLM) con aplicaciones móviles. Separa la interfaz de usuario del proveedor de inferencia para explorar distintas alternativas sin reconstruir toda la aplicación.

El repositorio incluye un cliente Flutter y una plantilla de backend Python para Gradio. Es posible experimentar con servicios alojados o servidores locales, según los recursos disponibles.

## Funcionalidades

| Módulo | Capacidades |
|---|---|
| 🌐 Traducción | Ocho idiomas: español, inglés, francés, alemán, portugués, italiano, japonés y chino. Intercambio de idiomas y copia del resultado. |
| ✍️ Generación | Seis estilos de respuesta y temperatura configurable entre 0 y 1.2. |
| 📝 Resumen | Formatos breve, puntos clave y detallado; indicador de compresión. |
| 🔎 Explorador | Consulta del catálogo público de modelos de Hugging Face Hub. |
| ⚙️ Ajustes | Selección de proveedor, configuración y prueba de conectividad. |
| 🕘 Historial | Persistencia de operaciones recientes mediante SharedPreferences. |

## Arquitectura

```mermaid
flowchart LR
    U[Usuario] --> UI[Flutter UI]
    UI --> C[HfAiClient]
    C -->|Gradio REST y SSE| S[HF Space]
    C -->|Chat Completions| P[HF Router / Groq / OpenRouter]
    C -->|Chat Completions| L[LM Studio / Ollama]
    UI --> A[Ajustes y explorador]
    A --> H[Hugging Face Hub API]
    UI --> D[(SharedPreferences)]
    S --> M[Modelo de lenguaje]
    P --> N[Inferencia remota]
    L --> O[Inferencia local]
```

### Responsabilidades

| Componente | Responsabilidad |
|---|---|
| Flutter | Capturar entradas, presentar resultados y gestionar interacción. |
| HfAiClient | Adaptar solicitudes al protocolo del proveedor elegido. |
| Backend Gradio | Exponer operaciones de inferencia mediante una API. |
| Servidor compatible con OpenAI | Recibir mensajes y devolver respuestas generadas. |
| Hub API | Consultar información de modelos, independientemente de la inferencia. |
| SharedPreferences | Conservar información local de la aplicación. |

### Flujo conceptual de una solicitud

```mermaid
sequenceDiagram
    actor U as Usuario
    participant F as Flutter
    participant C as HfAiClient
    participant P as Proveedor
    U->>F: Ingresa texto y selecciona operación
    F->>C: Solicita inferencia
    alt Gradio
        C->>P: POST de solicitud
        P-->>C: Identificador de evento
        C->>P: GET de eventos SSE
        P-->>C: Resultado o error
    else API compatible con OpenAI
        C->>P: POST chat/completions
        P-->>C: Respuesta JSON o error
    end
    C-->>F: Resultado procesado
    F-->>U: Presentación del resultado
```

> SSE (Server-Sent Events) permite recibir eventos enviados por un servidor mediante HTTP. No implica necesariamente que el modelo entregue cada token individualmente.

## Tecnologías

| Dependencia | Versión declarada | Uso |
|---|---|---|
| Flutter | SDK | Interfaz multiplataforma |
| Dart | `^3.14.0` | Lenguaje y programación asíncrona |
| material_ui | `^1.1.0` | Componentes de interfaz |
| cupertino_icons | `^1.0.8` | Iconografía |
| http | `^1.6.0` | Comunicación HTTP |
| shared_preferences | `^2.5.3` | Persistencia local |
| intl | `^0.20.2` | Formateo e internacionalización |
| flutter_lints | `^6.0.0` | Análisis estático |

Las versiones corresponden al `pubspec.yaml`; el archivo `pubspec.lock` registra las versiones resueltas.

## Estructura del proyecto

```text
hf_studio_flutter/
├── android/                  # Proyecto nativo Android
├── ios/                      # Proyecto nativo iOS
├── web/                      # Plataforma web
├── lib/                      # Código Dart de la aplicación
├── test/                     # Pruebas Flutter
├── hf_space_backend/
│   ├── app.py                # Backend Python
│   └── requirements.txt      # Dependencias Python
├── analysis_options.yaml
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

## Instalación

### 1. Preparar el entorno

Instala Flutter con un SDK Dart compatible con `^3.14.0`, Git y las herramientas de la plataforma objetivo. Para Android, configura Android SDK; para iOS necesitas macOS y Xcode; para Web, Chrome es una opción de desarrollo.

```bash
flutter doctor -v
flutter --version
```

### 2. Clonar el repositorio

```bash
git clone https://github.com/jzaldumbide/hf_studio_flutter.git
cd hf_studio_flutter
flutter pub get
```

### 3. Ejecutar

```bash
flutter devices
flutter run -d chrome
# O selecciona un dispositivo móvil:
flutter run -d <DEVICE_ID>
```

Sustituye `<DEVICE_ID>` por el identificador mostrado por `flutter devices`.

## Configuración de proveedores

| Proveedor | Modalidad | Credenciales | Consideraciones |
|---|---|---|---|
| HF Space propio | Nube / Gradio | Según visibilidad y configuración | CPU gratuita sujeta a disponibilidad y suspensión |
| HF Inference Router | Nube | Token HF | Cuotas, créditos y modelos disponibles |
| Groq | Nube | API key | Límites del plan y catálogo |
| OpenRouter | Nube | API key | Modelos gratuitos sujetos a disponibilidad |
| LM Studio | Local | Según configuración | Modelo descargado y servidor iniciado |
| Ollama | Local | Según configuración | Recursos de RAM y CPU/GPU |

**No todos los servicios son ilimitados ni garantizan inferencia gratuita.** Comprueba las condiciones del proveedor antes de utilizarlo.

### A. Hugging Face Space propio

1. Abre [New Space](https://huggingface.co/new-space).
2. Selecciona Gradio y hardware CPU Basic si está disponible.
3. Sube `hf_space_backend/app.py` y `hf_space_backend/requirements.txt` a la raíz del Space.
4. Espera a que finalice la construcción y revisa los logs.
5. Copia la URL directa del servicio, por ejemplo `https://usuario-hf-studio.hf.space`.
6. En Flutter, abre Ajustes, selecciona el preset de Space propio, introduce la URL y prueba la conexión.
7. Guarda la configuración y realiza una traducción corta.

Si el Space requiere autenticación, comprueba que el cliente admite el mecanismo necesario antes de usarlo.

### B. Servicios compatibles con OpenAI

Selecciona el preset correspondiente en Ajustes, introduce la credencial y verifica que el modelo elegido esté habilitado para inferencia.

| Servicio | Base URL de referencia |
|---|---|
| Hugging Face Router | `https://router.huggingface.co/v1` |
| Groq | `https://api.groq.com/openai/v1` |
| OpenRouter | `https://openrouter.ai/api/v1` |

Estas son bases de referencia; utiliza el formato que espera el campo de configuración del preset, evitando duplicar `/v1` o `/chat/completions`.

### C. LM Studio

1. Descarga un modelo compatible con tu equipo.
2. Carga el modelo e inicia el servidor de API en LM Studio.
3. Selecciona el preset local en HF Studio.
4. Comprueba el puerto (habitualmente `1234`) y el identificador del modelo.

```bash
curl http://localhost:1234/v1/models
```

### D. Ollama

Ejemplo de preparación de un modelo local (requiere descargarlo inicialmente):

```bash
ollama pull qwen2.5:1.5b
ollama list
curl http://localhost:11434/v1/models
```

Inicia Ollama si todavía no está ejecutándose. Selecciona su preset y utiliza el nombre exacto del modelo instalado.

### Conectar un teléfono a un servidor local

```mermaid
flowchart LR
    T[Teléfono Flutter] -->|Wi-Fi / HTTP| R[Red local]
    R --> PC[PC o NAS]
    PC --> L[LM Studio / Ollama]
    L --> M[Modelo descargado]
```

| Entorno del cliente | Dirección de ejemplo para Ollama |
|---|---|
| Navegador en el servidor | `http://localhost:11434` |
| Emulador Android estándar | `http://10.0.2.2:11434` |
| Teléfono físico | `http://192.168.1.100:11434` |

La IP privada es ilustrativa. El servidor debe escuchar en una interfaz accesible, el firewall debe permitir la conexión y ambos equipos deben tener conectividad. En Web también pueden aplicar restricciones CORS y contenido mixto; Android e iOS pueden bloquear HTTP sin cifrar. No desactives globalmente estas protecciones ni publiques el servidor sin autenticación.

## Conceptos de inteligencia artificial

### Modelo, catálogo e inferencia

El Hub permite descubrir modelos; que un modelo figure allí no significa que esté desplegado en un proveedor ni que sea compatible con cualquier dispositivo. La inferencia es el proceso de ejecutar un modelo para producir una salida a partir de una entrada.

### Temperatura

La temperatura modifica el muestreo de tokens. Un valor bajo suele favorecer respuestas más conservadoras y uno alto puede aumentar la variedad. No garantiza exactitud ni determinismo; su efecto depende del modelo y del servidor.

### Ejemplo de API

Una solicitud ilustrativa al protocolo Chat Completions:

```json
{
  "model": "qwen2.5:1.5b",
  "messages": [
    {"role": "system", "content": "Responde en español."},
    {"role": "user", "content": "Explica qué es una API REST."}
  ],
  "temperature": 0.3
}
```

El identificador debe existir en el servidor seleccionado. Este ejemplo explica el protocolo, no reproduce necesariamente la solicitud exacta del cliente.

### Medición de compresión

Para comparar resúmenes puede utilizarse la reducción porcentual `100 × (1 − longitud_salida / longitud_entrada)`, siempre que la entrada no esté vacía y ambas longitudes utilicen la misma unidad. Un resumen más corto no necesariamente conserva mejor la información.

## Compilación y pruebas

```bash
flutter analyze
flutter test
flutter build apk --release
flutter build appbundle --release
flutter build web --release
# Solo macOS con Xcode configurado:
flutter build ios --release
```

| Artefacto | Ubicación habitual |
|---|---|
| APK | `build/app/outputs/flutter-apk/app-release.apk` |
| AAB | `build/app/outputs/bundle/release/app-release.aab` |
| Web | `build/web/` |

La distribución en tiendas requiere firma y configuración adicionales.

### Lista de verificación funcional

- [ ] Probar traducción en dos idiomas y comprobar el intercambio.
- [ ] Comparar generación con dos temperaturas.
- [ ] Resumir un mismo texto en los tres formatos.
- [ ] Cambiar de proveedor y verificar conectividad.
- [ ] Reiniciar la app y comprobar el historial.
- [ ] Simular pérdida de red y credenciales inválidas.
- [ ] Probar en un dispositivo físico y en Web.

## Solución de problemas

| Síntoma | Qué revisar |
|---|---|
| Error 401 / 403 | Credencial, permisos y acceso al modelo. |
| Error 404 | URL base, ruta API e identificador del modelo. |
| Error 429 | Cuota, límites de frecuencia y créditos. |
| Timeout | Space suspendido, carga inicial del modelo o red. |
| Connection refused | Servidor iniciado, interfaz y puerto. |
| Error CORS | Origen web autorizado por el servidor. |
| Error de SDK | Compatibilidad de Dart y Flutter con pubspec. |
| Respuesta incoherente | Prompt, idioma, modelo y parámetros. |

## Seguridad y privacidad

- Nunca publiques tokens ni claves API en GitHub, capturas o logs.
- SharedPreferences no es un almacén seguro de secretos. Para producción, utiliza almacenamiento seguro en plataformas nativas y un backend que proteja las claves de servicio.
- Los textos enviados a proveedores remotos salen del dispositivo. Evita datos personales, confidenciales o institucionales sin autorización.
- La inferencia local puede funcionar sin Internet una vez descargados los modelos; el explorador del Hub sigue necesitando conectividad.
- Revisa licencias de los modelos y valida las respuestas antes de utilizarlas en decisiones importantes.

## Retos académicos

| Nivel | Reto | Evidencia |
|---|---|---|
| Básico | Incorporar un idioma adicional. | Captura y prueba de traducción. |
| Básico | Agregar validación de entradas vacías. | Pruebas de casos límite. |
| Intermedio | Medir latencia de tres proveedores. | Tabla comparativa con el mismo prompt. |
| Intermedio | Mejorar gestión de errores y reintentos. | Demo con red interrumpida. |
| Avanzado | Implementar almacenamiento seguro de credenciales. | Diseño y pruebas sin exponer claves. |
| Avanzado | Desplegar inferencia en un NAS o servidor local. | Diagrama, configuración y prueba desde el teléfono. |
| Avanzado | Incorporar streaming de tokens cuando el proveedor lo permita. | Demo y medición del tiempo al primer token. |

## Recursos oficiales

- [Flutter](https://docs.flutter.dev/)
- [Hugging Face Spaces](https://huggingface.co/docs/hub/spaces)
- [Hugging Face Inference Providers](https://huggingface.co/docs/inference-providers/)
- [Gradio](https://www.gradio.app/docs)
- [Groq](https://console.groq.com/docs)
- [OpenRouter](https://openrouter.ai/docs)
- [LM Studio](https://lmstudio.ai/docs)
- [Ollama](https://docs.ollama.com/)

## Autor y contribuciones

Proyecto de [Juan Pablo Zaldumbide](https://github.com/jzaldumbide), orientado a la experimentación y enseñanza de desarrollo móvil e inteligencia artificial aplicada.

Para proponer mejoras, abre un issue o pull request describiendo el problema, el cambio y las pruebas realizadas. Consulta al autor sobre las condiciones de reutilización si no existe una licencia explícita.

---

<div align="center">

**Flutter + APIs + LLMs | Aprende construyendo aplicaciones reales**

</div>
