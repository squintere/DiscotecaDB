"""
DiscotecaDB - Interfaz gráfica (Tercera entrega, Base de Datos 2026-2)
Integrantes: Javier Sierra, Miguel Alzate, Samuel Quintero

Aplicación de escritorio en Python + Tkinter para administrar la base de datos
DiscotecaDB en MySQL. Permite insertar, consultar, actualizar y borrar
registros de las tablas CLIENTE, MESA, RESERVA, EVENTO y EMPLEADO, y usa los
objetos programados en la base de datos:
  - Triggers:       validan cada operación (los errores se muestran en pantalla).
  - Procedimientos: sp_cancelar_reserva (botón "Cancelar reserva") y
                    sp_reservas_por_evento (pestaña "Reporte por evento").
  - Funciones:      fn_mesa_disponible (pestaña "Disponibilidad") y
                    fn_calcular_edad (columna "edad" de Clientes, vía la vista).

Requisitos:
  pip install mysql-connector-python
Ejecución:
  python app_discoteca.py
"""

import tkinter as tk
from tkinter import ttk, messagebox, simpledialog

try:
    import mysql.connector
    from mysql.connector import Error as MySQLError
except ImportError:  # Mensaje claro si falta la librería
    raise SystemExit("Falta la librería: ejecute  pip install mysql-connector-python")

# Valores por defecto de la conexión (se pueden cambiar en la ventana inicial)
DB_CONFIG = {
    "host": "localhost",
    "port": 3306,
    "user": "root",
    "password": "",
    "database": "DiscotecaDB",
}

COLOR_PRIMARIO = "#1f3a68"
COLOR_FONDO = "#f4f6fa"


# =============================================================================
# Capa de acceso a datos
# =============================================================================
class BaseDatos:
    """Encapsula la conexión a MySQL y la ejecución de sentencias."""

    def __init__(self, config):
        self.conn = mysql.connector.connect(**config)
        self.conn.autocommit = False

    def consultar(self, sql, params=()):
        cur = self.conn.cursor()
        try:
            cur.execute(sql, params)
            columnas = [d[0] for d in cur.description] if cur.description else []
            filas = cur.fetchall()
            self.conn.commit()  # cierra la transacción de lectura (ver datos nuevos)
            return columnas, filas
        except MySQLError:
            self.conn.rollback()
            raise
        finally:
            cur.close()

    def ejecutar(self, sql, params=()):
        """INSERT / UPDATE / DELETE. Hace commit o rollback."""
        cur = self.conn.cursor()
        try:
            cur.execute(sql, params)
            self.conn.commit()
            return cur.lastrowid, cur.rowcount
        except MySQLError:
            self.conn.rollback()
            raise
        finally:
            cur.close()

    def llamar_procedimiento(self, nombre, params=()):
        """Ejecuta un procedimiento y devuelve el primer conjunto de resultados."""
        cur = self.conn.cursor()
        try:
            cur.callproc(nombre, params)
            columnas, filas = [], []
            for resultado in cur.stored_results():
                columnas = [d[0] for d in resultado.description]
                filas = resultado.fetchall()
                break
            self.conn.commit()
            return columnas, filas
        except MySQLError:
            self.conn.rollback()
            raise
        finally:
            cur.close()

    def cerrar(self):
        try:
            self.conn.close()
        except Exception:
            pass


def mensaje_error(err):
    """Convierte un error de MySQL en un texto entendible para el usuario."""
    texto = getattr(err, "msg", str(err))
    errno = getattr(err, "errno", None)
    if errno == 3819:  # CHECK
        return f"Se violó una restricción CHECK:\n{texto}"
    if errno == 1062:
        return f"Valor duplicado:\n{texto}"
    if errno == 1451:
        return "No se puede borrar: el registro tiene reservas asociadas (llave foránea)."
    if errno == 1452:
        return "La llave foránea no existe en la tabla referenciada."
    if errno == 1048:
        return f"Falta un dato obligatorio:\n{texto}"
    if errno in (1292, 1366):
        return f"Formato de dato inválido (revise fechas AAAA-MM-DD y horas HH:MM):\n{texto}"
    return texto  # Mensajes de los triggers (SIGNAL 45000) y otros


