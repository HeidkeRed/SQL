----------------------------------------------------------
-- Elimina la base de datos si ya existía (para pruebas)
----------------------------------------------------------
DROP DATABASE IF EXISTS PC2;
GO

----------------------------------------------------------
-- Crea la base de datos principal
----------------------------------------------------------
CREATE DATABASE PC2;
GO

-- Selecciona la base de datos que se usará
USE PC2;
GO


==========================================================
=                   TABLA DIRECCION                     =
==========================================================
-- Tabla normalizada para almacenar direcciones completas
----------------------------------------------------------
CREATE TABLE Direccion (
    DireccionId INT IDENTITY(1,1) PRIMARY KEY,  -- PK autoincremental
    Calle VARCHAR(200) NOT NULL,                -- Campo obligatorio
    Colonia VARCHAR(100) NULL,
    Ciudad VARCHAR(100) NOT NULL,               -- Importante para consultas
    Estado VARCHAR(100) NULL,
    CP VARCHAR(10) NULL
);
GO


==========================================================
=                     TABLA CLIENTE                     =
==========================================================
-- Cliente tiene clave foránea hacia Dirección
-- Esto evita repetir direcciones y normaliza la BD
----------------------------------------------------------
CREATE TABLE Cliente (
    ClienteId INT IDENTITY(1,1) PRIMARY KEY,
    Nombre VARCHAR(150) NOT NULL,
    Correo VARCHAR(150) NOT NULL,
    DireccionId INT NULL,                       -- FK opcional
    FechaRegistro DATETIME NOT NULL DEFAULT(GETDATE()),

    -- FK: un cliente puede tener una dirección asociada
    CONSTRAINT FK_Cliente_Direccion 
        FOREIGN KEY (DireccionId) REFERENCES Direccion(DireccionId)
);
GO


==========================================================
=                  TABLA PRODUCTOS                       =
==========================================================
-- Catálogo de productos para ventas
----------------------------------------------------------
CREATE TABLE Producto (
    ProductoId INT IDENTITY(1,1) PRIMARY KEY,
    Nombre VARCHAR(200) NOT NULL,
    Categoria VARCHAR(100) NULL,
    Precio DECIMAL(18,2) NOT NULL,              -- 2 decimales
    Activo BIT NOT NULL DEFAULT 1               -- 1 = activo, 0 = eliminado lógico
);
GO

==========================================================
=                     TABLA PEDIDO                       =
==========================================================
-- Tabla cabecera de pedidos
-- Relación 1 Cliente : N Pedidos
----------------------------------------------------------
CREATE TABLE Pedido (
    PedidoId INT IDENTITY(1,1) PRIMARY KEY,
    ClienteId INT NOT NULL,                     -- FK a Cliente
    Fecha DATETIME NOT NULL DEFAULT(GETDATE()),
    Total DECIMAL(18,2) NULL,
    Estatus VARCHAR(50) NOT NULL DEFAULT('Pendiente'),

    CONSTRAINT FK_Pedido_Cliente 
        FOREIGN KEY (ClienteId) REFERENCES Cliente(ClienteId)
);
GO

==========================================================
=               TABLA DETALLE DE PEDIDO                  =
==========================================================
-- Tabla detalle: productos por pedido
-- Relación 1 Pedido : N productos
----------------------------------------------------------
CREATE TABLE PedidoDetalle (
    PedidoDetalleId INT IDENTITY(1,1) PRIMARY KEY,
    PedidoId INT NOT NULL,                      -- FK a Pedido
    ProductoId INT NOT NULL,                    -- FK a Producto
    Cantidad INT NOT NULL,
    PrecioUnitario DECIMAL(18,2) NOT NULL,

    CONSTRAINT FK_PedidoDetalle_Pedido 
        FOREIGN KEY (PedidoId) REFERENCES Pedido(PedidoId),

    CONSTRAINT FK_PedidoDetalle_Producto 
        FOREIGN KEY (ProductoId) REFERENCES Producto(ProductoId)
);
GO

