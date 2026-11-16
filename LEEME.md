# DiscotecaDB – Tercera entrega (Base de Datos 2026-2)

## Archivos
| Archivo | Qué es |
|---|---|
| Tercera_Entrega_Discoteca.docx | Documento acumulativo editable (Partes I, II y III + anexo con el script) |
| Tercera_Entrega_Discoteca.pdf | Versión PDF del documento acumulativo |
| DiscotecaDB.mwb | Modelo de MySQL Workbench incluido; las restricciones CHECK están en el script DDL |
| Script_DDL_DiscotecaDB.sql | Crea la base: tablas, restricciones, índices, 2 funciones, 3 procedimientos, 7 triggers y la vista |
| Datos_DiscotecaDB.sql | Datos de ejemplo |
| Pruebas_DiscotecaDB.sql | 27 pruebas (varias DEBEN fallar a propósito) |
| app_discoteca.py | Interfaz gráfica en Python + Tkinter (CRUD de las 5 tablas) |
| Sistema_Gestion_Discoteca_Entrega3.erdplus | Diagrama E-R actualizado (fecha_hora_solicitud) |

## Cómo correrlo
1. En MySQL Workbench ejecutar `Script_DDL_DiscotecaDB.sql` y luego `Datos_DiscotecaDB.sql`.
2. `pip install mysql-connector-python`
3. `python app_discoteca.py` → escribir usuario y contraseña de MySQL → Conectar.

Pruebas: en Workbench desmarcar Query > "Stop Script Execution on Errors" y ejecutar
`Pruebas_DiscotecaDB.sql`. Después volver a correr los pasos 1 para dejar los datos limpios.

## Modelo de MySQL Workbench
`DiscotecaDB.mwb` ya está incluido. Contiene las tablas, relaciones, comentarios,
rutinas, vista y triggers. Las diez restricciones CHECK están en
`Script_DDL_DiscotecaDB.sql`, que es la referencia para crear la base completa.

Si se modifica el esquema, actualizar el modelo mediante ingeniería inversa en
Workbench: Database > Reverse Engineer... > seleccionar DiscotecaDB > incluir
tablas, vista y rutinas > guardar como `DiscotecaDB.mwb`.

## Antes de entregar
- En Word: clic derecho en la tabla de contenido > Actualizar campos > Actualizar toda la tabla.
