# Empresas Integration Specification (NatyAPP)

Um módulo de gerenciamento de empresas parceiras e clientes, desenvolvido com **Qwik** para o ecossistema NatyAPP. Esta interface foca em uma experiência de usuário limpa, minimalista e de alta performance, permitindo o controle total sobre os registros, status e contatos das organizações vinculadas.

## ✨ Funcionalidades Principais

* **Listagem Inteligente:** Visualização em tabela com carregamento assíncrono das empresas cadastradas.
* **Indicadores de Desempenho (KPIs):** Cards superiores dinâmicos que contabilizam em tempo real o volume total de empresas e sua segmentação por situação (Ativas, Pendentes e Desativadas).
* **Filtros e Busca Simultânea:** Barra de pesquisa otimizada (buscando por nome ou CNPJ) que trabalha em conjunto com as "pills" de filtro rápido de status, garantindo resultados precisos instantaneamente na UI.
* **Máscaras de Dados Integradas:** Aplicação automática de formatação visual para CNPJ e telefones diretamente na tabela, utilizando funções utilitárias isoladas (`formatters.ts`).
* **Gestão de Registros:** Acesso direto a ações de adição (modal), edição e exclusão (com modal de confirmação de segurança `ConfirmModal`) na própria linha da tabela.

## 🛠️ Arquitetura e Clean Code

A base de código foi estruturada para ser altamente modular e fácil de escalar:

* **Tipagem e DTOs:** A interface `Business` (TypeScript) no frontend foi desenhada para espelhar perfeitamente os DTOs (construídos nativamente com Java Records) servidos pelo seu backend em Spring Boot, garantindo consistência e tipagem forte no tráfego de dados.
* **Configuração Centralizada:** O arquivo `empresaConfig.ts` gerencia toda a lógica dos KPIs e opções de filtro. Adicionar um novo status ou alterar a cor de um card exige zero alterações no markup da tela principal (`index.tsx`).
* **Estilização Isolada:** Uso de CSS Modules (`empresas.module.css`) focado em grids e flexbox, garantindo que os estilos responsivos da tabela e dos cards não interfiram em outras rotas do sistema.
* **Componentização de Ícones:** O componente `EmpresaKpiIcon` atua como um repositório central para a renderização de SVGs, mantendo a árvore de componentes da página principal limpa e legível.

## 🔌 Integração com a API

O módulo consome a API RESTful configurada nativamente para responder em `http://localhost:8080`. As requisições HTTP são protegidas, incluindo automaticamente o token JWT (recuperado do `localStorage` ou `sessionStorage`) no cabeçalho `Authorization`.

**Endpoints Integrados:**
* `GET /business`: Executado no carregamento da página (via `useVisibleTask$`) para renderizar a lista e os contadores.
* `DELETE /business/{id}`: Acionado após a validação no modal de confirmação, removendo o registro do banco e atualizando o estado visual reativamente.

## 🚀 Como Executar Localmente

1. Certifique-se de que as dependências do frontend estão instaladas:
   ```bash
   npm install