def llenar_tabla(tree, columnas, filas):
    """Carga filas en un Treeview y ajusta el ancho de cada columna al contenido."""
    tree["columns"] = columnas
    for i, c in enumerate(columnas):
        largo = max([len(str(c))] + [len(str(f[i])) for f in filas if f[i] is not None])
        tree.heading(c, text=c)
        tree.column(c, width=min(max(largo * 8 + 16, 50), 260), minwidth=40,
                    anchor="w", stretch=False)
    tree.delete(*tree.get_children())
    for fila in filas:
        tree.insert("", "end", values=["" if v is None else v for v in fila])


# =============================================================================
# Pestaña genérica de CRUD
# =============================================================================
class CampoForm:
    """Describe un campo del formulario."""

    def __init__(self, columna, etiqueta, tipo="texto", opciones=None,
                 fk_sql=None, obligatorio=True, ayuda=""):
        self.columna = columna
        self.etiqueta = etiqueta
        self.tipo = tipo            # texto | lista | fk | multilinea
        self.opciones = opciones or []
        self.fk_sql = fk_sql        # SQL que devuelve (id, descripción)
        self.obligatorio = obligatorio
        self.ayuda = ayuda
        self.widget = None


class PestanaCRUD(ttk.Frame):
    """Formulario + tabla con botones Nuevo, Guardar, Actualizar, Eliminar."""

    def __init__(self, padre, app, tabla, pk, campos, sql_listado,
                 columnas_busqueda, titulo):
        super().__init__(padre, padding=10)
        self.app = app
        self.tabla = tabla
        self.pk = pk
        self.campos = campos
        self.sql_listado = sql_listado
        self.columnas_busqueda = columnas_busqueda
        self.id_actual = None
        self._construir(titulo)

    # ---------------- interfaz ----------------
    def _construir(self, titulo):
        ttk.Label(self, text=titulo, style="Titulo.TLabel").grid(
            row=0, column=0, columnspan=2, sticky="w", pady=(0, 8))

        # Formulario
        form = ttk.LabelFrame(self, text="Datos del registro", padding=10)
        form.grid(row=1, column=0, sticky="nsw", padx=(0, 10))

        ttk.Label(form, text=f"{self.pk}:").grid(row=0, column=0, sticky="w", pady=3)
        self.lbl_id = ttk.Label(form, text="(nuevo)", foreground="#666")
        self.lbl_id.grid(row=0, column=1, sticky="w", pady=3)

        for i, campo in enumerate(self.campos, start=1):
            texto = campo.etiqueta + (" *" if campo.obligatorio else "")
            ttk.Label(form, text=texto + ":").grid(row=i, column=0, sticky="nw", pady=3)
            if campo.tipo == "lista":
                w = ttk.Combobox(form, values=campo.opciones, state="readonly", width=26)
            elif campo.tipo == "fk":
                w = ttk.Combobox(form, state="readonly", width=26)
            elif campo.tipo == "multilinea":
                w = tk.Text(form, width=28, height=3, font=("Segoe UI", 9))
            else:
                w = ttk.Entry(form, width=29)
            w.grid(row=i, column=1, sticky="w", pady=3)
            campo.widget = w
            if campo.ayuda:
                ttk.Label(form, text=campo.ayuda, foreground="#777",
                          font=("Segoe UI", 8)).grid(row=i, column=2, sticky="w", padx=4)

        botones = ttk.Frame(form)
        botones.grid(row=len(self.campos) + 1, column=0, columnspan=3, pady=(12, 0), sticky="w")
        ttk.Button(botones, text="Nuevo", command=self.limpiar).pack(side="left", padx=2)
        ttk.Button(botones, text="Guardar (insertar)", style="Accent.TButton",
                   command=self.insertar).pack(side="left", padx=2)
        ttk.Button(botones, text="Actualizar", command=self.actualizar).pack(side="left", padx=2)
        ttk.Button(botones, text="Eliminar", command=self.eliminar).pack(side="left", padx=2)
        self.botones_extra = ttk.Frame(form)
        self.botones_extra.grid(row=len(self.campos) + 2, column=0, columnspan=3,
                                pady=(6, 0), sticky="w")

        # Listado
        lista = ttk.LabelFrame(self, text="Consulta", padding=10)
        lista.grid(row=1, column=1, sticky="nsew")
        self.columnconfigure(1, weight=1)
        self.rowconfigure(1, weight=1)

        barra = ttk.Frame(lista)
        barra.pack(fill="x", pady=(0, 6))
        ttk.Label(barra, text="Buscar:").pack(side="left")
        self.txt_buscar = ttk.Entry(barra, width=30)
        self.txt_buscar.pack(side="left", padx=4)
        self.txt_buscar.bind("<Return>", lambda e: self.cargar())
        ttk.Button(barra, text="Buscar", command=self.cargar).pack(side="left", padx=2)
        ttk.Button(barra, text="Ver todos", command=self._ver_todos).pack(side="left", padx=2)

        marco_tabla = ttk.Frame(lista)
        marco_tabla.pack(fill="both", expand=True)
        self.tree = ttk.Treeview(marco_tabla, show="headings", selectmode="browse", height=16)
        sb_y = ttk.Scrollbar(marco_tabla, orient="vertical", command=self.tree.yview)
        sb_x = ttk.Scrollbar(marco_tabla, orient="horizontal", command=self.tree.xview)
        self.tree.configure(yscrollcommand=sb_y.set, xscrollcommand=sb_x.set)
        self.tree.grid(row=0, column=0, sticky="nsew")
        sb_y.grid(row=0, column=1, sticky="ns")
        sb_x.grid(row=1, column=0, sticky="ew")
        marco_tabla.columnconfigure(0, weight=1)
        marco_tabla.rowconfigure(0, weight=1)
        self.tree.bind("<<TreeviewSelect>>", self._al_seleccionar)

        self.lbl_total = ttk.Label(lista, text="", foreground="#555")
        self.lbl_total.pack(anchor="w", pady=(4, 0))

    # ---------------- utilidades del formulario ----------------
    def refrescar_listas_fk(self):
        for campo in self.campos:
            if campo.tipo == "fk":
                _, filas = self.app.db.consultar(campo.fk_sql)
                campo.widget["values"] = [f"{f[0]} - {f[1]}" for f in filas]

    def _leer(self, campo):
        w = campo.widget
        if campo.tipo == "multilinea":
            valor = w.get("1.0", "end").strip()
        else:
            valor = w.get().strip()
        if campo.tipo == "fk" and valor:
            valor = int(valor.split(" - ")[0])
        return valor if valor != "" else None

    def _escribir(self, campo, valor):
        w = campo.widget
        texto = "" if valor is None else str(valor)
        if campo.tipo == "multilinea":
            w.delete("1.0", "end")
            w.insert("1.0", texto)
        elif campo.tipo == "fk":
            coincidencia = [v for v in w["values"] if v.split(" - ")[0] == texto]
            w.set(coincidencia[0] if coincidencia else "")
        elif campo.tipo == "lista":
            w.set(texto)
        else:
            w.delete(0, "end")
            w.insert(0, texto)

    def _valores(self):
        datos = {}
        for campo in self.campos:
            valor = self._leer(campo)
            if valor is None and campo.obligatorio:
                messagebox.showwarning("Dato obligatorio",
                                       f"El campo «{campo.etiqueta}» es obligatorio.")
                campo.widget.focus_set()
                return None
            datos[campo.columna] = valor
        return datos

    def limpiar(self):
        self.id_actual = None
        self.lbl_id.config(text="(nuevo)")
        for campo in self.campos:
            self._escribir(campo, None)
        self.tree.selection_remove(self.tree.selection())
        self.valores_por_defecto()

    def valores_por_defecto(self):
        """Las subclases pueden llenar valores iniciales."""

    # ---------------- CRUD ----------------
    def cargar(self):
        # Se ejecuta la consulta completa y el filtro del buscador se aplica en
        # Python sobre los valores mostrados. Así la consulta no lleva
        # parámetros y los formatos de fecha ('%d/%m/%Y') no se alteran.
        try:
            columnas, filas = self.app.db.consultar(self.sql_listado)
        except MySQLError as e:
            messagebox.showerror("Error al consultar", mensaje_error(e))
            return
        filtro = self.txt_buscar.get().strip().lower()
        if filtro:
            indices = [columnas.index(c) for c in self.columnas_busqueda if c in columnas]
            filas = [f for f in filas
                     if any(filtro in str(f[i]).lower() for i in indices if f[i] is not None)]
        llenar_tabla(self.tree, columnas, filas)
        if self.id_actual is not None:
            for item in self.tree.get_children():
                if str(self.tree.item(item, "values")[0]) == str(self.id_actual):
                    self.tree.selection_set(item)
                    self.tree.focus(item)
                    break
        self.lbl_total.config(text=f"{len(filas)} registro(s)")

    def _ver_todos(self):
        self.txt_buscar.delete(0, "end")
        self.cargar()

    def _al_seleccionar(self, _evento):
        sel = self.tree.selection()
        if not sel:
            return
        id_registro = self.tree.item(sel[0], "values")[0]
        columnas = ", ".join(c.columna for c in self.campos)
        try:
            _, filas = self.app.db.consultar(
                f"SELECT {columnas} FROM {self.tabla} WHERE {self.pk} = %s", (id_registro,))
        except MySQLError as e:
            messagebox.showerror("Error al consultar", mensaje_error(e))
            return
        if not filas:
            self.limpiar()
            return
        self.id_actual = int(id_registro)
        self.lbl_id.config(text=str(self.id_actual))
        for campo, valor in zip(self.campos, filas[0]):
            self._escribir(campo, valor)

    def insertar(self):
        datos = self._valores()
        if datos is None:
            return
        cols = ", ".join(datos)
        marcas = ", ".join(["%s"] * len(datos))
        try:
            nuevo_id, _ = self.app.db.ejecutar(
                f"INSERT INTO {self.tabla} ({cols}) VALUES ({marcas})", tuple(datos.values()))
        except MySQLError as e:
            messagebox.showerror("No se pudo insertar", mensaje_error(e))
            return
        messagebox.showinfo("Registro guardado", f"Se insertó el registro con {self.pk} = {nuevo_id}.")
        self.app.refrescar_todo()
        self.limpiar()

    def actualizar(self):
        if self.id_actual is None:
            messagebox.showwarning("Actualizar", "Seleccione primero un registro de la tabla.")
            return
        datos = self._valores()
        if datos is None:
            return
        asignaciones = ", ".join(f"{c} = %s" for c in datos)
        try:
            self.app.db.ejecutar(
                f"UPDATE {self.tabla} SET {asignaciones} WHERE {self.pk} = %s",
                tuple(datos.values()) + (self.id_actual,))
        except MySQLError as e:
            messagebox.showerror("No se pudo actualizar", mensaje_error(e))
            return
        messagebox.showinfo("Registro actualizado", f"Se actualizó el registro {self.id_actual}.")
        self.app.refrescar_todo()

    def eliminar(self):
        if self.id_actual is None:
            messagebox.showwarning("Eliminar", "Seleccione primero un registro de la tabla.")
            return
        if not messagebox.askyesno("Confirmar",
                                   f"¿Eliminar el registro {self.pk} = {self.id_actual}?"):
            return
        try:
            self.app.db.ejecutar(f"DELETE FROM {self.tabla} WHERE {self.pk} = %s", (self.id_actual,))
        except MySQLError as e:
            messagebox.showerror("No se pudo eliminar", mensaje_error(e))
            return
        messagebox.showinfo("Registro eliminado", "El registro fue eliminado.")
        self.app.refrescar_todo()
        self.limpiar()


