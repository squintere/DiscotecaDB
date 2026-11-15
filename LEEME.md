# DiscotecaDB – Tercera entrega (Base de Datos 2026-2)

## Archivos
| Archivo | Qué es |
|---|---|
| Tercera_Entrega_Discoteca.docx | Documento acumulativo (Partes I, II y III + anexo con el script) |
| Script_DDL_DiscotecaDB.sql | Crea la base: tablas, restricciones, índices, 2 funciones, 3 procedimientos, 6 triggers y la vista |
| Datos_DiscotecaDB.sql | Datos de ejemplo |
| Pruebas_DiscotecaDB.sql | 24 pruebas (varias DEBEN fallar a propósito) |
| app_discoteca.py | Interfaz gráfica en Python + Tkinter (CRUD de las 5 tablas) |
| Sistema_Gestion_Discoteca_Entrega3.erdplus | Diagrama E-R actualizado (fecha_hora_solicitud) |

## Cómo correrlo
1. En MySQL Workbench ejecutar `Script_DDL_DiscotecaDB.sql` y luego `Datos_DiscotecaDB.sql`.
2. `pip install mysql-connector-python`
3. `python app_discoteca.py` → escribir usuario y contraseña de MySQL → Conectar.

Pruebas: en Workbench desmarcar Query > "Stop Script Execution on Errors" y ejecutar
`Pruebas_DiscotecaDB.sql`. Después volver a correr los pasos 1 para dejar los datos limpios.

## PENDIENTE: generar DiscotecaDB.mwb (lo pidió el profe)
1. Correr el paso 1 de arriba.
2. Workbench: Database > Reverse Engineer... > conexión local > Next.
3. Marcar el esquema **DiscotecaDB** > Next > dejar tablas, vista y rutinas > Execute > Finish.
4. File > Save Model As... > `DiscotecaDB.mwb`.
5. (Opcional) Ordenar las tablas en el diagrama y tomar captura si quieren reemplazar la Figura 3.

## Antes de entregar
- En Word: clic derecho en la tabla de contenido > Actualizar campos > Actualizar toda la tabla.
