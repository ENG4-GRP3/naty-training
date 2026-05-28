# Dashboard Integration Specification (NatyAPP / NatyTraining)

Uma dashboard interativa e de alta performance desenvolvida com **Qwik** para o monitoramento de progresso, treinamentos e tarefas de colaboradores. O painel apresenta uma interface limpa e minimalista, focada na usabilidade, integrando KPIs dinâmicos, uma linha do tempo detalhada e uma tabela de dados paginada.

## ✨ Funcionalidades Principais

* **Indicadores de Desempenho (KPIs):** Cards dinâmicos e expansíveis que contabilizam automaticamente as tarefas com base em seus status (Agendados, Pendentes, Em Treinamento, Treinados).
* **Linha do Tempo Visual (Timeline):** Acompanhamento cronológico do progresso das etapas de cada colaborador ou tarefa, com indicadores visuais de conclusão e badges de status.
* **Tabela de Dados Paginada:** Visualização em grade rica das tarefas, organizada por abas de status, com paginação funcional para lidar com grandes volumes de dados de forma eficiente.
* **Filtros Avançados:** Capacidade de filtrar os dados renderizados por Empresa e por Período de Datas.
* **Design Responsivo e Clean:** Interface moderna construída com CSS Modules, garantindo isolamento de escopo e uma experiência fluida tanto no desktop (menu lateral fixo) quanto em dispositivos móveis.

## 🛠️ Tecnologias e Arquitetura

* **Frontend:** [Qwik](https://qwik.builder.io/) (Framework reativo focado em resumability e performance).
* **Estilização:** CSS Modules (`dashboard.module.css`) com variáveis e mapeamento de cores dinâmicas.
* **Linguagem:** TypeScript, garantindo tipagem forte nas interfaces de dados (DTOs) e configurações.
* **Integração:** Consumo nativo via `fetch` API preparado para se conectar a um backend RESTful (ex: Spring Boot em `localhost:8080`).

## 📂 Estrutura de Arquivos Relevantes

A arquitetura do painel foi desenhada de forma modular para facilitar a manutenção e escalabilidade:

* **`index.tsx`**: O componente raiz da dashboard. Gerencia o estado global da página (filtros, paginação, dados da API via `useVisibleTask$`) e orquestra a renderização dos componentes filhos.
* **`dashboard.module.css`**: Arquivo de estilos dedicado à dashboard, utilizando flexbox e grid para um layout estruturado e fluido.
* **`kpiConfig.ts`**: Arquivo de configuração central. Adicionar ou remover abas e cards de KPI é feito inteiramente por aqui, sem necessidade de alterar a lógica da view.
* **`status.ts`**: Utilitário responsável pelo mapeamento visual dos status (cores de texto, badges, backgrounds e estados de hover), garantindo consistência em toda a aplicação.
* **`kpiIcon.tsx`**: Componente de renderização de ícones SVG otimizados, baseados na configuração dos KPIs.

## 🔌 Integração com a API

A dashboard está configurada para consumir os dados do endpoint `/task`. O consumo da API já inclui suporte a JWT para rotas autenticadas.

**Endpoint Principal:**
`GET http://localhost:8080/task`

### Mapeamento de Dados (DTO)
Para evitar o acoplamento direto com os modelos estruturais do banco de dados, o frontend utiliza uma função `mapTask` para converter o payload bruto da API em um objeto `DashboardTask` de fácil leitura para a UI:

```typescript
export interface DashboardTask {
  id: string;
  name: string;
  company: string;
  user: string;
  department: string;
  status: string;
  statusColor: string;
  lastUpdate: string;
  dateLong: string;
  day: string;
  time: string;
  description: string;
}