==========================================================
=                     USUARIOS APP                       =
==========================================================
-- Tabla para manejar login y roles de la aplicación
----------------------------------------------------------
CREATE TABLE UsuarioApp (
    UsuarioId INT IDENTITY(1,1) PRIMARY KEY,
    Username VARCHAR(100) NOT NULL UNIQUE,      -- Solo un usuario con ese nombre
    Correo VARCHAR(150) NULL,
    ContrasenaHash VARCHAR(200) NOT NULL,       -- Contraseña en hash
    Rol VARCHAR(50) NOT NULL DEFAULT('user'),   -- user/admin
    FechaCreacion DATETIME NOT NULL DEFAULT(GETDATE())
);
GO

==========================================================
=                     TABLA LOG                          =
==========================================================
-- Registra acciones realizadas sobre clientes (ej. por trigger)
----------------------------------------------------------
CREATE TABLE LogClientes (
    LogId INT IDENTITY(1,1) PRIMARY KEY,
    ClienteId INT NULL,
    Accion VARCHAR(50),                          -- INSERT, UPDATE, DELETE
    Fecha DATETIME NOT NULL DEFAULT(GETDATE()),
    Detalle VARCHAR(500) NULL
);
GO

==========================================================
=                         INDICES                        =
==========================================================
-- Los índices aceleran consultas en columnas muy usadas
----------------------------------------------------------

-- Cliente: búsqueda rápida por correo (evita duplicados y optimiza login)
CREATE UNIQUE INDEX IX_Cliente_Correo ON Cliente(Correo);
GO

-- Pedido: consultas por cliente y fecha (reportes, historial)
CREATE INDEX IX_Pedido_Cliente_Fecha ON Pedido(ClienteId, Fecha);
GO

-- Producto: reportes por categoría y precio
CREATE INDEX IX_Producto_Categoria_Precio ON Producto(Categoria, Precio);
GO

-- PedidoDetalle: para seleccionar detalles por pedido
CREATE INDEX IX_PedidoDetalle_PedidoId ON PedidoDetalle(PedidoId);
GO

==========================================================
=                   STORED PROCEDURES                    =
==========================================================
-- SPs para CRUD y operaciones básicas
----------------------------------------------------------

----------------------------------------------------------
-- Insertar cliente
----------------------------------------------------------
CREATE PROCEDURE sp_ClienteConDireccion_Insert
    @Nombre VARCHAR(150),
    @Correo VARCHAR(150),
    @Calle VARCHAR(200),
    @Colonia VARCHAR(100),
    @Ciudad VARCHAR(100),
    @Estado VARCHAR(100),
    @CP VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @DireccionId INT;

    -- 1. Insertar Dirección
    INSERT INTO Direccion (Calle, Colonia, Ciudad, Estado, CP)
    VALUES (@Calle, @Colonia, @Ciudad, @Estado, @CP);

    SET @DireccionId = SCOPE_IDENTITY();

    -- 2. Insertar Cliente con Dirección asignada
    INSERT INTO Cliente (Nombre, Correo, DireccionId)
    VALUES (@Nombre, @Correo, @DireccionId);

    -- 3. Retornar ambos IDs
    SELECT 
        @DireccionId AS DireccionId,
        SCOPE_IDENTITY() AS ClienteId;
END;
GO

----------------------------------------------------------
-- Obtener cliente por id
----------------------------------------------------------
CREATE PROCEDURE sp_Cliente_GetById
    @ClienteId INT
AS
BEGIN
    SELECT c.*, d.Calle, d.Colonia, d.Ciudad, d.Estado, d.CP
    FROM Cliente c
    LEFT JOIN Direccion d ON c.DireccionId = d.DireccionId
    WHERE c.ClienteId = @ClienteId;
END;
GO

----------------------------------------------------------
-- Listar clientes
----------------------------------------------------------
CREATE PROCEDURE sp_Cliente_Listar
AS
BEGIN
    SELECT ClienteId, Nombre, Correo, FechaRegistro
    FROM Cliente
    ORDER BY Nombre;
END;
GO

-----------------------------------------------------------
-- Actualizar cliente
----------------------------------------------------------  
CREATE PROCEDURE sp_Cliente_Actualizar
    @ClienteId INT,
    @Nombre VARCHAR(150),
    @Correo VARCHAR(150),
    @Calle VARCHAR(200),
    @Colonia VARCHAR(100),
    @Ciudad VARCHAR(100),
    @Estado VARCHAR(100),
    @CP VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Actualizar dirección
    DECLARE @DireccionId INT;
    SELECT @DireccionId = DireccionId FROM Cliente WHERE ClienteId = @ClienteId;

    UPDATE Direccion
    SET Calle = @Calle,
        Colonia = @Colonia,
        Ciudad = @Ciudad,
        Estado = @Estado,
        CP = @CP
    WHERE DireccionId = @DireccionId;

    -- 2. Actualizar cliente
    UPDATE Cliente
    SET Nombre = @Nombre,
        Correo = @Correo
    WHERE ClienteId = @ClienteId;
