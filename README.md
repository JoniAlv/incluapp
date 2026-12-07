# IncluApp

Aplicación móvil inclusiva para reportar barreras de accesibilidad. Alineada con los
**ODS 10** (Reducción de las desigualdades) y **ODS 11** (Ciudades y comunidades sostenibles).

Práctica 8 · Tecnologías de Construcción de Servicios Web (PRIN0302F) · UVM

## Arquitectura

```
Flutter (Android)  --HTTP/JSON-->  API REST (Node.js + Express)  -->  SQLite (incluapp.db)
                                                                 -->  Gemini API (análisis IA)
```

La clave de Gemini vive **solo en el backend** (`.env`). Nunca se incluye en Flutter ni en el repositorio.

## Requisitos

- Node.js 22.13.0 o superior (por el módulo `node:sqlite`)
- Flutter SDK + Android Studio (emulador o teléfono Android)
- Clave de Gemini API (Google AI Studio)
- Postman (pruebas)

## Ejecutar el backend

```bash
cd backend
npm install
cp .env.example .env     # en Windows: copy .env.example .env
# edita .env y pega tu GEMINI_API_KEY
node server.js
```

Variables de `.env`:

| Variable | Descripción |
|---|---|
| `GEMINI_API_KEY` | Clave de Google AI Studio |
| `GEMINI_MODEL` | Modelo habilitado en tu cuenta (por defecto `gemini-3.8-flash`) |
| `PORT` | Puerto del servidor (3000) |

## Ejecutar la app Flutter

```bash
cd app_flutter
flutter create .          # solo la primera vez, genera la carpeta android/ etc.
flutter pub add http
flutter devices
flutter run
```

- Emulador Android: `baseUrl = 'http://10.0.2.2:3000'` (valor por defecto en `lib/main.dart`).
- Teléfono físico: cambia `baseUrl` por la IPv4 de tu PC (`ipconfig`) y permite Node en el Firewall.

### Permisos Android (solo desarrollo)

En `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<application
    android:usesCleartextTraffic="true"
    ... >
```

> `usesCleartextTraffic` es solo para pruebas locales. En producción usar HTTPS.

## Endpoints

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/api/health` | Estado del servicio |
| GET | `/api/incidencias` | Lista todos los reportes |
| GET | `/api/incidencias/:id` | Consulta un reporte |
| POST | `/api/incidencias` | Crea un reporte y genera análisis con Gemini |
| DELETE | `/api/incidencias/:id` | Elimina un reporte |

Ejemplo `POST /api/incidencias`:

```json
{ "descripcion": "La rampa de acceso a la biblioteca está bloqueada por objetos.", "ubicacion": "Campus UVM" }
```

Validaciones: `descripcion` obligatoria, mínimo 10 y máximo 1000 caracteres (HTTP 400 si no se cumple).

## Pruebas

Importa `postman/IncluApp.postman_collection.json` en Postman y ejecuta las solicitudes en orden.

## Mejoras sobre la base de clase

- Endpoints `GET /:id` y `DELETE /:id`, y validación de longitud máxima.
- Flutter: tamaño de texto configurable, etiquetas semánticas, mensajes de error en color,
  indicador de carga, actualización por arrastre, detalle expandible con el análisis de IA por reporte.

## Aviso

El análisis de Gemini es una orientación automatizada y requiere validación humana.
No registres datos personales reales en las pruebas.
