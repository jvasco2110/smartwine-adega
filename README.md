# smartwine-adega
Sistema de Gestão e Rastreio de Vinificação IoT (ESAN - Introdução à Engenharia de Software Industrial)
# 🍷 SmartWine — Sistema de Gestão e Rastreio de Vinificação IoT

Projeto desenvolvido no âmbito da unidade curricular de **Introdução à Engenharia de Software Industrial** — Escola Superior de Aveiro Norte (ESAN) | Ano Letivo 2026/2027.

**Autor:** João Gomes

---

## 📋 Sobre o Projeto
O **SmartWine** é um sistema de informação industrial para adegas vitivinícolas focado na **rastreabilidade total do vinho** (desde a vindima nas parcelas até ao engarrafamento) e na **monitorização IoT em tempo real** (inspirada na tecnologia **WINEGRID**).

### Principais Funcionalidades
* **Monitorização IoT (WINEGRID):** Recolha contínua de temperatura e densidade nas cubas com geração automática de alertas térmicos (`> 28.0 °C`).
* **Gestão de Vindima:** Registo de parcelas, receção de uvas ($^\circ\text{Babo}$, peso e estado sanitário) e alocação automática a cubas livres.
* **Loteamento e Cortes (*Blending* N:N):** Resolução do desafio de *"lotes de lotes"* através da entidade associativa `COMPOSICAO_LOTE`, garantindo somatório exato de 100% e integridade volumétrica.
* **Rastreabilidade Inversa (*Backtracking*):** Reconstrução imediata de toda a árvore de proveniência de qualquer lote final ou garrafa até às parcelas e castas de origem.

---

## 🗂️ Estrutura do Repositório

```text
smartwine-adega/
├── docs/
│   ├── Adega.pdf                  # Relatório Técnico Final (PDF)
│   └── Adega.docx                 # Relatório Técnico Final (Word)
├── diagrams/
│   └── Adega.drawio               # Modelos UML (Casos de Uso e Classes)
├── database/
│   └── smartwine_db.sql           # Script MySQL completo (DDL, DML 140 registos, Queries e Stored Procedures)
├── prototype/
│   └── smartwine_prototipo.html   # Protótipo Web Interativo (Dashboard IoT, Receção, Blending e Rastreabilidade)
└── README.md