class PestanaReservas(PestanaCRUD):
    """CRUD de RESERVA + botón que llama al procedimiento sp_cancelar_reserva."""

    def __init__(self, padre, app):
        campos = [
            CampoForm("id_cliente", "Cliente", "fk",
                      fk_sql="SELECT id_cliente, CONCAT(nombre,' ',apellido) FROM CLIENTE ORDER BY nombre"),
            CampoForm("id_empleado", "Empleado", "fk",
                      fk_sql="SELECT id_empleado, CONCAT(nombre,' ',apellido,' (',cargo,')') FROM EMPLEADO ORDER BY nombre"),
            CampoForm("id_evento", "Evento", "fk",
                      fk_sql="SELECT id_evento, CONCAT(nombre,' (',DATE_FORMAT(fecha,'%d/%m/%Y'),')') FROM EVENTO ORDER BY fecha"),
            CampoForm("id_mesa", "Mesa", "fk",
                      fk_sql="SELECT id_mesa, CONCAT('Mesa ',numero_mesa,' - ',ubicacion,' (cap. ',capacidad,')') FROM MESA ORDER BY numero_mesa"),
            CampoForm("fecha_hora_solicitud", "Fecha/hora solicitud", ayuda="AAAA-MM-DD HH:MM"),
            CampoForm("numero_personas", "Número de personas"),
            CampoForm("estado", "Estado", "lista", opciones=["Pendiente", "Confirmada", "Cancelada"]),
            CampoForm("observaciones", "Observaciones", "multilinea", obligatorio=False),
        ]
        sql = """
            SELECT r.id_reserva, CONCAT(c.nombre,' ',c.apellido) AS cliente,
                   e.nombre AS evento, DATE_FORMAT(e.fecha,'%d/%m/%Y') AS fecha_evento,
                   m.numero_mesa AS mesa, r.numero_personas AS personas, r.estado,
                   CONCAT(em.nombre,' ',em.apellido) AS empleado,
                   DATE_FORMAT(r.fecha_hora_solicitud,'%Y-%m-%d %H:%i') AS solicitud
              FROM RESERVA r
              JOIN CLIENTE c   ON c.id_cliente = r.id_cliente
              JOIN EVENTO e    ON e.id_evento = r.id_evento
              JOIN MESA m      ON m.id_mesa = r.id_mesa
              JOIN EMPLEADO em ON em.id_empleado = r.id_empleado
             ORDER BY r.id_reserva"""
        super().__init__(padre, app, "RESERVA", "id_reserva", campos, sql,
                         ["cliente", "evento", "fecha_evento", "estado", "mesa", "empleado"],
                         "Reservas")
        ttk.Button(self.botones_extra, text="Cancelar reserva (sp_cancelar_reserva)",
                   command=self.cancelar).pack(side="left", padx=2)

    def valores_por_defecto(self):
        _, filas = self.app.db.consultar("SELECT DATE_FORMAT(NOW(), '%Y-%m-%d %H:%i')")
        self._escribir(self.campos[4], filas[0][0])
        self._escribir(self.campos[6], "Pendiente")

    def cancelar(self):
        if self.id_actual is None:
            messagebox.showwarning("Cancelar reserva", "Seleccione primero una reserva.")
            return
        motivo = simpledialog.askstring("Cancelar reserva",
                                        f"Motivo de la cancelación de la reserva {self.id_actual}:",
                                        parent=self)
        if motivo is None:
            return
        try:
            self.app.db.llamar_procedimiento("sp_cancelar_reserva", (self.id_actual, motivo))
        except MySQLError as e:
            messagebox.showerror("No se pudo cancelar", mensaje_error(e))
            return
        messagebox.showinfo("Reserva cancelada",
                            f"La reserva {self.id_actual} quedó Cancelada y la mesa vuelve a estar disponible.")
        self.app.refrescar_todo()
        self._al_seleccionar(None)