END;
GO

----------------------------------------------------------
-- Eliminar cliente
----------------------------------------------------------
CREATE PROCEDURE sp_Cliente_Eliminar
    @ClienteId INT
AS
BEGIN
    SET NOCOUNT ON;

    -- Opcional: eliminar dirección si no la comparte otro cliente
    DECLARE @DireccionId INT;
    SELECT @DireccionId = DireccionId FROM Cliente WHERE ClienteId = @ClienteId;

    DELETE FROM Cliente WHERE ClienteId = @ClienteId;

    -- Verificar si alguien más usa esta dirección
    IF NOT EXISTS (SELECT 1 FROM Cliente WHERE DireccionId = @DireccionId)
    BEGIN
        DELETE FROM Direccion WHERE DireccionId = @DireccionId;
    END
END;
GO


-- Insertar pedido (cabecera)
----------------------------------------------------------
CREATE PROCEDURE sp_Pedido_Insert
    @ClienteId INT,
    @Total DECIMAL(18,2) = NULL
AS
BEGIN
    INSERT INTO Pedido (ClienteId, Total)
    VALUES (@ClienteId, @Total);

    SELECT SCOPE_IDENTITY() AS NewPedidoId;
END;
GO


----------------------------------------------------------
-- CRUD de Direcciones
----------------------------------------------------------
CREATE PROCEDURE sp_Direccion_Insertar
    @Calle VARCHAR(200),
    @Colonia VARCHAR(100),
    @Ciudad VARCHAR(100),
    @Estado VARCHAR(100),
    @CP VARCHAR(10),
    @DireccionId INT OUTPUT
AS
BEGIN
    INSERT INTO Direccion (Calle, Colonia, Ciudad, Estado, CP)
    VALUES (@Calle, @Colonia, @Ciudad, @Estado, @CP);

    SET @DireccionId = SCOPE_IDENTITY();
END
GO

CREATE PROCEDURE sp_Direccion_Obtener
    @DireccionId INT
AS
BEGIN
    SELECT *
    FROM Direccion
    WHERE DireccionId = @DireccionId;
END
GO

CREATE PROCEDURE sp_Direccion_Actualizar
    @DireccionId INT,
    @Calle VARCHAR(200),
    @Colonia VARCHAR(100),
    @Ciudad VARCHAR(100),
    @Estado VARCHAR(100),
    @CP VARCHAR(10)
AS
BEGIN
    UPDATE Direccion 
    SET Calle = @Calle,
        Colonia = @Colonia,
        Ciudad = @Ciudad,
        Estado = @Estado,
        CP = @CP
    WHERE DireccionId = @DireccionId;
END
GO

CREATE PROCEDURE sp_Direccion_Eliminar
    @DireccionId INT
AS
BEGIN
    DELETE FROM Direccion
    WHERE DireccionId = @DireccionId;
END
GO


==========================================================
=                       FUNCIONES                         =
==========================================================
-- Función con retorno tipo tabla
-- Permite consultar pedidos por cliente como si fuera una vista
----------------------------------------------------------
CREATE FUNCTION fn_PedidosPorCliente(@ClienteId INT)
RETURNS TABLE
AS
RETURN
(
    SELECT p.PedidoId, p.Fecha, p.Total, p.Estatus
    FROM Pedido p
    WHERE p.ClienteId = @ClienteId
);
GO


==========================================================
=                       TRIGGERS                          =
==========================================================
-- Trigger que se ejecuta automáticamente después de insertar un cliente
-- Guarda un registro en el log
----------------------------------------------------------
CREATE TRIGGER trg_AfterInsert_Cliente
ON Cliente
AFTER INSERT
AS
BEGIN
    INSERT INTO LogClientes (ClienteId, Accion, Detalle)
    SELECT i.ClienteId, 'INSERT', 'Cliente creado' 
    FROM inserted i;
END;
GO
