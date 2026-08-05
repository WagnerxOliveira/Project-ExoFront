# 🪐 Project ExoFront (Working Title)

![Status](https://img.shields.io/badge/Status-Prototyping-blue)
![Genre](https://img.shields.io/badge/Genre-RTS-orange)
![License](https://img.shields.io/badge/License-MIT-green)

**Project ExoFront** é um jogo de Estratégia em Tempo Real (RTS) de ficção científica, fortemente inspirado nos clássicos da era de ouro do gênero (especialmente o lendário _Outlive_ de 2000 e _StarCraft_).

O foco deste projeto é entregar uma experiência imersiva de sobrevivência e guerra tática, combinando o microgerenciamento acelerado de tropas com uma economia profunda, rodando sob uma arquitetura moderna e de altíssima performance.

## 🎯 Visão do Jogo

- **Temática:** Conflito distópico por recursos em um ambiente hostil.
- **Facções Assiduamente Balanceadas:** Exércitos com estilos de jogo, árvores de tecnologia e mecânicas de recursos distintos.
- **Foco em Performance:** Capacidade de renderizar milhares de entidades (unidades e partículas) simultaneamente sem perda de quadros, visando rodar de forma perfeitamente fluida em monitores de 144Hz mesmo em hardwares intermediários.

## ⚙️ Arquitetura Técnica (High-Level)

Para contornar os gargalos clássicos de desenvolvimento de RTS, este projeto adota os seguintes paradigmas:

- **Entity Component System (ECS):** Separação estrita de dados e lógica (Data-Oriented Design) para otimização de CPU (Cache Line).
- **Pathfinding Customizado:** Utilização de _Flow Fields_ no lugar de A\* individual para movimentação de exércitos em massa.
- **Deterministic Lockstep:** Arquitetura de rede projetada para multiplayer, trafegando apenas os _inputs_ dos jogadores para manter a sincronia perfeita com baixo uso de banda.

## 🚀 Como Começar (Ambiente de Desenvolvimento)

### Pré-requisitos

- [Visual Studio Code](https://code.visualstudio.com/) (Recomendado)
- [Git](https://git-scm.com/)
- _(A definir: Engine e SDK necessários)_

### Instalação

1. Clone este repositório:
   ```bash
   git clone [https://github.com/SEU_USUARIO/exofront.git](https://github.com/SEU_USUARIO/exofront.git)
   ```