# =============================================================================
# Pestañas de consulta (procedimiento y función)
# =============================================================================
class PestanaConsulta(ttk.Frame):
    """Selector de evento + tabla de resultados."""

    def __init__(self, padre, app, titulo, descripcion, texto_boton):
        super().__init__(padre, padding=10)
        self.app = app
        ttk.Label(self, text=titulo, style="Titulo.TLabel").pack(anchor="w")
        ttk.Label(self, text=descripcion, foreground="#555", wraplength=900,
                  justify="left").pack(anchor="w", pady=(2, 10))
        barra = ttk.Frame(self)
        barra.pack(fill="x", pady=(0, 8))
        ttk.Label(barra, text="Evento:").pack(side="left")
        self.cmb_evento = ttk.Combobox(barra, state="readonly", width=45)
        self.cmb_evento.pack(side="left", padx=6)
        ttk.Button(barra, text=texto_boton, style="Accent.TButton",
                   command=self.ejecutar).pack(side="left", padx=4)
        self.tree = ttk.Treeview(self, show="headings", height=18)
        self.tree.pack(fill="both", expand=True)
        self.lbl_resumen = ttk.Label(self, text="", foreground="#333")
        self.lbl_resumen.pack(anchor="w", pady=(6, 0))

    def refrescar_listas_fk(self):
        _, filas = self.app.db.consultar(
            "SELECT id_evento, CONCAT(nombre,' (',DATE_FORMAT(fecha,'%d/%m/%Y'),' ',"
            "TIME_FORMAT(hora_inicio,'%H:%i'),'-',TIME_FORMAT(hora_fin,'%H:%i'),')') "
            "FROM EVENTO ORDER BY fecha, hora_inicio")
        self.cmb_evento["values"] = [f"{f[0]} - {f[1]}" for f in filas]

    def id_evento(self):
        valor = self.cmb_evento.get()
        if not valor:
            messagebox.showwarning("Evento", "Seleccione un evento.")
            return None
        return int(valor.split(" - ")[0])

    def mostrar(self, columnas, filas):
        llenar_tabla(self.tree, columnas, filas)

    def ejecutar(self):
        raise NotImplementedError


