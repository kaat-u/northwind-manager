-------------------------------------------------------------------
-------------------------------------------------------------------
-------------------------------------------------------------------
USE Northwind
go
-------------------------------------------------------------------
---					 PARTE A - TRANSACCIONES					---
-------------------------------------------------------------------
-- 1.	Diseña un Stored Procedure que inserte un nuevo cliente 
-- en Customers (usa tu nombre completo como CompanyName) y luego 
-- registre un pedido en Orders. Valida que el pedido se haya 
-- insertado correctamente antes de confirmar la transacción. 
-- Si no, revierte los cambios con ROLLBACK. Ejecutar el procedure.
CREATE PROCEDURE InsertarClientePedido
AS
BEGIN
	BEGIN TRANSACTION;
	BEGIN TRY
		INSERT INTO Customers (CustomerID, CompanyName, ContactName, Country)
		VALUES ('KAT', 'Kat', 'Kat', 'Peru')

		INSERT INTO Orders (CustomerID, EmployeeID, ORderDate, ShipVia)
		VALUES ('Kat', 1, GETDATE(),1);

		IF EXISTS (SELECT * FROM Orders WHERE CustomerID = 'KAT')
			COMMIT TRANSACTION;
		ELSE
			ROLLBACK TRANSACTION;
	END TRY
	BEGIN CATCH
		ROLLBACK TRANSACTION;
	END CATCH;
END;
GO

EXEC InsertarClientePedido;
go

-- 2.	Diseña un Stored Procedure que actualice el precio de un 
-- producto en Products. Si el UnitPrice es mayor a 100, debe 
-- aumentar en 5%; si no, debe aumentar en 10%. Valida que el cambio 
-- se haya aplicado antes de confirmar la transacción. Si no, revierte 
-- los cambios con ROLLBACK. Ejecutar el procedure.
CREATE PROCEDURE ActualizarPrecioProducto
	@ProductoID INT
AS
BEGIN
	DECLARE @PrecioActual MONEY;
	DECLARE @NuevoPrecio MONEY;

	BEGIN TRANSACTION;
	BEGIN TRY
		SELECT @PrecioActual = UnitPrice FROM Products WHERE ProductID = @ProductoID;

		IF @PrecioActual > 100
			SET @NuevoPrecio = @PrecioActual * 1.05;
		ELSE
			SET @NuevoPrecio = @PrecioActual * 1.10;

		UPDATE Products
		SET UnitPrice = @NuevoPrecio
		WHERE ProductID = @ProductoID;

		IF EXISTS (SELECT * FROM Products WHERE ProductID = @ProductoID AND UnitPrice = @NuevoPrecio)
			COMMIT TRANSACTION;
		ELSE
			ROLLBACK TRANSACTION;
	END TRY
	BEGIN CATCH
		ROLLBACK TRANSACTION;
	END CATCH;
END;
GO

-- 3.	Diseña un Stored Procedure que inserte un detalle de orden 
-- en Order Details. Si la cantidad (Quantity) es menor a 1, 
-- la transacción debe hacer ROLLBACK; en caso contrario, 
-- confirmar con COMMIT. Personaliza el código incluyendo tu 
-- apellido como comentario. Ejecutar el procedure.
CREATE PROCEDURE InsertarDetalleOrden
	@OrderID INT,
	@ProductID INT,
	@UnitPrice MONEY,
	@Quantity SMALLINT
AS
BEGIN
	BEGIN TRANSACTION;
	BEGIN TRY
		IF @Quantity < 1
		BEGIN
			ROLLBACK TRANSACTION;
			PRINT 'Cantidad inválida, transacción cancelada';
		END
		ELSE
		BEGIN
			INSERT INTO [Order Details] (OrderID, ProductID, UnitPrice, Quantity, Discount)
			VALUES (@OrderID, @ProductID, @UnitPrice, @Quantity, 0);

			COMMIT TRANSACTION;
			PRINT 'Detalle insertado correctamente';
		END
	END TRY
	BEGIN CATCH
		ROLLBACK TRANSACTION;
	END CATCH;
END;
GO

-------------------------------------------------------------------
---					   PARTE B - TRIGGERS						---
-------------------------------------------------------------------
-- 4.	Diseña un trigger que registre en una tabla de auditoría 
-- cada vez que se inserte un nuevo producto en Products.
-- o	La tabla de auditoría debe almacenar: ProductID, ProductName 
-- y la fecha de inserción (GETDATE()).
-- o	Inserta un producto de prueba con tu nombre completo como 
-- ProductName y muestra la evidencia en la tabla de auditoría.
CREATE TABLE ProductAudit (
	AuditID INT IDENTITY PRIMARY KEY,
	ProductID INT NOT NULL,
	ProductName NVARCHAR(40),
	FechaInsercion DATETIME
);
GO

CREATE TRIGGER trg_ProductInsertAudit
ON Products
AFTER INSERT
AS
BEGIN
	PRINT 'Trigger AFTER INSER ejecutado';
	INSERT INTO ProductAudit (ProductID, ProductName, FechaInsercion)
	SELECT ProductID, ProductName, GETDATE()
	FROM inserted;
END;
GO

INSERT INTO Products (ProductName, SupplierID, CategoryID, UnitPrice, UnitsInStock, Discontinued)
VALUES ('Kat', 1,1,20.00,50,0);
go

