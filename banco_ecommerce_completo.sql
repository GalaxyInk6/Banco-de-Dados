-- ====================================================================
-- SCRIPT COMPLETO: BANCO DE DADOS E-COMMERCE (MYSQL)
-- ====================================================================

DROP DATABASE IF EXISTS aula_ecommerce;
CREATE DATABASE aula_ecommerce;
USE aula_ecommerce;

CREATE TABLE Cliente (
    id_cliente INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    cpf VARCHAR(14) NOT NULL UNIQUE
);

CREATE TABLE Endereco (
    id_endereco INT AUTO_INCREMENT PRIMARY KEY,
    id_cliente INT NOT NULL,
    rua VARCHAR(150) NOT NULL,
    cidade VARCHAR(100) NOT NULL,
    estado VARCHAR(2) NOT NULL,
    FOREIGN KEY (id_cliente) REFERENCES Cliente(id_cliente) ON DELETE CASCADE
);

CREATE TABLE Categoria (
    id_categoria INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE Produto (
    id_produto INT AUTO_INCREMENT PRIMARY KEY,
    id_categoria INT NOT NULL,
    nome VARCHAR(100) NOT NULL,
    preco DECIMAL(10,2) NOT NULL CHECK (preco >= 0),
    estoque INT NOT NULL DEFAULT 0 CHECK (estoque >= 0),
    FOREIGN KEY (id_categoria) REFERENCES Categoria(id_categoria)
);

CREATE TABLE Pedido (
    id_pedido INT AUTO_INCREMENT PRIMARY KEY,
    id_cliente INT NOT NULL,
    id_endereco INT NOT NULL,
    data_pedido DATE NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'aberto',
    FOREIGN KEY (id_cliente) REFERENCES Cliente(id_cliente),
    FOREIGN KEY (id_endereco) REFERENCES Endereco(id_endereco)
);

CREATE TABLE Item_Pedido (
    id_item INT AUTO_INCREMENT PRIMARY KEY,
    id_pedido INT NOT NULL,
    id_produto INT NOT NULL,
    quantidade INT NOT NULL CHECK (quantidade > 0),
    preco_unitario DECIMAL(10,2) NOT NULL CHECK (preco_unitario >= 0),
    FOREIGN KEY (id_pedido) REFERENCES Pedido(id_pedido) ON DELETE CASCADE,
    FOREIGN KEY (id_produto) REFERENCES Produto(id_produto)
);

CREATE TABLE Pagamento (
    id_pagamento INT AUTO_INCREMENT PRIMARY KEY,
    id_pedido INT NOT NULL,
    valor DECIMAL(10,2) NOT NULL CHECK (valor >= 0),
    data_pagamento DATE NOT NULL,
    status VARCHAR(20) NOT NULL,
    FOREIGN KEY (id_pedido) REFERENCES Pedido(id_pedido) ON DELETE CASCADE
);

CREATE VIEW vw_cliente_mascarado AS
SELECT
    id_cliente,
    nome,
    email,
    CONCAT(SUBSTRING(cpf, 1, 3), '.***.***-', SUBSTRING(cpf, 12, 2)) AS cpf_mascarado
FROM Cliente;

CREATE VIEW vw_resumo_vendas_mensal AS
SELECT
    DATE_FORMAT(data_pedido, '%Y-%m') AS mes,
    COUNT(p.id_pedido) AS total_pedidos,
    SUM(pg.valor) AS receita_total
FROM Pedido p
JOIN Pagamento pg ON p.id_pedido = pg.id_pedido
GROUP BY DATE_FORMAT(data_pedido, '%Y-%m');


USE aula_ecommerce;

DELIMITER //

DROP FUNCTION IF EXISTS fn_total_pedido //
CREATE FUNCTION fn_total_pedido(p_id_pedido INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_total DECIMAL(10,2);
    SELECT COALESCE(SUM(quantidade * preco_unitario), 0)
    INTO v_total
    FROM Item_Pedido
    WHERE id_pedido = p_id_pedido;
    RETURN v_total;
END //

DROP FUNCTION IF EXISTS fn_preco_com_desconto //
CREATE FUNCTION fn_preco_com_desconto(p_preco DECIMAL(10,2), p_pct DECIMAL(5,2))
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    IF p_pct < 0 OR p_pct > 100 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Percentual de desconto inválido (deve ser entre 0 e 100).';
    END IF;
    RETURN ROUND(p_preco * (1 - p_pct / 100), 2);
END //

DROP FUNCTION IF EXISTS fn_status_estoque //
CREATE FUNCTION fn_status_estoque(p_estoque INT)
RETURNS VARCHAR(20)
DETERMINISTIC
BEGIN
    IF p_estoque IS NULL OR p_estoque <= 0 THEN
        RETURN 'esgotado';
    ELSEIF p_estoque < 50 THEN
        RETURN 'baixo';
    ELSE
        RETURN 'normal';
    END IF;
END //

DROP FUNCTION IF EXISTS fn_classifica_cliente //
CREATE FUNCTION fn_classifica_cliente(p_id_cliente INT)
RETURNS VARCHAR(20)
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_total_gasto DECIMAL(10,2);
    SELECT COALESCE(SUM(i.quantidade * i.preco_unitario), 0)
    INTO v_total_gasto
    FROM Pedido p
    JOIN Item_Pedido i ON p.id_pedido = i.id_pedido
    WHERE p.id_cliente = p_id_cliente AND p.status IN ('pago', 'enviado');

    IF v_total_gasto >= 100000 THEN
        RETURN 'ouro';
    ELSEIF v_total_gasto >= 50000 THEN
        RETURN 'prata';
    ELSE
        RETURN 'bronze';
    END IF;
END //

DROP FUNCTION IF EXISTS fn_dias_sem_comprar //
CREATE FUNCTION fn_dias_sem_comprar(p_id_cliente INT)
RETURNS INT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_ultima_data DATE;
    SELECT MAX(data_pedido) INTO v_ultima_data
    FROM Pedido
    WHERE id_cliente = p_id_cliente;

    IF v_ultima_data IS NULL THEN
        RETURN NULL;
    END IF;
    RETURN DATEDIFF(CURDATE(), v_ultima_data);
END //

DROP PROCEDURE IF EXISTS sp_listar_pedidos_cliente //
CREATE PROCEDURE sp_listar_pedidos_cliente(IN p_id_cliente INT)
BEGIN
    SELECT id_pedido, data_pedido, status, fn_total_pedido(id_pedido) AS total
    FROM Pedido
    WHERE id_cliente = p_id_cliente
    ORDER BY data_pedido DESC;
END //

DROP PROCEDURE IF EXISTS sp_resumo_categoria //
CREATE PROCEDURE sp_resumo_categoria(
    IN p_id_categoria INT,
    OUT p_qtd INT,
    OUT p_preco_medio DECIMAL(10,2)
)
BEGIN
    SELECT COUNT(*), COALESCE(AVG(preco), 0)
    INTO p_qtd, p_preco_medio
    FROM Produto
    WHERE id_categoria = p_id_categoria;
END //

DROP PROCEDURE IF EXISTS sp_reajustar_preco_categoria //
CREATE PROCEDURE sp_reajustar_preco_categoria(
    IN p_id_categoria INT,
    IN p_pct DECIMAL(5,2),
    OUT p_linhas INT
)
BEGIN
    DECLARE v_existe INT;
    SELECT COUNT(*) INTO v_existe FROM Categoria WHERE id_categoria = p_id_categoria;
    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Categoria inexistente.';
    END IF;

    IF p_pct < -50 OR p_pct > 100 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Percentual de reajuste fora do intervalo permitido (-50 a 100).';
    END IF;

    UPDATE Produto
    SET preco = ROUND(preco * (1 + p_pct / 100), 2)
    WHERE id_categoria = p_id_categoria;

    SET p_linhas = ROW_COUNT();
END //

DROP PROCEDURE IF EXISTS sp_cancelar_pedido //
CREATE PROCEDURE sp_cancelar_pedido(IN p_id_pedido INT)
sp_cancelar: BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    SELECT status INTO v_status FROM Pedido WHERE id_pedido = p_id_pedido FOR UPDATE;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pedido inexistente.';
    ELSEIF v_status <> 'aberto' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Apenas pedidos com status "aberto" podem ser cancelados.';
    END IF;

    UPDATE Produto p
    JOIN (
        SELECT id_produto, SUM(quantidade) AS total_qtd
        FROM Item_Pedido
        WHERE id_pedido = p_id_pedido
        GROUP BY id_produto
    ) items ON p.id_produto = items.id_produto
    SET p.estoque = p.estoque + items.total_qtd;

    UPDATE Pedido
    SET status = 'cancelado'
    WHERE id_pedido = p_id_pedido;

    COMMIT;
END //

DROP PROCEDURE IF EXISTS sp_registrar_pedido //
CREATE PROCEDURE sp_registrar_pedido(
    IN p_id_cliente INT,
    IN p_id_endereco INT,
    IN p_id_produto INT,
    IN p_qtd INT,
    OUT p_id_pedido INT
)
sp_registrar: BEGIN
    DECLARE v_end_valido INT;
    DECLARE v_preco_atual DECIMAL(10,2);
    DECLARE v_estoque_atual INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF p_qtd <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A quantidade deve ser maior que zero.';
    END IF;

    SELECT COUNT(*) INTO v_end_valido
    FROM Endereco
    WHERE id_endereco = p_id_endereco AND id_cliente = p_id_cliente;

    IF v_end_valido = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Endereço inválido ou não pertence ao cliente.';
    END IF;

    SELECT preco, estoque INTO v_preco_atual, v_estoque_atual
    FROM Produto
    WHERE id_produto = p_id_produto
    FOR UPDATE;

    IF v_preco_atual IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Produto inexistente.';
    END IF;

    IF v_estoque_atual < p_qtd THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Estoque insuficiente para o produto.';
    END IF;

    INSERT INTO Pedido (id_cliente, id_endereco, data_pedido, status)
    VALUES (p_id_cliente, p_id_endereco, CURDATE(), 'aberto');

    SET p_id_pedido = LAST_INSERT_ID();

    INSERT INTO Item_Pedido (id_pedido, id_produto, quantidade, preco_unitario)
    VALUES (p_id_pedido, p_id_produto, p_qtd, v_preco_atual);

    UPDATE Produto
    SET estoque = estoque - p_qtd
    WHERE id_produto = p_id_produto;

    COMMIT;
END //

DELIMITER ;


USE aula_ecommerce;

CREATE USER IF NOT EXISTS 'app_ecommerce'@'localhost' IDENTIFIED BY 'SenhaForteApp123!';
CREATE USER IF NOT EXISTS 'ana_vendas'@'localhost' IDENTIFIED BY 'SenhaForteAna123!';
CREATE USER IF NOT EXISTS 'bruno_analista'@'localhost' IDENTIFIED BY 'SenhaForteBruno123!';
CREATE USER IF NOT EXISTS 'carla_dba'@'localhost' IDENTIFIED BY 'SenhaForteCarla123!';
CREATE USER IF NOT EXISTS 'daniel_estagio'@'localhost' IDENTIFIED BY 'SenhaForteDaniel123!';

GRANT SELECT ON aula_ecommerce.Produto TO 'app_ecommerce'@'localhost';
GRANT SELECT ON aula_ecommerce.Categoria TO 'app_ecommerce'@'localhost';
GRANT EXECUTE ON PROCEDURE aula_ecommerce.sp_registrar_pedido TO 'app_ecommerce'@'localhost';
GRANT EXECUTE ON PROCEDURE aula_ecommerce.sp_cancelar_pedido TO 'app_ecommerce'@'localhost';
GRANT EXECUTE ON PROCEDURE aula_ecommerce.sp_listar_pedidos_cliente TO 'app_ecommerce'@'localhost';

GRANT SELECT (id_cliente, nome, email) ON aula_ecommerce.Cliente TO 'ana_vendas'@'localhost';
GRANT SELECT ON aula_ecommerce.Endereco TO 'ana_vendas'@'localhost';
GRANT SELECT ON aula_ecommerce.Produto TO 'ana_vendas'@'localhost';
GRANT SELECT, INSERT, UPDATE ON aula_ecommerce.Pedido TO 'ana_vendas'@'localhost';
GRANT SELECT, INSERT, UPDATE ON aula_ecommerce.Item_Pedido TO 'ana_vendas'@'localhost';

GRANT SELECT ON aula_ecommerce.Pedido TO 'bruno_analista'@'localhost';
GRANT SELECT ON aula_ecommerce.Item_Pedido TO 'bruno_analista'@'localhost';
GRANT SELECT ON aula_ecommerce.Produto TO 'bruno_analista'@'localhost';
GRANT SELECT ON aula_ecommerce.Categoria TO 'bruno_analista'@'localhost';
GRANT SELECT ON aula_ecommerce.Pagamento TO 'bruno_analista'@'localhost';

GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, ALTER, INDEX, CREATE VIEW, SHOW VIEW, CREATE ROUTINE, ALTER ROUTINE, EXECUTE
ON aula_ecommerce.* TO 'carla_dba'@'localhost';

CREATE ROLE IF NOT EXISTS r_analise;
GRANT SELECT ON aula_ecommerce.Produto TO r_analise;
GRANT SELECT ON aula_ecommerce.Categoria TO r_analise;
GRANT SELECT ON aula_ecommerce.Pedido TO r_analise;
GRANT SELECT ON aula_ecommerce.Item_Pedido TO r_analise;
GRANT SELECT ON aula_ecommerce.Pagamento TO r_analise;
GRANT SELECT ON aula_ecommerce.vw_cliente_mascarado TO r_analise;
GRANT SELECT ON aula_ecommerce.vw_resumo_vendas_mensal TO r_analise;

GRANT r_analise TO 'daniel_estagio'@'localhost';
SET DEFAULT ROLE r_analise FOR 'daniel_estagio'@'localhost';

FLUSH PRIVILEGES;