class PestanaReporte(PestanaConsulta):
    def __init__(self, padre, app):
        super().__init__(padre, app, "Reporte de reservas por evento",
                         "Ejecuta el procedimiento almacenado sp_reservas_por_evento, que lista las "
                         "reservas de un evento con el cliente, la mesa y el empleado que la gestionó.",
                         "Generar reporte")

    def ejecutar(self):
        id_evento = self.id_evento()
        if id_evento is None:
            return
        try:
            columnas, filas = self.app.db.llamar_procedimiento("sp_reservas_por_evento", (id_evento,))
        except MySQLError as e:
            messagebox.showerror("Error", mensaje_error(e))
            return
        self.mostrar(columnas, filas)
        activas = [f for f in filas if f[5] != "Cancelada"]
        personas = sum(f[4] for f in activas)
        self.lbl_resumen.config(
            text=f"{len(filas)} reserva(s) en total · {len(activas)} activa(s) · {personas} persona(s) esperadas")


class PestanaDisponibilidad(PestanaConsulta):
    def __init__(self, padre, app):
        super().__init__(padre, app, "Disponibilidad de mesas",
                         "Usa la función fn_mesa_disponible(id_mesa, id_evento, NULL) para indicar, mesa "
                         "por mesa, si está libre para el evento elegido (tiene en cuenta los eventos "
                         "cuyo horario se cruza y las mesas fuera de servicio).",
                         "Consultar disponibilidad")

    def ejecutar(self):
        id_evento = self.id_evento()
        if id_evento is None:
            return
        sql = """
            SELECT numero_mesa AS mesa, ubicacion, capacidad, estado_operativo,
                   CASE
                     WHEN estado_operativo <> 'Activa' THEN 'No disponible (fuera de servicio)'
                     WHEN fn_mesa_disponible(id_mesa, %s, NULL) = 1 THEN 'Disponible'
                     ELSE 'Ocupada'
                   END AS disponibilidad
              FROM MESA ORDER BY numero_mesa"""
        try:
            columnas, filas = self.app.db.consultar(sql, (id_evento,))
        except MySQLError as e:
            messagebox.showerror("Error", mensaje_error(e))
            return
        self.mostrar(columnas, filas)
        libres = sum(1 for f in filas if f[4] == "Disponible")
        self.lbl_resumen.config(text=f"{libres} de {len(filas)} mesas disponibles para este evento")


