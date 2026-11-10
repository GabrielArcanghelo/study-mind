CREATE DATABASE  IF NOT EXISTS `estudos_ia` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci */ /*!80016 DEFAULT ENCRYPTION='N' */;
USE `estudos_ia`;
-- MySQL dump 10.13  Distrib 8.0.46, for Win64 (x86_64)
--
-- Host: localhost    Database: estudos_ia
-- ------------------------------------------------------
-- Server version	8.0.46

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Table structure for table `anotacoes`
--

DROP TABLE IF EXISTS `anotacoes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `anotacoes` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_assunto` int NOT NULL,
  `titulo` varchar(150) NOT NULL,
  `conteudo` text NOT NULL,
  `origem` enum('usuario','ia') NOT NULL DEFAULT 'usuario',
  `criado_em` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `atualizado_em` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `fk_anotacoes_assunto` (`id_assunto`),
  CONSTRAINT `fk_anotacoes_assunto` FOREIGN KEY (`id_assunto`) REFERENCES `assuntos` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `assuntos`
--

DROP TABLE IF EXISTS `assuntos`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `assuntos` (
  `id` int NOT NULL AUTO_INCREMENT,
  `materias_id` int DEFAULT NULL,
  `nome` varchar(100) DEFAULT NULL,
  `descricao` text,
  `dt_cadastro` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_materias` (`materias_id`),
  CONSTRAINT `fk_materias` FOREIGN KEY (`materias_id`) REFERENCES `materias` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `codigos_redefinicao_senha`
--

DROP TABLE IF EXISTS `codigos_redefinicao_senha`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `codigos_redefinicao_senha` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_usuario` int NOT NULL,
  `codigo_hash` varchar(255) NOT NULL,
  `criado_em` datetime NOT NULL,
  `expira_em` datetime NOT NULL,
  `tentativas` int NOT NULL DEFAULT '0',
  `usado_em` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_codigos_redefinicao_usuario` (`id_usuario`),
  CONSTRAINT `fk_codigos_redefinicao_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuario` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `codigos_troca_email`
--

DROP TABLE IF EXISTS `codigos_troca_email`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `codigos_troca_email` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_usuario` int NOT NULL,
  `email_novo` varchar(150) NOT NULL,
  `codigo_hash` varchar(255) NOT NULL,
  `criado_em` datetime NOT NULL,
  `expira_em` datetime NOT NULL,
  `tentativas` int NOT NULL DEFAULT '0',
  `usado_em` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_codigos_troca_email_id_usuario` (`id_usuario`),
  CONSTRAINT `fk_codigos_troca_email_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuario` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `conversas_ia`
--

DROP TABLE IF EXISTS `conversas_ia`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `conversas_ia` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_usuario` int NOT NULL,
  `id_assunto` int DEFAULT NULL,
  `titulo` varchar(150) DEFAULT NULL,
  `criado_em` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `atualizado_em` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `fk_conversas_usuario` (`id_usuario`),
  KEY `fk_conversas_assunto` (`id_assunto`),
  CONSTRAINT `fk_conversas_assunto` FOREIGN KEY (`id_assunto`) REFERENCES `assuntos` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_conversas_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuario` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `dispositivos`
--

DROP TABLE IF EXISTS `dispositivos`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `dispositivos` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_usuario` int NOT NULL,
  `token_fcm` varchar(255) NOT NULL,
  `plataforma` varchar(20) DEFAULT NULL,
  `criado_em` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `token_fcm` (`token_fcm`),
  KEY `fk_dispositivos_usuario` (`id_usuario`),
  CONSTRAINT `fk_dispositivos_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuario` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `dominio_assunto`
--

DROP TABLE IF EXISTS `dominio_assunto`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `dominio_assunto` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_usuario` int NOT NULL,
  `id_assunto` int NOT NULL,
  `coeficiente_dominio` decimal(5,2) NOT NULL DEFAULT '0.00',
  `total_interacoes` int NOT NULL DEFAULT '0',
  `interacoes_corretas` int NOT NULL DEFAULT '0',
  `ultima_vez_estudado` datetime DEFAULT NULL,
  `atualizado_em` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_dominio_usuario_assunto` (`id_usuario`,`id_assunto`),
  KEY `fk_dominio_assunto` (`id_assunto`),
  CONSTRAINT `fk_dominio_assunto` FOREIGN KEY (`id_assunto`) REFERENCES `assuntos` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_dominio_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuario` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `flashcards`
--

DROP TABLE IF EXISTS `flashcards`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `flashcards` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_assunto` int NOT NULL,
  `pergunta` text NOT NULL,
  `resposta` text NOT NULL,
  `fator_facilidade` float NOT NULL DEFAULT '2.5',
  `intervalo_dias` int NOT NULL DEFAULT '1',
  `repeticoes` int NOT NULL DEFAULT '0',
  `proxima_revisao` date NOT NULL,
  `dificuldade` varchar(10) DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_flashcards_assunto` (`id_assunto`),
  KEY `idx_flashcards_proxima_revisao` (`proxima_revisao`),
  CONSTRAINT `fk_flashcards_assunto` FOREIGN KEY (`id_assunto`) REFERENCES `assuntos` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `materias`
--

DROP TABLE IF EXISTS `materias`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `materias` (
  `id` int NOT NULL AUTO_INCREMENT,
  `usuario_id` int DEFAULT NULL,
  `nome` varchar(100) DEFAULT NULL,
  `cor` varchar(7) DEFAULT NULL,
  `dt_cadastro` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_usuario` (`usuario_id`),
  CONSTRAINT `fk_usuario` FOREIGN KEY (`usuario_id`) REFERENCES `usuario` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `mensagens_ia`
--

DROP TABLE IF EXISTS `mensagens_ia`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mensagens_ia` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_conversa` int NOT NULL,
  `papel` enum('usuario','assistente') NOT NULL,
  `conteudo` text NOT NULL,
  `intencao` enum('conversa','gerar_questionario','gerar_flashcards','gerar_resumo','dica_estudo') DEFAULT NULL,
  `id_questionario_gerado` int DEFAULT NULL,
  `id_anotacao_gerada` int DEFAULT NULL,
  `tokens_utilizados` int DEFAULT NULL,
  `criado_em` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `fk_mensagens_conversa` (`id_conversa`),
  KEY `fk_mensagens_questionario_gerado` (`id_questionario_gerado`),
  KEY `fk_mensagens_anotacao_gerada` (`id_anotacao_gerada`),
  CONSTRAINT `fk_mensagens_anotacao_gerada` FOREIGN KEY (`id_anotacao_gerada`) REFERENCES `anotacoes` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_mensagens_conversa` FOREIGN KEY (`id_conversa`) REFERENCES `conversas_ia` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_mensagens_questionario_gerado` FOREIGN KEY (`id_questionario_gerado`) REFERENCES `questionarios` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `metas_estudo`
--

DROP TABLE IF EXISTS `metas_estudo`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `metas_estudo` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_usuario` int NOT NULL,
  `meta_diaria_minutos` int DEFAULT NULL,
  `meta_semanal_minutos` int DEFAULT NULL,
  `atualizado_em` datetime NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_metas_estudo_usuario` (`id_usuario`),
  CONSTRAINT `fk_metas_estudo_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuario` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `notificacoes`
--

DROP TABLE IF EXISTS `notificacoes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `notificacoes` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_usuario` int NOT NULL,
  `id_sessao_estudo` int DEFAULT NULL,
  `titulo` varchar(150) NOT NULL,
  `corpo` text NOT NULL,
  `agendado_para` datetime NOT NULL,
  `enviado_em` datetime DEFAULT NULL,
  `status` enum('pendente','enviada','falhou') NOT NULL DEFAULT 'pendente',
  `tipo` varchar(30) NOT NULL DEFAULT 'lembrete',
  `chave` varchar(100) DEFAULT NULL,
  `lida_em` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_notificacoes_chave` (`chave`),
  KEY `fk_notificacoes_usuario` (`id_usuario`),
  KEY `fk_notificacoes_sessao` (`id_sessao_estudo`),
  KEY `idx_notificacoes_agendado_para` (`agendado_para`),
  CONSTRAINT `fk_notificacoes_sessao` FOREIGN KEY (`id_sessao_estudo`) REFERENCES `sessoes_estudo` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_notificacoes_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuario` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `questionarios`
--

DROP TABLE IF EXISTS `questionarios`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `questionarios` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_assunto` int NOT NULL,
  `origem` enum('ia','manual') NOT NULL DEFAULT 'manual',
  `criado_em` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `dificuldade` varchar(10) DEFAULT NULL,
  `banca` varchar(100) DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_questionarios_assunto` (`id_assunto`),
  CONSTRAINT `fk_questionarios_assunto` FOREIGN KEY (`id_assunto`) REFERENCES `assuntos` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `questoes_questionario`
--

DROP TABLE IF EXISTS `questoes_questionario`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `questoes_questionario` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_questionario` int NOT NULL,
  `enunciado` text NOT NULL,
  `alternativas` json NOT NULL,
  `alternativa_correta` text NOT NULL,
  `explicacao` text,
  PRIMARY KEY (`id`),
  KEY `fk_questoes_questionario` (`id_questionario`),
  CONSTRAINT `fk_questoes_questionario` FOREIGN KEY (`id_questionario`) REFERENCES `questionarios` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `respostas_questionario`
--

DROP TABLE IF EXISTS `respostas_questionario`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `respostas_questionario` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_tentativa` int NOT NULL,
  `id_questao` int NOT NULL,
  `alternativa_selecionada` text NOT NULL,
  `correta` tinyint(1) NOT NULL,
  `tempo_resposta_segundos` int DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_respostas_tentativa` (`id_tentativa`),
  KEY `fk_respostas_questao` (`id_questao`),
  CONSTRAINT `fk_respostas_questao` FOREIGN KEY (`id_questao`) REFERENCES `questoes_questionario` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_respostas_tentativa` FOREIGN KEY (`id_tentativa`) REFERENCES `tentativas_questionario` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `revisoes_flashcard`
--

DROP TABLE IF EXISTS `revisoes_flashcard`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `revisoes_flashcard` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_flashcard` int NOT NULL,
  `revisado_em` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `qualidade` tinyint NOT NULL,
  `tempo_resposta_segundos` int DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_revisoes_flashcard` (`id_flashcard`),
  KEY `ix_revisoes_flashcard_revisado_em` (`revisado_em`),
  CONSTRAINT `fk_revisoes_flashcard` FOREIGN KEY (`id_flashcard`) REFERENCES `flashcards` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `sequencia_estudos`
--

DROP TABLE IF EXISTS `sequencia_estudos`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `sequencia_estudos` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_usuario` int NOT NULL,
  `sequencia_atual` int NOT NULL DEFAULT '0',
  `maior_sequencia` int NOT NULL DEFAULT '0',
  `ultimo_dia_estudado` date DEFAULT NULL,
  `atualizado_em` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `id_usuario` (`id_usuario`),
  CONSTRAINT `fk_sequencia_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuario` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `sessoes_estudo`
--

DROP TABLE IF EXISTS `sessoes_estudo`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `sessoes_estudo` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_usuario` int NOT NULL,
  `id_assunto` int DEFAULT NULL,
  `titulo` varchar(150) NOT NULL,
  `tipo_sessao` enum('flashcard','questionario','anotacao','livre') NOT NULL DEFAULT 'livre',
  `imediata` tinyint(1) NOT NULL DEFAULT '0',
  `inicio_previsto` datetime NOT NULL,
  `fim_previsto` datetime NOT NULL,
  `status` enum('pendente','em_andamento','concluida','perdida','cancelada') NOT NULL DEFAULT 'pendente',
  `criado_em` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `iniciada_em` datetime DEFAULT NULL,
  `concluida_em` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_sessoes_assunto` (`id_assunto`),
  KEY `idx_sessoes_inicio_previsto` (`inicio_previsto`),
  KEY `ix_sessoes_usuario_status_concluida` (`id_usuario`,`status`,`concluida_em`),
  KEY `ix_sessoes_usuario_status_inicio` (`id_usuario`,`status`,`inicio_previsto`),
  CONSTRAINT `fk_sessoes_assunto` FOREIGN KEY (`id_assunto`) REFERENCES `assuntos` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_sessoes_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuario` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `tentativas_questionario`
--

DROP TABLE IF EXISTS `tentativas_questionario`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tentativas_questionario` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_questionario` int NOT NULL,
  `id_usuario` int NOT NULL,
  `pontuacao` float NOT NULL,
  `concluido_em` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `fk_tentativas_questionario` (`id_questionario`),
  KEY `ix_tentativas_usuario_concluido` (`id_usuario`,`concluido_em`),
  CONSTRAINT `fk_tentativas_questionario` FOREIGN KEY (`id_questionario`) REFERENCES `questionarios` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_tentativas_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuario` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `uso_ia`
--

DROP TABLE IF EXISTS `uso_ia`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `uso_ia` (
  `id` int NOT NULL AUTO_INCREMENT,
  `id_usuario` int NOT NULL,
  `data` date NOT NULL,
  `total_requisicoes` int NOT NULL DEFAULT '0',
  `tokens_utilizados` int NOT NULL DEFAULT '0',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_uso_ia_usuario_data` (`id_usuario`,`data`),
  CONSTRAINT `fk_uso_ia_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuario` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `usuario`
--

DROP TABLE IF EXISTS `usuario`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `usuario` (
  `id` int NOT NULL AUTO_INCREMENT,
  `nome` varchar(100) NOT NULL,
  `email` varchar(100) DEFAULT NULL,
  `senha_hash` varchar(255) DEFAULT NULL,
  `token` varchar(255) DEFAULT NULL,
  `dt_cadastro` datetime DEFAULT NULL,
  `senha_alterada_em` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-11-10 20:17:52
