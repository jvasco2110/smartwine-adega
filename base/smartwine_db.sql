-- phpMyAdmin SQL Dump
-- version 5.2.3
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Tempo de geração: 09-Dez-2026 às 19:40
-- Versão do servidor: 10.11.19-MariaDB
-- versão do PHP: 8.5.13

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Base de dados: `smartwine_db`
--

DELIMITER $$
--
-- Procedimentos
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_AlocarUvaCuba` (IN `p_id_rececao` INT, IN `p_id_cuba` INT, IN `p_codigo_lote` VARCHAR(30), IN `p_rendimento_percentagem` DECIMAL(5,2))   BEGIN
    DECLARE v_peso_kg DECIMAL(10,2);
    DECLARE v_volume_mosto DECIMAL(10,2);
    DECLARE v_capacidade DECIMAL(10,2);
    DECLARE v_estado_cuba VARCHAR(20);

    SELECT peso_kg INTO v_peso_kg FROM RECECAO_UVA WHERE id_rececao = p_id_rececao;
    SELECT capacidade_litros, estado INTO v_capacidade, v_estado_cuba FROM CUBA WHERE id_cuba = p_id_cuba;

    SET v_volume_mosto = v_peso_kg * (p_rendimento_percentagem / 100);

    IF v_estado_cuba <> 'Livre' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Erro: A cuba selecionada não está livre.';
    ELSEIF v_volume_mosto > v_capacidade THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Erro: Volume do mosto excede a capacidade da cuba.';
    ELSE
        INSERT INTO LOTE_VINHO (codigo_lote, id_cuba_atual, id_rececao_origem, volume_litros, fase_vinificacao, data_criacao)
        VALUES (p_codigo_lote, p_id_cuba, p_id_rececao, v_volume_mosto, 'Mosto', CURDATE());

        UPDATE CUBA SET estado = 'Em Fermentação' WHERE id_cuba = p_id_cuba;
    END IF;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_IngerirLeituraIoT` (IN `p_id_cuba` INT, IN `p_densidade` DECIMAL(6,2), IN `p_temperatura` DECIMAL(4,1), OUT `p_alerta` VARCHAR(150))   BEGIN
    INSERT INTO LEITURA_SENSOR (id_cuba, timestamp_leitura, densidade_iot, temperatura_iot)
    VALUES (p_id_cuba, NOW(), p_densidade, p_temperatura);

    IF p_temperatura > 28.0 THEN
        SET p_alerta = CONCAT('ALERTA CRÍTICO: Temperatura elevada (', p_temperatura, '°C) na cuba ID ', p_id_cuba);
    ELSEIF p_temperatura < 12.0 THEN
        SET p_alerta = CONCAT('ALERTA: Temperatura demasiado baixa (', p_temperatura, '°C) na cuba ID ', p_id_cuba);
    ELSE
        SET p_alerta = 'OK: Parâmetros dentro dos limites enológicos.';
    END IF;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_RegistarBlending` (IN `p_id_lote_destino` INT, IN `p_id_lote_origem` INT, IN `p_volume_transferir` DECIMAL(10,2))   BEGIN
    DECLARE v_vol_origem DECIMAL(10,2);
    DECLARE v_vol_destino_novo DECIMAL(10,2);

    SELECT volume_litros INTO v_vol_origem FROM LOTE_VINHO WHERE id_lote = p_id_lote_origem;

    IF v_vol_origem < p_volume_transferir THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Erro: Volume insuficiente no lote de origem.';
    ELSE
        UPDATE LOTE_VINHO SET volume_litros = volume_litros - p_volume_transferir WHERE id_lote = p_id_lote_origem;
        UPDATE LOTE_VINHO SET volume_litros = volume_litros + p_volume_transferir WHERE id_lote = p_id_lote_destino;

        SELECT volume_litros INTO v_vol_destino_novo FROM LOTE_VINHO WHERE id_lote = p_id_lote_destino;

        INSERT INTO COMPOSICAO_LOTE (id_lote_destino, id_lote_origem, volume_utilizado, percentagem_participacao)
        VALUES (p_id_lote_destino, p_id_lote_origem, p_volume_transferir, ROUND((p_volume_transferir / v_vol_destino_novo) * 100, 2))
        ON DUPLICATE KEY UPDATE
            volume_utilizado = volume_utilizado + p_volume_transferir,
            percentagem_participacao = ROUND((volume_utilizado / v_vol_destino_novo) * 100, 2);
    END IF;
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Estrutura da tabela `analise`
--

CREATE TABLE `analise` (
  `id_analise` int(11) NOT NULL,
  `id_lote` int(11) NOT NULL,
  `data_hora` datetime NOT NULL,
  `densidade` decimal(6,2) NOT NULL,
  `temperatura` decimal(4,1) NOT NULL,
  `ph` decimal(3,2) NOT NULL CHECK (`ph` between 2.50 and 4.50),
  `acidez_total` decimal(4,2) NOT NULL,
  `teor_alcoolico` decimal(4,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Extraindo dados da tabela `analise`
--

INSERT INTO `analise` (`id_analise`, `id_lote`, `data_hora`, `densidade`, `temperatura`, `ph`, `acidez_total`, `teor_alcoolico`) VALUES
(1, 1, '2026-09-05 10:00:00', 1045.00, 25.5, 3.55, 5.80, 7.20),
(2, 2, '2026-09-05 10:30:00', 1040.00, 26.0, 3.60, 5.50, 7.80),
(3, 3, '2026-09-15 11:00:00', 992.50, 16.5, 3.30, 6.40, 12.10),
(4, 4, '2026-09-06 09:45:00', 1038.00, 17.2, 3.25, 6.70, 8.10),
(5, 5, '2026-09-18 14:20:00', 993.00, 18.0, 3.58, 5.40, 13.00),
(6, 6, '2026-09-08 15:00:00', 1052.00, 27.5, 3.65, 5.20, 6.90),
(7, 7, '2026-09-20 11:15:00', 992.00, 18.5, 3.62, 5.30, 13.80),
(8, 8, '2026-09-21 16:00:00', 992.80, 18.2, 3.59, 5.45, 13.40),
(9, 9, '2026-09-19 10:40:00', 994.00, 19.0, 3.40, 6.10, 12.50),
(10, 10, '2026-09-24 09:30:00', 992.40, 17.8, 3.50, 5.75, 13.10),
(11, 11, '2026-09-25 11:50:00', 991.80, 15.5, 3.28, 6.50, 12.80),
(12, 12, '2026-09-26 14:10:00', 992.60, 17.5, 3.52, 5.60, 13.20),
(13, 13, '2026-09-28 10:00:00', 993.20, 19.5, 3.72, 4.95, 14.30),
(14, 14, '2026-09-29 15:30:00', 993.00, 19.2, 3.68, 5.10, 14.00),
(15, 15, '2026-10-03 11:00:00', 992.30, 17.5, 3.56, 5.65, 13.10),
(16, 16, '2026-10-07 12:15:00', 992.10, 15.8, 3.29, 6.55, 12.30),
(17, 17, '2026-10-14 09:45:00', 992.40, 18.0, 3.61, 5.35, 13.60),
(18, 18, '2026-10-20 10:30:00', 992.20, 16.8, 3.42, 5.95, 13.00),
(19, 19, '2026-10-27 16:20:00', 993.10, 18.8, 3.70, 5.05, 14.10),
(20, 20, '2026-11-07 11:40:00', 992.50, 17.9, 3.60, 5.50, 13.50);

-- --------------------------------------------------------

--
-- Estrutura da tabela `composicao_lote`
--

CREATE TABLE `composicao_lote` (
  `id_lote_destino` int(11) NOT NULL,
  `id_lote_origem` int(11) NOT NULL,
  `volume_utilizado` decimal(10,2) NOT NULL CHECK (`volume_utilizado` > 0),
  `percentagem_participacao` decimal(5,2) NOT NULL CHECK (`percentagem_participacao` > 0 and `percentagem_participacao` <= 100)
) ;

--
-- Extraindo dados da tabela `composicao_lote`
--

INSERT INTO `composicao_lote` (`id_lote_destino`, `id_lote_origem`, `volume_utilizado`, `percentagem_participacao`) VALUES
(15, 1, 1000.00, 50.00),
(15, 2, 800.00, 40.00),
(15, 5, 200.00, 10.00),
(16, 3, 1250.00, 50.00),
(16, 4, 1000.00, 40.00),
(16, 9, 250.00, 10.00),
(17, 1, 300.00, 10.00),
(17, 6, 1200.00, 40.00),
(17, 7, 900.00, 30.00),
(17, 8, 600.00, 20.00),
(18, 2, 180.00, 10.00),
(18, 10, 720.00, 40.00),
(18, 11, 540.00, 30.00),
(18, 12, 360.00, 20.00),
(19, 5, 400.00, 10.00),
(19, 13, 2400.00, 60.00),
(19, 14, 1200.00, 30.00),
(20, 13, 440.00, 20.00),
(20, 15, 1100.00, 50.00),
(20, 17, 660.00, 30.00);

-- --------------------------------------------------------

--
-- Estrutura da tabela `cuba`
--

CREATE TABLE `cuba` (
  `id_cuba` int(11) NOT NULL,
  `codigo` varchar(20) NOT NULL,
  `capacidade_litros` decimal(10,2) NOT NULL CHECK (`capacidade_litros` > 0),
  `tipo_material` enum('Inox','Carvalho Francês','Cimento','Barrica') NOT NULL,
  `estado` enum('Livre','Em Fermentação','Em Estágio','Manutenção') NOT NULL DEFAULT 'Livre'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Extraindo dados da tabela `cuba`
--

INSERT INTO `cuba` (`id_cuba`, `codigo`, `capacidade_litros`, `tipo_material`, `estado`) VALUES
(1, 'CUB-INOX-01', 10000.00, 'Inox', 'Em Fermentação'),
(2, 'CUB-INOX-02', 10000.00, 'Inox', 'Em Fermentação'),
(3, 'CUB-INOX-03', 15000.00, 'Inox', 'Em Estágio'),
(4, 'CUB-INOX-04', 15000.00, 'Inox', 'Em Fermentação'),
(5, 'CUB-INOX-05', 8000.00, 'Inox', 'Em Estágio'),
(6, 'CUB-INOX-06', 8000.00, 'Inox', 'Livre'),
(7, 'CUB-INOX-07', 12000.00, 'Inox', 'Em Fermentação'),
(8, 'CUB-INOX-08', 12000.00, 'Inox', 'Em Estágio'),
(9, 'CUB-CIM-01', 20000.00, 'Cimento', 'Em Estágio'),
(10, 'CUB-CIM-02', 20000.00, 'Cimento', 'Em Fermentação'),
(11, 'CUB-CIM-03', 15000.00, 'Cimento', 'Livre'),
(12, 'CUB-CIM-04', 15000.00, 'Cimento', 'Em Estágio'),
(13, 'CUB-CARV-01', 5000.00, 'Carvalho Francês', 'Em Estágio'),
(14, 'CUB-CARV-02', 5000.00, 'Carvalho Francês', 'Em Estágio'),
(15, 'CUB-CARV-03', 6000.00, 'Carvalho Francês', 'Em Estágio'),
(16, 'CUB-CARV-04', 6000.00, 'Carvalho Francês', 'Livre'),
(17, 'CUB-BAR-01', 2500.00, 'Barrica', 'Em Estágio'),
(18, 'CUB-BAR-02', 2500.00, 'Barrica', 'Em Estágio'),
(19, 'CUB-BAR-03', 3000.00, 'Barrica', 'Manutenção'),
(20, 'CUB-BAR-04', 3000.00, 'Barrica', 'Em Estágio');

-- --------------------------------------------------------

--
-- Estrutura da tabela `leitura_sensor`
--

CREATE TABLE `leitura_sensor` (
  `id_leitura` int(11) NOT NULL,
  `id_cuba` int(11) NOT NULL,
  `timestamp_leitura` datetime NOT NULL,
  `densidade_iot` decimal(6,2) NOT NULL,
  `temperatura_iot` decimal(4,1) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Extraindo dados da tabela `leitura_sensor`
--

INSERT INTO `leitura_sensor` (`id_leitura`, `id_cuba`, `timestamp_leitura`, `densidade_iot`, `temperatura_iot`) VALUES
(1, 1, '2026-09-05 12:00:00', 1042.50, 26.2),
(2, 1, '2026-09-05 12:10:00', 1041.80, 28.6),
(3, 1, '2026-09-05 12:20:00', 1041.00, 29.1),
(4, 2, '2026-09-05 12:00:00', 1039.20, 25.8),
(5, 2, '2026-09-05 12:10:00', 1038.50, 26.1),
(6, 3, '2026-09-15 12:00:00', 992.50, 16.4),
(7, 4, '2026-09-06 12:00:00', 1037.10, 17.4),
(8, 4, '2026-09-06 12:10:00', 1036.40, 17.6),
(9, 5, '2026-09-18 12:00:00', 993.00, 17.9),
(10, 7, '2026-09-08 12:00:00', 1050.40, 28.9),
(11, 7, '2026-09-08 12:10:00', 1049.80, 29.4),
(12, 8, '2026-09-20 12:00:00', 992.00, 18.4),
(13, 9, '2026-09-21 12:00:00', 992.80, 18.1),
(14, 10, '2026-09-19 12:00:00', 994.00, 19.1),
(15, 12, '2026-09-24 12:00:00', 992.40, 17.7),
(16, 13, '2026-09-25 12:00:00', 991.80, 15.4),
(17, 14, '2026-09-26 12:00:00', 992.60, 17.5),
(18, 15, '2026-09-28 12:00:00', 993.20, 19.3),
(19, 17, '2026-09-29 12:00:00', 993.00, 19.0),
(20, 18, '2026-10-03 12:00:00', 992.30, 17.6);

-- --------------------------------------------------------

--
-- Estrutura da tabela `lote_vinho`
--

CREATE TABLE `lote_vinho` (
  `id_lote` int(11) NOT NULL,
  `codigo_lote` varchar(30) NOT NULL,
  `id_cuba_atual` int(11) DEFAULT NULL,
  `id_rececao_origem` int(11) DEFAULT NULL,
  `volume_litros` decimal(10,2) NOT NULL CHECK (`volume_litros` >= 0),
  `fase_vinificacao` enum('Mosto','Fermentação Alcoólica','Fermentação Malolática','Estágio','Engarrafado') NOT NULL,
  `data_criacao` date NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Extraindo dados da tabela `lote_vinho`
--

INSERT INTO `lote_vinho` (`id_lote`, `codigo_lote`, `id_cuba_atual`, `id_rececao_origem`, `volume_litros`, `fase_vinificacao`, `data_criacao`) VALUES
(1, 'LOT-2026-001', 1, 1, 2940.00, 'Fermentação Alcoólica', '2026-09-02'),
(2, 'LOT-2026-002', 2, 2, 2660.00, 'Fermentação Alcoólica', '2026-09-02'),
(3, 'LOT-2026-003', 3, 3, 3570.00, 'Estágio', '2026-09-03'),
(4, 'LOT-2026-004', 4, 4, 2030.00, 'Fermentação Alcoólica', '2026-09-03'),
(5, 'LOT-2026-005', 5, 5, 3220.00, 'Estágio', '2026-09-04'),
(6, 'LOT-2026-006', 7, 6, 4340.00, 'Fermentação Alcoólica', '2026-09-05'),
(7, 'LOT-2026-007', 8, 7, 3780.00, 'Estágio', '2026-09-05'),
(8, 'LOT-2026-008', 9, 8, 2450.00, 'Estágio', '2026-09-06'),
(9, 'LOT-2026-009', 10, 9, 3360.00, 'Fermentação Malolática', '2026-09-07'),
(10, 'LOT-2026-010', 12, 10, 2870.00, 'Estágio', '2026-09-08'),
(11, 'LOT-2026-011', 13, 11, 2730.00, 'Estágio', '2026-09-09'),
(12, 'LOT-2026-012', 14, 12, 2170.00, 'Estágio', '2026-09-10'),
(13, 'LOT-2026-013', 15, 13, 5950.00, 'Estágio', '2026-09-11'),
(14, 'LOT-2026-014', 17, 14, 2100.00, 'Estágio', '2026-09-12'),
(15, 'LOT-2026-BLD01', 18, NULL, 2000.00, 'Estágio', '2026-10-01'),
(16, 'LOT-2026-BLD02', 20, NULL, 2500.00, 'Estágio', '2026-10-05'),
(17, 'LOT-2026-BLD03', NULL, NULL, 3000.00, 'Engarrafado', '2026-10-12'),
(18, 'LOT-2026-BLD04', NULL, NULL, 1800.00, 'Engarrafado', '2026-10-18'),
(19, 'LOT-2026-BLD05', NULL, NULL, 4000.00, 'Engarrafado', '2026-10-25'),
(20, 'LOT-2026-RES01', NULL, NULL, 2200.00, 'Engarrafado', '2026-11-05');

-- --------------------------------------------------------

--
-- Estrutura da tabela `parcela`
--

CREATE TABLE `parcela` (
  `id_parcela` int(11) NOT NULL,
  `nome` varchar(100) NOT NULL,
  `localizacao` varchar(150) NOT NULL,
  `area_hectares` decimal(6,2) NOT NULL CHECK (`area_hectares` > 0),
  `casta_predominante` varchar(80) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Extraindo dados da tabela `parcela`
--

INSERT INTO `parcela` (`id_parcela`, `nome`, `localizacao`, `area_hectares`, `casta_predominante`) VALUES
(1, 'Vinha da Encosta Norte', 'Anadia - Bairrada', 4.50, 'Baga'),
(2, 'Parcela do Vale', 'Mealhada - Bairrada', 3.20, 'Touriga Nacional'),
(3, 'Quinta Velha Sul', 'Cantanhede - Bairrada', 5.10, 'Maria Gomes'),
(4, 'Tapada das Oliveiras', 'Oliveira do Bairro - Bairrada', 2.80, 'Bical'),
(5, 'Vinha do Alto', 'Águeda - Bairrada', 3.90, 'Tinta Roriz'),
(6, 'Encosta do Sol', 'Pinhão - Douro', 6.00, 'Touriga Nacional'),
(7, 'Socalcos do Rio', 'Régua - Douro', 4.75, 'Touriga Franca'),
(8, 'Vinha da Capela', 'Alijó - Douro', 3.40, 'Tinta Barroca'),
(9, 'Chão Grande', 'Sabrosa - Douro', 5.30, 'Gouveio'),
(10, 'Monte Redondo', 'Nelas - Dão', 4.10, 'Jaen'),
(11, 'Vinha dos Pinheiros', 'Mangualde - Dão', 3.60, 'Encruzado'),
(12, 'Vale do Mondego', 'Gouveia - Dão', 2.95, 'Alfrocheiro'),
(13, 'Herdade da Serra', 'Reguengos - Alentejo', 8.50, 'Aragonez'),
(14, 'Planície Dourada', 'Borba - Alentejo', 7.20, 'Trincadeira'),
(15, 'Vinha do Açude', 'Vidigueira - Alentejo', 6.40, 'Antão Vaz'),
(16, 'Quinta da Ribeira', 'Monção - Vinho Verde', 3.10, 'Alvarinho'),
(17, 'Encosta do Minho', 'Melgaço - Vinho Verde', 2.70, 'Alvarinho'),
(18, 'Vinha do Prado', 'Ponte de Lima - Vinho Verde', 4.00, 'Loureiro'),
(19, 'Couto de Baixo', 'Palmela - Setúbal', 5.80, 'Castelão'),
(20, 'Vinha Atlântica', 'Colares - Lisboa', 2.15, 'Ramisco');

-- --------------------------------------------------------

--
-- Estrutura da tabela `rececao_uva`
--

CREATE TABLE `rececao_uva` (
  `id_rececao` int(11) NOT NULL,
  `id_parcela` int(11) NOT NULL,
  `data_hora` datetime NOT NULL,
  `peso_kg` decimal(10,2) NOT NULL CHECK (`peso_kg` > 0),
  `grau_babo` decimal(4,2) NOT NULL CHECK (`grau_babo` between 10.0 and 30.0),
  `estado_sanitario` varchar(50) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Extraindo dados da tabela `rececao_uva`
--

INSERT INTO `rececao_uva` (`id_rececao`, `id_parcela`, `data_hora`, `peso_kg`, `grau_babo`, `estado_sanitario`) VALUES
(1, 1, '2026-09-02 08:30:00', 4200.00, 19.50, 'Excelente'),
(2, 2, '2026-09-02 10:15:00', 3800.00, 20.80, 'Excelente'),
(3, 3, '2026-09-03 08:45:00', 5100.00, 18.20, 'Bom'),
(4, 4, '2026-09-03 11:20:00', 2900.00, 18.90, 'Excelente'),
(5, 5, '2026-09-04 09:00:00', 4600.00, 20.10, 'Bom'),
(6, 6, '2026-09-05 08:10:00', 6200.00, 21.50, 'Excelente'),
(7, 7, '2026-09-05 14:30:00', 5400.00, 21.00, 'Excelente'),
(8, 8, '2026-09-06 09:40:00', 3500.00, 20.40, 'Bom'),
(9, 9, '2026-09-07 08:50:00', 4800.00, 19.10, 'Excelente'),
(10, 10, '2026-09-08 10:00:00', 4100.00, 19.80, 'Bom'),
(11, 11, '2026-09-09 08:25:00', 3900.00, 19.30, 'Excelente'),
(12, 12, '2026-09-10 11:10:00', 3100.00, 20.20, 'Bom'),
(13, 13, '2026-09-11 07:45:00', 8500.00, 22.10, 'Excelente'),
(14, 14, '2026-09-12 08:15:00', 7400.00, 21.80, 'Bom'),
(15, 15, '2026-09-13 09:30:00', 6800.00, 20.50, 'Excelente'),
(16, 16, '2026-09-14 08:55:00', 3300.00, 19.60, 'Excelente'),
(17, 17, '2026-09-15 10:20:00', 2850.00, 20.00, 'Excelente'),
(18, 18, '2026-09-16 09:10:00', 4400.00, 17.90, 'Bom'),
(19, 19, '2026-09-17 08:40:00', 5900.00, 21.20, 'Bom'),
(20, 20, '2026-09-18 10:50:00', 2200.00, 18.70, 'Regular');

--
-- Índices para tabelas despejadas
--

--
-- Índices para tabela `analise`
--
ALTER TABLE `analise`
  ADD PRIMARY KEY (`id_analise`),
  ADD KEY `fk_analise_lote` (`id_lote`);

--
-- Índices para tabela `composicao_lote`
--
ALTER TABLE `composicao_lote`
  ADD PRIMARY KEY (`id_lote_destino`,`id_lote_origem`),
  ADD KEY `fk_comp_origem` (`id_lote_origem`);

--
-- Índices para tabela `cuba`
--
ALTER TABLE `cuba`
  ADD PRIMARY KEY (`id_cuba`),
  ADD UNIQUE KEY `codigo` (`codigo`);

--
-- Índices para tabela `leitura_sensor`
--
ALTER TABLE `leitura_sensor`
  ADD PRIMARY KEY (`id_leitura`),
  ADD KEY `fk_leitura_cuba` (`id_cuba`);

--
-- Índices para tabela `lote_vinho`
--
ALTER TABLE `lote_vinho`
  ADD PRIMARY KEY (`id_lote`),
  ADD UNIQUE KEY `codigo_lote` (`codigo_lote`),
  ADD KEY `fk_lote_cuba` (`id_cuba_atual`),
  ADD KEY `fk_lote_rececao` (`id_rececao_origem`);

--
-- Índices para tabela `parcela`
--
ALTER TABLE `parcela`
  ADD PRIMARY KEY (`id_parcela`);

--
-- Índices para tabela `rececao_uva`
--
ALTER TABLE `rececao_uva`
  ADD PRIMARY KEY (`id_rececao`),
  ADD KEY `fk_rececao_parcela` (`id_parcela`);

--
-- AUTO_INCREMENT de tabelas despejadas
--

--
-- AUTO_INCREMENT de tabela `analise`
--
ALTER TABLE `analise`
  MODIFY `id_analise` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=21;

--
-- AUTO_INCREMENT de tabela `cuba`
--
ALTER TABLE `cuba`
  MODIFY `id_cuba` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=21;

--
-- AUTO_INCREMENT de tabela `leitura_sensor`
--
ALTER TABLE `leitura_sensor`
  MODIFY `id_leitura` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=21;

--
-- AUTO_INCREMENT de tabela `lote_vinho`
--
ALTER TABLE `lote_vinho`
  MODIFY `id_lote` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=21;

--
-- AUTO_INCREMENT de tabela `parcela`
--
ALTER TABLE `parcela`
  MODIFY `id_parcela` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=21;

--
-- AUTO_INCREMENT de tabela `rececao_uva`
--
ALTER TABLE `rececao_uva`
  MODIFY `id_rececao` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=21;

--
-- Restrições para despejos de tabelas
--

--
-- Limitadores para a tabela `analise`
--
ALTER TABLE `analise`
  ADD CONSTRAINT `fk_analise_lote` FOREIGN KEY (`id_lote`) REFERENCES `lote_vinho` (`id_lote`);

--
-- Limitadores para a tabela `composicao_lote`
--
ALTER TABLE `composicao_lote`
  ADD CONSTRAINT `fk_comp_destino` FOREIGN KEY (`id_lote_destino`) REFERENCES `lote_vinho` (`id_lote`),
  ADD CONSTRAINT `fk_comp_origem` FOREIGN KEY (`id_lote_origem`) REFERENCES `lote_vinho` (`id_lote`);

--
-- Limitadores para a tabela `leitura_sensor`
--
ALTER TABLE `leitura_sensor`
  ADD CONSTRAINT `fk_leitura_cuba` FOREIGN KEY (`id_cuba`) REFERENCES `cuba` (`id_cuba`);

--
-- Limitadores para a tabela `lote_vinho`
--
ALTER TABLE `lote_vinho`
  ADD CONSTRAINT `fk_lote_cuba` FOREIGN KEY (`id_cuba_atual`) REFERENCES `cuba` (`id_cuba`),
  ADD CONSTRAINT `fk_lote_rececao` FOREIGN KEY (`id_rececao_origem`) REFERENCES `rececao_uva` (`id_rececao`);

--
-- Limitadores para a tabela `rececao_uva`
--
ALTER TABLE `rececao_uva`
  ADD CONSTRAINT `fk_rececao_parcela` FOREIGN KEY (`id_parcela`) REFERENCES `parcela` (`id_parcela`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