-- 5.	Diseña un trigger que impida eliminar registros de Customers 
-- si el cliente tiene órdenes registradas en Orders.
-- o	Si el cliente tiene pedidos, el trigger debe cancelar la 
-- operación y mostrar un mensaje de error.
-- o	Si no tiene pedidos, la eliminación debe ejecutarse normalmente.
CREATE TRIGGER trg_CustomerDeleteCheck
ON Customers
INSTEAD OF DELETE
AS
BEGIN
	IF EXISTS (SELECT * FROM deleted d INNER JOIN Orders o ON d.CustomerID = o.CustomerID)
	BEGIN
		PRINT 'Error, el cliente tiene pedidos registrados'; -- SE ME REINICIÓ LA COMPUTADORA A PARTIR DE ESTE PUNTO Y PERDÍ EL .TRC
	END
	ELSE
	BEGIN
		DELETE FROM Customers
		WHERE CustomerID IN (SELECT CustomerID FROM deleted);
	END
END;
GO

-- 6.	Diseña un trigger que actualice automáticamente el stock en 
-- Products cuando se inserte un detalle de orden en Order Details.
-- o	Cada vez que se inserte un registro en Order Details, 
-- el trigger debe restar la cantidad (Quantity) al campo UnitsInStock 
-- del producto correspondiente.
-- o	Inserta un detalle de orden de prueba y muestra cómo cambia 
-- el stock.
CREATE TRIGGER trg_ActualizarStock
ON [Order Details]
AFTER INSERT
AS
BEGIN
	PRINT 'Trigger ejecutado';
	UPDATE Products
	SET UnitsInStock = p.UnitsInStock - i.Quantity
	FROM Products p
	INNER JOIN inserted i ON p.ProductID = i.ProductID;
END;
GO

SELECT ProductID, UNitsInStock FROM PRoducts WHERE ProductID = 1;

INSERT INTO [Order Details] (OrderID, ProductID, UnitPrice, Quantity, Discount)
Values (10248,1,18.00,3,0);

SELECT ProductID, UnitsInStock FROM PRoducts WHERE ProductID = 1;
GO
-- 7.	Diseña un trigger que verifique que el precio de un producto 
-- no sea menor a 1 antes de insertarlo en Products.
-- o	Si el precio es menor a 1, el trigger debe mostrar un mensaje 
-- con PRINT indicando que el valor no es válido.
-- o	Inserta un producto de prueba con tu nombre completo como 
-- ProductName y un precio inválido para evidenciar el funcionamiento.

CREATE TRIGGER trg_ValidarPrecioMinimo
ON Products
AFTER INSERT
AS
BEGIN
	IF EXISTS (SELECT * FROM inserted WHERE UnitPrice < 1)
	BEGIN
		PRINT 'El valor no es válido'
	END
END;
GO

INSERT INTO Products (ProductName, SupplierID, CategoryID, UnitPrice, UnitsInStock, Discontinued)
VALUES ('Kat', 1,1,0.50,10,0);

-------------------------------------------------------------------
---					   PARTE C - CURSORES						---
-------------------------------------------------------------------
-- 8.	Cursor para recorrer Customers Diseña un cursor que recorra 
-- la tabla Customers y muestre el nombre (CompanyName) de cada cliente.
-- o	El cursor debe imprimir cada nombre.
-- o	Incluye tu apellido como comentario en el código.
DECLARE @CompanyName NVARCHAR(40);
DECLARE cur CURSOR FOR
	SELECT CompanyName FROM Customers;
OPEN cur;
FETCH NEXT FROM cur INTO @CompanyName;

While @@FETCH_STATUS = 0
BEGIN
	PRINT @CompanyName;
	FETCH NEXT FROM cur INTO @CompanyName;
END

CLOSE cur;
DEALLOCATE cur;

-- 9. Cursor para recorrer Order Details Diseña un cursor que 
-- recorra la tabla Order Details y muestre:
-- o	El OrderID de cada pedido.
-- o	El monto de cada línea (UnitPrice * Quantity).
-- o	Un acumulado general de ventas.
DECLARE @OrderID INT, @Monto DECIMAL(10,2), @Acumulado DECIMAL(10,2) = 0;
DECLARE cur CURSOR FOR
	SELECT OrderID, UnitPrice * Quantity AS Monto
	FROM [Order Details];

Open cur;
FETCH NEXT FROM cur INTO @OrderID, @Monto;

WHILE @@FETCH_STATUS = 0
BEGIN
	SET @Acumulado = @Acumulado + @Monto;

	Print 'Pedido: ' + CAST(@OrderID AS NVARCHAR(10))
		+ 'Monto: ' + CAST(@Monto AS NVARCHAR(20))
		+ 'Acumulado: ' + CAST(@Acumulado AS NVARCHAR(20));

	FETCH NEXT FROM cur INTO @OrderID, @Monto;
END

CLOSE cur;
DEALLOCATE cur;

-- 10.	Cursor para actualizar precios en Products Diseña un cursor 
-- que recorra la tabla Products y aumente en 10% el precio de todos 
-- los productos con stock menor a 50.
-- o	El cursor debe recorrer uno por uno los productos afectados 
 --y aplicar la actualización.
-- o	Incluye tu apellido como comentario en el código.
DECLARE @ProductID INT, @UnitPrice MONEY;
DECLARE cur CURSOR FOR
	SELECT ProductID, UnitPrice
	FROM Products
	WHERE UnitsInStock < 50;
OPEN cur;
FETCH NEXT FROM cur INTO @ProductID, @UnitPrice;

WHILE @@FETCH_STATUS = 0
BEGIN
	UPDATE Products
	SET UnitPrice = @UnitPrice * 1.10
	WHERE ProductID = @ProductID;
	
	FETCH NEXT FROM cur INTO @ProductID, @UnitPrice;
END

CLOSE cur;
DEALLOCATE cur;




