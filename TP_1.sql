-- Creamos la base de datos principal para el TP1
CREATE DATABASE gestion_comercial_tp1;
-- En la consola de comandos de PostgreSQL, llamada psql, para situarse en una BD hay que escribir \c gestion_comercial_tp1.




-- Crear un dominio para el DNI que sea un entero de 8 dígitos y mayor a 0. 
-- Los dominios son excelentes para crear tipos de datos personalizados con sus propias reglas.

-- Creamos el dominio basado en un número entero
CREATE DOMAIN Tipo_DNI AS INTEGER
    -- Agregamos la restricción (CONSTRAINT)
    CHECK (VALUE > 0 AND VALUE <= 99999999);

-- Creamos la tabla EMPLEADOS
CREATE TABLE Empleados (
    DNI Tipo_DNI PRIMARY KEY, -- Uso el dominio creado y lo defino como PK
    Legajo VARCHAR(20) UNIQUE, -- Restricción de unicidad
    Apellido_Nombres VARCHAR(100) NOT NULL,
    Cargo INTEGER CHECK (Cargo >= 50 AND Cargo <= 120), -- Rango permitido
    Sueldo NUMERIC(10, 2) CHECK (Sueldo <= 450000) -- Límite de sueldo
);
-- Se usó NUMERIC(10,2) para el sueldo para evitando problemas de redondeo.


-- Se nos pide impedir que el sueldo aumente más de un 20% en un UPDATE (tiempo BEFORE).
-- Ahora creamos el Trigger Control_sueldo
CREATE OR REPLACE FUNCTION func_control_sueldo()
RETURNS TRIGGER AS $$
BEGIN
    -- Verificamos si el nuevo sueldo es mayor al sueldo anterior + 20%
    IF NEW.Sueldo > (OLD.Sueldo * 1.20) THEN
        -- Si lo supera, lanzamos una excepción para cancelar la operación
        RAISE EXCEPTION 'Operación rechazada: El aumento de sueldo no puede superar el 20%%.';
    END IF;
    
    -- Si todo está bien, dejamos que la actualización continúe
    RETURN NEW; 
END;
$$ LANGUAGE plpgsql;


-- Ahora creamos el Trigger que llama a la función
CREATE TRIGGER Control_sueldo
BEFORE UPDATE OF Sueldo ON Empleados
FOR EACH ROW
EXECUTE FUNCTION func_control_sueldo();

-- Creamos el Trigger Adicional_cargo
-- Si en un INSERT o UPDATE el cargo pasa a ser 90, se incremente el sueldo en un 15% del "importe básico", almacenado en la tabla Importes_basicos. El tiempo de acción debe ser AFTER
-- Creamos la función
CREATE OR REPLACE FUNCTION func_adicional_cargo()
RETURNS TRIGGER AS $$
DECLARE
    v_importe_basico NUMERIC; -- Variable para guardar el valor de la otra tabla
BEGIN
    -- Verificamos si el cargo ingresado o modificado es el 90
    IF NEW.Cargo = 90 THEN
        -- Buscamos el importe básico en la tabla externa
        SELECT importe_basico INTO v_importe_basico
        FROM Importes_basicos
        WHERE cargo = 90;

        -- Hacemos el UPDATE a la tabla Empleados. 
        -- Usamos NEW.DNI para afectar solo al empleado que disparó el evento.
        UPDATE Empleados
        SET Sueldo = Sueldo + (v_importe_basico * 0.15)
        WHERE DNI = NEW.DNI;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Creamos el Trigger
CREATE TRIGGER Adicional_cargo
AFTER INSERT OR UPDATE OF Cargo ON Empleados
FOR EACH ROW
EXECUTE FUNCTION func_adicional_cargo();