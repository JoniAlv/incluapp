# Lo que debes hacer tú en tu computadora

1. Instalar/verificar: `node --version` (>= 22.13), `flutter doctor`, emulador o teléfono.
2. Obtener tu clave en https://aistudio.google.com/ y ponerla en `backend/.env`.
3. `cd backend && npm install && node server.js`
4. En otra terminal: `flutter create app_flutter` (desde incluapp/), luego
   - reemplaza `app_flutter/lib/main.dart` por el de este proyecto,
   - `cd app_flutter && flutter pub add http`.
5. Editar `android/app/src/main/AndroidManifest.xml` (INTERNET + usesCleartextTraffic="true").
6. `flutter run` y probar un reporte.
7. Postman: importar la colección y capturar las 6 pruebas.
8. Reiniciar el servidor y consultar de nuevo (prueba de persistencia).
9. Subir a GitHub SIN `.env`, `node_modules` ni `incluapp.db`.
10. Insertar tus capturas en el reporte Word y escribir tus conclusiones.
