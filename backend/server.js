import express from "express";
import dotenv from "dotenv";
import { DatabaseSync } from "node:sqlite";
import { GoogleGenAI } from "@google/genai";

dotenv.config();

const app = express();
app.use(express.json());

const PORT = Number(process.env.PORT || 3000);
const MODEL = process.env.GEMINI_MODEL || "gemini-3.8-flash";
const MIN_DESC = 10;
const MAX_DESC = 1000;

// ---------- Base de datos SQLite ----------
const db = new DatabaseSync("incluapp.db");
db.exec(`
  CREATE TABLE IF NOT EXISTS incidencias (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    descripcion TEXT NOT NULL,
    ubicacion TEXT,
    analisis_ia TEXT NOT NULL,
    fecha TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
  )
`);

// ---------- Cliente Gemini (la clave solo vive aquí, en el backend) ----------
const ai = new GoogleGenAI({ apiKey: process.env.GEMINI_API_KEY });

// MEJORA: reintentos cuando Gemini está saturado (503) o limita (429)
async function generarConReintentos(prompt, intentos = 3) {
  for (let i = 1; i <= intentos; i++) {
    try {
      return await ai.models.generateContent({
        model: MODEL,
        contents: prompt
      });
    } catch (error) {
      const temporal = error.status === 503 || error.status === 429;
      if (!temporal || i === intentos) throw error;
      console.warn(`Gemini ocupado (intento ${i}/${intentos}). Reintentando...`);
      await new Promise((r) => setTimeout(r, i * 2000));
    }
  }
}

// ---------- Endpoints ----------
app.get("/api/health", (req, res) => {
  res.json({ estado: "activo", servicio: "IncluApp API" });
});

// Listar todos los reportes (más recientes primero)
app.get("/api/incidencias", (req, res) => {
  const rows = db
    .prepare("SELECT * FROM incidencias ORDER BY id DESC")
    .all();
  res.json(rows);
});

// MEJORA: consultar un reporte por id
app.get("/api/incidencias/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id < 1) {
    return res.status(400).json({ error: "El id debe ser un entero positivo." });
  }
  const row = db.prepare("SELECT * FROM incidencias WHERE id = ?").get(id);
  if (!row) {
    return res.status(404).json({ error: "Reporte no encontrado." });
  }
  res.json(row);
});

// Crear reporte: valida -> Gemini -> guarda en SQLite
app.post("/api/incidencias", async (req, res) => {
  try {
    const { descripcion, ubicacion = "" } = req.body ?? {};

    if (typeof descripcion !== "string" ||
        descripcion.trim().length < MIN_DESC) {
      return res.status(400).json({
        error: `La descripción debe contener al menos ${MIN_DESC} caracteres.`
      });
    }
    // MEJORA: límite máximo para evitar abusos y prompts enormes
    if (descripcion.trim().length > MAX_DESC) {
      return res.status(400).json({
        error: `La descripción no puede exceder ${MAX_DESC} caracteres.`
      });
    }

    const desc = descripcion.trim();
    const ubi = String(ubicacion).trim();

    const prompt = `
Analiza esta situación relacionada con accesibilidad e inclusión.
Devuelve una respuesta breve en español con:
1. Tipo de barrera o problema.
2. Nivel de prioridad (baja, media o alta).
3. Recomendación de atención.
No inventes datos que no estén en la descripción.
Aclara que es una orientación automatizada y requiere validación humana.

Descripción: ${desc}
Ubicación: ${ubi || "No especificada"}
`;

    const result = await generarConReintentos(prompt);
    const analisis = result.text || "No se recibió un análisis de Gemini.";

    const saved = db
      .prepare(
        "INSERT INTO incidencias (descripcion, ubicacion, analisis_ia) VALUES (?, ?, ?)"
      )
      .run(desc, ubi, analisis);

    res.status(201).json({
      id: Number(saved.lastInsertRowid),
      descripcion: desc,
      ubicacion: ubi,
      analisis_ia: analisis
    });
  } catch (error) {
    console.error("Error al registrar incidencia:", error);
    res.status(502).json({
      error: "No fue posible procesar la solicitud. Revisa Gemini y el servidor."
    });
  }
});

// MEJORA: eliminar un reporte (útil para limpiar datos de prueba)
app.delete("/api/incidencias/:id", (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id < 1) {
    return res.status(400).json({ error: "El id debe ser un entero positivo." });
  }
  const info = db.prepare("DELETE FROM incidencias WHERE id = ?").run(id);
  if (info.changes === 0) {
    return res.status(404).json({ error: "Reporte no encontrado." });
  }
  res.json({ mensaje: `Reporte #${id} eliminado.` });
});

app.listen(PORT, "0.0.0.0", () => {
  console.log(`IncluApp API disponible en el puerto ${PORT}`);
});