# =============================================================================
# Ventana de conexión y aplicación principal
# =============================================================================
class DialogoConexion(tk.Toplevel):
    def __init__(self, padre):
        super().__init__(padre)
        self.title("Conectar a MySQL")
        self.resizable(False, False)
        self.resultado = None
        marco = ttk.Frame(self, padding=16)
        marco.pack()
        ttk.Label(marco, text="DiscotecaDB", style="Titulo.TLabel").grid(
            row=0, column=0, columnspan=2, pady=(0, 10))
        self.campos = {}
        for i, (clave, etiqueta) in enumerate(
                [("host", "Servidor"), ("port", "Puerto"), ("user", "Usuario"),
                 ("password", "Contraseña"), ("database", "Base de datos")], start=1):
            ttk.Label(marco, text=etiqueta + ":").grid(row=i, column=0, sticky="w", pady=3)
            e = ttk.Entry(marco, width=28, show="*" if clave == "password" else "")
            e.insert(0, str(DB_CONFIG[clave]))
            e.grid(row=i, column=1, pady=3)
            self.campos[clave] = e
        ttk.Button(marco, text="Conectar", style="Accent.TButton",
                   command=self._aceptar).grid(row=7, column=0, columnspan=2, pady=(12, 0))
        self.bind("<Return>", lambda e: self._aceptar())
        # No se usa transient(): en Windows una ventana transient de una
        # ventana oculta (withdraw) no se muestra. Se fuerza al frente.
        self.update_idletasks()
        x = (self.winfo_screenwidth() - self.winfo_reqwidth()) // 2
        y = (self.winfo_screenheight() - self.winfo_reqheight()) // 3
        self.geometry(f"+{x}+{y}")
        self.deiconify()
        self.lift()
        self.attributes("-topmost", True)
        self.after(300, lambda: self.attributes("-topmost", False))
        self.focus_force()
        self.campos["password"].focus_set()
        self.grab_set()

    def _aceptar(self):
        cfg = {k: e.get() if k == "password" else e.get().strip()
               for k, e in self.campos.items()}
        try:
            cfg["port"] = int(cfg["port"])
        except ValueError:
            messagebox.showerror("Puerto", "El puerto debe ser un número.", parent=self)
            return
        self.resultado = cfg
        self.destroy()


