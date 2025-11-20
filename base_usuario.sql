/* ============================================================
   TABLA USUARIO
   Representa a las cuentas que pueden iniciar sesión
============================================================ */
CREATE TABLE Usuario (
    UsuarioId INT IDENTITY PRIMARY KEY,        -- Llave primaria autoincremental
    NombreUsuario VARCHAR(50) UNIQUE NOT NULL, -- Nombre único de usuario
    Clave VARCHAR(200) NOT NULL                -- En producción: debe ir cifrada
);

/* Registrar usuario admin de ejemplo */
INSERT INTO Usuario (NombreUsuario, Clave)
VALUES ('admin', '1234');


/* ============================================================
   LOGIN: PROCEDURE PARA VALIDAR USUARIO
   Si devuelve 1 fila, el login es válido
============================================================ */
CREATE PROCEDURE sp_Usuario_Login
    @NombreUsuario VARCHAR(50),
    @Clave VARCHAR(200)
AS
BEGIN
    SELECT UsuarioId, NombreUsuario
    FROM Usuario
    WHERE NombreUsuario = @NombreUsuario
      AND Clave = @Clave;
END;
GO


/* ============================================================
   TABLA CLIENTES
============================================================ */
CREATE TABLE Clientes (
    ClienteId INT IDENTITY(1,1) PRIMARY KEY,
    Nombre VARCHAR(100) NOT NULL,
    Correo VARCHAR(150),
    Telefono VARCHAR(50)
);
GO


/* ============================================================
   INSERTAR CLIENTE
============================================================ */
CREATE PROCEDURE sp_Clientes_Insertar
    @Nombre VARCHAR(100),
    @Correo VARCHAR(150),
    @Telefono VARCHAR(50)
AS
BEGIN
    INSERT INTO Clientes (Nombre, Correo, Telefono)
    VALUES (@Nombre, @Correo, @Telefono);
END
GO


/* ============================================================
   ACTUALIZAR CLIENTE
============================================================ */
CREATE PROCEDURE sp_Clientes_Actualizar
    @ClienteId INT,
    @Nombre VARCHAR(100),
    @Correo VARCHAR(150),
    @Telefono VARCHAR(50)
AS
BEGIN
    UPDATE Clientes
    SET Nombre = @Nombre,
        Correo = @Correo,
        Telefono = @Telefono
    WHERE ClienteId = @ClienteId;
END
GO


/* ============================================================
   ELIMINAR CLIENTE
============================================================ */
CREATE PROCEDURE sp_Clientes_Eliminar
    @ClienteId INT
AS
BEGIN
    DELETE FROM Clientes
    WHERE ClienteId = @ClienteId;
END
GO


/* ============================================================
   OBTENER CLIENTE POR ID
============================================================ */
CREATE PROCEDURE sp_Clientes_Obtener
    @ClienteId INT
AS
BEGIN
    SELECT ClienteId, Nombre, Correo, Telefono
    FROM Clientes
    WHERE ClienteId = @ClienteId;
END
GO


/* ============================================================
   LISTAR TODOS LOS CLIENTES
============================================================ */
CREATE PROCEDURE sp_Clientes_Listar
AS
BEGIN
    SELECT ClienteId, Nombre, Correo, Telefono
    FROM Clientes;
END
GO



/* ============================================================
   TABLA PRODUCTOS
============================================================ */
CREATE TABLE Productos (
    ProductoId INT IDENTITY(1,1) PRIMARY KEY,
    Nombre VARCHAR(150) NOT NULL,
    Precio DECIMAL(10,2) NOT NULL,
    Stock INT NOT NULL DEFAULT 0   -- Siempre tiene un valor
);
GO


/* ============================================================
   INSERTAR PRODUCTO
============================================================ */
CREATE PROCEDURE sp_Productos_Insertar
    @Nombre VARCHAR(150),
    @Precio DECIMAL(10,2),
    @Stock INT
AS
BEGIN
    INSERT INTO Productos (Nombre, Precio, Stock)
    VALUES (@Nombre, @Precio, @Stock);
END
GO


/* ============================================================
   ACTUALIZAR PRODUCTO
============================================================ */
CREATE PROCEDURE sp_Productos_Actualizar
    @ProductoId INT,
    @Nombre VARCHAR(150),
    @Precio DECIMAL(10,2),
    @Stock INT
AS
BEGIN
    UPDATE Productos
    SET Nombre = @Nombre,
        Precio = @Precio,
        Stock = @Stock
    WHERE ProductoId = @ProductoId;
END
GO


/* ============================================================
   ELIMINAR PRODUCTO
============================================================ */
CREATE PROCEDURE sp_Productos_Eliminar
    @ProductoId INT
AS
BEGIN
    DELETE FROM Productos
    WHERE ProductoId = @ProductoId;
END
GO


/* ============================================================
   OBTENER PRODUCTO POR ID
============================================================ */
CREATE PROCEDURE sp_Productos_Obtener
    @ProductoId INT
AS
BEGIN
    SELECT ProductoId, Nombre, Precio, Stock
    FROM Productos
    WHERE ProductoId = @ProductoId;
END
GO


/* ============================================================
   LISTAR PRODUCTOS
============================================================ */
CREATE PROCEDURE sp_Productos_Listar
AS
BEGIN
    SELECT ProductoId, Nombre, Precio, Stock
    FROM Productos;
END
GO


/* ============================================================
   ÍNDICES PARA MEJORAR BÚSQUEDAS
============================================================ */

/* Índice por nombre de clientes */
CREATE INDEX IX_Clientes_Nombre
ON Clientes (Nombre);

/* Índice único por correo (evita repetidos) */
CREATE UNIQUE INDEX IX_Clientes_Correo
ON Clientes (Correo);

/* Índices en Productos */
CREATE INDEX IX_Productos_Nombre
ON Productos (Nombre);

CREATE INDEX IX_Productos_Precio
ON Productos (Precio);



/* ============================================================
   LOG DE USUARIOS (AUDITORÍA)
============================================================ */
CREATE TABLE UsuarioLog (
    LogId INT IDENTITY PRIMARY KEY,
    UsuarioId INT NOT NULL,
    Fecha DATETIME DEFAULT GETDATE()
);
GO


/* ============================================================
   TRIGGER PARA LOG CUANDO SE INSERTA USUARIO
============================================================ */
CREATE TRIGGER trg_Usuarios_Insert
ON Usuario
AFTER INSERT
AS
BEGIN
    INSERT INTO UsuarioLog (UsuarioId)
    SELECT i.UsuarioId
    FROM inserted i;
END;
GO


/* ============================================================
   TRIGGER PARA LOG CUANDO SE ACTUALIZA USUARIO
============================================================ */
CREATE TRIGGER trg_Usuarios_Update
ON Usuario
AFTER UPDATE
AS
BEGIN
    INSERT INTO UsuarioLog (UsuarioId)
    SELECT i.UsuarioId
    FROM inserted i;
END;
GO
