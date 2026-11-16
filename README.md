# DiscotecaDB – Sistema de Gestión de Discoteca
Proyecto de Base de Datos 2026-2 · Javier Sierra, Miguel Alzate, Samuel Quintero

## Contenido
- `Script_DDL_DiscotecaDB.sql`: crea la base (tablas, restricciones, 2 funciones, 3 procedimientos, 7 triggers y una vista)
- `Datos_DiscotecaDB.sql`: datos de ejemplo
- `Pruebas_DiscotecaDB.sql`: 32 pruebas de las reglas de negocio
- `app_discoteca.py`: interfaz gráfica en Python + Tkinter
- `DiscotecaDB.mwb`: modelo de MySQL Workbench
- `Tercera_Entrega_Discoteca.pdf`: documento de la entrega

## Cómo ejecutarlo
1. En MySQL Workbench, ejecutar `Script_DDL_DiscotecaDB.sql` y luego `Datos_DiscotecaDB.sql`.
2. `py -m pip install mysql-connector-python`
3. `py app_discoteca.py`