class AplicacionDiscoteca(tk.Tk):
    def __init__(self, config=None):
        super().__init__()
        self.title("Sistema de Gestión de Discoteca - DiscotecaDB")
        self.geometry("1280x720")
        self.minsize(1100, 620)
        self.configure(bg=COLOR_FONDO)
        self._estilos()
        self.db = None

        if config is None:
            self.withdraw()
            while self.db is None:
                dialogo = DialogoConexion(self)
                self.wait_window(dialogo)
                if dialogo.resultado is None:
                    self.destroy()
                    return
                self._conectar(dialogo.resultado)
            self.deiconify()
        else:
            self._conectar(config)
            if self.db is None:
                self.destroy()
                return
        self._construir()
        self.protocol("WM_DELETE_WINDOW", self._salir)

    def _conectar(self, cfg):
        try:
            self.db = BaseDatos(cfg)
        except MySQLError as e:
            messagebox.showerror("No se pudo conectar",
                                 f"{mensaje_error(e)}\n\nVerifique que MySQL esté encendido y que "
                                 "se haya ejecutado Script_DDL_DiscotecaDB.sql.")
            self.db = None

    def _estilos(self):
        estilo = ttk.Style(self)
        if "clam" in estilo.theme_names():
            estilo.theme_use("clam")
        estilo.configure(".", font=("Segoe UI", 10), background=COLOR_FONDO)
        estilo.configure("TFrame", background=COLOR_FONDO)
        estilo.configure("TLabelframe", background=COLOR_FONDO)
        estilo.configure("TLabelframe.Label", background=COLOR_FONDO, foreground=COLOR_PRIMARIO,
                         font=("Segoe UI", 10, "bold"))
        estilo.configure("TLabel", background=COLOR_FONDO)
        estilo.configure("Titulo.TLabel", font=("Segoe UI", 15, "bold"), foreground=COLOR_PRIMARIO)
        estilo.configure("Accent.TButton", foreground="white", background=COLOR_PRIMARIO)
        estilo.map("Accent.TButton", background=[("active", "#2d5296")])
        estilo.configure("Treeview.Heading", font=("Segoe UI", 9, "bold"),
                         background="#dde4f0", foreground=COLOR_PRIMARIO)
        estilo.configure("Treeview", rowheight=24, font=("Segoe UI", 9))
        estilo.configure("TNotebook.Tab", padding=(14, 6), font=("Segoe UI", 10))

    def _construir(self):
        encabezado = tk.Frame(self, bg=COLOR_PRIMARIO, height=48)
        encabezado.pack(fill="x")
        tk.Label(encabezado, text="  Sistema de Gestión de Discoteca", bg=COLOR_PRIMARIO,
                 fg="white", font=("Segoe UI", 14, "bold")).pack(side="left", pady=10)
        tk.Label(encabezado, text="Base de Datos 2026-2  ", bg=COLOR_PRIMARIO,
                 fg="#c9d6ee", font=("Segoe UI", 10)).pack(side="right")

        self.cuaderno = ttk.Notebook(self)
        self.cuaderno.pack(fill="both", expand=True, padx=8, pady=8)

        self.pestanas = [
            PestanaReservas(self.cuaderno, self),
            PestanaCRUD(self.cuaderno, self, "CLIENTE", "id_cliente", [
                CampoForm("nombre", "Nombre"),
                CampoForm("apellido", "Apellido"),
                CampoForm("fecha_nacimiento", "Fecha de nacimiento", ayuda="AAAA-MM-DD"),
                CampoForm("telefono", "Teléfono", obligatorio=False),
                CampoForm("correo", "Correo", obligatorio=False),
            ], "SELECT id_cliente, nombre, apellido, fecha_nacimiento, edad, telefono, correo "
               "FROM vw_clientes_con_edad ORDER BY id_cliente",
                ["nombre", "apellido", "telefono", "correo"],
                "Clientes  (la edad se calcula con fn_calcular_edad)"),
            PestanaCRUD(self.cuaderno, self, "MESA", "id_mesa", [
                CampoForm("numero_mesa", "Número de mesa"),
                CampoForm("capacidad", "Capacidad"),
                CampoForm("ubicacion", "Ubicación", ayuda="Ej: Palco VIP, Terraza"),
                CampoForm("estado_operativo", "Estado operativo", "lista",
                          opciones=["Activa", "Fuera de servicio"]),
            ], "SELECT id_mesa, numero_mesa, capacidad, ubicacion, estado_operativo "
               "FROM MESA ORDER BY numero_mesa",
                ["numero_mesa", "ubicacion", "estado_operativo"], "Mesas"),
            PestanaCRUD(self.cuaderno, self, "EVENTO", "id_evento", [
                CampoForm("nombre", "Nombre"),
                CampoForm("fecha", "Fecha", ayuda="AAAA-MM-DD"),
                CampoForm("hora_inicio", "Hora de inicio", ayuda="HH:MM"),
                CampoForm("hora_fin", "Hora de fin", ayuda="HH:MM (puede ser del día siguiente)"),
                CampoForm("descripcion", "Descripción", "multilinea", obligatorio=False),
            ], "SELECT id_evento, nombre, fecha, TIME_FORMAT(hora_inicio,'%H:%i') AS hora_inicio, "
               "TIME_FORMAT(hora_fin,'%H:%i') AS hora_fin, descripcion FROM EVENTO ORDER BY fecha",
                ["nombre", "fecha", "descripcion"], "Eventos"),
            PestanaCRUD(self.cuaderno, self, "EMPLEADO", "id_empleado", [
                CampoForm("nombre", "Nombre"),
                CampoForm("apellido", "Apellido"),
                CampoForm("cargo", "Cargo"),
                CampoForm("telefono", "Teléfono", obligatorio=False),
                CampoForm("correo", "Correo", obligatorio=False),
            ], "SELECT id_empleado, nombre, apellido, cargo, telefono, correo "
               "FROM EMPLEADO ORDER BY id_empleado",
                ["nombre", "apellido", "cargo"], "Empleados"),
            PestanaDisponibilidad(self.cuaderno, self),
            PestanaReporte(self.cuaderno, self),
        ]
        nombres = ["Reservas", "Clientes", "Mesas", "Eventos", "Empleados",
                   "Disponibilidad", "Reporte por evento"]
        for pestana, nombre in zip(self.pestanas, nombres):
            self.cuaderno.add(pestana, text=nombre)

        self.barra_estado = ttk.Label(self, text="", relief="sunken", anchor="w", padding=(8, 2))
        self.barra_estado.pack(fill="x", side="bottom")
        self.refrescar_todo()
        for p in self.pestanas:
            if isinstance(p, PestanaCRUD):
                p.limpiar()

    def refrescar_todo(self):
        try:
            for p in self.pestanas:
                p.refrescar_listas_fk()
                if isinstance(p, PestanaCRUD):
                    p.cargar()
            _, filas = self.db.consultar("SELECT USER(), DATABASE(), VERSION()")
            usuario, base, version = filas[0]
            self.barra_estado.config(text=f"Conectado como {usuario} · base {base} · MySQL {version}")
        except MySQLError as e:
            messagebox.showerror("Error", mensaje_error(e))

    def _salir(self):
        if self.db:
            self.db.cerrar()
        self.destroy()


if __name__ == "__main__":
    app = AplicacionDiscoteca()
    try:
        app.mainloop()
    except tk.TclError:
        pass
